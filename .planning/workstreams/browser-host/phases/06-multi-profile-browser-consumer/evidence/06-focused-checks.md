# Phase 6 Plan 06-03 focused checks

Plan source: `90cbbd5e2b24123088b6d3dacec2d76272a65934` (corrected task source), based on plan head `7152cbd9cd988378dc048b71e2ba0fa18f628507`. All plan source changes were committed. The source tree reported by each corrected-source browser route is `e3214de6bb4e3211e734362ab2eae44cea0874d6`; the helper labels these as worktree snapshots, not archived-HEAD qualification.

## TDD and focused contracts

| Check | Result | Evidence |
|---|---|---|
| Profile/report negative controls (RED) | Passed RED evidence classifier; expected single-field mutation was rejected | `evidence/06-03-tdd-red/task1-profile-mutations-red.json` and `.tap`; commit `5143c08` |
| Tracer implementation | Committed production-quality test-host/CDP and strict report changes; no production host API added | Commit `5feebc8` |
| Fixture metadata regression (RED/GREEN) | Supported TAP RED evidence rejected the stale expected core revision; corrected expectation passed | `evidence/06-03-tdd-red/task1-fixture-provenance-red.{json,tap}` and `task1-fixture-provenance-green.{json,tap}`; commits `43c182b`, `90cbbd5` |
| Corrected-source exact fast check | `node --test tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` — 197/197 passed | Local command output; source `90cbbd5` |
| Plan fast contract group in each installed route | 295/295 passed in all three route logs | Each route's `compile-route.log`, before build/browser stage |
| Build and relocation in each corrected-source route | Package export, cross-runtime identity, relocated consumer compilation and artifact checks passed | Each route's `compile-route.log` and `consumer-report.json` |

The first fixture-provenance RED capture used Node's default reporter and the classifier rejected its output format (`INVALID_RED`); it was preserved as `task1-fixture-provenance-default-output.log`. The same test was then run with the supported TAP reporter and produced valid RED evidence. The battery diagnostic fixture retained its own source commit `4642ded6d026f456acf798a43efb081b76987018`, digest `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`, manifest path `tests/roms/manifest.txt`, 16,512-byte size and MIT license. Only its expected current core revision was updated to `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`.

## Installed browser route attempts

Each command below was run once with no automatic retry. Route folders and reports are ignored build outputs and remain preserved locally.

| Command | Source snapshot | Result | Preserved report |
|---|---|---|---|
| `bash scripts/check-browser-host-worktree.sh host-tracer` — initial | `eaba05d92e328544d757f4e9d113d0cbca726459`; tree `b611108c4a1ac5c83a89e29a88660d7971f7f32c` | Package build passed; browser did not launch. The run stopped because expected save-fixture core revision was stale (`d58f…`) against package revision `363b2e…`. This was metadata mismatch, not a Chrome failure. | `build/browser-host-worktree/host-tracer-20261112T034238Z-9115/` |
| `bash scripts/check-browser-host-worktree.sh host-tracer` — corrected source, one run | `8df8aaf71713ca9059ec63799473e7bbf983686f`; tree `e3214de6bb4e3211e734362ab2eae44cea0874d6` | Relocated package and identity checks passed. Chrome fetched `/`, `/battery-saves.js`, `/consumer-host.js`, `/consumer.js` and `/consumer.wasm` with hashes matching served artifacts, but did not produce both required identity results within 45 seconds. Browser report has no scenarios, console errors, network errors or protocol errors. | `build/browser-host-worktree/host-tracer-20261112T035048Z-45217/{snapshot.txt,consumer-report.json,browser-report.json,compile-route.log,browser-process.log}` |
| `bash scripts/check-browser-host-worktree.sh host-lifecycle` — one run | `569920268a9febd445b344f801935d55e1c8223c`; same tree `e3214de6bb4e3211e734362ab2eae44cea0874d6` | Build/relocation and 295/295 contracts passed. Chrome again did not produce both required identity results within 45 seconds; lifecycle scenario did not start. | `build/browser-host-worktree/host-lifecycle-20261112T035633Z-52653/{snapshot.txt,consumer-report.json,browser-report.json,compile-route.log,browser-process.log}` |
| `bash scripts/check-browser-host-worktree.sh host-saves` — one run | `d2e1a09a9c5115ec6cb6044188f687e0a81f4f05`; same tree `e3214de6bb4e3211e734362ab2eae44cea0874d6` | Build/relocation and 295/295 contracts passed. Chrome again did not produce both required identity results within 45 seconds; save scenario did not start. | `build/browser-host-worktree/host-saves-20261112T035914Z-27347/{snapshot.txt,consumer-report.json,browser-report.json,compile-route.log,browser-process.log}` |

The three corrected-source consumer reports identify Muhtari 0.12.0/API 8, the exact ordered NTSC and PAL pairs, and the preserved fixture provenance above. Browser reports show expected GET responses and no console/network/protocol errors, but no identity result payload or scenario evidence. Chrome process logs contain only D-Bus environment warnings. The available reports do not establish why the page remained pending, so no unverified code fix or further route attempt was made.

## Scope and remaining checks

- `host-tracer` did not pass; actual PAL browser pixels, cadence, audio, input, transition and zero-storage observations are not established by this plan's browser run.
- The host-lifecycle and host-saves browser scenarios did not begin, so NTSC browser persistence/lifecycle regressions are unverified despite passing contracts and package build checks.
- Hosted CI remains pending because the exact authorized source/ref/workflow map is unavailable. No hosted job was dispatched.
- The final unfiltered canonical route and the old-build save compatibility journey belong to Phase 7 and were not run.
- BUILD-04, HOST-06, HOST-07 and HOST-08 remain pending Phase 6 verifier assessment. No requirements were marked complete.
