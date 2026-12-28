"""Independent exact arithmetic and declared-evidence cases against the public CLI.
All inputs are synthetic, not battery operating recommendations.
"""
import argparse,json,math,pathlib,subprocess,tempfile
from fractions import Fraction
parser=argparse.ArgumentParser()
parser.add_argument("--baseline",action="store_true",help="Print mismatches without asserting; records historical failures.")
parser.add_argument("--binary",type=pathlib.Path)
args=parser.parse_args()
ROOT=pathlib.Path(__file__).resolve().parent.parent
exe=(args.binary or ROOT/"_build/native/release/build/cmd/main/main.exe").resolve()
cases=[]
def spec(low="0",high="2",duration="0 10",extra="",cutoff=""):
    return f"""protocol audit
max_gap_s 10
{extra}
step A
current_A {low} {high}
voltage_V 0 5
duration_s {duration}
{cutoff}
end
"""
def trace(*rows):
    return "time_s,step,current_A,voltage_V,step_time_s,event,record_index\n"+"\n".join(rows)+"\n"
def add(name,p,t,expected,code=None,check=None):
    cases.append((name,p,t,expected,code,check))
# Exact real arithmetic on the *parsed binary64* values, independent of implementation.
# 1 ± 2^-54 is not contained in [1,1], but both rounded endpoints equal 1 in v0.1.0.
e=2.0**-54
assert Fraction(1)-Fraction(e)<1<Fraction(1)+Fraction(e)
add("tiny nonzero current error at singleton bound",spec("1","1",extra=f"current_error_A {e!r}"),trace("0,A,1,3,0,start,1","2,A,1,3,2,end,2"),"insufficient","current_range")
# Rounded lower bound becomes threshold: exact 1 - 2^-54 < 1, so cannot claim pass.
add("tiny current error at one-sided lower bound",spec("1","2",extra=f"current_error_A {e!r}"),trace("0,A,1,3,0,start,1","2,A,1,3,2,end,2"),"insufficient","current_range")
# Exact elapsed bounds are wider than singleton, even if direct rounding collapses.
assert Fraction(2)-2*Fraction(e)<2<Fraction(2)+2*Fraction(e)
add("tiny clock uncertainty",spec(duration="2 2",extra=f"time_error_s {e!r}"),trace("1,A,1,3,0,start,1","3,A,1,3,2,end,2"),"insufficient","duration")
# Duplicate/misplaced event makes step timing inconsistent. Cannot assert a timing-based late cutoff.
add("contradictory event markers",spec(extra="stop_latency_s 1",cutoff="cutoff voltage_V >= 4"),trace("0,A,1,4,0,start,1","2,A,1,4,0,start,2","4,A,1,4,2,end,3"),"insufficient","duration")
add("contradictory elapsed evidence",spec(extra="stop_latency_s 1",cutoff="cutoff voltage_V >= 4"),trace("0,A,1,4,0,start,1","2,A,1,4,99,sample,2","4,A,1,4,4,end,3"),"insufficient","duration")
add("missing voltage not zero",spec(),trace("0,A,1,,0,start,1","2,A,1,3,2,end,2"),"insufficient","voltage_range")
add("time reversal",spec(),trace("2,A,1,3,0,start,1","0,A,1,3,2,end,2"),"insufficient","time_order")
add("record index gap",spec(),trace("0,A,1,3,0,start,1","2,A,1,3,2,end,3"),"insufficient","record_gap")
add("definite range violation still survives missing measurement",spec(),trace("0,A,3,3,0,start,1","2,A,1,,2,end,2"),"fail","current_range")
add("exact inclusive boundaries",spec("1","1",duration="2 2"),trace("0,A,1,3,0,start,1","2,A,1,3,2,end,2"),"pass")
add("voltage stop definitely too late",spec(extra="stop_latency_s 1",cutoff="cutoff voltage_V >= 4"),trace("0,A,1,4,0,start,1","2,A,1,4,2,end,2"),"fail","late_cutoff")
add("terminal cutoff false at trusted end",spec(cutoff="cutoff voltage_V >= 4"),trace("0,A,1,3,0,start,1","2,A,1,3,2,end,2"),"fail","cutoff")
add("open terminal cutoff is not early cutoff proof",spec(cutoff="cutoff voltage_V >= 4"),trace("0,A,1,3,0,start,1","2,A,1,3,2,sample,2"),"insufficient","cutoff_unclosed")
add("milliamp conversion",spec("1","1"),trace("0,A,1000,3,0,start,1","2,A,1000,3,2,end,2").replace("current_A","current_mA"),"pass")
add("unsupported ambiguous units",spec(),trace("0,A,1,3,0,start,1","2,A,1,3,2,end,2").replace("current_A","current_mA,current_A"),"error")
# Negative tiny non-zero must not silently turn into zero after parsing or conversion.
add("decimal underflow not valid zero",spec("0","0"),trace("0,A,1e-999,3,0,start,1","2,A,0,3,2,end,2"),"insufficient","missing_measurement")
add("milliamp underflow not valid zero",spec("0","0"),trace("0,A,5e-324,3,0,start,1","2,A,0,3,2,end,2").replace("current_A","current_mA"),"insufficient","missing_measurement")
# Independent rational oracle for representable parsed binary64 inputs.
# Directed intervals may conservatively return unknown but must not claim a false pass/fail.
# These are exact powers-of-two and adjacent values at different signs/scales.
if not args.baseline:
    for x in [-1024.,-1.,-0.125,0.125,1.,1024.]:
        for er in [math.ulp(x)/4,math.ulp(x),0.125]:
            a,b=Fraction(x)-Fraction(er),Fraction(x)+Fraction(er)
            for lo,hi in [(x,x),(math.nextafter(x,-math.inf),math.nextafter(x,math.inf)),(x,x+2*er),(x+2*er,x+4*er)]:
                L,U=Fraction(lo),Fraction(hi)
                verdict="fail" if b<L or a>U else "pass" if a>=L and b<=U else "insufficient"
                # Exact directed bounds may be wider by one representable value, but a
                # conservative unknown is acceptable near an unrepresentable boundary.
                add(f"fraction x={x!r} e={er!r} bounds={lo!r}:{hi!r}",spec(repr(lo),repr(hi),extra=f"current_error_A {er!r}"),trace(f"0,A,{x!r},3,0,start,1",f"2,A,{x!r},3,2,end,2"),verdict,check="conservative")
failures=[]
conservative=0
with tempfile.TemporaryDirectory() as tmp:
    d=pathlib.Path(tmp)
    for name,p,t,expected,code,check in cases:
        (d/"test.mcv").write_text(p);(d/"test.csv").write_text(t)
        proc=subprocess.run([str(exe),"verify",str(d/"test.mcv"),str(d/"test.csv")],capture_output=True,text=True,timeout=10)
        report=json.loads(proc.stdout) if proc.returncode in (0,1,2) else {}
        verdict=report.get("verdict","error" if proc.returncode==3 else f"exit {proc.returncode}")
        codes={f["code"] for f in report.get("findings",[])}
        ok=(verdict==expected or (check=="conservative" and verdict=="insufficient")) and (code is None or code in codes)
        if ok and verdict!=expected:conservative+=1
        print(f"{'OK' if ok else 'MISMATCH'} {name}: expected {expected}, got {verdict}, codes={','.join(sorted(codes))}")
        if not ok:failures.append(name)
print(f"{len(cases)-len(failures)}/{len(cases)} checks accepted; {len(cases)-len(failures)-conservative} exact verdict matches, {conservative} conservative unknowns only")
if failures and not args.baseline:raise SystemExit(1)
