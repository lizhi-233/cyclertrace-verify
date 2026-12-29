# Release checklist · 0.1.2

The [public repository](https://github.com/lizhi-233/cyclertrace-verify) and [hosted CI](https://github.com/lizhi-233/cyclertrace-verify/actions/workflows/ci.yml) are live. The GitHub Pages branch contains the single tested HTML artifact. Rebuild and refresh it after browser changes. See [evidence](evidence.md) for test provenance.

## Before publication

1. Confirm contest enrollment and eligibility with the organizer. Check the [nine requirements](contest.md), authorship, source rights and the license with the owner.
2. Confirm the authorized account with `moon login` and `moon view --my`. The selected name is `lizhi-233/cyclertrace_verify`. On Dec 29 the public profile request returned 404 and the local dry run required login. Neither proves ownership or name availability. If the account differs, update moon.mod, imports and guides, run `moon info`, then repeat all checks.
3. Run the [clean verification commands](validation.md), `moon package --list` and `python3 scripts/smoke_consumer.py`. The script extracts the ZIP and runs an independent module in moon.work. Windows without MSVC can use `--wasm-only`. Inspect the archive and dependency notices. Keep credentials outside the project.
4. Run `moon publish --dry-run` while authenticated. Resolve all registry errors. Obtain explicit owner approval for the exact public name, version and source before a real release. There is no automatic registry publication.

## After an approved release only

Confirm `moon view lizhi-233/cyclertrace_verify --versions`. Run `python3 scripts/smoke_consumer.py --registry`. This creates a fresh consumer outside the local workspace, runs `moon add lizhi-233/cyclertrace_verify@0.1.2`, checks the manifest and calls the API on native and Wasm-GC. Both should print pass. Archive the registry link, resolved version, commands, output and source SHA. Update README and contest evidence only after verification.

[Moon CLI reference](https://docs.moonbitlang.com/en/latest/toolchain/moon/commands.html)
