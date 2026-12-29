import {readFileSync} from "node:fs";
const wasm = readFileSync("_build/wasm-gc/release/build/web/web.wasm");
const {instance} = await WebAssembly.instantiate(wasm, {}, {
  builtins: ["js-string"], importedStringConstants: "strings"
});
const protocol = readFileSync("examples/landt_observation_hypothesis.mcv", "utf8");
const input = readFileSync(process.argv[2], "utf8");
const data = JSON.parse(instance.exports.verify_text(protocol, input, 1, 0));
if (data.error) throw new Error(data.error);
console.log(JSON.stringify(data.report));
