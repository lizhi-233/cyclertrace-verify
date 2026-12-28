///|
/// CSV records retain the starting physical line, record number and parse error.
pub(all) struct CsvRow {
  line : Int32
  end_line : Int32
  record : Int32
  fields : Array[String]
  error : String?
}

///|
/// RFC 4180-style parser, including CRLF, embedded quoted newlines and escaped quotes.
/// Blank records are ignored. Invalid records are kept as diagnostic barriers.
pub fn parse_csv(input : String) -> Array[CsvRow] {
  parse_csv_limited(input, 2147483647, 2147483647).unwrap()
}

///|
/// Verification imports reject excessive shape before allocating further rows/fields.
fn parse_csv_limited(
  input : String,
  row_limit : Int32,
  field_limit : Int32,
) -> Result[Array[CsvRow], String] {
  let rows : Array[CsvRow] = []
  let chars = input
    .replace_all(old="\r\n", new="\n")
    .replace_all(old="\r", new="\n")
    .to_array()
  let mut fields : Array[String] = []
  let field = StringBuilder()
  let mut line = 1
  let mut start = 1
  let mut was_quoted = false
  let mut state = 0 // 0: unquoted, 1: quoted, 2: after quote, 3: invalid
  let mut problem : String? = None
  let mut i = 0
  if chars.length() > 0 && chars[0] == '\u{feff}' {
    i = 1
  }
  while i < chars.length() {
    if rows.length() > row_limit || fields.length() >= field_limit {
      return Err("CSV record or field limit exceeded")
    }
    let c = chars[i]
    if state == 1 {
      if c == '"' {
        if i + 1 < chars.length() && chars[i + 1] == '"' {
          field.write_char('"')
          i = i + 1
        } else {
          state = 2
        }
      } else {
        field.write_char(c)
        if c == '\n' {
          line = line + 1
        }
      }
    } else if c == '\n' {
      fields.push(field.to_string())
      if fields.length() != 1 ||
        fields[0].trim().length() != 0 ||
        problem is Some(_) ||
        was_quoted {
        rows.push({
          line: start,
          end_line: line,
          record: rows.length() + 1,
          fields,
          error: problem,
        })
      }
      field.reset()
      fields = []
      state = 0
      was_quoted = false
      problem = None
      line = line + 1
      start = line
    } else if state == 3 {
      // Discard characters of malformed record, but retain its provenance.
    } else if c == ',' {
      fields.push(field.to_string())
      field.reset()
      state = 0
    } else if state == 2 {
      state = 3
      problem = Some("unexpected character after closing quote")
    } else if c == '"' {
      if field.is_empty() {
        state = 1
        was_quoted = true
      } else {
        state = 3
        problem = Some("quote inside unquoted field")
      }
    } else {
      field.write_char(c)
    }
    i = i + 1
  }
  if state == 1 {
    problem = Some("unclosed quoted field at end of input")
  }
  if !field.is_empty() ||
    fields.length() > 0 ||
    state != 0 ||
    problem is Some(_) {
    fields.push(field.to_string())
    if fields.length() != 1 ||
      fields[0].trim().length() != 0 ||
      problem is Some(_) ||
      was_quoted {
      rows.push({
        line: start,
        end_line: line,
        record: rows.length() + 1,
        fields,
        error: problem,
      })
    }
  }
  if rows.length() > row_limit || fields.length() > field_limit {
    return Err("CSV record or field limit exceeded")
  }
  Ok(rows)
}

///|
pub fn csv_escape(value : String) -> String {
  let mut quote = false
  for c in value.to_array() {
    if c == ',' || c == '"' || c == '\n' || c == '\r' {
      quote = true
    }
  }
  if quote {
    "\"" + value.replace_all(old="\"", new="\"\"") + "\""
  } else {
    value
  }
}

///|
pub fn csv_record(fields : Array[String]) -> String {
  let b = StringBuilder()
  for i in 0..<fields.length() {
    if i != 0 {
      b.write_char(',')
    }
    b.write_string(csv_escape(fields[i]))
  }
  b.write_char('\n')
  b.to_string()
}
