"""Reproduce public real-trace ingestion; no experimental protocol ground truth is claimed."""
import hashlib,json,pathlib,subprocess,tempfile,urllib.request,sys
ROOT=pathlib.Path(__file__).resolve().parent.parent
SHA="6b56bfa3dc0daa651f8982414b4146e17b691d42d6cf4b6d33c2b97b8bb96e28"
URL="https://raw.githubusercontent.com/battery-data-alliance/battery-data-format/a0f44b4c8c74dd2debd48f5a3195480d2b400d5d/docs/examples/reference/SINTEF__LiGrR2032__2024-04-30__25degC__Landt.bdf.csv"
binary=ROOT/"_build/native/release/build/cmd/main/main.exe"
wasm="--wasm" in sys.argv
paths=[arg for arg in sys.argv[1:] if arg!="--wasm"]
with tempfile.TemporaryDirectory() as tmp:
    p=pathlib.Path(tmp)/"sintef-landt.bdf.csv"
    data=pathlib.Path(paths[0]).read_bytes() if paths else urllib.request.urlopen(URL,timeout=60).read()
    assert hashlib.sha256(data).hexdigest()==SHA,"dataset checksum mismatch"; p.write_bytes(data)
    if wasm:
        result=subprocess.run(["node","scripts/verify_bdf.mjs",str(p)],cwd=ROOT,text=True,capture_output=True)
    else:
        result=subprocess.run([str(binary),"verify","examples/landt_observation_hypothesis.mcv",str(p),"--format","bdf"],cwd=ROOT,text=True,capture_output=True)
    assert result.returncode==(0 if wasm else 2),(result.returncode,result.stderr)
    j=json.loads(result.stdout); assert j["records"]==25162 and j["observed_segments"]==4
    assert j["verdict"]=="insufficient" and any(f["code"]=="open_end" for f in j["findings"])
    print("Public BDF data SHA-256:",SHA)
    print("Real rows:",j["records"],"segments:",j["observed_segments"],"verdict:",j["verdict"])
    print("Diagnostics:",[(f["code"],f["line"]) for f in j["findings"]])
    print("Hypothesis test only; no independently supplied original protocol.")
