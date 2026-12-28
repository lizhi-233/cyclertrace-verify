///|
priv struct Acc {
  cycle : Int32
  mut charge : Double
  mut discharge : Double
  mut charge_energy : Double
  mut discharge_energy : Double
  mut charge_seconds : Double
  mut discharge_seconds : Double
  mut charge_count : Int32
  mut discharge_count : Int32
  mut bad : Bool
}

///|
fn acc_for(all : Map[Int32, Acc], order : Array[Acc], cycle : Int32) -> Acc {
  match all.get(cycle) {
    Some(a) => a
    None => {
      let a : Acc = {
        cycle,
        charge: 0.0,
        discharge: 0.0,
        charge_energy: 0.0,
        discharge_energy: 0.0,
        charge_seconds: 0.0,
        discharge_seconds: 0.0,
        charge_count: 0,
        discharge_count: 0,
        bad: false,
      }
      all[cycle] = a
      order.push(a)
      a
    }
  }
}

///|
fn reject_reason(s : Sample, config : Config) -> String? {
  if s.cycle < 0 ||
    !s.time_s.is_finite() ||
    s.time_s < 0.0 ||
    !s.current_mA.is_finite() ||
    !s.voltage_V.is_finite() {
    return Some("nonfinite or invalid sample")
  }
  let current = if config.charge_positive {
    s.current_mA
  } else {
    -s.current_mA
  }
  if (s.phase == Charge && current < 0.0) ||
    (s.phase == Discharge && current > 0.0) {
    return Some("current sign conflicts with declared phase")
  }
  if s.phase == Rest && s.current_mA.abs() > config.rest_tolerance_mA {
    return Some("rest current exceeds tolerance")
  }
  None
}

///|
/// Integrate magnitude of current over a known same-phase interval, in mAh.
/// Input units: mA and seconds; one hour = 3600 seconds.
pub fn interval_capacity(
  i0_mA : Double,
  i1_mA : Double,
  dt_s : Double,
) -> Double {
  (i0_mA.abs() / 2.0 + i1_mA.abs() / 2.0) * (dt_s / 3600.0)
}

///|
pub fn interval_energy(
  i0_mA : Double,
  v0_V : Double,
  i1_mA : Double,
  v1_V : Double,
  dt_s : Double,
) -> Double {
  (i0_mA.abs() * v0_V / 2.0 + i1_mA.abs() * v1_V / 2.0) * (dt_s / 3600.0)
}

///|
fn ratio(numerator : Double, denominator : Double) -> Double? {
  if !positive(denominator) || !numerator.is_finite() {
    return None
  }
  let v = numerator / denominator * 100.0
  if v.is_finite() {
    Some(v)
  } else {
    None
  }
}

///|
fn specific(val : Double, mass : Double?) -> Double? {
  match mass {
    Some(m) if positive(m) => {
      let x = val / (m / 1000.0)
      if x.is_finite() {
        Some(x)
      } else {
        None
      }
    }
    _ => None
  }
}

///|
/// Analyze accepted samples in acquisition order. Broken intervals are never bridged.
pub fn analyze(input : Input, config : Config) -> Result[Analysis, String] {
  guard validate_config(config) is Ok(_) else {
    return Err("invalid analysis configuration")
  }
  let stats : Map[Int32, Acc] = Map([])
  let order : Array[Acc] = []
  let accepted : Array[Sample] = []
  let curves : Array[CurvePoint] = []
  let issues = input.issues.copy()
  let mut prev : Sample? = None
  let mut segment = 0
  let mut rejected = input.invalid_records.length()
  // A malformed row with a parsed cycle contaminates that cycle even if not accepted.
  for item in input.issues {
    if item.cycle is Some(c) && c >= 0 && item.severity == "error" {
      acc_for(stats, order, c).bad = true
    }
  }
  for s in input.samples {
    let a = acc_for(stats, order, s.cycle)
    let mut reason = reject_reason(s, config)
    if prev is Some(p) {
      if s.cycle < p.cycle || s.time_s < p.time_s {
        reason = Some("cycle or global time moved backwards")
      } else if s.record <= p.record {
        reason = Some("record order is not strictly increasing")
      } else if s.time_s == p.time_s &&
        s.cycle == p.cycle &&
        s.phase == p.phase &&
        s.step == p.step {
        reason = Some("duplicate timestamp within same phase/step")
      }
    }
    if reason is Some(r) {
      a.bad = true
      if prev is Some(p) {
        acc_for(stats, order, p.cycle).bad = true
      }
      issues.push(issue(s.line, Some(s.cycle), "invalid_sample", r, "error"))
      rejected += 1
      continue
    }
    if (config.voltage_min_V is Some(lo) && s.voltage_V < lo) ||
      (config.voltage_max_V is Some(hi) && s.voltage_V > hi) {
      issues.push(
        issue(
          s.line,
          Some(s.cycle),
          "voltage_range",
          "voltage outside user-selected range; retained",
          "warning",
        ),
      )
    }
    let mut delta = 0.0
    let mut integrated = false
    let mut break_segment = true
    if prev is Some(p) {
      let dt = s.time_s - p.time_s
      if s.record != p.record + 1 {
        a.bad = true
        acc_for(stats, order, p.cycle).bad = true
        issues.push(
          issue(
            s.line,
            Some(s.cycle),
            "row_barrier",
            "skipped interval following rejected record",
            "error",
          ),
        )
      } else if !dt.is_finite() || (config.max_gap_s is Some(g) && dt > g) {
        a.bad = true
        acc_for(stats, order, p.cycle).bad = true
        issues.push(
          issue(
            s.line,
            Some(s.cycle),
            "time_gap",
            "interval exceeds maximum gap or is nonfinite",
            "error",
          ),
        )
      } else if s.cycle != p.cycle || s.phase != p.phase || s.step != p.step {
        if dt > 0.0 {
          if s.phase != Rest {
            a.bad = true
          }
          if p.phase != Rest {
            acc_for(stats, order, p.cycle).bad = true
          }
          if s.phase != Rest || p.phase != Rest {
            issues.push(
              issue(
                s.line,
                Some(s.cycle),
                "boundary_gap",
                "phase/step/cycle boundary has positive time gap; not integrated",
                "error",
              ),
            )
          }
        }
      } else {
        break_segment = false
        if s.phase != Rest && dt > 0.0 {
          let cap = interval_capacity(p.current_mA, s.current_mA, dt)
          let energy = interval_energy(
            p.current_mA,
            p.voltage_V,
            s.current_mA,
            s.voltage_V,
            dt,
          )
          let total = if s.phase == Charge {
            a.charge + cap
          } else {
            a.discharge + cap
          }
          let en = if s.phase == Charge {
            a.charge_energy + energy
          } else {
            a.discharge_energy + energy
          }
          let sec = if s.phase == Charge {
            a.charge_seconds + dt
          } else {
            a.discharge_seconds + dt
          }
          if cap.is_finite() &&
            energy.is_finite() &&
            total.is_finite() &&
            en.is_finite() &&
            sec.is_finite() {
            delta = cap
            integrated = true
            if s.phase == Charge {
              a.charge = total
              a.charge_energy = en
              a.charge_seconds = sec
              a.charge_count += 1
            } else {
              a.discharge = total
              a.discharge_energy = en
              a.discharge_seconds = sec
              a.discharge_count += 1
            }
          } else {
            a.bad = true
            break_segment = true
            issues.push(
              issue(
                s.line,
                Some(s.cycle),
                "numeric_overflow",
                "interval or cumulative quantity is nonfinite",
                "error",
              ),
            )
          }
        }
      }
    } else if s.record != 2 {
      a.bad = true
      issues.push(
        issue(
          s.line,
          Some(s.cycle),
          "leading_barrier",
          "invalid records before first accepted sample",
          "error",
        ),
      )
    }
    if break_segment {
      segment += 1
    }
    let capacity = match s.phase {
      Charge => a.charge
      Discharge => a.discharge
      Rest => 0.0
    }
    accepted.push(s)
    curves.push({
      sample: s,
      segment,
      capacity_mAh: capacity,
      delta_mAh: delta,
      integrated,
    })
    prev = Some(s)
  }
  if prev is Some(p) && p.record < input.source_rows + 1 {
    acc_for(stats, order, p.cycle).bad = true
    issues.push(
      issue(
        p.line,
        Some(p.cycle),
        "trailing_barrier",
        "invalid rows after last accepted sample",
        "error",
      ),
    )
  }
  fn usable(a : Acc) -> Bool {
    !a.bad &&
    a.charge_count > 0 &&
    a.discharge_count > 0 &&
    positive(a.charge) &&
    positive(a.discharge)
  }
  order.sort_by(fn(a, b) { a.cycle.compare(b.cycle) })
  let mut reference : Acc? = None
  for a in order {
    if usable(a) {
      match config.reference_cycle {
        Some(c) => if c == a.cycle { reference = Some(a) }
        None => if reference is None { reference = Some(a) }
      }
    }
  }
  if config.reference_cycle is Some(c) && reference is None {
    issues.push(
      issue(
        0,
        Some(c),
        "reference_unavailable",
        "specified reference cycle is absent or unusable",
        "warning",
      ),
    )
  }
  let cycles : Array[CycleMetrics] = []
  for a in order {
    let valid = usable(a)
    if a.charge_count == 0 ||
      a.discharge_count == 0 ||
      !positive(a.charge) ||
      !positive(a.discharge) {
      issues.push(
        issue(
          0,
          Some(a.cycle),
          "incomplete_cycle",
          "both positive charge and discharge integrations required",
          "warning",
        ),
      )
    }
    let eff = if valid {
      match config.efficiency_mode {
        DischargeOverCharge => ratio(a.discharge, a.charge)
        ChargeOverDischarge => ratio(a.charge, a.discharge)
      }
    } else {
      None
    }
    if eff is Some(e) && e > 100.0 + 0.000001 {
      issues.push(
        issue(
          0,
          Some(a.cycle),
          "efficiency_above_100",
          "retained; check CE convention, data and chemistry",
          "warning",
        ),
      )
    }
    let retention = if valid {
      match reference {
        Some(r) => ratio(a.discharge, r.discharge)
        None => None
      }
    } else {
      None
    }
    let rate = if valid {
      match config.nominal_mAh {
        Some(n) => {
          let c = a.discharge / a.discharge_seconds * 3600.0 / n
          if c.is_finite() {
            Some(c)
          } else {
            None
          }
        }
        None => None
      }
    } else {
      None
    }
    cycles.push({
      cycle: a.cycle,
      charge_mAh: a.charge,
      discharge_mAh: a.discharge,
      charge_mWh: a.charge_energy,
      discharge_mWh: a.discharge_energy,
      charge_duration_s: a.charge_seconds,
      discharge_duration_s: a.discharge_seconds,
      charge_intervals: a.charge_count,
      discharge_intervals: a.discharge_count,
      usable: valid,
      charge_specific_mAh_g: if valid {
        specific(a.charge, config.mass_mg)
      } else {
        None
      },
      discharge_specific_mAh_g: if valid {
        specific(a.discharge, config.mass_mg)
      } else {
        None
      },
      efficiency_pct: eff,
      retention_pct: retention,
      discharge_rate_C: rate,
    })
  }
  Ok({
    accepted,
    curves,
    cycles,
    issues,
    reference_cycle: reference.map(fn(a) { a.cycle }),
    source_rows: input.source_rows,
    rejected_rows: rejected,
  })
}
