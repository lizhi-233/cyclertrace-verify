///|
fn issue(
  line : Int32,
  cycle : Int32?,
  code : String,
  message : String,
  severity : String,
) -> Issue {
  { line, cycle, code, message, severity, }
}

///|
fn find_column(header : Array[String], name : String) -> Int32? {
  for i in 0..<header.length() {
    if header[i].trim().to_owned() == name {
      return Some(i)
    }
  }
  None
}

///|
fn phase_value(s : String) -> Phase? {
  match s.trim().to_owned().to_lower() {
    "charge" => Some(Charge)
    "discharge" => Some(Discharge)
    "rest" => Some(Rest)
    _ => None
  }
}

///|
pub fn import_csv(text : String) -> Result[Input, String] {
  let rows = @verify.parse_csv(text)
  if rows.length() == 0 {
    return Err("empty CSV")
  }
  let head = rows[0]
  if head.error is Some(e) {
    return Err("invalid CSV header: " + e)
  }
  let headers : Map[String, Bool] = Map([])
  for col in head.fields {
    let key = col.trim().to_owned()
    if key == "" || headers.contains(key) {
      return Err("blank or duplicate CSV header: " + key)
    }
    headers[key] = true
  }
  guard find_column(head.fields, "cycle") is Some(ic) else {
    return Err("missing column cycle")
  }
  guard find_column(head.fields, "phase") is Some(ip) else {
    return Err("missing column phase")
  }
  guard find_column(head.fields, "time_s") is Some(it) else {
    return Err("missing column time_s")
  }
  guard find_column(head.fields, "current_mA") is Some(ii) else {
    return Err("missing column current_mA")
  }
  guard find_column(head.fields, "voltage_V") is Some(iv) else {
    return Err("missing column voltage_V")
  }
  let istep = find_column(head.fields, "step")
  let samples : Array[Sample] = []
  let issues : Array[Issue] = []
  let invalid_records : Array[Int32] = []
  for i in 1..<rows.length() {
    let row = rows[i]
    let cy = if ic < row.fields.length() {
      integer(row.fields[ic])
    } else {
      None
    }
    let mut problem : String? = row.error
    if row.fields.length() != head.fields.length() {
      problem = Some("field count differs from header")
    }
    if problem is None {
      match
        (
          cy,
          phase_value(row.fields[ip]),
          number(row.fields[it]),
          number(row.fields[ii]),
          number(row.fields[iv]),
        ) {
        (Some(c), Some(p), Some(t), Some(current), Some(v)) if c >= 0 &&
          t >= 0.0 => {
          let step = match istep {
            Some(k) => row.fields[k].trim().to_owned()
            None => ""
          }
          samples.push({
            line: row.line,
            record: row.record,
            cycle: c,
            phase: p,
            step,
            time_s: t,
            current_mA: current,
            voltage_V: v,
          })
        }
        _ =>
          problem = Some(
            "expected nonnegative integer cycle/time, charge/discharge/rest and finite numeric current/voltage",
          )
      }
    }
    if problem is Some(e) {
      invalid_records.push(row.record)
      issues.push(issue(row.line, cy, "invalid_row", e, "error"))
    }
  }
  Ok({ samples, issues, invalid_records, source_rows: rows.length() - 1, })
}
