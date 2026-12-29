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
const discharge=read('examples/discharge_delay.mcv');
const delay=read('examples/synthetic_delay.csv');
function checkDischarge(csv) {
 return JSON.parse(instance.exports.verify_text(discharge,csv,0,0)).report;
}
const late=checkDischarge(delay);
assert.equal(late.verdict,'fail');
assert.deepEqual(late.findings.map(f=>[f.code,f.line,f.end_line]),[['late_cutoff',3,4]]);
assert.equal(checkDischarge(delay.replace('2.98','3.05')).verdict,'pass');
assert.equal(checkDischarge(delay.replace('2.95','3.00').replace('2.98','3.05')).verdict,'insufficient');
console.log('Wasm-GC discharge: delayed exit, timely exit, uncertain threshold verified');
