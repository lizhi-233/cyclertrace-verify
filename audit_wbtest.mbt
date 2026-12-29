///|
test "directed interval does not erase a small nonzero error" {
  // Exact rational endpoints 1 ± 2^-54 lie strictly on each side of 1.
  let e = 0x3c90000000000000UL.reinterpret_as_double()
  let b = measured_interval(1.0, e)
  assert_true(b.lo < 1.0)
  assert_true(b.hi.unwrap() > 1.0)
  assert_true(range_verdict(b, { lo: 1.0, hi: 1.0, }) == Insufficient)
}

///|
test "negative center with tiny absolute error encloses both endpoints" {
  let e = 0x3c90000000000000UL.reinterpret_as_double()
  let b = measured_interval(-1.0, e)
  assert_true(b.lo < -1.0)
  assert_true(b.hi.unwrap() > -1.0)
  assert_true(range_verdict(b, { lo: -1.0, hi: -1.0, }) == Insufficient)
}

///|
test "exact binary arithmetic keeps inclusive bounds" {
  let b = measured_interval(1.0, 0.25)
  assert_eq(b.lo, 0.75)
  assert_eq(b.hi, Some(1.25))
  assert_true(range_verdict(b, { lo: 0.75, hi: 1.25, }) == Pass)
}

///|
test "invalid negative measurement error never passes" {
  assert_true(
    range_verdict(measured_interval(1.0, -0.1), { lo: 0.0, hi: 2.0, }) ==
    Insufficient,
  )
}

///|
test "nonzero decimal underflow is missing" {
  assert_true(number("1e-999") is None)
  assert_true(number("-1e-999") is None)
  assert_eq(number("0e-999"), Some(0.0))
}

///|
test "nonzero milliamp conversion underflow is missing" {
  let t = import_trace(
    "time_s,step,current_mA,voltage_V\n0,A,5e-324,3",
    Generic,
  ).unwrap()
  assert_true(t.observations[0].current_A is None)
}

///|
test "interior duplicate start prevents cutoff verdict" {
  let p = compile_protocol(
    "protocol audit\nmax_gap_s 10\nstop_latency_s 1\nstep A\ncurrent_A 0 2\nvoltage_V 0 5\nduration_s 0 10\ncutoff voltage_V >= 4\nend\n",
  ).unwrap()
  let t = import_trace(
    "time_s,step,current_A,voltage_V,step_time_s,event\n0,A,1,4,0,start\n2,A,1,4,0,start\n4,A,1,4,2,end",
    Generic,
  ).unwrap()
  let r = verify(p, t)
  assert_true(r.verdict == Insufficient)
  assert_true(has_code(r, "cutoff_timing"))
}

///|
test "zero timestamp uncertainty at exact duration remains pass" {
  assert_true(r0(test_trace()).verdict == Pass)
}

///|
test "bounded CSV accepts exactly field limit" {
  assert_true(parse_csv_limited("a,b,c\n1,2,3", 2, 3) is Ok(_))
}

///|
test "bounded CSV rejects extra field at EOF" {
  assert_true(parse_csv_limited("a,b,", 2, 2) is Err(_))
}

///|
test "bounded CSV rejects extra record" {
  assert_true(parse_csv_limited("a,b\n1,2\n3,4", 2, 2) is Err(_))
}

///|
test "adversarial formula-like step identifier is escaped only in CSV" {
  let r = r0(test_trace().replace_all(old=",CC,", new=",=1+1,"))
  assert_true(findings_csv(r).contains("'=1+1"))
  assert_true(report_json(p0(), r).stringify().contains("=1+1"))
}

///|
fn elapsed_audit(rows : String) -> Report {
  let p = compile_protocol(
    "protocol clocks\nmax_gap_s 10\ntime_error_s 1\nstep A\ncurrent_A 0 2\nvoltage_V 0 5\nduration_s 0 10\nend",
  ).unwrap()
  let t = import_trace(
    "time_s,step,current_A,voltage_V,event,step_time_s\n" + rows,
    Generic,
  ).unwrap()
  verify(p, t)
}

///|
test "elapsed at explicit start must admit zero" {
  let r = elapsed_audit("10,A,1,3,start,2\n14,A,1,3,end,4")
  assert_true(r.verdict == Insufficient)
  assert_true(r.steps[0].duration_s is None)
}

///|
test "elapsed reversal beyond both errors across optional blanks" {
  let r = elapsed_audit(
    "10,A,1,3,start,0\n14,A,1,3,sample,6\n14,A,1,3,sample,\n14,A,1,3,end,3",
  )
  assert_true(r.verdict == Insufficient)
}

///|
test "touching elapsed intervals still permit a consistent clock" {
  let r = elapsed_audit("10,A,1,3,start,1\n14,A,1,3,sample,5\n14,A,1,3,end,3")
  assert_true(r.verdict == Pass)
}
