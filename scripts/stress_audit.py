"""Bounded-input and resource regression checks; all traces synthetic.
No network, no real experiments. Limits are enforced by CLI/core, not tests alone.
"""
import json,pathlib,subprocess,tempfile,time,sys
try:
    import resource
except ImportError:
    resource=None
ROOT=pathlib.Path(__file__).resolve().parent.parent
exe=ROOT/"_build/native/release/build/cmd/main/main.exe"
with tempfile.TemporaryDirectory() as tmp:
    d=pathlib.Path(tmp)
    p=d/"protocol.mcv"; p.write_text("protocol stress\nmax_gap_s 1\nstep A\ncurrent_A 0 2\nvoltage_V 0 5\nduration_s 0 100000\nend\n")
    header="time_s,step,current_A,voltage_V,event,record_index\n"
    def data(n,invalid=False):
        return header+"".join(f"{k},A,{3 if invalid else 1},{6 if invalid else 3},{'start' if k==0 else 'end' if k==n-1 else 'sample'},{k+1}\n" for k in range(n))
    def check(name,data,code,records=None,findings=None,batch=0):
        f=d/"trace.csv";f.write_text(data)
        rss=d/"rss.txt"
        command=[str(exe),"verify" if not batch else "batch",str(p),*[str(f)]*(batch or 1)]
        if pathlib.Path("/usr/bin/time").exists():command=["/usr/bin/time","-f","%M","-o",str(rss),*command]
        start=time.monotonic();ps=subprocess.run(command,capture_output=True,timeout=60)
        seconds=time.monotonic()-start
        assert ps.returncode==code,(name,ps.returncode,ps.stderr[:300])
        if records is not None:
            j=json.loads(ps.stdout);assert j["records"]==records
            if findings is not None:assert len(j["findings"])==findings
        peak = rss.read_text().strip() if rss.exists() else (f"{resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss} (cumulative child peak)" if resource and sys.platform=="linux" else "not measured")
        print(f"{name}: exit={code}, bytes_in={len(data.encode())}, bytes_out={len(ps.stdout)}, time={seconds:.3f}s, peak_RSS_KiB={peak}")
    check("50k complete valid rows",data(50000),0,50000,0)
    check("50k rows each with two definite violations",data(50000,True),1,50000,100000)
    check("50,001 rows rejected",data(50001),3)
    check("8 MiB plus one byte rejected","x"*(8*1024*1024+1),3)
    check("129 columns rejected",",".join("c"+str(i) for i in range(129)),3)
    check("unclosed quoted row preserved as incomplete",header+'0,A,1,3,sample,1\n"broken',2,2)
    check("batch combined rows rejected",data(26000),3,batch=2)
    check("batch trace count rejected",data(2),3,batch=17)
    # No FIFO/device read; malformed/oversize command errors.
    for label,src in [("oversize protocol","x"*(256*1024+1)),
                      ("excess repeat","protocol stress\nmax_gap_s 1\nrepeat 10000\nstep A\ncurrent_A 0 2\nvoltage_V 0 5\nduration_s 0 3\nend\nstep B\ncurrent_A 0 2\nvoltage_V 0 5\nduration_s 0 3\nend\nendrepeat\n")]:
        p.write_text(src);r=subprocess.run([exe,"compile",p],capture_output=True,timeout=10)
        assert r.returncode==3,(label,r.returncode); print(label+": exit=3")
    r=subprocess.run([exe,"compile",d],capture_output=True,timeout=10)
    assert r.returncode==3;print("directory rejected: exit=3")
