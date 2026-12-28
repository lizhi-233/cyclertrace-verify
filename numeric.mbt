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
fn min2(a : Double, b : Double) -> Double {
  if a < b {
    a
  } else {
    b
  }
}

///|
fn max2(a : Double, b : Double) -> Double {
  if a > b {
    a
  } else {
    b
  }
}
