///|
pub fn number(s : String) -> Double? {
  let v = @string.parse_double(s.trim()) catch { _ => return None }
  // A nonzero decimal that underflows to zero is not evidence of zero.
  if v == 0.0 {
    for c in s.trim().to_owned().to_array() {
      if c == 'e' || c == 'E' {
        break
      }
      if c >= '1' && c <= '9' {
        return None
      }
    }
  }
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

///|
/// Adjacent binary64 value in the specified direction. Keep exact endpoints exact.
fn adjacent(x : Double, upper : Bool) -> Double {
  if !x.is_finite() {
    return x
  }
  if x == 0.0 {
    return (if upper { 1UL } else { 0x8000000000000001UL }).reinterpret_as_double()
  }
  let bits = x.reinterpret_as_uint64()
  (if (x > 0.0) == upper { bits + 1UL } else { bits - 1UL }).reinterpret_as_double()
}

///|
/// Directed rounding for addition of two binary64 inputs. The TwoSum residual
/// identifies the direction of lost precision; exact sums need no expansion.
/// Overflow or invalid inputs stay nonfinite and are withheld by callers.
fn add_bound(a : Double, b : Double, upper : Bool) -> Double {
  let s = a + b
  if !s.is_finite() {
    return s
  }
  let z = s - a
  let residual = a - (s - z) + (b - z)
  if !residual.is_finite() ||
    (upper && residual > 0.0) ||
    (!upper && residual < 0.0) {
    adjacent(s, upper)
  } else {
    s
  }
}

///|
fn sub_bound(a : Double, b : Double, upper : Bool) -> Double {
  add_bound(a, -b, upper)
}
