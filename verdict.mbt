///|
#derive(Eq)
pub(all) enum Verdict {
  Pass
  Fail
  Insufficient
}

///|
pub fn Verdict::label(self : Verdict) -> String {
  match self {
    Pass => "pass"
    Fail => "fail"
    Insufficient => "insufficient"
  }
}

///|
pub fn combine(a : Verdict, b : Verdict) -> Verdict {
  if a == Fail || b == Fail {
    Fail
  } else if a == Insufficient || b == Insufficient {
    Insufficient
  } else {
    Pass
  }
}

///|
pub(all) struct Interval {
  lo : Double
  hi : Double?
}

///|
pub fn range_verdict(observed : Interval, expected : Bounds) -> Verdict {
  if !observed.lo.is_finite() ||
    !expected.lo.is_finite() ||
    !expected.hi.is_finite() ||
    expected.lo > expected.hi {
    return Insufficient
  }
  match observed.hi {
    Some(hi) if hi.is_finite() && hi >= observed.lo =>
      if hi < expected.lo || observed.lo > expected.hi {
        Fail
      } else if observed.lo >= expected.lo && hi <= expected.hi {
        Pass
      } else {
        Insufficient
      }
    None => if observed.lo > expected.hi { Fail } else { Insufficient }
    _ => Insufficient
  }
}

///|
pub fn measured_interval(value : Double, error : Double) -> Interval {
  if !error.is_finite() || error < 0.0 {
    return { lo: 1.0, hi: Some(0.0), }
  }
  {
    lo: sub_bound(value, error, false),
    hi: Some(add_bound(value, error, true)),
  }
}

///|
pub fn threshold_verdict(
  observed : Interval,
  op : Comparison,
  limit : Double,
) -> Verdict {
  if !observed.lo.is_finite() || !limit.is_finite() {
    return Insufficient
  }
  match observed.hi {
    Some(hi) if !hi.is_finite() || hi < observed.lo => return Insufficient
    _ => ()
  }
  match op {
    AtLeast =>
      if observed.lo >= limit {
        Pass
      } else if observed.hi is Some(hi) && hi < limit {
        Fail
      } else {
        Insufficient
      }
    AtMost =>
      if observed.hi is Some(hi) && hi <= limit {
        Pass
      } else if observed.lo > limit {
        Fail
      } else {
        Insufficient
      }
  }
}

///|
fn interval_text(x : Interval) -> String {
  "[" +
  x.lo.to_string() +
  ", " +
  x.hi.map(fn(v) { v.to_string() }).unwrap_or("?") +
  "]"
}
