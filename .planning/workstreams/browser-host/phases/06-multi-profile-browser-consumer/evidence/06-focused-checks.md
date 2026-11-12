# Phase 6 Plan 06-03 focused checks

Plan source: `90cbbd5e2b24123088b6d3dacec2d76272a65934`, based on plan head `7152cbd9cd988378dc048b71e2ba0fa18f628507`. Plan source, implementation, test harness, diagnostics, and final host fix are committed through `35f67175d564b41317d8e5a32c5e24ebd0376396`.

## Contract and relocated package checks

| Check | Result | Evidence |
|---|---|---|
| Profile/report negative controls (RED) | Passed; single-field mutations are rejected | `evidence/06-03-tdd-red/task1-profile-mutations-red.json` and `.tap`; commit `5143c08` |
| Fixture metadata regression (RED/GREEN) | Stale current-core revision rejected, then corrected; fixture provenance stayed intact | `evidence/06-03-tdd-red/task1-fixture-provenance-{red,green}.{json,tap}`; commits `43c182b`, `90cbbd5` |
| Final fast contract group | 303/303 passed in 13.42 seconds | Each final-source route's `compile-route.log`; command: `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/workflow-contract.test.mjs` |
| Relocated Emscripten package | Build, package export, cross-runtime identity, exact profile-set identity, and external consumer link passed | Each route's `compile-route.log` and `consumer-report.json`; Muhtari 0.12.0/API 8, exact NTSC and PAL profile/configuration pairs |

The first fixture-provenance RED capture used Node's default reporter and the classifier rejected the output format. It remains preserved as `task1-fixture-provenance-default-output.log`; the same test with TAP produced valid RED evidence. The battery fixture retains its separate source commit `4642ded6d026f456acf798a43efb081b76987018`, digest `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`, manifest path, size, and MIT license.

## Focused pinned Chrome routes

Each route uses a fresh helper snapshot and the exact relocated installed consumer. Reports and routes are ignored build outputs retained locally. The worktree helper labels these as focused diagnostic snapshots, not archived-HEAD qualification.

| Scenario | Snapshot / source tree | Result | Preserved report |
|---|---|---|---|
| `host-tracer` | `b59446eea8a4a4254c7fbcaf1d997bcc1ad3694f` / `decdef3ae9af15eb8daed074e52ecc8754e80b81` (based on `381f782`) | **Pass.** Real NTSC→PAL→NTSC selection; full 320×292 PAL pixel oracle; rational timing; PCM counts `[960,962,961,962,961,962]`; input, disabled saves, zero JS/C/IndexedDB media access, attribution, and fresh-content/stale-callback checks all pass. | `build/browser-host-worktree/host-tracer-20261112T050419Z-20768/browser-report.json` |
| `host-lifecycle` | `a3bf0a54f3aad1119b184d9591bcec95dfe288d8` / `65e1e975263fa6d7f9d1adc8e2675dd1aa3b7c04` (final host source `35f6717`) | **Pass.** Existing NTSC stop/restart and stale-callback lifecycle scenario passes. | `build/browser-host-worktree/host-lifecycle-20261112T052945Z-48444/browser-report.json` |
| `host-saves` | `7a3d99673006aea475ef2dba5384e3cd8c9656cc` / same final source tree | **Pass.** Save transaction, exact fresh readback, restore-before-advance, reload continuation, stale-writer conflict, abort rollback, refusals, explicit deletion, and privacy checks pass. | `build/browser-host-worktree/host-saves-20261112T052651Z-31776/browser-report.json` |
| `host-content` (additional focused regression) | `3e98f73204396b9235539e7558f18fe9c82a980d` / same final source tree | **Pass.** Valid load settles before the Start guard; installed consumer, history return, privacy and content scenario pass. No source change was needed for this check. | `build/browser-host-worktree/host-content-20261112T053310Z-67522/browser-report.json` |

The save fix in `35f6717` lets a successful IndexedDB acknowledgment settle across Pause while still rejecting completion from an obsolete store/profile. The `host-saves` route runs on that final host source; its regression and the prior stale-profile test both pass. `host-tracer` predates this save-only host fix; it exercises unchanged PAL/profile/output paths. `host-lifecycle`, `host-saves`, and the additional `host-content` run use the final source tree.

## Earlier attempts and diagnosis

Initial corrected-source routes stopped at pinned Chrome's identity-result gate. Diagnosis and subsequent focused fixes identified the missing exported profile string decoder and corrected browser profile/snapshot expectations. Later, a save route exposed an acknowledgment race: Pause changed the session generation while the native IndexedDB transaction and readback succeeded. The host now binds completion to the same store and identity, so pause does not lose a committed acknowledgment and profile changes still invalidate stale work. The selection helper waits for `last_selection === "loaded" && !file_read_pending`; visible/enabled/in-viewport Start checks remain additional guards.

The original failed reports remain available at the paths recorded in the earlier execution snapshot, but they are superseded by the diagnosed fixes and passing reports above. No automatic retry was used; each new attempt followed a relevant fix or added focused coverage.

## Scope and remaining checks

- Phase 6 focused profile/output and current-source NTSC lifecycle/save checks pass locally on the pinned Chrome Linux/amd64 route.
- Hosted CI remains pending because no authorized exact tested-source/ref/workflow mapping exists; no hosted job was dispatched.
- The final unfiltered canonical route, old-build v0.11.1 save refusal/preservation journey, and aligned user guidance belong to Phase 7 and remain unrun.
- No user-run UAT is needed for these agent-verifiable behaviors. Browser and storage evidence covers the stated orderly same-origin route only; it does not establish power-loss recovery, eviction resistance, private-mode retention, another browser, or hardware behavior.
