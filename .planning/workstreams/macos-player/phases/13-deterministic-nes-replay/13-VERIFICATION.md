---
phase: 13-deterministic-nes-replay
verified: 2026-12-09T18:42:00Z
status: passed
score: 10/10 must-have truths verified
covered_files:
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-01-PLAN.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-02-PLAN.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-02-SUMMARY.md
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - scripts/check-nesturbator-package.sh
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - tests/installed-consumer/nesturbator-package/session.c
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/product-app-supervisor.m
  - tests/installed-macos-host/replay_evidence.py
  - tests/installed-macos-host/run-native-smoke.sh
  - tests/installed-macos-host/test_replay_app_context.py
  - tests/installed-macos-host/test_replay_evidence.py
covered_digest: "v4:sha256:e05bbf19850f4dc3507eccc3f7fcf5867c3e03e9fadaf09b8c7bd04517e3af76"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: gaps_found
  previous_score: 9/10
  gaps_closed:
    - "Documented checkpoint range: a schema-valid non-3-step definition is now refused with a typed 'scenario-step-count' diagnostic before any package or app launch, and no report is written."
    - "write_replay_report now closes a still-open staging fd and unlinks the .replay-report.* temp file on publication failure (WR-01)."
    - "test_replay_evidence.py runs under the canonical /usr/bin/python3 3.9 route via 'from __future__ import annotations' (56/56)."
  gaps_remaining: []
  regressions: []
---

# Phase 13: Deterministic NES Replay Verification

**Phase Goal:** A maintainer can reproduce one generated NES input scenario on the installed player and independently verify the result from exact public artifacts.

**Verified:** 2026-12-09T18:42:00Z
**Status:** passed
**Re-verification:** Yes — after gap-closure commit `4051d87`.

## Goal Achievement

The previously reported blocker and both warnings are fixed on this tree, and I independently re-ran the affected behavior rather than trusting the SUMMARY claims.

- Two fresh canonical `--replay` runs exited 0, produced schema-2 reports with separate `fixed-guest-replay` consumer and `nes-replay` app proofs, and `compare` returned `status=pass comparison=guest-observations`.
- A 2-checkpoint definition is now refused before launch: the canonical command returned exit 2 with `replay_scenario: status=refused stage=definition` and wrote no report (no scratch, no report file).
- `prepare_replay` refuses any non-3-step definition with `ValueError("scenario-step-count")` before the `release-required` guard; a 3-step definition proceeds to that next guard.
- `validate_definition` still accepts 1–16 steps by design (schema/forward compatibility); the canonical command layer enforces the exact-3 capture contract.
- A forced `os.link` failure in `write_replay_report` left no `.replay-report.*` temp file, confirming WR-01 cleanup.
- The contract suite passes 56/56 under `/usr/bin/python3`, and the docs contract check passes.

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | The canonical macOS check runs the generated NROM scenario through the owned installed test app and collects separate evidence from the exact relocated consumer; the result identifies the installed player build, exact Nesturbator v0.1.20 release and `nesturbator-ntsc-v1`; repeated runs produce the same expected guest outcomes. | ✓ VERIFIED | Two independent canonical `--replay` runs on this tree exited 0 with `status=pass consumer=fixed-guest-replay app=nes-replay checkpoints=3`. Report binds release `v0.1.20`, profile `nesturbator-ntsc-v1`, core build `nesturbator-939bfbed...`, and distinct consumer/app run IDs. |
| 2 | App evidence checks neutral, press and release at fixed guest advances and is emitted only for the verified app instance after playback shuts down. | ✓ VERIFIED | App checkpoints at advances 8/16/24 with masks 0/1/0; artifact binds bundle identity and equal executable SHA-256 before/after; `clean_exit.termination=confirmed` and `supervisor_status=0`. |
| 3 | Every scripted mask is set in the synchronous pre-sample observer and confirmed for that guest advance by the session sample and completed core result. | ✓ VERIFIED | `LFHostSession.m` emits `AdvanceStarted` before reading `_inputButtons`, then `InputSampled`, `CoreAdvanceStarted`, `AdvanceFinished`. Independently re-ran `ctest -R '^host_nes_input$'` on this tree: 1/1 passed. |
| 4 | The tracer preserves both boundary result types in an internal versioned report, with explicit proof status for each. | ✓ VERIFIED | Report `schema_version=2`; consumer `proof=fixed-guest-replay`; app `proof=nes-replay`; `verify --require-fixed-consumer --expect-app-checkpoints 3` exited 0 on the fresh report. |
| 5 | The app checkpoint uses exact bounded guest advance numbers and integer output facts, with duplicate or out-of-order records rejected. | ✓ VERIFIED | `_validate_event_stream`/`_validate_frame_records` enforce ordered event ranks, exact advances, integer RGB/PCM facts, and duplicate/out-of-order rejection; the 56-case contract suite covers these paths. |
| 6 | A maintainer can supply a profile-specific fixture, input and expected-output definition to the canonical command and read the resulting evidence through one versioned format, across the documented checkpoint range. | ✓ VERIFIED | Docs now state the canonical command requires exactly 3 checkpoints and refuses other counts before launch (`docs/native-macos-host.md:282-289`). Probe: 2-step scenario → exit 2, `replay_scenario: status=refused stage=definition`, no report. `prepare_replay` raises typed `scenario-step-count` for 1/2/4/16 and reaches `release-required` for 3. Covered by `test_prepare_replay_requires_exactly_three_checkpoints`. |
| 7 | The same canonical scenario yields equal guest checkpoint observations in two independent runs while the report binds each proof to its own invocation and artifact. | ✓ VERIFIED | Two fresh runs: consumer/app run IDs distinct; scenario digest equal; `replay_evidence.py compare` exited 0 (`status=pass comparison=guest-observations`); app executable SHA stable. |
| 8 | The relocated consumer independently verifies every fixed checkpoint through installed public headers and libraries, with checkout, build and original installation paths denied. | ✓ VERIFIED | Consumer observations match the app and definition. `consumer.isolation` reports checkout/build denied, original stage absent, moved prefix used, replay stage passed. `session.c::run_replay` calls public `lf_set_input`/`lf_advance` and checks pixels, stride/canaries, PCM counts and silence. |
| 9 | An invalid definition, wrong fixture, wrong release, wrong expected output or missing boundary result fails explicitly. | ✓ VERIFIED | Contract suite passes 56/56. Integration route (prior tree, unchanged by the fix) reported `wrong-checkpoint=1 app=skipped`, `app-checkpoint-mismatch=failed`, `invalid=refused`, `failure-bundles=validated`. The fix only adds a guard that fires for non-3 counts; 3-step negative controls are unaffected. |
| 10 | Script indices and masks are exact integers bounded before launch; the supported upper bound succeeds in validation and its first invalid neighbor is refused. | ✓ VERIFIED | `test_scenario_step_count_bounds_are_inclusive` accepts 1 and 16 and refuses 0 and 17; RGB/mask/advance bound tests pass. The report-path exact-3 contract is now enforced at the command layer (truth 6). |

**Score:** 10/10 truths verified (0 present but behavior-unverified)

**Prohibitions:** Both judgment-tier prohibitions verified. The report contains facts and hashes only, with no ROM/PCM/save bytes and generated-only fixture identity. The replay path requires the prebuilt test bundle and does not install over the maintainer's player; the integration route sets `LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1` and the supervisor owns the test app.

### Deferred Items

None.

### Advisory (New Scope, Unevidenced)

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `tests/installed-macos-host/replay_evidence.py` | Versioned scenario, context, report and comparison contract | ✓ VERIFIED | `prepare_replay` now refuses non-3-step definitions with typed `scenario-step-count` (lines 1069-1074); `write_replay_report` restores fd/temp cleanup (lines 1136-1189). |
| `scripts/check-macos-player.sh` | Canonical replay entry point | ✓ VERIFIED | Preflight rejects non-3-step definitions after `validate_definition` with `replay_scenario: status=refused stage=definition` (lines 596-610). |
| `scripts/check-nesturbator-package.sh` | Pinned release and relocated consumer verifier | ✓ VERIFIED | Validates release/receipt and isolation, then attaches fixed-guest replay evidence only after the isolated stage passes. |
| `tests/installed-consumer/nesturbator-package/session.c` | Actual public API guest replay and generated NROM oracle | ✓ VERIFIED | Performs bounded advances and validates observed public API output. |
| `src/macos-host/LFHostApplication.m` | Test-app context validation and app replay observations | ✓ VERIFIED | Validates context/profile and ordered session events; publishes complete capture for the accepted 3 checkpoint pairs. |
| `src/macos-host/LFHostSession.m` | Pre-sample observer ordering | ✓ VERIFIED | Emits `AdvanceStarted` before input sampling, then sample/core/finish events. |
| `tests/installed-macos-host/run-native-smoke.sh` | Bounded app launch, identity and cleanup | ✓ VERIFIED | Passes the replay context only to the NES playback test bundle. |
| `tests/installed-macos-host/product-app-supervisor.m` | Exact test process supervision and refusal checks | ✓ VERIFIED | Product-only probes reject test-only replay arguments; supervisor reports termination. |
| `tests/installed-macos-host/CMakeLists.txt` | Canonical replay/context CTest wiring | ✓ VERIFIED | Registers `native_nes_playback`, `native_nes_replay_context_validation`, and `host_nes_input`. |
| `tests/installed-macos-host/check-product-boundary.py` | Product-only rejection of test options | ✓ VERIFIED | `--test-nes-replay` is in the refused-options list. |
| `tests/installed-macos-host/test_replay_app_context.py` | Native context type and bounds control | ✓ VERIFIED | Valid context plus malformed type/version/PCM cases. |
| `tests/installed-macos-host/test_replay_evidence.py` | Report/scenario regression tests and real integration route | ✓ VERIFIED | 56/56 contract tests under `/usr/bin/python3` including exact-3 refusal; `from __future__ import annotations` makes it 3.9-compatible. |
| `docs/native-macos-host.md` | Maintainer command and evidence contract documentation | ✓ VERIFIED | States the canonical command requires exactly 3 checkpoints and refuses other counts before launch; no stale 1–16 range remains. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `scripts/check-macos-player.sh` | `scripts/check-nesturbator-package.sh` | Same validated scenario snapshot, digest and consumer run ID | ✓ WIRED | Canonical replay passes the private context and evidence path, then aggregates the result. |
| `scripts/check-nesturbator-package.sh` | `tests/installed-consumer/nesturbator-package/session.c` | Validated primitive arguments through the isolated moved-prefix stage | ✓ WIRED | Consumer replay output is attached only after release, package and isolation controls pass. |
| `scripts/check-macos-player.sh` | `tests/installed-macos-host/run-native-smoke.sh` | CTest `native_nes_playback` with the app context | ✓ WIRED | The smoke launcher receives `LIBFUTURO_REPLAY_CONTEXT` and launches the test bundle. |
| `tests/installed-macos-host/run-native-smoke.sh` | `src/macos-host/LFHostApplication.m` | Supervised test-bundle launch arguments and private context path | ✓ WIRED | Replay is passed only to the test-built NES playback bundle; the product-only binary rejects the option. |
| `src/macos-host/LFHostApplication.m` | `src/macos-host/LFHostSession.m` | Session observer ordering around sample and advance calls | ✓ WIRED | `AdvanceStarted` precedes the input read; sample/core/finish events follow. |
| `tests/installed-macos-host/replay_evidence.py` | Consumer and app observations | Shared scenario digest plus separate boundary contexts and run IDs | ✓ WIRED | The canonical coordinator validates both actual outputs through the common report contract. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| Scenario file → replay contexts | Bounded advances, masks and fixture-owned expectations | `load_definition` validates; canonical snapshot is re-read and hashed | Yes | ✓ FLOWING |
| Consumer context → consumer observations | Public API input, guest units, pixels and audio | Relocated executable calls `lf_set_input`/`lf_advance` on Nesturbator | Yes | ✓ FLOWING |
| App context → app observations | Sampled input, guest sequence, frame and audio checkpoints | Test app's live `LFHostSession` observer | Yes | ✓ FLOWING |
| Boundary outputs → report outcome | Release/package, scenario/run identity and observed checkpoints | Allowlisted consumer evidence plus supervised CTest output | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Default canonical replay produces a passing two-boundary report | `./scripts/check-macos-player.sh --replay <private>/replay.json` (run twice) | Both exited 0; `replay_report: status=pass ... checkpoints=3`; `verify --require-fixed-consumer` passed | ✓ PASS |
| Repeatability and distinct identities | `replay_evidence.py compare <first> <second>` | `status=pass comparison=guest-observations`; run IDs distinct | ✓ PASS |
| Non-3-step scenario refused before launch | `./scripts/check-macos-player.sh --replay <p> --scenario <2-step>` | exit 2; `replay_scenario: status=refused stage=definition`; no report file | ✓ PASS |
| `prepare_replay` exact-3 guard | direct calls with 1/2/4/16 and 3 steps | 1/2/4/16 → `ValueError: scenario-step-count`; 3 → next guard `release-required` | ✓ PASS |
| Report publication failure cleanup | forced `os.link` `OSError` in `write_replay_report` | raised; output directory left empty (no `.replay-report.*`, no destination) | ✓ PASS |
| Pre-sample ordered input advances | `ctest -R '^host_nes_input$'` | 1/1 passed | ✓ PASS |
| Replay contract suite | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py` | 56 tests, OK | ✓ PASS |
| Docs contract | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

| Probe | Command | Result | Status |
|-------|---------|--------|--------|
| Two-step scenario validation | `validate_definition` on a 2-step definition | Accepted (schema range preserved) | PASS |
| Two-step scenario canonical report | `./scripts/check-macos-player.sh --replay ... --scenario <2-step>` | exit 2; `replay_scenario: status=refused stage=definition`; no report | PASS (fixed) |
| Two-step `prepare_replay` | `prepare_replay(definition=<2-step>)` | `ValueError: scenario-step-count` before release-required | PASS (fixed) |

No `probe-*.sh` script is declared by either plan.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| RPLY-01 | 13-01, 13-02 | Bounded deterministic generated-NROM replay at the installed app and relocated public-consumer boundaries | ✓ SATISFIED | Two independent canonical runs passed with fixed-guest-replay consumer proof, isolated relocation, matching app checkpoints, exact v0.1.20/profile identity and confirmed shutdown; `host_nes_input` 1/1. |
| RPLY-02 | 13-01, 13-02 | Reusable bounded profile-specific scenario input and one versioned evidence format | ✓ SATISFIED | Supplied 3-checkpoint scenarios are accepted and replayed through both boundaries; the exact-3 capture contract is documented and non-3 definitions are refused with a typed diagnostic before launch; the versioned report and comparison suite pass 56/56. |

No Phase 13 requirement is orphaned. Phase 13's documented contract is exactly 3 checkpoints (matching the installed app's capture), which is the accepted scope for this phase; later timing/frame/diagnostic/CI requirements are assigned to Phases 14-15.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `docs/native-macos-host.md` | 246 | Says logs are "capped" at 128 KiB, but oversized logs reject the whole bundle | ℹ️ INFO | Misleading failure-diagnostics wording (IN-01). Non-blocking. |
| `tests/installed-macos-host/replay_evidence.py` | 1647, 1664 | `verify`/`compare` print `schema=1` for a schema-2 report | ℹ️ INFO | Misleading diagnostic (IN-02). Non-blocking. |
| `scripts/check-macos-player.sh` | 759 | Consumer-skip runs emit `replay_capture: status=invalid reason=filenotfounderror` | ℹ️ INFO | Reads as corrupt capture when the app never ran (IN-03). Non-blocking. |

No unreferenced `TBD`/`FIXME`/`XXX` debt markers were found in covered files (the only `XXXXXX` matches are `mktemp` templates). The WR-01, WR-02 and Python 3.9 findings from the previous report are resolved in code.

### Human Verification Required

None. All Phase 13 acceptance behavior is observable through generated-fixture contract, native app and relocated-consumer checks. Physical display output, system window capture, audio audibility and retail-title compatibility remain outside this phase.

### Gaps Summary

No gaps. The documented-range blocker is fixed: the canonical command refuses non-3-step definitions with `replay_scenario: status=refused stage=definition` before any package or app work, and `prepare_replay` independently raises a typed `scenario-step-count` guard. Docs, command, and report layer now agree on exactly 3 checkpoints. WR-01 staging cleanup is restored. The contract suite runs 56/56 under the canonical Python 3.9 route. Two fresh canonical runs produced independently attributed, matching consumer/app checkpoints and compared equal. RPLY-01 and RPLY-02 are satisfied.

---

_Verified: 2026-12-09T18:42:00Z_
_Verifier: Claude (gsd-verifier)_
