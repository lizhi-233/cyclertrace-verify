# Pivot: MoonCell Verify (working name)

Owner changed scope on 2026-12-29, after three genuine local commits. CSV parser and numeric validation reusable; previous exploratory integration prototype is retained in legacy/ and history, not the contest's claim. This section describes the original local pivot.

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


## v0.1.1 independent second registry check

Observed on Dec 29 Beijing in [captured registry output](../verification/v0.1.1-registry.txt):

| Exact module and observed version | Implemented capability confirmed in public docs | Distinction / overlap |
|---|---|---|
| [ks250206/moonMatlib 0.4.0](https://mooncakes.io/docs/ks250206/moonMatlib) | materials numerical analysis, electrochemistry and plotting | no new claim about battery metrics; downstream protocol evidence rather than derived quantities |
| [xingsiyi/processlens 0.3.0](https://mooncakes.io/docs/xingsiyi/processlens) | process maps, event-log alignment, Petri nets, declarative policies | overlap in trace conformance and explanations; our specific A/V/s interval predicates and cutoff latency on sampled BDF steps |
| [123123213weqw/moon_tracealign 0.1.0](https://mooncakes.io/docs/123123213weqw/moon_tracealign) | discrete Petri-net edit-cost optimal alignment with replayable witness | ours intentionally does not repair log or assign a minimum edit cost; finite ordered state identities and physical range evidence |
| [clbbbb/moon-mtl 0.1.1](https://mooncakes.io/docs/clbbbb/moon-mtl) | bounded past metric temporal logic, Boolean events, witnesses, independent reference | overlapping runtime verification methods; our typed battery protocol/CSV, interval measurement bounds, terminal cutoff semantics and trace rows, not a general MTL implementation |
| [icyaaaww/mooncell 0.1.0](https://mooncakes.io/docs/icyaaaww/mooncell) | spreadsheet formula anomaly detection and before/after comparison | unrelated subject but clear brand collision; avoid MoonCell name at public stage |

On 2026-12-29 a fresh moon search for cyclertrace returned no match. Searches for electrochemistry, processlens and csv still surfaced moonMatlib 0.4.0, processlens 0.3.0 and [justjavac/csv 0.1.0](https://mooncakes.io/docs/justjavac/csv) respectively. CSV decoding is a shared prerequisite. A concrete distinguishing test is the delayed discharge fixture. Both readings are within the allowed voltage range and the step ID is correct, yet the cutoff witness and subsequent row establish a delay violation. This is a comparison of advertised capabilities, not an exhaustive absence claim or a benchmark. The candidate namespace is lizhi-233/cyclertrace_verify pending owner verification.

License metadata refreshed from [upstream repos](../verification/v0.1.1-reference-licenses.txt). cellpy's correct primary repository is [jepegit/cellpy](https://github.com/jepegit/cellpy); [maintainer documentation](https://cellpy.readthedocs.io/en/v1.x/) confirms MIT, as does [verified PyPI metadata](https://pypi.org/project/cellpy/).
