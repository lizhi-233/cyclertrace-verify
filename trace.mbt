///|
#derive(Eq)
pub(all) enum TraceFormat {
  Generic
  Bdf
}

///|
#derive(Eq)
pub(all) enum Event {
  Sample
  Start
  End
}

///|
pub(all) struct Observation {
  line : Int32
  record : Int32
  step : String?
  time_s : Double?
  current_A : Double?
  voltage_V : Double?
  elapsed_s : Double?
  instrument_record : Int32?
  event : Event
}

///|
pub(all) struct ImportDiagnostic {
  line : Int32
  code : String
  message : String
}

///|
pub(all) struct Trace {
  observations : Array[Observation]
  diagnostics : Array[ImportDiagnostic]
  format : TraceFormat
}

///|
fn column(
  header : Array[String],
  aliases : Array[String],
) -> Result[Int32?, String] {
  let mut ix : Int32? = None
  for i in 0..<header.length() {
    for name in aliases {
      if header[i].trim().to_owned() == name {
        if ix is Some(_) {
          return Err("ambiguous aliases for " + name)
        }
        ix = Some(i)
      }
    }
  }
  Ok(ix)
}

///|
fn required(
  header : Array[String],
  aliases : Array[String],
) -> Result[Int32, String] {
  match column(header, aliases) {
    Ok(Some(i)) => Ok(i)
    Ok(None) => Err("missing column " + aliases[0])
    Err(e) => Err(e)
  }
}

///|
fn read_field(fields : Array[String], index : Int32?) -> String? {
  match index {
    Some(i) if i < fields.length() => {
      let s = fields[i].trim().to_owned()
      if s == "" {
        None
      } else {
        Some(s)
      }
    }
    _ => None
  }
}

///|
fn read_num(fields : Array[String], index : Int32?) -> Double? {
  match read_field(fields, index) {
    Some(x) => number(x)
    None => None
  }
}

///|
fn read_int(fields : Array[String], index : Int32?) -> Int32? {
  match read_field(fields, index) {
    Some(x) => integer(x)
    None => None
  }
}

///|
/// Generic and BDF time-series subsets. Nothing is silently reordered or imputed.
/// BDF step ID is optional in the format; its absence prevents sequence proof.
pub fn import_trace(
  text : String,
  format : TraceFormat,
) -> Result[Trace, String] {
  if text.length() > 8 * 1024 * 1024 {
    return Err("trace text limit exceeded (8 Mi code units)")
  }
  let rows = match parse_csv_limited(text, 50001, 128) {
    Ok(r) => r
    Err(e) => return Err(e)
  }
  if rows.length() == 0 {
    return Err("empty trace CSV")
  }
  let header = rows[0]
  if header.error is Some(e) {
    return Err("invalid CSV header: " + e)
  }
  let names : Map[String, Bool] = Map([])
  for x in header.fields {
    let key = x.trim().to_owned()
    if key == "" || names.contains(key) {
      return Err("blank or duplicate CSV header: " + key)
    }
    names[key] = true
  }
  let (ta, ca, va, sa, ea, ra, eventa) = match format {
    Generic =>
      (
        ["time_s"],
        ["current_A", "current_mA"],
        ["voltage_V"],
        ["step"],
        ["step_time_s"],
        ["record_index"],
        ["event"],
      )
    Bdf =>
      (
        ["Test Time / s", "test_time_second"],
        ["Current / A", "current_ampere"],
        ["Voltage / V", "voltage_volt"],
        ["Step ID", "step_id"],
        ["Step Time / s", "step_time_second"],
        ["Record Index / 1", "record_index"],
        ["event"],
      )
  }
  let ti = match required(header.fields, ta) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let ci = match required(header.fields, ca) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let vi = match required(header.fields, va) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let si = match column(header.fields, sa) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let ei = match column(header.fields, ea) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let ri = match column(header.fields, ra) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let event_i = match column(header.fields, eventa) {
    Ok(i) => i
    Err(e) => return Err(e)
  }
  let milli = format == Generic &&
    header.fields[ci].trim().to_owned() == "current_mA"
  let obs : Array[Observation] = []
  let diagnostics : Array[ImportDiagnostic] = []
  for k in 1..<rows.length() {
    let r = rows[k]
    if r.error is Some(_) || r.fields.length() != header.fields.length() {
      diagnostics.push({
        line: r.line,
        code: "malformed_row",
        message: "invalid quoting or field count; record not used as evidence",
      })
      obs.push({
        line: r.line,
        record: r.record,
        step: None,
        time_s: None,
        current_A: None,
        voltage_V: None,
        elapsed_s: None,
        instrument_record: None,
        event: Sample,
      })
      continue
    }
    let step = read_field(r.fields, si)
    let t = read_num(r.fields, Some(ti))
    let current = read_num(r.fields, Some(ci)).bind(fn(x) {
      if milli {
        let converted = x / 1000.0
        if converted == 0.0 && x != 0.0 {
          None
        } else {
          Some(converted)
        }
      } else {
        Some(x)
      }
    })
    let voltage = read_num(r.fields, Some(vi))
    let et = read_num(r.fields, ei)
    let mut idx = read_int(r.fields, ri)
    if idx is Some(x) && x < 0 {
      idx = None
    }
    let mut time_s = t
    if t is Some(x) && x < 0.0 {
      time_s = None
    }
    let mut elapsed_s = et
    if et is Some(x) && x < 0.0 {
      elapsed_s = None
    }
    let event = match read_field(r.fields, event_i) {
      Some("start") => Start
      Some("end") => End
      Some("sample") | None => Sample
      Some(_) => {
        diagnostics.push({
          line: r.line,
          code: "invalid_event",
          message: "event must be start/end/sample",
        })
        Sample
      }
    }
    if time_s is None || current is None || voltage is None {
      diagnostics.push({
        line: r.line,
        code: "missing_measurement",
        message: "time/current/voltage missing, negative time or nonfinite",
      })
    }
    if step is None {
      diagnostics.push({
        line: r.line,
        code: "missing_step_id",
        message: "cannot infer protocol state from current sign",
      })
    }
    if read_field(r.fields, ei) is Some(_) && elapsed_s is None {
      diagnostics.push({
        line: r.line,
        code: "invalid_elapsed",
        message: "invalid optional step elapsed time",
      })
    }
    if ri is Some(_) && idx is None {
      diagnostics.push({
        line: r.line,
        code: "invalid_record_index",
        message: "missing or invalid instrument record index",
      })
    }
    obs.push({
      line: r.line,
      record: r.record,
      step,
      time_s,
      current_A: current,
      voltage_V: voltage,
      elapsed_s,
      instrument_record: idx,
      event,
    })
  }
  Ok({ observations: obs, diagnostics, format, })
}
