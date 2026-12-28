import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const read=p=>readFileSync(p,'utf8');
const {instance}=await WebAssembly.instantiate(readFileSync('_build/wasm-gc/release/build/web/web.wasm'),{}, {builtins:['js-string'],importedStringConstants:'strings'});
for(const [name,verdict,bdf] of [['pass','pass',0],['fail','fail',0],['insufficient','insufficient',0],['bdf','pass',1]]){
 const r=JSON.parse(instance.exports.verify_text(read('examples/cc_cv_rest.mcv'),read('examples/synthetic_'+name+'.csv'),bdf,0));
 assert.equal(r.report.verdict,verdict);
 assert(r.plot.length>0);
 console.log('Wasm-GC',name,verdict);
}
