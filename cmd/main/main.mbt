///|
let help : String =
  #|CyclerTrace Verify 0.1.1
  #|  verify PROTOCOL TRACE [--format generic|bdf] [--complete] [--report FILE] [--findings FILE]
  #|  compile PROTOCOL [--dot FILE]
  #|  diff OLD NEW
  #|  batch PROTOCOL TRACE... [--format generic|bdf] [--complete] [--report FILE]
  #|Exit: 0 pass/success, 1 observed violation, 2 insufficient evidence, 3 usage/import/I/O error.
  #|--complete asserts the recording starts and ends exactly at the first and last samples.
  #|Output files must not already exist.

///|
async fn die(message : String) -> Unit {
  @stdio.stderr.text.write("error: " + message + "\n")
  @env.exit(3)
}

///|
async fn read_bounded(path : String, limit : Int64) -> String {
  if !(@fs.kind(path) is Regular) {
    die("input must be a regular file")
    abort("unreachable")
  }
  if @fs.file_size(path) > limit {
    die("input file size exceeds limit")
    abort("unreachable")
  }
  @fs.read_text(path)
}

///|
async fn load_protocol(path : String) -> @verify.Protocol {
  let text = read_bounded(path, 262144L)
  match @verify.compile_protocol(text) {
    Ok(p) => p
    Err(e) => {
      die(e)
      abort("unreachable")
    }
  }
}

///|
priv struct Options {
  paths : Array[String]
  format : @verify.TraceFormat
  complete : Bool
  report : String?
  findings : String?
}

///|
fn parse_options(
  args : Array[String],
  start : Int32,
) -> Result[Options, String] {
  let paths : Array[String] = []
  let mut format : @verify.TraceFormat = Generic
  let mut complete = false
  let mut report = None
  let mut findings = None
  let mut format_seen = false
  let mut i = start
  while i < args.length() {
    match args[i] {
      "--complete" => {
        if complete {
          return Err("duplicate --complete")
        }
        complete = true
      }
      "--format" => {
        if format_seen || i + 1 >= args.length() {
          return Err("need one --format value")
        }
        i += 1
        format_seen = true
        format = match args[i] {
          "generic" => Generic
          "bdf" => Bdf
          _ => return Err("format must be generic or bdf")
        }
      }
      "--report" => {
        if report is Some(_) || i + 1 >= args.length() {
          return Err("need one --report path")
        }
        i += 1
        report = Some(args[i])
      }
      "--findings" => {
        if findings is Some(_) || i + 1 >= args.length() {
          return Err("need one --findings path")
        }
        i += 1
        findings = Some(args[i])
      }
      x => {
        if x.has_prefix("-") {
          return Err("unknown option " + x)
        }
        paths.push(x)
      }
    }
    i += 1
  }
  Ok({ paths, format, complete, report, findings, })
}

///|
async fn save_new(path : String, value : String) -> Unit {
  @fs.write_text(path, value, create_mode=CreateNew)
}

///|
async fn run_cli(args : Array[String]) -> Int32 {
  if args.length() <= 1 || args[1] == "--help" || args[1] == "help" {
    println(help)
    return 0
  }
  if args[1] == "compile" {
    if args.length() != 3 && args.length() != 5 {
      die("compile PROTOCOL [--dot FILE]")
      return 3
    }
    let p = load_protocol(args[2])
    if args.length() == 5 {
      if args[3] != "--dot" {
        die("unknown compile flag")
        return 3
      }
      save_new(args[4], @verify.protocol_dot(p))
    }
    println(@verify.protocol_json(p).stringify(indent=2))
    return 0
  }
  if args[1] == "diff" {
    if args.length() != 4 {
      die("diff OLD NEW")
      return 3
    }
    let a = load_protocol(args[2])
    let b = load_protocol(args[3])
    println(@verify.diff_protocol(a, b).stringify(indent=2))
    return 0
  }
  if args[1] != "verify" && args[1] != "batch" {
    die("unknown command; see --help")
    return 3
  }
  let opt = match parse_options(args, 2) {
    Ok(x) => x
    Err(e) => {
      die(e)
      return 3
    }
  }
  if opt.paths.length() < 2 ||
    (args[1] == "verify" && opt.paths.length() != 2) ||
    (args[1] == "batch" && opt.findings is Some(_)) {
    die(
      "verify needs one trace; batch needs one or more traces and no --findings",
    )
    return 3
  }
  if opt.paths.length() > 17 {
    die("batch limit: 16 traces")
    return 3
  }
  let p = load_protocol(opt.paths[0])
  let mut total_bytes = 0L
  let mut total_rows = 0
  let output : Array[Json] = []
  let mut overall : @verify.Verdict = Pass
  for i in 1..<opt.paths.length() {
    let path = opt.paths[i]
    let raw = read_bounded(path, 8388608L)
    total_bytes += @fs.file_size(path)
    if total_bytes > 16777216L {
      die("batch combined input limit: 16 MiB")
      return 3
    }
    let trace = match @verify.import_trace(raw, opt.format) {
      Ok(t) => t
      Err(e) => {
        die(path + ": " + e)
        return 3
      }
    }
    total_rows += trace.observations.length()
    if total_rows > 50000 {
      die("batch combined observation limit: 50000")
      return 3
    }
    let r = @verify.verify(p, trace, complete_asserted=opt.complete)
    let content = @verify.report_json(p, r)
    overall = @verify.combine(overall, r.verdict)
    if args[1] == "verify" {
      if opt.findings is Some(f) {
        save_new(f, @verify.findings_csv(r))
      }
      output.push(content)
    } else {
      output.push(
        Json::object({ "trace": Json::string(path), "report": content }),
      )
    }
  }
  let result = if args[1] == "verify" {
    output[0]
  } else {
    Json::object({
      "verdict": Json::string(overall.label()),
      "reports": Json::array(output),
    })
  }
  let json = result.stringify(indent=2) + "\n"
  if opt.report is Some(f) {
    save_new(f, json)
  }
  @stdio.stdout.text.write(json)
  match overall {
    Pass => 0
    Fail => 1
    Insufficient => 2
  }
}

///|
async fn main {
  let code = run_cli(@env.args()) catch {
    e => {
      die(e.to_string())
      3
    }
  }
  @env.exit(code)
}
