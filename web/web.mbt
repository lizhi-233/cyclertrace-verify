///|
/// Browser adapter. All verification uses the same MoonBit package as the CLI.
/// Plot points are deterministically downsampled for display only. Report uses every row.
#export_name("verify_text")
pub fn verify_text(
  protocol : String,
  trace : String,
  bdf : Bool,
  complete : Bool,
) -> String {
  let p = match @verify.compile_protocol(protocol) {
    Ok(p) => p
    Err(e) => return Json::object({ "error": Json::string(e) }).stringify()
  }
  let t = match @verify.import_trace(trace, if bdf { Bdf } else { Generic }) {
    Ok(t) => t
    Err(e) => return Json::object({ "error": Json::string(e) }).stringify()
  }
  let r = @verify.verify(p, t, complete_asserted=complete)
  let stride = if t.observations.length() > 2000 {
    (t.observations.length() + 1999) / 2000
  } else {
    1
  }
  let plot : Array[Json] = []
  let mut previous : String? = None
  for i in 0..<t.observations.length() {
    let o = t.observations[i]
    if i % stride == 0 || o.step != previous || i + 1 == t.observations.length() {
      plot.push(
        Json::object({
          "line": Json::number(o.line.to_double()),
          "t": o.time_s.map(fn(x) { Json::number(x) }).unwrap_or(Json::null()),
          "i": o.current_A
          .map(fn(x) { Json::number(x) })
          .unwrap_or(Json::null()),
          "v": o.voltage_V
          .map(fn(x) { Json::number(x) })
          .unwrap_or(Json::null()),
          "step": o.step.map(Json::string).unwrap_or(Json::null()),
        }),
      )
    }
    previous = o.step
  }
  Json::object({
    "report": @verify.report_json(p, r),
    "plot": Json::array(plot),
    "plot_stride": Json::number(stride.to_double()),
  }).stringify()
}
