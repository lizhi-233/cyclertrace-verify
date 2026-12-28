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
- Not done: streaming and performance benchmark on million-row files (bounded 50,000-row stress now exercised), additional material-experiment adapters, real Windows/Android-device verification, formal equivalence checker.

## Competition gate (owner confirmation needed)
- Confirm exact December registration/acceptance deadline, whether the organizer accepts local development followed by public history and what package/repository publication is required; official public page and the retrieved Feishu charter defer December dates to notices. The charter requires Mooncakes publication and a personally written proposal; clarify the single-project wording too. The current local commits reflect actual progression, not proof of public continuous development.
- User to understand and explain state compiler, source alignment, uncertainty semantics; choose final repository/package name, identity and license. Ensure own GitHub ID matches group nickname and MoonBit365 login.
- Only upon explicit approval: create public repository, publish package as explicitly required by the charter, formally register and submit. No remote Git, no fabricated commits/PRs/issues, no publishing or fees performed.


v0.1.1: repeated official §5–9 check, local privacy/license scan and fresh restore; see release checklist. Owner approved conditional GitHub source/history publication after quality and privacy checks, not Mooncakes or formal submission. Actual public repo/account/hosted CI is a separate verified step. The identity/name in the local manifest remains provisional.
