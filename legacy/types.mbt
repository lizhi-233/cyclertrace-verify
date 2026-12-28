///|
#derive(Eq)
pub(all) enum Phase {
  Charge
  Discharge
  Rest
}

///|
pub fn Phase::label(self : Phase) -> String {
  match self {
    Charge => "charge"
    Discharge => "discharge"
    Rest => "rest"
  }
}

///|
#derive(Eq)
pub(all) enum EfficiencyMode {
  DischargeOverCharge
  ChargeOverDischarge
}

///|
pub(all) struct Config {
  mass_mg : Double?
  max_gap_s : Double?
  reference_cycle : Int32?
  charge_positive : Bool
  efficiency_mode : EfficiencyMode
  rest_tolerance_mA : Double
  voltage_min_V : Double?
  voltage_max_V : Double?
  min_dv_V : Double
  nominal_mAh : Double?
}

///|
pub fn default_config() -> Config {
  {
    mass_mg: None,
    max_gap_s: None,
    reference_cycle: None,
    charge_positive: true,
    efficiency_mode: DischargeOverCharge,
    rest_tolerance_mA: 0.000001,
    voltage_min_V: None,
    voltage_max_V: None,
    min_dv_V: 0.001,
    nominal_mAh: None,
  }
}

///|
pub(all) struct Sample {
  line : Int32
  record : Int32
  cycle : Int32
  phase : Phase
  step : String
  time_s : Double
  current_mA : Double
  voltage_V : Double
}

///|
pub(all) struct Issue {
  line : Int32
  cycle : Int32?
  code : String
  message : String
  severity : String
}

///|
pub(all) struct Input {
  samples : Array[Sample]
  issues : Array[Issue]
  invalid_records : Array[Int32]
  source_rows : Int32
}

///|
pub(all) struct CurvePoint {
  sample : Sample
  segment : Int32
  capacity_mAh : Double
  delta_mAh : Double
  integrated : Bool
}

///|
pub(all) struct CycleMetrics {
  cycle : Int32
  charge_mAh : Double
  discharge_mAh : Double
  charge_mWh : Double
  discharge_mWh : Double
  charge_duration_s : Double
  discharge_duration_s : Double
  charge_intervals : Int32
  discharge_intervals : Int32
  usable : Bool
  charge_specific_mAh_g : Double?
  discharge_specific_mAh_g : Double?
  efficiency_pct : Double?
  retention_pct : Double?
  discharge_rate_C : Double?
}

///|
pub(all) struct Analysis {
  accepted : Array[Sample]
  curves : Array[CurvePoint]
  cycles : Array[CycleMetrics]
  issues : Array[Issue]
  reference_cycle : Int32?
  source_rows : Int32
  rejected_rows : Int32
}

///|
pub fn number(s : String) -> Double? {
  let v = @string.parse_double(s.trim()) catch { _ => return None }
  if v.is_finite() {
    Some(v)
  } else {
    None
  }
}

///|
pub fn integer(s : String) -> Int32? {
  let v = @string.parse_int(s.trim()) catch { _ => return None }
  Some(v)
}

///|
pub fn positive(v : Double) -> Bool {
  v.is_finite() && v > 0.0
}

///|
pub fn validate_config(config : Config) -> Result[Unit, String] {
  for v in [config.mass_mg, config.max_gap_s, config.nominal_mAh] {
    if v is Some(n) && !positive(n) {
      return Err(
        "mass, maximum gap and nominal capacity must be positive finite values",
      )
    }
  }
  if !positive(config.min_dv_V) ||
    !config.rest_tolerance_mA.is_finite() ||
    config.rest_tolerance_mA < 0.0 {
    return Err("invalid dV threshold or rest tolerance")
  }
  if config.reference_cycle is Some(c) && c < 0 {
    return Err("reference cycle must be nonnegative")
  }
  for v in [config.voltage_min_V, config.voltage_max_V] {
    if v is Some(n) && !n.is_finite() {
      return Err("invalid voltage bound")
    }
  }
  if config.voltage_min_V is Some(lo) &&
    config.voltage_max_V is Some(hi) &&
    lo >= hi {
    return Err("voltage minimum must be less than maximum")
  }
  Ok(())
}
