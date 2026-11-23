# Phase 11 source coverage and validation strategy

All rows describe planned checks. Verification remains pending until the executor saves current evidence.

| Source | Item | Plans | Planned proof |
|---|---|---|---|
| GOAL | Mac user can run installed API 7 player in visible Chrome with local selection, controls and predictable session behavior | 11-01 through 11-04 | Tracer, focused contracts and final native Chrome journey |
| REQ | HOST-12 | 11-01, 11-02, 11-03, 11-04 | Public build, fixed loopback MIME/asset map, labeled file selection, bad file and successful retry, no content transmission or persistence |
| REQ | HOST-13 | 11-01, 11-02, 11-03, 11-04 | Exact public frame and PCM, all specified input, explicit gesture/audio state, pause/hide/stop and clean reopen |
| REQ | ACCESS-01 | 11-02, 11-03, 11-04 | Native names, live status, visible focus, leave playfield, focused key handling/release, measured 320 CSS px and actual 200% browser zoom |
| REQ | VERIFY-07 | 11-01, 11-03, 11-04 | Native arm64 pinned visible Chrome, installed identity, generated oracles, fresh full result with strict evidence binding and rejection controls |
| REQ | VERIFY-08 | 11-04 | Unchanged original API 8 Linux/amd64 all route, eight scenarios and independent expectations, separate row, Firefox stopped |
| REQ | DOC-05 | 11-04 | Reproducible product instructions, exact tuple and separate result scopes, no unsupported claim |
| RESEARCH | Pinned SDK, CMake package identity, one API 7 profile and config, bounded input/frames/audio | 11-01, 11-02 | Installed-prefix build, observed public pipeline and bridge/host checks |
| RESEARCH | Fixed static loopback assets, correct Wasm MIME and CSP, asset and source checks | 11-01, 11-03 | Allowlist checks, current served-byte measurements and report mutation checks |
| RESEARCH | Chrome for Testing 158.0.8127.36 mac-arm64 artifact | 11-03, 11-04 | Fixed URL and SHA-256, verify archive before extraction, native runtime and OS identity |
| RESEARCH | Project fixture and PCM/pixel/switch oracles | 11-01, 11-03 | Use existing generators, digest produced bytes, check each observed oracle through the production journey |
| RESEARCH | Cheap syntax, contract, compile and smoke preflights, snapshot allowlist | 11-01 through 11-04 | Dependency waves, selective commands then full route once, scoped artifact preservation |
| RESEARCH | Artifact and runner identity, cancellation and missing evidence, scope of local versus hosted | 11-03, 11-04 | Strict report gate and final evidence separated by row and environment |
| CONTEXT | Product outside tests; plain HTML, CSS, Canvas, File, Web Audio, C and Node built-ins; minimal local tooling | 11-01, 11-02, 11-03 | Production asset allowlist, linked public target, test hooks live outside the shipped directory |
| CONTEXT | Local native picker, useful refusal and retry, session memory only, standard NTSC player controls, compact readable original UI | 11-01, 11-02, 11-03 | Explicit picker, lightweight layout, exact control map, generated fixtures and real browser observations |
| CONTEXT | Async Wasm readiness, explicit audio gestures and observed state, one owner, stale-work retirement and scoped keys | 11-02, 11-03 | Deterministic lifecycle controls plus native-browser route |
| CONTEXT | Named controls, live status, visible focus, no trap, narrow width/zoom | 11-02, 11-03 | UI contract and CDP browser observation |
| CONTEXT | Actual installed consumer in visible native Chrome, temp profile, loopback MIME, exact evidence and separate regressions | 11-01, 11-03, 11-04 | Full Mac evidence, existing API 8 canonical evidence, strict local/hosted boundary |
| CONTEXT | Firefox attempt already consumed, no API 8 fallback, NES and Playstead stops, external authority, no release | 11-03, 11-04 | Route selection and artifact review preserve accepted stops |
| UI-SPEC | Native controls, layout, colors, typography, copy, states and responsive thresholds | 11-02, 11-03 | Source-level wiring and actual browser layout/keyboard/state proof |

Every in-scope item has a task or verification route. Deferred Firefox work, PAL, storage/saves/snapshots, public hosting, other platform/browser support, hardware, release and physical audio are outside the phase.

## Task and evidence map

| Task | Requirements | Primary fast check | Retained integration proof | Threats |
|---|---|---|---|---|
| 11-01-01 | HOST-12, HOST-13 | JavaScript syntax, CMake configured against relocated API 7 | Scoped tracer with actual fixture Canvas result | T-11-01, T-11-02, T-11-03 |
| 11-01-02 | HOST-12, VERIFY-07 | mac-player-build node:test and shell syntax | mac-player-build isolated public consumer assets | T-11-01, T-11-03 |
| 11-02-01 | HOST-12, HOST-13, ACCESS-01 | mac-player-host node:test | 11-03/04 product browser activation and lifecycle | T-11-04, T-11-05, T-11-06 |
| 11-02-02 | HOST-12, ACCESS-01 | mac-player-host and build node:test | 11-03/04 native product scope and layout | T-11-06 |
| 11-03-01 | HOST-12, HOST-13, ACCESS-01, VERIFY-07 | syntax, fixture emission and exact digests | visible smoke before unfiltered route in 11-04 | T-11-07, T-11-09 |
| 11-03-02 | VERIFY-07 | mac-player-evidence node:test with fail-closed mutations | scoped snapshot smoke, final aggregate in 11-04 | T-11-08, T-11-09 |
| 11-04-01 | DOC-05 | Mac and existing browser docs contracts | documented exact command invocation | T-11-10 |
| 11-04-02 | HOST-12, HOST-13, ACCESS-01, VERIFY-07, VERIFY-08, DOC-05 | focused product, workflow, existing profile and evidence contracts | two separate canonical routes from matching source contents | T-11-10 |

Use Node's built-in test runner and exact project scripts. No user-run verification is planned. The remaining integration work is agent-owned and must retain failed, incomplete, unsupported or stopped statuses where applicable.

## External API coverage: Muhtari 0.10.0 API 7

The installed header is byte-identical to the source header at Muhtari commit
[`d5fd241e3f4d701d73867cc2e465c56a6fe6793d`](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h).
The browser calls LibFuturo's public `lf_*` API; `INTEGRATE` below means the
Muhtari capability is used through LibFuturo's adapter, not called directly by
the browser page.

| capability | decision | reason |
|---|---|---|
| `muhtari_get_versions` | INTEGRATE | The adapter checks the selected API and behavior identity. |
| `muhtari_create` | INTEGRATE | The adapter creates the guest instance. |
| `muhtari_destroy` | INTEGRATE | Stop and cleanup release the guest instance. |
| `muhtari_get_info` | INTEGRATE | The adapter checks the selected profile's video and audio metadata. |
| `muhtari_run_frame` | INTEGRATE | The adapter advances one bounded frame and obtains video and PCM. |
| `muhtari_probe` | OPT-OUT | The player has no separate cartridge metadata view; load owns admission. |
| `muhtari_get_battery` | OPT-OUT | Persistent saves and battery media are outside this player contract. |
| `muhtari_get_hsc_rom` | OPT-OUT | HSC firmware and media are outside the selected profile. |
| `muhtari_load` | INTEGRATE | The adapter admits bounded local NTSC A78 content. |
| `muhtari_power_cycle` | OPT-OUT | Reset uses the console switch; Stop and reopen create a fresh instance. |
| `muhtari_set_input_ex` | INTEGRATE | The adapter sends directions, both buttons, Reset, and Select. |
| `muhtari_set_input` | OPT-OUT | The adapter uses the extended input call as its only input path. |
| `muhtari_get_memory` | OPT-OUT | Raw guest memory and debugger access are outside the player contract. |
| `muhtari_get_counters` | OPT-OUT | Raw guest diagnostic counters are outside the player contract. |
