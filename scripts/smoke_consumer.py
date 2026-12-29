"""Verify a real external module can consume the locally packaged public API.
No registry write, package registration, or authentication.
"""
import argparse,pathlib,subprocess,tempfile,zipfile,re
parser=argparse.ArgumentParser()
parser.add_argument("--wasm-only",action="store_true",help="Skip native execution on hosts without a supported C compiler")
parser.add_argument("--registry",action="store_true",help="After publication, install the exact version from Mooncakes without a workspace override")
args=parser.parse_args()
ROOT=pathlib.Path(__file__).resolve().parent.parent
manifest=(ROOT/"moon.mod").read_text()
module=re.search(r'^name\s*=\s*"([^"]+)"',manifest,re.M)[1]
version=re.search(r'^version\s*=\s*"([^"]+)"',manifest,re.M)[1]
def run(cmd,cwd):
    p=subprocess.run(cmd,cwd=cwd,capture_output=True,text=True,timeout=120)
    if p.returncode:print(p.stdout,p.stderr);raise SystemExit(p.returncode)
    return p.stdout
with tempfile.TemporaryDirectory() as tmp:
    work=pathlib.Path(tmp)
    run(["moon","package","--list"],ROOT)
    archive=ROOT/"_build/publish"/(module.replace("/","-")+"-"+version+".zip")
    with zipfile.ZipFile(archive) as z:
        names=z.namelist()
        assert "LICENSE" in names and "third_party/MoonBit-core-LICENSE.txt" in names and "third_party/MoonBit-core-NOTICE.txt" in names
        assert "moon.mod" in names and "monitor.mbt" in names
        assert not any(n.startswith(("legacy/","verification/","_build/",".git/","dist/")) for n in names)
        lib=work/"library";z.extractall(lib)
        print("Package archive:",len(names),"entries; source, notices, examples present; historical logs and binary outputs excluded")
    consumer=work/"consumer";consumer.mkdir()
    if not args.registry:
        (work/"moon.work").write_text('members = ["library", "consumer"]\n')
    if args.registry:
        (consumer/"moon.mod").write_text('name = "localcheck/consumer"\nversion = "0.1.0"\npreferred_target = "native"\n')
        run(["moon","add",module+"@"+version], consumer)
        assert module+"@"+version in (consumer/"moon.mod").read_text()
    else:
        (consumer/"moon.mod").write_text('name = "localcheck/consumer"\nversion = "0.1.0"\npreferred_target = "native"\nimport { "'+module+'@'+version+'" }\n')
    (consumer/"moon.pkg").write_text('import { "'+module+'" @verify }\npkgtype(kind: "executable")\n')
    (consumer/"main.mbt").write_text('''fn main {
  let protocol = @verify.compile_protocol("protocol demo\\nmax_gap_s 5\\nstep A\\ncurrent_A 0 2\\nvoltage_V 0 5\\nduration_s 2 2\\nend\\n").unwrap()
  let trace = @verify.import_trace("time_s,step,current_A,voltage_V,event\\n0,A,1,3,start\\n2,A,1,3,end", @verify.Generic).unwrap()
  let report = @verify.verify(protocol, trace)
  println(report.verdict.label())
}
''')
    for target in (("wasm-gc",) if args.wasm_only else ("native","wasm-gc")):
        out=run(["moon","run","--target",target,"."],consumer)
        assert out.strip()=="pass",(target,out)
        print("External module using", "registry" if args.registry else "local archive",target,out.strip())
    # Type-check the extracted module including its native entry point.
    run(["moon","check","--target","native","--deny-warn"],lib)
    print("Extracted package check: pass")
