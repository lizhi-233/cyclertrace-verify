# Contributing (candidate, local-only until approved)

Use the issue tracker after repository publication is approved. Describe reproducible observed behavior, expected behavior, minimal redacted input, units, and whether data are synthetic or published; never upload private cell data without permission. Do not backdate commits or create fabricated historical issues. Keep changes small and honest.

Run moon fmt, moon check --target native --deny-warn, moon test --target native --deny-warn and the CLI/Wasm smoke scripts. Add regression tests for each changed predicate or parser case. Review uncertainty/units with an electrochemist. No proof by interpolating missing data; mark unknown explicitly. Cite licensed external formats or reference data. Contributors should disclose relevant AI assistance and be able to explain all code they submit.

Configuration for GitHub Actions is provided but has not run on a public repository. No publishing workflow, API token, or remote repository is configured.
