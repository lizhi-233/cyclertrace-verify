///|
fn test_protocol() -> String {
  "# Synthetic illustrative protocol; not a recommended battery operating schedule.\nprotocol cc_cv_rest\nmax_gap_s 2\nstop_latency_s 2\nstep CC\n current_A 0.95 1.05\n voltage_V 3.0 4.25\n duration_s 4 4\n cutoff voltage_V >= 4.2\nend\nstep CV\n current_A 0 1.05\n voltage_V 4.19 4.21\n duration_s 4 4\n cutoff abs_current_A <= 0.1\nend\nstep REST\n current_A -0.005 0.005\n voltage_V 3.5 4.25\n duration_s 2 2\nend\n"
}

///|
fn test_trace() -> String {
  "time_s,step,current_A,voltage_V,step_time_s,event,record_index\n0,CC,1,3.5,0,start,1\n2,CC,1,3.8,2,sample,2\n4,CC,1,4.2,4,end,3\n4,CV,0.8,4.2,0,start,4\n6,CV,0.4,4.2,2,sample,5\n8,CV,0.05,4.2,4,end,6\n8,REST,0,4.1,0,start,7\n10,REST,0,4.0,2,end,8\n"
}

///|
fn p0() -> Protocol {
  compile_protocol(test_protocol()).unwrap()
}

///|
fn r0(src : String, complete~ : Bool = false) -> Report {
  verify(p0(), import_trace(src, Generic).unwrap(), complete_asserted=complete)
}

///|
fn has_code(r : Report, code : String) -> Bool {
  for f in r.findings {
    if f.code == code {
      return true
    }
  }
  false
}

///|
test "compile valid three states and terminal transition" {
  let p = p0()
  assert_eq(p.states.length(), 3)
  assert_eq(p.states[0].next_state, Some(2))
  assert_true(p.states[2].next_state is None)
}

///|
test "state source line retained" {
  assert_eq(p0().states[0].step.line, 5)
}

///|
test "comments and tabs accepted" {
  assert_true(
    compile_protocol(
      test_protocol().replace_all(old="current_A ", new="current_A\t"),
    )
    is Ok(_),
  )
}

///|
test "requires max gap" {
  assert_true(
    compile_protocol(test_protocol().replace(old="max_gap_s 2\n", new=""))
    is Err(_),
  )
}

///|
test "rejects duplicate setting" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="max_gap_s 2", new="max_gap_s 2\nmax_gap_s 3"),
    )
    is Err(_),
  )
}

///|
test "rejects zero observation gap" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="max_gap_s 2", new="max_gap_s 0"),
    )
    is Err(_),
  )
}

///|
test "rejects NaN" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="max_gap_s 2", new="max_gap_s NaN"),
    )
    is Err(_),
  )
}

///|
test "rejects reversed current limits" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="current_A 0.95 1.05", new="current_A 2 1"),
    )
    is Err(_),
  )
}

///|
test "requires voltage range" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old=" voltage_V 3.0 4.25\n", new=""),
    )
    is Err(_),
  )
}

///|
test "rejects negative duration" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="duration_s 4 4", new="duration_s -1 4"),
    )
    is Err(_),
  )
}

///|
test "rejects duplicate duration" {
  assert_true(
    compile_protocol(
      test_protocol().replace(
        old="duration_s 4 4",
        new="duration_s 4 4\n duration_s 4 5",
      ),
    )
    is Err(_),
  )
}

///|
test "rejects unknown step clause" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="duration_s 4 4", new="timer 4 4"),
    )
    is Err(_),
  )
}

///|
test "rejects malformed cutoff operator" {
  assert_true(
    compile_protocol(test_protocol().replace(old=">= 4.2", new="> 4.2"))
    is Err(_),
  )
}

///|
test "rejects unknown cutoff signal" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="cutoff voltage_V", new="cutoff temp"),
    )
    is Err(_),
  )
}

///|
test "rejects negative abs-current cutoff" {
  assert_true(
    compile_protocol(test_protocol().replace(old="<= 0.1", new="<= -0.1"))
    is Err(_),
  )
}

///|
test "rejects illegal step id" {
  assert_true(
    compile_protocol(test_protocol().replace(old="step CC", new="step CC/"))
    is Err(_),
  )
}

///|
test "rejects unmatched repeat" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="step REST", new="endrepeat\nstep REST"),
    )
    is Err(_),
  )
}

///|
test "rejects zero repeat" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="step REST", new="repeat 0\nstep REST"),
    )
    is Err(_),
  )
}

///|
test "rejects missing end" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="duration_s 2 2\nend", new="duration_s 2 2"),
    )
    is Err(_),
  )
}

///|
test "rejects top-level unknown clause" {
  assert_true(
    compile_protocol(
      test_protocol().replace(old="max_gap_s 2", new="max_gap_s 2\nother 3"),
    )
    is Err(_),
  )
}

///|
test "bounded repeat expands with explicit next states" {
  let p = compile_protocol(
    "protocol repeats\nmax_gap_s 10\nrepeat 3\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep B\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nendrepeat\n",
  ).unwrap()
  assert_eq(p.states.length(), 6)
  assert_eq(p.states[4].step.id, "A")
}

///|
test "nested repeats expand real state occurrences" {
  let p = compile_protocol(
    "protocol repeats\nmax_gap_s 10\nrepeat 2\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nrepeat 2\nstep B\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nendrepeat\nstep C\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nendrepeat\n",
  ).unwrap()
  assert_eq(p.states.length(), 12)
}

///|
test "rejects adjacent indistinguishable states" {
  assert_true(
    compile_protocol(
      "protocol repeats\nmax_gap_s 10\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\n",
    )
    is Err(_),
  )
}

///|
test "rejects expansion over state limit" {
  assert_true(
    compile_protocol(
      "protocol repeats\nmax_gap_s 10\nrepeat 10000\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep B\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nendrepeat\n",
    )
    is Err(_),
  )
}

///|
test "rejects empty repeat" {
  assert_true(
    compile_protocol(
      "protocol repeats\nmax_gap_s 10\nrepeat 2\nendrepeat\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\n",
    )
    is Err(_),
  )
}

///|
test "rejects unclosed repeat" {
  assert_true(
    compile_protocol(
      "protocol repeats\nmax_gap_s 10\nrepeat 2\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep B\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\n",
    )
    is Err(_),
  )
}

///|
test "CSV quoted comma and doubled quote" {
  let r = parse_csv("a,\"b,c\",\"d\"\"e\"\r\n")
  assert_eq(r[0].fields, ["a", "b,c", "d\"e"])
}

///|
test "CSV embedded newlines preserve physical line" {
  let r = parse_csv("a,\"b\nc\"\nx,y\n")
  assert_eq(r[0].end_line, 2)
  assert_eq(r[1].line, 3)
}

///|
test "CSV BOM and CRLF" {
  let r = parse_csv("\u{feff}a,b\r\n1,2")
  assert_eq(r[0].fields, ["a", "b"])
  assert_eq(r[1].fields, ["1", "2"])
}

///|
test "CSV empty trailing field" {
  assert_eq(parse_csv("a,b,")[0].fields, ["a", "b", ""])
}

///|
test "CSV unclosed quote is diagnostic" {
  assert_true(parse_csv("a,\"b")[0].error is Some(_))
}

///|
test "CSV malformed quote followed by recoverable row" {
  let r = parse_csv("a,b\"c\n1,2")
  assert_true(r[0].error is Some(_))
  assert_true(r[1].error is None)
}

///|
test "CSV escape round trip" {
  let row = ["comma,here", "quote\"here", "new\nline", ""]
  assert_eq(parse_csv(csv_record(row))[0].fields, row)
}

///|
test "CSV ignores blank physical lines" {
  let r = parse_csv("a,b\n\n1,2\n")
  assert_eq(r.length(), 2)
  assert_eq(r[1].line, 3)
}

///|
test "generic mA explicit conversion" {
  let t = import_trace(
    "time_s,step,current_mA,voltage_V\n0,A,1000,3.2",
    Generic,
  ).unwrap()
  assert_eq(t.observations[0].current_A, Some(1.0))
}

///|
test "generic accepts reordered columns" {
  let t = import_trace("step,voltage_V,time_s,current_A\nA,3.2,0,-1", Generic).unwrap()
  assert_eq(t.observations[0].current_A, Some(-1.0))
}

///|
test "generic rejects ambiguous A and mA" {
  assert_true(
    import_trace("time_s,current_A,current_mA,voltage_V\n0,1,1000,3", Generic)
    is Err(_),
  )
}

///|
test "missing mandatory voltage header rejected" {
  assert_true(import_trace("time_s,current_A\n0,1", Generic) is Err(_))
}

///|
test "duplicate header rejected" {
  assert_true(
    import_trace("time_s,current_A,voltage_V,voltage_V\n0,1,3,3", Generic)
    is Err(_),
  )
}

///|
test "BDF preferred names import" {
  let t = import_trace(
    "Test Time / s,Step ID,Current / A,Voltage / V,Step Time / s,Record Index / 1,event\n0,CC,1,3.5,0,1,start\n2,CC,1,3.8,2,2,sample\n4,CC,1,4.2,4,3,end\n4,CV,0.8,4.2,0,4,start\n6,CV,0.4,4.2,2,5,sample\n8,CV,0.05,4.2,4,6,end\n8,REST,0,4.1,0,7,start\n10,REST,0,4.0,2,8,end\n",
    Bdf,
  ).unwrap()
  assert_eq(t.observations.length(), 8)
  assert_eq(t.observations[1].step, Some("CC"))
}

///|
test "BDF machine-readable names import" {
  let t = import_trace(
    "test_time_second,current_ampere,voltage_volt,step_id\n0,-0.2,3.0,2",
    Bdf,
  ).unwrap()
  assert_eq(t.observations[0].step, Some("2"))
}

///|
test "BDF step ID optional but verdict insufficient" {
  let t = import_trace("Test Time / s,Current / A,Voltage / V\n0,1,3", Bdf).unwrap()
  assert_eq(verify(p0(), t).verdict.label(), "insufficient")
}

///|
test "BDF ambiguous label machine alias rejected" {
  assert_true(
    import_trace(
      "Test Time / s,test_time_second,Current / A,Voltage / V\n0,0,1,3",
      Bdf,
    )
    is Err(_),
  )
}

///|
test "nonfinite reading preserved as missing" {
  let t = import_trace("time_s,current_A,voltage_V,step\n0,NaN,3,CC", Generic).unwrap()
  assert_true(t.observations[0].current_A is None)
  assert_eq(t.diagnostics.length(), 1)
}

///|
test "invalid row retained with line provenance" {
  let t = import_trace(
    "time_s,current_A,voltage_V,step\n0,1,3,CC\n1,3",
    Generic,
  ).unwrap()
  assert_eq(t.observations.length(), 2)
  assert_eq(t.diagnostics[0].line, 3)
}

///|
test "interval wholly inside passes" {
  assert_eq(
    range_verdict({ lo: 1.0, hi: Some(2.0), }, { lo: 1.0, hi: 2.0, }).label(),
    "pass",
  )
}

///|
test "disjoint interval fails" {
  assert_eq(
    range_verdict({ lo: 2.1, hi: Some(2.2), }, { lo: 1.0, hi: 2.0, }).label(),
    "fail",
  )
}

///|
test "partly overlapping interval unknown" {
  assert_eq(
    range_verdict({ lo: 0.9, hi: Some(1.1), }, { lo: 1.0, hi: 2.0, }).label(),
    "insufficient",
  )
}

///|
test "open upper bound cannot prove range pass" {
  assert_eq(
    range_verdict({ lo: 1.0, hi: None, }, { lo: 1.0, hi: 2.0, }).label(),
    "insufficient",
  )
}

///|
test "lower bound alone can prove exceeded duration" {
  assert_eq(
    range_verdict({ lo: 3.0, hi: None, }, { lo: 1.0, hi: 2.0, }).label(),
    "fail",
  )
}

///|
test "threshold inclusive equality passes" {
  assert_eq(
    threshold_verdict({ lo: 4.2, hi: Some(4.2), }, AtLeast, 4.2).label(),
    "pass",
  )
}

///|
test "threshold uncertainty overlaps" {
  assert_eq(
    threshold_verdict({ lo: 4.19, hi: Some(4.21), }, AtLeast, 4.2).label(),
    "insufficient",
  )
}

///|
test "absolute cutoff false with disjoint interval" {
  assert_eq(
    threshold_verdict({ lo: 0.2, hi: Some(0.3), }, AtMost, 0.1).label(),
    "fail",
  )
}

///|
test "failure dominates uncertainty" {
  assert_eq(combine(Insufficient, Fail).label(), "fail")
}

///|
test "synthetic complete CC CV rest passes" {
  let r = r0(test_trace())
  assert_eq(r.verdict.label(), "pass")
  assert_eq(r.steps.length(), 3)
  assert_eq(r.findings.length(), 0)
}

///|
test "BDF full trace passes equivalent generic" {
  let r = verify(
    p0(),
    import_trace(
      "Test Time / s,Step ID,Current / A,Voltage / V,Step Time / s,Record Index / 1,event\n0,CC,1,3.5,0,1,start\n2,CC,1,3.8,2,2,sample\n4,CC,1,4.2,4,3,end\n4,CV,0.8,4.2,0,4,start\n6,CV,0.4,4.2,2,5,sample\n8,CV,0.05,4.2,4,6,end\n8,REST,0,4.1,0,7,start\n10,REST,0,4.0,2,8,end\n",
      Bdf,
    ).unwrap(),
  )
  assert_eq(r.verdict.label(), "pass")
}

///|
test "sample current excursion" {
  let r = r0(test_trace().replace_all(old="2,CC,1,3.8", new="2,CC,1.3,3.8"))
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "current_range"))
}

///|
test "sample voltage excursion" {
  let r = r0(test_trace().replace_all(old="6,CV,0.4,4.2", new="6,CV,0.4,4.3"))
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "voltage_range"))
}

///|
test "terminal voltage cutoff premature" {
  let r = r0(test_trace().replace_all(old="4,CC,1,4.2", new="4,CC,1,4.1"))
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "cutoff"))
}

///|
test "CV current cutoff premature" {
  let r = r0(test_trace().replace_all(old="8,CV,0.05,4.2", new="8,CV,0.2,4.2"))
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "cutoff"))
}

///|
test "missing middle measurement" {
  let r = r0(test_trace().replace_all(old="6,CV,0.4,4.2", new="6,CV,,4.2"))
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "missing_measurement"))
}

///|
test "missing sample leaves gap" {
  let r = r0(test_trace().replace_all(old="6,CV,0.4,4.2,2,sample,5\n", new=""))
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "sampling_gap"))
}

///|
test "backward time prevents reliable order" {
  let r = r0(test_trace().replace_all(old="6,CV,0.4,4.2", new="3,CV,0.4,4.2"))
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "time_order"))
}

///|
test "missing terminal boundary" {
  let r = r0(test_trace().replace_all(old=",end,8", new=",sample,8"))
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "open_end"))
}

///|
test "missing initial boundary" {
  let r = r0(test_trace().replace_all(old=",start,1", new=",sample,1"))
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "open_start"))
}

///|
test "unknown step" {
  let r = r0(test_trace().replace_all(old=",CV,", new=",UNKNOWN,"))
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "step_order"))
}

///|
test "unseen entire step" {
  let r = r0(
    test_trace().replace_all(
      old="4,CV,0.8,4.2,0,start,4\n6,CV,0.4,4.2,2,sample,5\n8,CV,0.05,4.2,4,end,6\n",
      new="",
    ),
  )
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "missing_states"))
}

///|
test "instrument discontinuity" {
  let r = r0(
    test_trace().replace_all(
      old="2,CC,1,3.8,2,sample,2",
      new="2,CC,1,3.8,2,sample,10",
    ),
  )
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "record_gap"))
}

///|
test "reported step clock inconsistent" {
  let r = r0(
    test_trace().replace_all(
      old="2,CC,1,3.8,2,sample,2",
      new="2,CC,1,3.8,1,sample,2",
    ),
  )
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "duration"))
}

///|
test "negative rest current beyond range" {
  let r = r0(
    test_trace().replace_all(old="8,REST,0,4.1", new="8,REST,-0.2,4.1"),
  )
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "current_range"))
}

///|
test "missing first row" {
  let r = r0(test_trace().replace_all(old="0,CC,1,3.5,0,start,1\n", new=""))
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "open_start"))
}

///|
test "explicit complete assertion can establish edges" {
  let r = r0(
    test_trace()
    .replace_all(old=",start,", new=",sample,")
    .replace_all(old=",end,", new=",sample,"),
    complete=true,
  )
  assert_eq(r.verdict.label(), "pass")
}

///|
test "one point cannot establish a multi-step run" {
  let r = r0("time_s,step,current_A,voltage_V\n0,CC,1,3.5")
  assert_eq(r.verdict.label(), "insufficient")
}

///|
test "header only trace insufficient" {
  assert_eq(
    r0("time_s,step,current_A,voltage_V").verdict.label(),
    "insufficient",
  )
}

///|
test "duration beyond hard maximum fails" {
  let p = compile_protocol(
    test_protocol().replace(old="duration_s 4 4", new="duration_s 0 3"),
  ).unwrap()
  let r = verify(p, import_trace(test_trace(), Generic).unwrap())
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "duration"))
}

///|
test "early reached cutoff and late continuation fail" {
  let p = compile_protocol(
    test_protocol().replace(old="stop_latency_s 2", new="stop_latency_s 1"),
  ).unwrap()
  let r = verify(
    p,
    import_trace(
      test_trace().replace(old="2,CC,1,3.8", new="2,CC,1,4.2"),
      Generic,
    ).unwrap(),
  )
  assert_eq(r.verdict.label(), "fail")
  assert_true(has_code(r, "late_cutoff"))
}

///|
test "measurement interval boundary overlap does not fail" {
  let p = compile_protocol(
    test_protocol().replace(
      old="max_gap_s 2",
      new="max_gap_s 2\ncurrent_error_A 0.06",
    ),
  ).unwrap()
  let r = verify(p, import_trace(test_trace(), Generic).unwrap())
  assert_eq(r.verdict.label(), "insufficient")
}

///|
test "nonzero clock uncertainty makes exact duration insufficient" {
  let p = compile_protocol(
    test_protocol().replace(
      old="max_gap_s 2",
      new="max_gap_s 3\ntime_error_s 0.1",
    ),
  ).unwrap()
  let r = verify(p, import_trace(test_trace(), Generic).unwrap())
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "duration"))
}

///|
test "ambiguous repeated-state alignment not falsely attributed" {
  let p = compile_protocol(
    "protocol repeats\nmax_gap_s 10\nrepeat 2\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep B\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nendrepeat\n",
  ).unwrap()
  let r = verify(
    p,
    import_trace("time_s,step,current_A,voltage_V\n0,A,0.5,3", Generic).unwrap(),
  )
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "ambiguous_alignment"))
}

///|
test "graph has terminal transition" {
  assert_true(protocol_dot(p0()).contains("s3 -> accept"))
}

///|
test "diff detects actual range change" {
  let p = compile_protocol(
    test_protocol().replace(old="voltage_V 3.0 4.25", new="voltage_V 3.0 4.26"),
  ).unwrap()
  assert_true(diff_protocol(p0(), p).stringify().contains("\"changed\":true"))
}

///|
test "diff ignores source comments and line numbering" {
  let p = compile_protocol("# comment\n" + test_protocol()).unwrap()
  assert_true(diff_protocol(p0(), p).stringify().contains("\"changed\":false"))
}

///|
test "findings CSV keeps failing physical row" {
  let r = r0(test_trace().replace(old="2,CC,1,3.8", new="2,CC,1.3,3.8"))
  assert_true(findings_csv(r).contains("fail,current_range,3,3,1,5"))
}

///|
test "quoted empty CSV record is retained rather than silently dropped" {
  let r = parse_csv("a,b\n\"\"\n")
  assert_eq(r.length(), 2)
  assert_eq(r[1].fields, [""])
}

///|
test "final whitespace-only line is ignored consistently" {
  assert_eq(parse_csv("a,b\n  ").length(), 1)
}

///|
test "declared instrument index missing is evidence gap" {
  let t = import_trace(
    "time_s,step,current_A,voltage_V,record_index\n0,CC,1,3.5,",
    Generic,
  ).unwrap()
  assert_eq(t.diagnostics[0].code, "invalid_record_index")
}

///|
test "compiler rejects cutoff beyond voltage range" {
  assert_true(
    compile_protocol(test_protocol().replace(old=">= 4.2", new=">= 4.4"))
    is Err(_),
  )
}

///|
test "compiler rejects impossible absolute-current cutoff" {
  let source = test_protocol().replace(
    old="current_A 0 1.05",
    new="current_A 0.5 1.05",
  )
  assert_true(compile_protocol(source) is Err(_))
}

///|
test "backwards known timestamp across missing record is not trusted sequence" {
  let r = r0(
    test_trace()
    .replace(old="4,CC,1,4.2,4,end,3", new=",CC,1,4.2,4,end,3")
    .replace(old="4,CV,0.8,4.2,0,start,4", new="1,CV,0.8,4.2,0,start,4"),
  )
  assert_eq(r.verdict.label(), "insufficient")
  assert_true(has_code(r, "time_order"))
}

///|
test "sequence finding carries actual unmatched step label" {
  let r = r0(test_trace().replace_all(old=",CV,", new=",UNKNOWN,"))
  let mut found = false
  for f in r.findings {
    if f.code == "step_order" {
      assert_eq(f.observed, "UNKNOWN")
      found = true
    }
  }
  assert_true(found)
}

///|
/// Independent exhaustive oracle: enumerate every increasing triple of model positions via recursion.
fn oracle_embeddings(
  expected : Array[String],
  observed : Array[String],
  j : Int32,
  start : Int32,
  prefix : Array[Int32],
  out : Array[Array[Int32]],
) -> Unit {
  if j == observed.length() {
    out.push(prefix.copy())
    return
  }
  for i in start..<expected.length() {
    if observed[j] == expected[i] {
      prefix.push(i)
      oracle_embeddings(expected, observed, j + 1, i + 1, prefix, out)
      ignore(prefix.pop())
    }
  }
}

///|
test "exhaustive alignment oracle for all 0..4 segment traces over A B C" {
  let p = compile_protocol(
    "protocol oracle\nmax_gap_s 10\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep B\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\nstep A\n current_A 0 1\n voltage_V 0 5\n duration_s 0 10\nend\n",
  ).unwrap()
  let expected = ["A", "B", "A"]
  let candidates : Array[Array[String]] = [[]]
  for _ in 0..<4 {
    let old = candidates.copy()
    for a in old {
      for id in ["A", "B", "C"] {
        if a.length() == 0 || a[a.length() - 1] != id {
          let next = a.copy()
          next.push(id)
          candidates.push(next)
        }
      }
    }
  }
  // Deduplicate prefixes created at multiple expansion levels.
  let seen : Map[String, Bool] = Map([])
  let mut checked = 0
  for obs in candidates {
    let key = csv_record(obs)
    if seen.contains(key) {
      continue
    }
    seen[key] = true
    let embeddings : Array[Array[Int32]] = []
    oracle_embeddings(expected, obs, 0, 0, [], embeddings)
    let csv = StringBuilder()
    csv.write_string("time_s,step,current_A,voltage_V\n")
    for i in 0..<obs.length() {
      csv.write_string(csv_record([i.to_string(), obs[i], "0.5", "3"]))
    }
    let r = verify(p, import_trace(csv.to_string(), Generic).unwrap())
    assert_eq(has_code(r, "step_order"), embeddings.length() == 0)
    if embeddings.length() > 0 && obs.length() > 0 {
      let mut unique = 0
      for j in 0..<obs.length() {
        let first = embeddings[0][j]
        let mut fixed = true
        for e in embeddings {
          if e[j] != first {
            fixed = false
          }
        }
        if fixed {
          unique += 1
          let mut found = false
          for s in r.steps {
            if s.state == first + 1 && s.id == obs[j] {
              found = true
            }
          }
          assert_true(found)
        }
      }
      assert_eq(r.steps.length(), unique)
    }
    checked += 1
  }
  assert_eq(checked, 46)
}

///|
test "independent exhaustive integer interval classifier oracle" {
  let mut checked = 0
  for center in -3..<4 {
    for error in 0..<4 {
      for low in -3..<4 {
        for high in low..<4 {
          let mut inside = 0
          let mut total = 0
          for x in (center - error)..<(center + error + 1) {
            total += 1
            if x >= low && x <= high {
              inside += 1
            }
          }
          let expected = if inside == 0 {
            "fail"
          } else if inside == total {
            "pass"
          } else {
            "insufficient"
          }
          assert_eq(
            range_verdict(
              measured_interval(center.to_double(), error.to_double()),
              { lo: low.to_double(), hi: high.to_double(), },
            ).label(),
            expected,
          )
          checked += 1
        }
      }
    }
  }
  assert_eq(checked, 784)
}

///|
test "duration bracket agrees with exhaustive boundary possibilities" {
  let trace = import_trace(
    "time_s,step,current_A,voltage_V\n0,A,0,3\n2,B,0,3\n4,B,0,3\n6,C,0,3",
    Generic,
  ).unwrap()
  let obs = trace.observations
  let seg : Segment = { id: "B", points: [obs[1], obs[2]], }
  let d = timing(p0(), seg, Some(obs[0]), Some(obs[3]), false, false).unwrap().duration
  let mut lo = 100
  let mut hi = 0
  for s in 0..<3 {
    for e in 4..<7 {
      let dt = e - s
      if dt < lo {
        lo = dt
      }
      if dt > hi {
        hi = dt
      }
    }
  }
  assert_eq(d.lo, lo.to_double())
  assert_eq(d.hi, Some(hi.to_double()))
}
