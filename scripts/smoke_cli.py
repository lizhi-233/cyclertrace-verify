"""Exercise the compiled native CLI as a user would; standard-library only."""
import csv,json,pathlib,subprocess,tempfile,sys
root=pathlib.Path(__file__).resolve().parent.parent
binary=pathlib.Path(sys.argv[1]).resolve() if len(sys.argv)>1 else root/"_build/native/release/build/cmd/main/main.exe"
def run(*args, code=0):
    p=subprocess.run([str(binary),*map(str,args)],cwd=root,text=True,capture_output=True)
    assert p.returncode==code,(args,p.returncode,p.stderr,p.stdout[:500])
    return p
protocol="examples/cc_cv_rest.mcv"
with tempfile.TemporaryDirectory() as tmp:
    out=pathlib.Path(tmp)
    reports={}
    for name,verdict,code in [("pass","pass",0),("fail","fail",1),("insufficient","insufficient",2)]:
        r=run("verify",protocol,f"examples/synthetic_{name}.csv","--report",out/f"{name}.json","--findings",out/f"{name}.csv",code=code)
        j=json.loads(r.stdout); assert j["verdict"]==verdict
        assert j==json.loads((out/f"{name}.json").read_text())
        findings=list(csv.DictReader((out/f"{name}.csv").open()))
        assert len(findings)==len(j["findings"])
        reports[name]=j
        print(f"{name}: exit {code}, {len(findings)} diagnostic(s)")
    assert any(f["line"]==3 and f["code"]=="current_range" for f in reports["fail"]["findings"])
    bdf=json.loads(run("verify",protocol,"examples/synthetic_bdf.csv","--format","bdf").stdout)
    assert bdf["steps"]==reports["pass"]["steps"] and bdf["verdict"]=="pass"
    print("BDF/generic equivalence: pass")
    g=json.loads(run("compile",protocol,"--dot",out/"fsm.dot").stdout)
    assert g["states"][-1]["next"] is None and "s3 -> accept" in (out/"fsm.dot").read_text()
    print("compile and state graph: pass")
    dif=json.loads(run("diff",protocol,protocol).stdout); assert not dif["changed"]
    print("protocol diff: pass")
    batch=json.loads(run("batch",protocol,"examples/synthetic_pass.csv","examples/synthetic_insufficient.csv","examples/synthetic_fail.csv",code=1).stdout)
    assert batch["verdict"]=="fail" and len(batch["reports"])==3
    print("batch aggregation: pass")
    existing=out/"pass.json"; before=existing.read_bytes()
    run("verify",protocol,"examples/synthetic_pass.csv","--report",existing,code=3)
    assert existing.read_bytes()==before
    run("verify",protocol,"examples/synthetic_pass.csv","--format","bad",code=3)
    print("file overwrite protection and invalid options: pass")
    delay=json.loads(run("verify","examples/discharge_delay.mcv","examples/synthetic_delay.csv",code=1).stdout)
    assert [(f["code"],f["line"],f["end_line"]) for f in delay["findings"]]==[("late_cutoff",3,4)]
    print("discharge latency and mA conversion: pass")
