# Pivot: MoonCell Verify (working name)

Owner changed scope on 2026-12-29, after three genuine local commits. CSV parser and numeric validation reusable; previous exploratory integration prototype is retained in legacy/ and history, not the contest's claim. No remote actions.

## Comparison (public documentation; not exhaustive)
| Project | Main role | Relation to Verify |
|---|---|---|
| [moonMatlib](https://github.com/ks250206/moonMatlib) | MoonBit materials characterization and quantitative electrochemistry | complement, not duplicate its calculations |
| [Battery Data Steward](https://github.com/shiyunliu-battery/Battery-Data-Steward) | vendor ingestion, provenance and repair policy | accepts standardized input downstream; no competing vendor conversion suite |
| [BDF](https://github.com/battery-data-alliance/battery-data-format) | exchange schema and validation/cleaning | use BDF field definitions; no claim to validate whole BDF standard |
| [BEEP](https://github.com/TRI-AMDD/beep) | structuring, QA, feature generation, prediction and protocol files | different focus: user-declared expected steps matched to actual recording |
| [cellpy](https://cellpy.readthedocs.io/en/v2.3.1/) | cycling analysis | no competing cycle metrics |
| [PyBaMM](https://github.com/pybamm-team/PyBaMM) | physics-model simulation and experiments | monitor measured traces, not simulate cell physics |
| [bmgen](https://github.com/DigiBatt/bmgen) | generate cycler test programs | verification after execution, not program generation |
| [RTAMT](https://github.com/nickovic/rtamt) | general signal-temporal logic monitoring | narrower typed battery step/duration/cutoff model, source rows and BDF input; no claim to invent temporal monitoring |
| [survey of runtime-verification uncertainty](https://doi.org/10.1016/j.cosrev.2023.100594) | theory of incomplete/imprecise traces | motivates explicit unknown verdict, no plagiarism or novel logic claim |

Search scope: owner links; Mooncakes indexed queries; GitHub battery protocol trace verification, experiment state machine, runtime verification, temporal logic, and bmgen. Public hits do not prove absence of another equivalent project. Distinct engineering contribution: executable battery-specific finite protocol specification, deterministic source-linked state compilation, three-valued observation-aware conformance of measured traces with interval bounds, explicit reasons and machine-readable reports. Not certification, not cycler control, no inference about unobserved between-sample behavior.

Engineering references (no copied source): [jeeflow-moon](https://github.com/mldong/jeeflow-moon) separates core/facade/demo and has verification workflows; [BioSeqs](https://github.com/paipai-Studio/BioSeqs) separates source, commands, examples and tests with CI and published API. Replicate engineering practices, not their code or size. The contest-award status is user-provided.

## Direct Mooncakes registry check (Dec 29, 2026 Beijing)

Used installed official `moon search <keyword> --limit 15` (not only web index). All eleven searches returned exit 0; [result IDs and counts](../verification/mooncakes-search.txt) are a filtered execution record. Battery / electrochem confirmed moonMatlib directly overlaps the discarded battery-analysis design. Battery protocol and battery cycler queries returned adjacent projects but none identified as a specialized BDF experiment step/measurement conformance verifier. This is a bounded search (top 15, current index), not proof of absence.

Relevant MoonBit neighboring libraries:
- [MoonProcessLens](https://github.com/xingsiyi/MoonProcessLens) (MIT): general process discovery, weighted alignment and interval performance; don't rebuild business log mining. Verify adds explicit electrochemical measurement inequalities, cutoff witnesses and BDF field mapping; conservative unknown rather than editing traces to minimize distance.
- [MoonTraceAlign](https://github.com/123123213weqw/moon-tracealign) (Apache-2.0): weighted Petri-net alignment, including parallel/retry flows. It computes minimum-cost discrete moves, not the declared measurement uncertainty/timing model here; do not claim superior general alignment.
- [MoonMTL](https://github.com/clbbbb/moon-mtl) (Apache-2.0): past-time logic on Boolean timestamped events; our scope is bounded battery step schedule plus interval-valued A/V/s measurements.
- [LIWENEVAL](https://github.com/wenhuang2333/LIWENEVAL) (GitHub license metadata NOASSERTION; not reused): AI-agent trace logic and MCP checks; its three-valued logic is not an original concept of Verify.
- [MoonCell](https://github.com/icyaaaww/mooncell) (Apache-2.0): spreadsheet formula analysis. Functional domain differs, but name may confuse. **MoonCell Verify remains a working name; CyclerTrace Verify is suggested before publication** (registry cyclertrace query returned no results at check time; no name reservation or guarantee).

Reference/engineering-only licenses, as reported by GitHub repository metadata: jeeflow-moon Apache-2.0, BioSeqs Apache-2.0, moonMatlib MIT, Battery Data Steward MIT, BDF Apache-2.0, BEEP Apache-2.0, cellpy MIT, PyBaMM BSD-3-Clause, bmgen MIT, RTAMT BSD-3-Clause. No external source implementation copied, transplanted or loaded as a runtime dependency. The BDF headers are a data-format contract, not an implementation; only the public measurement reference is consumed by the optional validation script. Upstream data provenance is stated separately.
