# Release and acceptance checklist

## What is real now
- Complete local source and Git history. v0.1.0 was already delivered privately; v0.1.1 is the next milestone. An immutable bundle/archive and test logs can be restored and compared to the release HEAD.
- Core package is callable independently (native and Wasm-GC) via public API; CLI and web adapter separate. .moonignore excludes historical/legacy material from registry ZIP while remaining in source repo. The local package command performs no publication.
- No repository originally connected. Public repository approval is distinct from credentials, actual registry ownership, registration, or submission. Do not claim hosted CI passed until the real GitHub run completes.

## Final namespace and distribution
Recommended display name: CyclerTrace Verify. Proposed repository slug: cyclertrace-verify. Module: authorized Mooncakes username/cyclertrace_verify (or other allowed name confirmed by owner), not provisional mooncell/verify. Confirm username and module availability, update manifest/imports/docs, regenerate moon info, test external consumer, run moon package --list and verify source/notice entries; set repository URL only when real URL known. Local package was verified with the temporary namespace; mooncakes publication and remote installation cannot be claimed yet. Official instructions: https://docs.moonbitlang.com/en/stable/toolchain/moon/package-manage-tour.html and https://docs.moonbitlang.com/en/stable/toolchain/moon/module.html.

GitHub publication plan (only with owner authority and verified account):
1. Restore the bundle; inspect and scan all reachable history; confirm license and review personal info. Create an empty public repository under the verified user, no auto-generated README or license that would disturb the history.
2. Set remote only to the real repository, push existing main history unchanged and observe hosted Actions. Never fabricate old timestamps or pretend local work was public.
3. Start real public development upon approval, not manufactured activity: owner reproducibly identifies a new real or synthetic coverage edge case, writes expected result, adds test, fixes any actual defect; optional properly authorized real experimental protocol/run pair and unit/sign validation. Use issue/PR only for actually performed work and let real CI validate it.
4. Once actual owner namespace is settled and package release separately approved, publish the locally tested package. Verify via new external project using registry dependency. No publication before explicit approval.

## What the organizer requires before acceptance (not completed just by code)
- Official group notice: actual current registration and final acceptance dates; clarify whether developing locally before public upload meets the current period requirements, and whether one project is acceptable.
- Match GitHub ID/WeChat group nickname, register and sign into MoonBit365 with correct account. Confirm actual eligibility.
- Participant personally writes one-page Markdown proposal following official §5.1. No generated proposal, sample wording or filled personalized outline here. Official required fields are project name/introduction, direction and generality, at least three complete intended scenarios, proposed core features, originality/reference/port status, and upstream sources/licenses if applicable; read official text for precise instructions.
- Proof materials: repository link and actual commit history, visible hosted CI check/build/test workflow, registry module link, README setup and use, runnable sample, offline demonstration, test/quality logs, license and references, real AI disclosure and self-explanation. Include remaining limitations; no experimental/safety claim without independent data.
- Initial MoonBit365 support ¥300 equivalent token; final ¥500 cash is conditional on official acceptance; no guarantee. See docs/contest.md.

## Local restore procedure
Unzip the delivered archive; from extracted directory:
```sh
git bundle verify path/to/mooncell.bundle # inside a repository; alternatively clone first
git clone path/to/mooncell.bundle restored
cd restored
git fsck --full
git log --oneline
moon fmt --check
moon check --target native --deny-warn
moon test --target native --deny-warn
moon test --target wasm-gc --deny-warn
moon build --target native --release
python scripts/smoke_cli.py
python scripts/audit_oracle.py
moon build --target wasm-gc --release web
python scripts/build_demo.py
```
Package artifact built locally using moon package, no registration. On Windows use python or py -3 instead of python3 and a modern CLI. Actual toolchain installation, restored clone and tests are recorded in private release evidence. A public push or release is verifiable separately; do not substitute source ZIP web upload for the Git history.
