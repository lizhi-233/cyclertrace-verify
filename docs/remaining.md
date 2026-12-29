# Remaining / acceptance gate

## P0 — implemented and locally tested
- DSL/parser, bounded finite state compiler, generic/BDF CSV models, ordered alignment, range/duration/cutoff rules, pass/fail/insufficient, source locations, CLI, report, tests, examples and documentation.
- Further independent scientific/code review by entrant, exercise on their own known protocol, and ensure full contest charter and deadline before claiming readiness for official acceptance.

## P1 — implemented subset
- Nested bounded loops; positional protocol diff; configurable sampling gap/current/voltage/time errors; batch CLI; tested public BDF ingestion and hypothesis report.
- Not implemented: conditional state jumps/branching, multiple Boolean termination conditions, raw instrument binaries, independent ground-truth validation with a separately recorded experimental protocol. These expose real scientific limits and should not be advertised as done. Add a real protocol/trace pair with permission if available.
- Treat this as a finite trace monitor, not a full runtime-verification logic or controller.

## P2 — implemented subset
- Wasm-GC portable core and offline browser artifact, state graph, measured trace scatter and report download. No server dependency.
- Not done: streaming and performance benchmark on million-row files (bounded 50,000-row stress now exercised), additional material-experiment adapters, native Windows and physical Android verification, formal equivalence checker.

## Competition gate

See [nine requirements](contest.md), [tested source and live demo](evidence.md) and [remaining release steps](release-checklist.md).
