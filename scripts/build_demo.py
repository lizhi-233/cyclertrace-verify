"""Build the offline HTML from the MoonBit Wasm-GC artifact. No remote resources."""
import base64,json,pathlib,html
root=pathlib.Path(__file__).resolve().parent.parent
wasm=root/"_build/wasm-gc/release/build/web/web.wasm"
template=(root/"web/demo.template.html").read_text(encoding="utf-8")
examples={k:(root/"examples"/name).read_text(encoding="utf-8") for k,name in {
 "protocol":"cc_cv_rest.mcv","discharge":"discharge_delay.mcv","delay":"synthetic_delay.csv","pass":"synthetic_pass.csv","fail":"synthetic_fail.csv","insufficient":"synthetic_insufficient.csv","bdf":"synthetic_bdf.csv"}.items()}
payload=json.dumps(examples,ensure_ascii=False).replace("<","\\u003c")
out=root/"dist/cyclertrace-verify.html";out.parent.mkdir(exist_ok=True)
notices=html.escape((root/"LICENSE").read_text(encoding="utf-8")+"\n\nMoonBit core license:\n"+(root/"third_party/MoonBit-core-LICENSE.txt").read_text(encoding="utf-8")+"\n\n"+(root/"third_party/MoonBit-core-NOTICE.txt").read_text(encoding="utf-8"))
out.write_text(template.replace("__NOTICES__",notices).replace("__WASM_BASE64__",base64.b64encode(wasm.read_bytes()).decode()).replace("__EXAMPLES_JSON__",payload), encoding="utf-8")
print(out)
