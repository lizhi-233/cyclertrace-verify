///|
fn opt_int(v : Int32?) -> Json {
  match v {
    Some(i) => Json::number(i.to_double())
    None => Json::null()
  }
}

///|
fn opt_number(v : Double?) -> Json {
  match v {
    Some(x) if x.is_finite() => Json::number(x)
    _ => Json::null()
  }
}

///|
fn interval_json(v : Interval?) -> Json {
  match v {
    Some(i) =>
      Json::object({
        "lower": opt_number(Some(i.lo)),
        "upper": opt_number(i.hi),
      })
    None => Json::null()
  }
}

///|
fn bounds_json(v : Bounds) -> Json {
  Json::object({ "min": Json::number(v.lo), "max": Json::number(v.hi) })
}

///|
fn cutoff_json(v : Cutoff?) -> Json {
  match v {
    Some(c) =>
      Json::object({
        "signal": Json::string(c.signal.label()),
        "op": Json::string(if c.op == AtLeast { ">=" } else { "<=" }),
        "value": Json::number(c.value),
      })
    None => Json::null()
  }
}

///|
pub fn protocol_json(p : Protocol) -> Json {
  Json::object({
    "name": Json::string(p.name),
    "max_gap_s": Json::number(p.max_gap_s),
    "current_error_A": Json::number(p.current_error_A),
    "voltage_error_V": Json::number(p.voltage_error_V),
    "time_error_s": Json::number(p.time_error_s),
    "stop_latency_s": Json::number(p.stop_latency_s),
    "states": Json::array(
      p.states.map(fn(s) {
        Json::object({
          "state": Json::number(s.index.to_double()),
          "step": Json::string(s.step.id),
          "protocol_line": Json::number(s.step.line.to_double()),
          "next": opt_int(s.next_state),
          "current_A": bounds_json(s.step.current_A),
          "voltage_V": bounds_json(s.step.voltage_V),
          "duration_s": bounds_json(s.step.duration_s),
          "cutoff": cutoff_json(s.step.cutoff),
        })
      }),
    ),
  })
}

///|
pub fn report_json(p : Protocol, r : Report) -> Json {
  Json::object({
    "schema_version": Json::string("1"),
    "engine_version": Json::string("0.1.1"),
    "scope": Json::string(
      "sampled trace conformance; not continuous-time or battery safety certification",
    ),
    "verdict": Json::string(r.verdict.label()),
    "protocol": protocol_json(p),
    "expected_states": Json::number(r.expected_states.to_double()),
    "observed_segments": Json::number(r.observed_segments.to_double()),
    "records": Json::number(r.records.to_double()),
    "complete_asserted": Json::boolean(r.complete_asserted),
    "findings": Json::array(
      r.findings.map(fn(f) {
        Json::object({
          "verdict": Json::string(f.verdict.label()),
          "code": Json::string(f.code),
          "line": Json::number(f.line.to_double()),
          "end_line": Json::number(f.end_line.to_double()),
          "state": opt_int(f.state),
          "protocol_line": opt_int(f.protocol_line),
          "message": Json::string(f.message),
          "expected": Json::string(f.expected),
          "observed": Json::string(f.observed),
        })
      }),
    ),
    "steps": Json::array(
      r.steps.map(fn(s) {
        Json::object({
          "state": Json::number(s.state.to_double()),
          "step": Json::string(s.id),
          "protocol_line": Json::number(s.protocol_line.to_double()),
          "first_line": Json::number(s.first_line.to_double()),
          "last_line": Json::number(s.last_line.to_double()),
          "samples": Json::number(s.samples.to_double()),
          "duration_bound_s": interval_json(s.duration_s),
          "current": Json::string(s.current.label()),
          "voltage": Json::string(s.voltage.label()),
          "duration": Json::string(s.duration.label()),
          "cutoff": Json::string(s.cutoff.label()),
          "verdict": Json::string(s.verdict.label()),
        })
      }),
    ),
  })
}

///|
/// Prevent spreadsheet formula interpretation of untrusted diagnostic text.
/// JSON remains the lossless exact representation.
fn spreadsheet_safe(s : String) -> String {
  let trimmed = s.trim().to_owned()
  if trimmed.has_prefix("=") ||
    trimmed.has_prefix("+") ||
    trimmed.has_prefix("-") ||
    trimmed.has_prefix("@") ||
    s.has_prefix("\t") ||
    s.has_prefix("\r") ||
    s.has_prefix("\n") {
    "'" + s
  } else {
    s
  }
}

///|
pub fn findings_csv(r : Report) -> String {
  let b = StringBuilder()
  b.write_string(
    "verdict,code,line,end_line,state,protocol_line,message,expected,observed\n",
  )
  for f in r.findings {
    b.write_string(
      csv_record([
        f.verdict.label(),
        f.code,
        f.line.to_string(),
        f.end_line.to_string(),
        f.state.map(fn(x) { x.to_string() }).unwrap_or(""),
        f.protocol_line.map(fn(x) { x.to_string() }).unwrap_or(""),
        spreadsheet_safe(f.message),
        spreadsheet_safe(f.expected),
        spreadsheet_safe(f.observed),
      ]),
    )
  }
  b.to_string()
}

///|
/// Export a deterministic graph for Graphviz viewers; all IDs passed the DSL identifier grammar.
pub fn protocol_dot(p : Protocol) -> String {
  let b = StringBuilder()
  b.write_string(
    "digraph protocol {\n  rankdir=LR;\n  start [shape=point];\n  accept [shape=doublecircle];\n  start -> s1;\n",
  )
  for s in p.states {
    b.write_string(
      "  s" +
      s.index.to_string() +
      " [label=\"" +
      s.index.to_string() +
      ": " +
      s.step.id +
      "\"];\n",
    )
    let next = s.next_state
      .map(fn(i) { "s" + i.to_string() })
      .unwrap_or("accept")
    b.write_string("  s" + s.index.to_string() + " -> " + next + ";\n")
  }
  b.write_string("}\n")
  b.to_string()
}

///|
fn step_signature(s : Step) -> String {
  Json::object({
    "id": Json::string(s.id),
    "current_A": bounds_json(s.current_A),
    "voltage_V": bounds_json(s.voltage_V),
    "duration_s": bounds_json(s.duration_s),
    "cutoff": cutoff_json(s.cutoff),
  }).stringify()
}

///|
/// Positional compiled-state diff. Reports changes, not formal equivalence.
pub fn diff_protocol(a : Protocol, b : Protocol) -> Json {
  let changes : Array[Json] = []
  let ap = protocol_json(a)
  let bp = protocol_json(b)
  for
    k in [
      "max_gap_s", "current_error_A", "voltage_error_V", "time_error_s", "stop_latency_s",
    ] {
    let (av, bv) = match k {
      "max_gap_s" => (a.max_gap_s, b.max_gap_s)
      "current_error_A" => (a.current_error_A, b.current_error_A)
      "voltage_error_V" => (a.voltage_error_V, b.voltage_error_V)
      "time_error_s" => (a.time_error_s, b.time_error_s)
      _ => (a.stop_latency_s, b.stop_latency_s)
    }
    if av != bv {
      changes.push(
        Json::object({
          "kind": Json::string("setting"),
          "field": Json::string(k),
          "before": Json::number(av),
          "after": Json::number(bv),
        }),
      )
    }
  }
  let n = if a.states.length() > b.states.length() {
    a.states.length()
  } else {
    b.states.length()
  }
  for i in 0..<n {
    let x = if i < a.states.length() {
      Some(step_signature(a.states[i].step))
    } else {
      None
    }
    let y = if i < b.states.length() {
      Some(step_signature(b.states[i].step))
    } else {
      None
    }
    if x != y {
      changes.push(
        Json::object({
          "kind": Json::string("state"),
          "index": Json::number((i + 1).to_double()),
          "before": x.map(Json::string).unwrap_or(Json::null()),
          "after": y.map(Json::string).unwrap_or(Json::null()),
        }),
      )
    }
  }
  Json::object({
    "method": Json::string("positional compiled-state comparison"),
    "before": ap,
    "after": bp,
    "changed": Json::boolean(changes.length() > 0),
    "changes": Json::array(changes),
  })
}
