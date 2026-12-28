///|
pub(all) struct Bounds {
  lo : Double
  hi : Double
}

///|
#derive(Eq)
pub(all) enum Signal {
  Current
  Voltage
  AbsCurrent
  Elapsed
}

///|
#derive(Eq)
pub(all) enum Comparison {
  AtLeast
  AtMost
}

///|
pub(all) struct Cutoff {
  signal : Signal
  op : Comparison
  value : Double
}

///|
pub(all) struct Step {
  id : String
  line : Int32
  current_A : Bounds
  voltage_V : Bounds
  duration_s : Bounds
  cutoff : Cutoff?
}

///|
pub(all) struct State {
  index : Int32
  step : Step
  next_state : Int32?
}

///|
pub(all) struct Protocol {
  name : String
  states : Array[State]
  max_gap_s : Double
  current_error_A : Double
  voltage_error_V : Double
  time_error_s : Double
  stop_latency_s : Double
}

///|
priv struct Draft {
  id : String
  line : Int32
  mut current : Bounds?
  mut voltage : Bounds?
  mut duration : Bounds?
  mut cutoff : Cutoff?
}

///|
priv struct RepeatFrame {
  count : Int32
  first : Int32
}

///|
fn parse_bounds(words : Array[String]) -> Bounds? {
  if words.length() != 3 {
    return None
  }
  guard number(words[1]) is Some(lo) && number(words[2]) is Some(hi) && lo <= hi else {
    return None
  }
  Some({ lo, hi, })
}

///|
fn parse_signal(s : String) -> Signal? {
  match s {
    "current_A" => Some(Current)
    "voltage_V" => Some(Voltage)
    "abs_current_A" => Some(AbsCurrent)
    "elapsed_s" => Some(Elapsed)
    _ => None
  }
}

///|
pub fn Signal::label(self : Signal) -> String {
  match self {
    Current => "current_A"
    Voltage => "voltage_V"
    AbsCurrent => "abs_current_A"
    Elapsed => "elapsed_s"
  }
}

///|
fn valid_id(s : String) -> Bool {
  if s.length() == 0 || s.length() > 80 {
    return false
  }
  for c in s.to_array() {
    if !((c >= 'a' && c <= 'z') ||
      (c >= 'A' && c <= 'Z') ||
      (c >= '0' && c <= '9') ||
      c == '_' ||
      c == '-' ||
      c == '.') {
      return false
    }
  }
  true
}

///|
/// Compile the bounded line-based protocol DSL into a deterministic finite state sequence.
/// No arbitrary scripts, no infinite loops. Repeats are expanded with a strict limit.
pub fn compile_protocol(src : String) -> Result[Protocol, String] {
  if src.length() > 256 * 1024 {
    return Err("protocol text limit exceeded (256 Ki code units)")
  }
  let mut name = ""
  let mut gap : Double? = None
  let mut ci = 0.0
  let mut ve = 0.0
  let mut te = 0.0
  let mut latency : Double? = None
  let seen : Map[String, Bool] = Map([])
  let steps : Array[Step] = []
  let frames : Array[RepeatFrame] = []
  let mut draft : Draft? = None
  let mut line = 0
  for raw in src.split("\n") {
    line += 1
    let cleaned = match raw.split_once("#") {
      Some((a, _)) => a.trim().to_owned()
      None => raw.trim().to_owned()
    }
    if cleaned == "" {
      continue
    }
    let words : Array[String] = []
    for part in cleaned.replace_all(old="\t", new=" ").split(" ") {
      if part.length() != 0 {
        words.push(part.to_owned())
      }
    }
    let key = words[0]
    let loc = "protocol line " + line.to_string() + ": "
    if draft is Some(d) {
      match key {
        "current_A" | "voltage_V" | "duration_s" => {
          guard parse_bounds(words) is Some(b) else {
            return Err(loc + "expected finite lower <= upper")
          }
          if key == "current_A" {
            if d.current is Some(_) {
              return Err(loc + "duplicate current_A")
            }
            d.current = Some(b)
          } else if key == "voltage_V" {
            if d.voltage is Some(_) {
              return Err(loc + "duplicate voltage_V")
            }
            d.voltage = Some(b)
          } else {
            if d.duration is Some(_) || b.lo < 0.0 {
              return Err(loc + "duplicate or negative duration")
            }
            d.duration = Some(b)
          }
        }
        "cutoff" => {
          if words.length() != 4 || d.cutoff is Some(_) {
            return Err(loc + "expected one cutoff <signal> >=|<= <value>")
          }
          guard parse_signal(words[1]) is Some(signal) &&
            number(words[3]) is Some(value) else {
            return Err(loc + "invalid cutoff signal/value")
          }
          let op = match words[2] {
            ">=" => AtLeast
            "<=" => AtMost
            _ => return Err(loc + "cutoff uses >= or <=")
          }
          if (signal == AbsCurrent || signal == Elapsed) && value < 0.0 {
            return Err(loc + "negative magnitude/elapsed cutoff")
          }
          d.cutoff = Some({ signal, op, value, })
        }
        "end" => {
          if words.length() != 1 {
            return Err(loc + "unexpected token after end")
          }
          guard d.current is Some(current_A) &&
            d.voltage is Some(voltage_V) &&
            d.duration is Some(duration_s) else {
            return Err(
              loc + "step needs current_A, voltage_V, duration_s ranges",
            )
          }
          if d.cutoff is Some(c) {
            let possible = match c.signal {
              Current => current_A
              Voltage => voltage_V
              Elapsed => duration_s
              AbsCurrent => {
                let lo = if current_A.lo <= 0.0 && current_A.hi >= 0.0 {
                  0.0
                } else {
                  min2(current_A.lo.abs(), current_A.hi.abs())
                }
                Bounds::{
                  lo,
                  hi: max2(current_A.lo.abs(), current_A.hi.abs()),
                }
              }
            }
            if (c.op == AtLeast && possible.hi < c.value) ||
              (c.op == AtMost && possible.lo > c.value) {
              return Err(
                loc + "cutoff cannot be reached within the declared range",
              )
            }
          }
          if steps.length() >= 10000 {
            return Err(loc + "state limit 10000 exceeded")
          }
          steps.push({
            id: d.id,
            line: d.line,
            current_A,
            voltage_V,
            duration_s,
            cutoff: d.cutoff,
          })
          draft = None
        }
        _ => return Err(loc + "unknown step directive " + key)
      }
    } else {
      match key {
        "protocol" => {
          if name != "" ||
            words.length() != 2 ||
            !valid_id(words[1]) ||
            steps.length() > 0 ||
            frames.length() > 0 {
            return Err(loc + "expected a single protocol <id> header")
          }
          name = words[1]
        }
        "max_gap_s"
        | "current_error_A"
        | "voltage_error_V"
        | "time_error_s"
        | "stop_latency_s" => {
          if name == "" ||
            steps.length() > 0 ||
            frames.length() > 0 ||
            seen.contains(key) ||
            words.length() != 2 {
            return Err(loc + "duplicate or misplaced protocol setting")
          }
          guard number(words[1]) is Some(v) && v >= 0.0 else {
            return Err(loc + "setting needs nonnegative finite value")
          }
          seen[key] = true
          match key {
            "max_gap_s" => {
              if v <= 0.0 {
                return Err(loc + "max_gap_s must be positive")
              }
              gap = Some(v)
            }
            "current_error_A" => ci = v
            "voltage_error_V" => ve = v
            "time_error_s" => te = v
            _ => latency = Some(v)
          }
        }
        "step" => {
          if name == "" || words.length() != 2 || !valid_id(words[1]) {
            return Err(loc + "expected step <id> after protocol header")
          }
          draft = Some({
            id: words[1],
            line,
            current: None,
            voltage: None,
            duration: None,
            cutoff: None,
          })
        }
        "repeat" => {
          if name == "" || words.length() != 2 || frames.length() >= 16 {
            return Err(loc + "invalid repeat or nesting limit")
          }
          guard integer(words[1]) is Some(n) && n > 0 && n <= 10000 else {
            return Err(loc + "repeat count must be 1..10000")
          }
          frames.push({ count: n, first: steps.length(), })
        }
        "endrepeat" => {
          if words.length() != 1 || frames.length() == 0 {
            return Err(loc + "unmatched endrepeat")
          }
          let frame = frames.pop().unwrap()
          let len = steps.length() - frame.first
          if len == 0 || len * (frame.count - 1) > 10000 - steps.length() {
            return Err(loc + "empty repeat or expanded state limit exceeded")
          }
          for _ in 1..<frame.count {
            for i in 0..<len {
              steps.push(steps[frame.first + i])
            }
          }
        }
        _ => return Err(loc + "unknown protocol directive " + key)
      }
    }
  }
  if draft is Some(_) || frames.length() > 0 {
    return Err("unclosed step or repeat")
  }
  if name == "" || steps.length() == 0 {
    return Err("protocol requires a name and at least one step")
  }
  guard gap is Some(max_gap_s) else {
    return Err("protocol requires max_gap_s")
  }
  let states : Array[State] = []
  for i in 0..<steps.length() {
    // Consecutive equal labels cannot be distinguished from one contiguous occurrence.
    if i > 0 && steps[i].id == steps[i - 1].id {
      return Err(
        "adjacent equal step ids are ambiguous; use a distinct identifier",
      )
    }
    states.push({
      index: i + 1,
      step: steps[i],
      next_state: if i + 1 < steps.length() {
        Some(i + 2)
      } else {
        None
      },
    })
  }
  Ok({
    name,
    states,
    max_gap_s,
    current_error_A: ci,
    voltage_error_V: ve,
    time_error_s: te,
    stop_latency_s: latency.unwrap_or(max_gap_s),
  })
}
