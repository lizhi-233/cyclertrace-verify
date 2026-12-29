///|
pub(all) struct Finding {
  verdict : Verdict
  code : String
  line : Int32
  end_line : Int32
  state : Int32?
  protocol_line : Int32?
  message : String
  expected : String
  observed : String
}

///|
pub(all) struct StepReport {
  state : Int32
  id : String
  protocol_line : Int32
  first_line : Int32
  last_line : Int32
  samples : Int32
  duration_s : Interval?
  current : Verdict
  voltage : Verdict
  duration : Verdict
  cutoff : Verdict
  verdict : Verdict
}

///|
pub(all) struct Report {
  protocol : String
  verdict : Verdict
  expected_states : Int32
  observed_segments : Int32
  records : Int32
  complete_asserted : Bool
  findings : Array[Finding]
  steps : Array[StepReport]
}

///|
priv struct Segment {
  id : String
  points : Array[Observation]
}

///|
fn finding(
  v : Verdict,
  code : String,
  first : Int32,
  last : Int32,
  state : State?,
  message : String,
  expected : String,
  observed : String,
) -> Finding {
  {
    verdict: v,
    code,
    line: first,
    end_line: last,
    state: state.map(fn(s) { s.index }),
    protocol_line: state.map(fn(s) { s.step.line }),
    message,
    expected,
    observed,
  }
}

///|
fn bounds_text(b : Bounds) -> String {
  interval_text({ lo: b.lo, hi: Some(b.hi), })
}

///|
fn sample_judgment(
  value : Double?,
  error : Double,
  expected : Bounds,
) -> (Verdict, String) {
  match value {
    Some(x) => {
      let b = measured_interval(x, error)
      (range_verdict(b, expected), interval_text(b))
    }
    None => (Insufficient, "missing")
  }
}

///|
priv struct Timing {
  start_lo : Double?
  start_hi : Double
  duration : Interval
  exact_end : Bool
  end_hi : Double?
}

///|
/// Intersection of physical timing evidence; measured clocks carry declared error.
/// Missing first or last boundary gives an open upper bound, not a guessed duration.
fn timing(
  protocol : Protocol,
  seg : Segment,
  before : Observation?,
  after : Observation?,
  complete_start : Bool,
  complete_end : Bool,
) -> Timing? {
  let first = seg.points[0]
  let last = seg.points[seg.points.length() - 1]
  guard first.time_s is Some(t0) && last.time_s is Some(t1) else { return None }
  let e = protocol.time_error_s
  if t1 < t0 {
    return None
  }
  let mut start_lo : Double? = before
    .bind(fn(o) { o.time_s })
    .map(fn(t) { sub_bound(t, e, false) })
  let mut start_hi = add_bound(t0, e, true)
  if first.event == Start || complete_start {
    start_lo = Some(sub_bound(t0, e, false))
  }
  let mut elapsed_floor = 0.0
  for i in 0..<seg.points.length() {
    let point = seg.points[i]
    if (point.event == Start && i != 0) ||
      (point.event == End && i != seg.points.length() - 1) {
      return None
    }
    if point.elapsed_s is Some(s) && point.time_s is Some(t) {
      // A start marker and its elapsed reading refer to the SAME instant.
      // Absolute timestamp error cannot explain nonzero elapsed at start.
      if i == 0 && (first.event == Start || complete_start) && s > e {
        return None
      }
      // A nondecreasing elapsed sequence must fit all observed intervals,
      // including across absent readings. Equality allows a shared endpoint.
      if add_bound(s, e, true) < elapsed_floor {
        return None
      }
      elapsed_floor = max2(elapsed_floor, sub_bound(s, e, false))
      let lo = sub_bound(sub_bound(t, s, false), e + e, false)
      let hi = add_bound(sub_bound(t, s, true), e + e, true)
      if !lo.is_finite() || !hi.is_finite() {
        return None
      }
      start_lo = Some(
        match start_lo {
          Some(a) => max2(a, lo)
          None => lo
        },
      )
      start_hi = min2(start_hi, hi)
    }
  }
  if !start_hi.is_finite() ||
    (start_lo is Some(lo) && (!lo.is_finite() || lo > start_hi)) {
    return None
  }
  let exact_end = last.event == End || complete_end
  let mut end_hi = after
    .bind(fn(o) { o.time_s })
    .map(fn(t) { add_bound(t, e, true) })
  if exact_end {
    end_hi = Some(add_bound(t1, e, true))
  }
  let lower = max2(0.0, sub_bound(sub_bound(t1, e, false), start_hi, false))
  let upper = match (start_lo, end_hi) {
    (Some(a), Some(b)) => Some(sub_bound(b, a, true))
    _ => None
  }
  if !lower.is_finite() || (upper is Some(u) && (!u.is_finite() || u < lower)) {
    return None
  }
  Some({
    start_lo,
    start_hi,
    duration: { lo: lower, hi: upper, },
    exact_end,
    end_hi,
  })
}

///|
fn cutoff_interval(
  p : Protocol,
  c : Cutoff,
  o : Observation,
  time : Timing?,
) -> Interval? {
  match c.signal {
    Current =>
      o.current_A.map(fn(v) { measured_interval(v, p.current_error_A) })
    Voltage =>
      o.voltage_V.map(fn(v) { measured_interval(v, p.voltage_error_V) })
    AbsCurrent =>
      o.current_A.map(fn(v) {
        let b = measured_interval(v.abs(), p.current_error_A)
        { lo: max2(0.0, b.lo), hi: b.hi, }
      })
    Elapsed => {
      if o.elapsed_s is Some(x) {
        return Some({
          lo: max2(0.0, sub_bound(x, p.time_error_s, false)),
          hi: Some(add_bound(x, p.time_error_s, true)),
        })
      }
      match (o.time_s, time) {
        (Some(t), Some(b)) =>
          Some({
            lo: max2(
              0.0,
              sub_bound(sub_bound(t, p.time_error_s, false), b.start_hi, false),
            ),
            hi: b.start_lo.map(fn(x) {
              sub_bound(add_bound(t, p.time_error_s, true), x, true)
            }),
          })
        _ => None
      }
    }
  }
}

///|
fn check_cutoff(
  p : Protocol,
  state : State,
  seg : Segment,
  t : Timing?,
  closed : Bool,
  findings : Array[Finding],
) -> Verdict {
  guard state.step.cutoff is Some(c) else { return Pass }
  let first = seg.points[0]
  let last = seg.points[seg.points.length() - 1]
  let expected = c.signal.label() +
    (if c.op == AtLeast { " >= " } else { " <= " }) +
    c.value.to_string()
  // Detect a proven satisfied cutoff followed by continued observations beyond declared latency.
  let mut reached : Observation? = None
  for point in seg.points {
    if reached is None &&
      point.time_s is Some(_) &&
      cutoff_interval(p, c, point, t) is Some(b) &&
      threshold_verdict(b, c.op, c.value) == Pass {
      reached = Some(point)
    }
  }
  if reached is Some(w) &&
    w.time_s is Some(a) &&
    last.time_s is Some(b) &&
    sub_bound(sub_bound(b, a, false), 2.0 * p.time_error_s, false) >
    p.stop_latency_s {
    findings.push(
      finding(
        Fail,
        "late_cutoff",
        w.line,
        last.line,
        Some(state),
        "step continued beyond the allowed delay after an observed cutoff",
        expected,
        "delay lower bound " +
        sub_bound(sub_bound(b, a, false), 2.0 * p.time_error_s, false).to_string() +
        " s",
      ),
    )
    return Fail
  }
  if !closed {
    findings.push(
      finding(
        Insufficient,
        "cutoff_unclosed",
        first.line,
        last.line,
        Some(state),
        "no observed step exit; terminal cutoff not established",
        expected,
        "open trace",
      ),
    )
    return Insufficient
  }
  let terminal = if c.signal == Elapsed {
    t.map(fn(x) { x.duration })
  } else {
    cutoff_interval(p, c, last, t)
  }
  let (initial_verdict, observed) = match terminal {
    Some(x) => (threshold_verdict(x, c.op, c.value), interval_text(x))
    None => (Insufficient, "missing")
  }
  let mut verdict = initial_verdict
  // A non-time terminal signal is measured at the last sample, not necessarily at the exit.
  if verdict == Fail && c.signal != Elapsed && !(t is Some(tm) && tm.exact_end) {
    verdict = Insufficient
  }
  if verdict == Pass {
    let delay_proven = match (reached, t) {
      (Some(w), Some(tm)) =>
        match (w.time_s, tm.end_hi) {
          (Some(a), Some(b)) =>
            add_bound(sub_bound(b, a, true), p.time_error_s, true) <=
            p.stop_latency_s
          _ => false
        }
      _ => false
    }
    if !delay_proven {
      verdict = Insufficient
      findings.push(
        finding(
          Insufficient,
          "cutoff_latency_bound",
          reached.map(fn(w) { w.line }).unwrap_or(last.line),
          last.line,
          Some(state),
          "exit latency cannot be bounded within the allowed delay",
          p.stop_latency_s.to_string() + " s",
          "uncertain exit interval",
        ),
      )
    }
  }
  if verdict != Pass {
    findings.push(
      finding(
        verdict,
        "cutoff",
        last.line,
        last.line,
        Some(state),
        "terminal cutoff not established within the recorded evidence",
        expected,
        observed,
      ),
    )
  }
  verdict
}

///|
fn evaluate_segment(
  p : Protocol,
  state : State,
  seg : Segment,
  before : Observation?,
  after : Observation?,
  complete_start : Bool,
  complete_end : Bool,
  timing_reliable : Bool,
  findings : Array[Finding],
) -> StepReport {
  let first = seg.points[0]
  let last = seg.points[seg.points.length() - 1]
  let mut cv = Pass
  let mut vv = Pass
  for o in seg.points {
    let (c, cs) = sample_judgment(
      o.current_A,
      p.current_error_A,
      state.step.current_A,
    )
    let (v, vs) = sample_judgment(
      o.voltage_V,
      p.voltage_error_V,
      state.step.voltage_V,
    )
    cv = combine(cv, c)
    vv = combine(vv, v)
    if c != Pass {
      findings.push(
        finding(
          c,
          "current_range",
          o.line,
          o.line,
          Some(state),
          "current observation vs allowed interval",
          bounds_text(state.step.current_A),
          cs,
        ),
      )
    }
    if v != Pass {
      findings.push(
        finding(
          v,
          "voltage_range",
          o.line,
          o.line,
          Some(state),
          "voltage observation vs allowed interval",
          bounds_text(state.step.voltage_V),
          vs,
        ),
      )
    }
  }
  let t = if timing_reliable {
    timing(p, seg, before, after, complete_start, complete_end)
  } else {
    None
  }
  let (dv, ds) = match t {
    Some(x) =>
      (
        range_verdict(x.duration, state.step.duration_s),
        interval_text(x.duration),
      )
    None => (Insufficient, "inconsistent or incomplete timing")
  }
  if dv != Pass {
    findings.push(
      finding(
        dv,
        "duration",
        first.line,
        last.line,
        Some(state),
        "step duration bounded from observed times",
        bounds_text(state.step.duration_s),
        ds,
      ),
    )
  }
  let closed = last.event == End || complete_end || after is Some(_)
  let cutoff = if timing_reliable && t is Some(_) {
    check_cutoff(p, state, seg, t, closed, findings)
  } else if state.step.cutoff is Some(_) {
    findings.push(
      finding(
        Insufficient,
        "cutoff_timing",
        first.line,
        last.line,
        Some(state),
        "unreliable timing prevents cutoff conclusion",
        "",
        "",
      ),
    )
    Insufficient
  } else {
    Pass
  }
  let verdict = combine(combine(cv, vv), combine(dv, cutoff))
  {
    state: state.index,
    id: state.step.id,
    protocol_line: state.step.line,
    first_line: first.line,
    last_line: last.line,
    samples: seg.points.length(),
    duration_s: t.map(fn(x) { x.duration }),
    current: cv,
    voltage: vv,
    duration: dv,
    cutoff,
    verdict,
  }
}

///|
/// Verify a finite, sampled observation trace. A pass concerns the stated observation model,
/// never an assertion about unobserved continuous-time behavior or battery safety.
pub fn verify(
  protocol : Protocol,
  trace : Trace,
  complete_asserted~ : Bool = false,
) -> Report {
  let findings : Array[Finding] = []
  let reports : Array[StepReport] = []
  let groups : Array[Segment] = []
  let mut order_reliable = true
  let mut coverage_reliable = true
  for d in trace.diagnostics {
    findings.push(
      finding(Insufficient, d.code, d.line, d.line, None, d.message, "", ""),
    )
    if d.code != "missing_measurement" {
      coverage_reliable = false
    }
  }
  let mut previous : Observation? = None
  let mut last_known_time : Observation? = None
  let mut last_valid_index : Int32? = None
  for o in trace.observations {
    if o.time_s is Some(b) {
      if last_known_time is Some(old) &&
        old.time_s is Some(a) &&
        old.record + 1 != o.record &&
        b < a {
        order_reliable = false
        coverage_reliable = false
        findings.push(
          finding(
            Insufficient,
            "time_order",
            old.line,
            o.line,
            None,
            "known timestamps move backwards across missing data",
            "nondecreasing time",
            a.to_string() + " -> " + b.to_string(),
          ),
        )
      }
      last_known_time = Some(o)
    }
    if previous is Some(pr) {
      if pr.time_s is Some(a) && o.time_s is Some(b) {
        if b < a {
          order_reliable = false
          coverage_reliable = false
          findings.push(
            finding(
              Insufficient,
              "time_order",
              pr.line,
              o.line,
              None,
              "timestamps move backwards; no reordering performed",
              "nondecreasing time",
              a.to_string() + " -> " + b.to_string(),
            ),
          )
        } else if add_bound(
            sub_bound(b, a, true),
            2.0 * protocol.time_error_s,
            true,
          ) >
          protocol.max_gap_s {
          coverage_reliable = false
          findings.push(
            finding(
              Insufficient,
              "sampling_gap",
              pr.line,
              o.line,
              None,
              "sampling interval could exceed declared observation limit",
              "<= " + protocol.max_gap_s.to_string() + " s",
              add_bound(
                sub_bound(b, a, true),
                2.0 * protocol.time_error_s,
                true,
              ).to_string() +
              " s",
            ),
          )
        }
      } else {
        coverage_reliable = false
      }
    }
    if o.instrument_record is Some(i) {
      if last_valid_index is Some(j) {
        if i <= j {
          order_reliable = false
          coverage_reliable = false
          findings.push(
            finding(
              Insufficient,
              "record_order",
              o.line,
              o.line,
              None,
              "instrument record index not increasing",
              "strictly increasing",
              i.to_string(),
            ),
          )
        } else if i.to_int64() - j.to_int64() != 1L {
          coverage_reliable = false
          findings.push(
            finding(
              Insufficient,
              "record_gap",
              o.line,
              o.line,
              None,
              "instrument record discontinuity",
              "consecutive",
              j.to_string() + " -> " + i.to_string(),
            ),
          )
        }
      }
      last_valid_index = Some(i)
    } else if last_valid_index is Some(_) {
      coverage_reliable = false
      findings.push(
        finding(
          Insufficient,
          "record_missing",
          o.line,
          o.line,
          None,
          "instrument record index missing after observed indexes",
          "",
          "",
        ),
      )
    }
    if o.step is Some(id) {
      if groups.length() > 0 {
        let tail = groups[groups.length() - 1]
        if tail.id == id {
          tail.points.push(o)
        } else {
          groups.push({ id, points: [o], })
        }
      } else {
        groups.push({ id, points: [o], })
      }
    } else {
      coverage_reliable = false
    }
    previous = Some(o)
  }
  if !coverage_reliable {
    findings.push(
      finding(
        Insufficient,
        "coverage",
        0,
        0,
        None,
        "trace coverage incomplete or ambiguous; timing and cutoff conclusions withheld",
        "",
        "",
      ),
    )
  }
  let m = groups.length()
  let n = protocol.states.length()
  let earliest : Array[Int32] = []
  let latest : Array[Int32] = []
  let mut cursor = 0
  let mut aligned = true
  let mut unmatched_line = 0
  let mut unmatched_id = ""
  let mut expected_id = "(end of protocol)"
  for g in groups {
    expected_id = if cursor < n {
      protocol.states[cursor].step.id
    } else {
      "(end of protocol)"
    }
    while cursor < n && protocol.states[cursor].step.id != g.id {
      cursor += 1
    }
    if cursor == n {
      aligned = false
      unmatched_line = g.points[0].line
      unmatched_id = g.id
      break
    }
    earliest.push(cursor)
    cursor += 1
  }
  if !aligned {
    findings.push(
      finding(
        if order_reliable {
          Fail
        } else {
          Insufficient
        },
        "step_order",
        unmatched_line,
        unmatched_line,
        None,
        "observed step sequence is not a subsequence of the prescribed states",
        "next expected " + expected_id + " or a later prescribed step",
        unmatched_id,
      ),
    )
  } else if m == 0 {
    findings.push(
      finding(
        Insufficient,
        "no_steps",
        0,
        0,
        None,
        "no usable explicit step identifiers",
        "",
        "",
      ),
    )
  } else {
    cursor = n - 1
    for j in 0..<m {
      let g = groups[m - 1 - j]
      while cursor >= 0 && protocol.states[cursor].step.id != g.id {
        cursor -= 1
      }
      latest.push(cursor)
      cursor -= 1
    }
    if m < n {
      findings.push(
        finding(
          Insufficient,
          "missing_states",
          0,
          0,
          None,
          "one or more expected steps are not observed; cannot distinguish omission from unrecorded steps",
          n.to_string(),
          m.to_string(),
        ),
      )
    }
    let first = groups[0].points[0]
    let tail = groups[m - 1].points
    let last = tail[tail.length() - 1]
    if first.event != Start && !(complete_asserted && first.record == 2) {
      findings.push(
        finding(
          Insufficient,
          "open_start",
          first.line,
          first.line,
          None,
          "test start is not established",
          "",
          "",
        ),
      )
    }
    if last.event != End &&
      !(complete_asserted && last.record == trace.observations.length() + 1) {
      findings.push(
        finding(
          Insufficient,
          "open_end",
          last.line,
          last.line,
          None,
          "test completion is not established",
          "",
          "",
        ),
      )
    }
    for j in 0..<m {
      let g = groups[j]
      if !order_reliable || earliest[j] != latest[m - 1 - j] {
        findings.push(
          finding(
            Insufficient,
            "ambiguous_alignment",
            g.points[0].line,
            g.points[g.points.length() - 1].line,
            None,
            "multiple state occurrences possible or record ordering unreliable",
            "",
            "",
          ),
        )
        continue
      }
      let idx = earliest[j]
      let before = if j > 0 && earliest[j - 1] == idx - 1 {
        let prev = groups[j - 1].points
        Some(prev[prev.length() - 1])
      } else {
        None
      }
      let after = if j + 1 < m && earliest[j + 1] == idx + 1 {
        Some(groups[j + 1].points[0])
      } else {
        None
      }
      let cs = complete_asserted && j == 0 && g.points[0].record == 2
      let ce = complete_asserted &&
        j == m - 1 &&
        g.points[g.points.length() - 1].record ==
        trace.observations.length() + 1
      reports.push(
        evaluate_segment(
          protocol,
          protocol.states[idx],
          g,
          before,
          after,
          cs,
          ce,
          coverage_reliable,
          findings,
        ),
      )
    }
  }
  let mut verdict = Pass
  for f in findings {
    verdict = combine(verdict, f.verdict)
  }
  for r in reports {
    verdict = combine(verdict, r.verdict)
  }
  {
    protocol: protocol.name,
    verdict,
    expected_states: n,
    observed_segments: m,
    records: trace.observations.length(),
    complete_asserted,
    findings,
    steps: reports,
  }
}
