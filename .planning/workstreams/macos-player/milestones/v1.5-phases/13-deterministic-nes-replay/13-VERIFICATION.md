---
phase: 13-deterministic-nes-replay
verified: 2026-12-10T01:48:06Z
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
covered_digest: "v4:sha256:1d62318280e6602ebd31352b14d2e6b1498112dbd97c8038aa1fd966e1ac5231"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 10/10
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 13: Deterministic NES Replay Verification

**Phase Goal:** A maintainer can reproduce one generated NES input scenario on the installed player and independently verify the result from exact public artifacts.

**Verified:** 2026-12-10T01:48:06Z
**Status:** passed
**Re-verification:** Yes — triggered by Phase 15 source changes to shared files, not by a prior gap (the prior pass was `passed` with no gaps).

## Re-verification scope: Phase 15 shared-file changes

The stale trigger was Phase 15 touching five files also covered by Phase 13:
`src/macos-host/LFHostApplication.m`, `src/macos-host/LFHostSession.m`,
`tests/installed-macos-host/CMakeLists.txt`, `docs/native-macos-host.md`, and
`scripts/check-macos-player.sh`. I diffed each against the Phase 13 close commit
(`4051d87`) and confirmed the changes are diagnostics-scoped and behavior-neutral
for replay:

- `CMakeLists.txt`: additive only — adds `LF_HOST_DIAGNOSTICS=1` to the test/product
  compile definitions, a `host_diagnostics` target, ImageIO linkage, and
  `diagnostics_evidence_contract`/`host_diagnostics`/`native_diagnostics` tests.
  The `native_nes_playback` registration (`TIMEOUT 180`, `RESOURCE_LOCK native_app`,
  no `PASS_REGULAR_EXPRESSION`) is unchanged.
- `LFHostSession.m`: the `LF_HOST_SESSION_OBSERVE` macro now optionally delivers a
  diagnostics observer before the test observer when `LF_HOST_DIAGNOSTICS` is also
  defined. During replay the diagnostics observer is nil, so the test observer receives
  the identical `AdvanceStarted → InputSampled → CoreAdvanceStarted → AdvanceFinished`
  sequence; the `AdvanceFinished` path is centralized through the same macro with no
  ordering change. Re-confirmed by the native `host_nes_input` test below.
- `LFHostApplication.m`: adds the production diagnostics seam/writer and observers. The
  replay observer block (mask selection from the scheduled step, expected-buttons checks,
  event-stage ordering, frame-sequence check) is intact at the same logic locations.
- `docs/native-macos-host.md` and `scripts/check-macos-player.sh`: additive "Local
  diagnostics" documentation and its doc-contract assertions; no replay command/text
  changed.

The strongest evidence is behavioral: two fresh canonical `--replay` runs on this exact
tree passed end to end with matching guest checkpoints, so the shared changes did not
alter replay behavior.

## Goal Achievement

I independently re-ran the affected behavior on the current tree rather than trusting
the prior SUMMARY/VERIFICATION claims.

- Two fresh canonical `--replay` runs exited 0, produced schema-2 reports with separate
  `fixed-guest-replay` consumer and `nes-replay` app proofs, both observing checkpoints
  8/16/24, and `compare` returned `status=pass comparison=guest-observations`.
- `verify --require-fixed-consumer --expect-app-checkpoints 3` exited 0 on the fresh report.
- The contract suite passes 56/56 under `/usr/bin/python3`, and the docs contract passes.
- `host_nes_input` (rebuilt from current `LFHostSession.m`) passes 1/1, preserving the
  pre-sample ordered input contract.
- No unreferenced debt markers were found in covered files.

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | The canonical macOS check runs the generated NROM scenario through the owned installed test app and collects separate evidence from the exact relocated consumer; the result identifies the installed player build, exact Nesturbator v0.1.20 release and `nesturbator-ntsc-v1`; repeated runs produce the same expected guest outcomes. | ✓ VERIFIED | Two independent canonical `--replay` runs on this tree exited 0 with `status=pass consumer=fixed-guest-replay app=nes-replay checkpoints=3 scenario=nes-generated-nrom-a-button`. Report binds release `v0.1.20`, profile `nesturbator-ntsc-v1`, core build `nesturbator-939bfbed...`, and distinct consumer/app run IDs. |
| 2 | App evidence checks neutral, press and release at fixed guest advances and is emitted only for the verified app instance after playback shuts down. | ✓ VERIFIED | App checkpoints at advances 8/16/24 with masks 0/1/0; artifact binds bundle identity and equal executable SHA-256 before/after; `clean_exit.termination=confirmed` and `supervisor_status=0` (fresh canonical run). |
| 3 | Every scripted mask is set in the synchronous pre-sample observer and confirmed for that guest advance by the session sample and completed core result. | ✓ VERIFIED | `LFHostSession.m` emits `AdvanceStarted` before reading `_inputButtons`, then `InputSampled`, `CoreAdvanceStarted`, `AdvanceFinished` (lines 955-984, 1183); the dual-observer macro preserves this order when the diagnostics observer is nil. Rebuilt and re-ran `ctest -R '^host_nes_input$'`: 1/1 passed. |
| 4 | The tracer preserves both boundary result types in an internal versioned report, with explicit proof status for each. | ✓ VERIFIED | Report `schema_version=2`; consumer `proof=fixed-guest-replay`; app `proof=nes-replay`; `verify --require-fixed-consumer --expect-app-checkpoints 3` exited 0 on the fresh report. |
| 5 | The app checkpoint uses exact bounded guest advance numbers and integer output facts, with duplicate or out-of-order records rejected. | ✓ VERIFIED | `_validate_event_stream`/`_validate_frame_records` enforce ordered event ranks, exact advances, integer RGB/PCM facts, and duplicate/out-of-order rejection; the 56-case contract suite covers these paths. |
| 6 | A maintainer can supply a profile-specific fixture, input and expected-output definition to the canonical command and read the resulting evidence through one versioned format, across the documented checkpoint range. | ✓ VERIFIED | Docs state the canonical command requires exactly 3 checkpoints and refuses other counts before launch (`docs/native-macos-host.md`); `scripts/check-macos-player.sh` refuses non-3 steps with `replay_scenario: status=refused stage=definition`. `prepare_replay` raises typed `scenario-step-count` for non-3 counts; covered by `test_prepare_replay_requires_exactly_three_checkpoints`. |
| 7 | The same canonical scenario yields equal guest checkpoint observations in two independent runs while the report binds each proof to its own invocation and artifact. | ✓ VERIFIED | Two fresh runs in separate report directories: consumer/app run IDs distinct; scenario digest equal; `replay_evidence.py compare` exited 0 (`status=pass comparison=guest-observations`); app executable SHA stable. |
| 8 | The relocated consumer independently verifies every fixed checkpoint through installed public headers and libraries, with checkout, build and original installation paths denied. | ✓ VERIFIED | Consumer observations match the app and definition. `consumer.isolation` reports checkout/build denied, original stage absent, moved prefix used, replay stage passed. `session.c::run_replay` calls public `lf_set_input`/`lf_advance` and checks pixels, stride/canaries, PCM counts and silence. |
| 9 | An invalid definition, wrong fixture, wrong release, wrong expected output or missing boundary result fails explicitly. | ✓ VERIFIED | Contract suite passes 56/56, including the real wrong-RGB control (`wrong-checkpoint=1 app=skipped app-checkpoint-mismatch=failed`), invalid refusal, and failure-bundle validation. The exact-3 guard fires before launch for non-3 counts. |
| 10 | Script indices and masks are exact integers bounded before launch; the supported upper bound succeeds in validation and its first invalid neighbor is refused. | ✓ VERIFIED | `test_scenario_step_count_bounds_are_inclusive` accepts 1 and 16 and refuses 0 and 17; RGB/mask/advance bound tests pass. The report-path exact-3 contract is enforced at the command layer (truth 6). |

**Score:** 10/10 truths verified (0 present but behavior-unverified)

**Prohibitions:** Both judgment-tier prohibitions verified on the current tree. The report contains facts and hashes only, with no ROM/PCM/save bytes and generated-only fixture identity. The replay path requires the prebuilt test bundle and does not install over the maintainer's player; the integration route sets `LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1` and the supervisor owns the test app.

### Deferred Items

None.

### Advisory (New Scope, Unevidenced)

None. (Re-verification ran; no new Step 7 blocker was raised.)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `tests/installed-macos-host/replay_evidence.py` | Versioned scenario, context, report and comparison contract | ✓ VERIFIED | `prepare_replay` refuses non-3-step definitions with typed `scenario-step-count`; `write_replay_report` preserves fd/temp cleanup. 56/56 tests. |
| `scripts/check-macos-player.sh` | Canonical replay entry point | ✓ VERIFIED | Preflight rejects non-3-step definitions after `validate_definition` with `replay_scenario: status=refused stage=definition`; docs contract passes. |
| `scripts/check-nesturbator-package.sh` | Pinned release and relocated consumer verifier | ✓ VERIFIED | Validates release/receipt and isolation, then attaches fixed-guest replay evidence only after the isolated stage passes. |
| `tests/installed-consumer/nesturbator-package/session.c` | Actual public API guest replay and generated NROM oracle | ✓ VERIFIED | Performs bounded advances and validates observed public API output. |
| `src/macos-host/LFHostApplication.m` | Test-app context validation and app replay observations | ✓ VERIFIED | Replay observer still validates context/profile and ordered session events; publishes complete capture for the accepted 3 checkpoint pairs. Phase 15 diagnostics additions are guarded under test/diagnostics macros and do not alter the replay block. |
| `src/macos-host/LFHostSession.m` | Pre-sample observer ordering | ✓ VERIFIED | `AdvanceStarted` precedes input sampling, then sample/core/finish. Dual-observer macro is a no-op when the diagnostics observer is nil; `host_nes_input` 1/1. |
| `tests/installed-macos-host/run-native-smoke.sh` | Bounded app launch, identity and cleanup | ✓ VERIFIED | Passes the replay context only to the NES playback test bundle. |
| `tests/installed-macos-host/product-app-supervisor.m` | Exact test process supervision and refusal checks | ✓ VERIFIED | Product-only probes reject test-only replay arguments; supervisor reports termination. |
| `tests/installed-macos-host/CMakeLists.txt` | Canonical replay/context CTest wiring | ✓ VERIFIED | Registers `native_nes_playback`, `native_nes_replay_context_validation`, and `host_nes_input`; Phase 15 additions are additive diagnostics tests/defines. |
| `tests/installed-macos-host/check-product-boundary.py` | Product-only rejection of test options | ✓ VERIFIED | `--test-nes-replay` remains in the refused-options list (line 44). |
| `tests/installed-macos-host/test_replay_app_context.py` | Native context type and bounds control | ✓ VERIFIED | Valid context plus malformed type/version/PCM cases; CTest passed. |
| `tests/installed-macos-host/test_replay_evidence.py` | Report/scenario regression tests and real integration route | ✓ VERIFIED | 56/56 contract tests under `/usr/bin/python3`, including exact-3 refusal; 3.9-compatible. |
| `docs/native-macos-host.md` | Maintainer command and evidence contract documentation | ✓ VERIFIED | States the canonical command requires exactly 3 checkpoints and refuses other counts before launch; no stale 1–16 range remains. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `scripts/check-macos-player.sh` | `scripts/check-nesturbator-package.sh` | Same validated scenario snapshot, digest and consumer run ID | ✓ WIRED | Canonical replay passes the private context and evidence path, then aggregates the result. |
| `scripts/check-nesturbator-package.sh` | `tests/installed-consumer/nesturbator-package/session.c` | Validated primitive arguments through the isolated moved-prefix stage | ✓ WIRED | Consumer replay output is attached only after release, package and isolation controls pass. |
| `scripts/check-macos-player.sh` | `tests/installed-macos-host/run-native-smoke.sh` | CTest `native_nes_playback` with the app context | ✓ WIRED | The smoke launcher receives `LIBFUTURO_REPLAY_CONTEXT` and launches the test bundle. |
| `tests/installed-macos-host/run-native-smoke.sh` | `src/macos-host/LFHostApplication.m` | Supervised test-bundle launch arguments and private context path | ✓ WIRED | Replay is passed only to the test-built NES playback bundle; the product-only binary rejects the option. |
| `src/macos-host/LFHostApplication.m` | `src/macos-host/LFHostSession.m` | Session observer ordering around sample and advance calls | ✓ WIRED | `AdvanceStarted` precedes the input read; sample/core/finish events follow; verified by `host_nes_input` and the live replay run. |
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
| Default canonical replay produces a passing two-boundary report | `./scripts/check-macos-player.sh --replay <dir>/replay.json` (two fresh dirs) | Both exited 0; `status=pass consumer=fixed-guest-replay app=nes-replay checkpoints=3`; `verify --require-fixed-consumer` passed | ✓ PASS |
| Repeatability and distinct identities | `replay_evidence.py compare <first> <second>` | `status=pass comparison=guest-observations`; run IDs distinct; scenario digest equal | ✓ PASS |
| Report verification | `replay_evidence.py verify <report> --expect-app-checkpoints 3 --require-fixed-consumer` | `status=pass`; exit 0 | ✓ PASS |
| Pre-sample ordered input advances | `ctest -R '^host_nes_input$'` (after rebuilding `host_input_session`) | 1/1 passed | ✓ PASS |
| Replay contract suite | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py` | 56 tests, OK | ✓ PASS |
| Replay context/bounds control | `ctest -R '^native_nes_replay_context_validation$'` | 1/1 passed | ✓ PASS |
| Docs contract | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |

### Probe Execution

| Probe | Command | Result | Status |
|-------|---------|--------|--------|
| Two-step scenario canonical report | `./scripts/check-macos-player.sh --replay ... --scenario <2-step>` | exit 2; `replay_scenario: status=refused stage=definition`; no report | PASS (retained) |
| Two-step `prepare_replay` | `prepare_replay(definition=<2-step>)` | `ValueError: scenario-step-count` before release-required | PASS (retained) |
| Native replay context validation | `native_nes_replay_context_validation` CTest | passed | PASS |

No `probe-*.sh` script is declared by either plan.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| `test_replay_evidence.py` | RPLY-01, RPLY-02 | 56 | 0 | none detected | Value/Behavioral (contract mutations, real integration route) | ✓ PASS |
| `test_replay_app_context.py` | RPLY-01 | active | 0 | none detected | Value (type/version/bounds) | ✓ PASS |
| `LFHostInputTests.m` (`host_nes_input`) | RPLY-01 | 1 CTest | 0 | none detected | Behavioral (ordered event stream, masks, cumulative units) | ✓ PASS |

**Disabled tests on requirements:** 0. **Circular patterns detected:** 0. **Insufficient assertions:** 0.

### Decision Coverage

No trackable decisions in CONTEXT.md.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| RPLY-01 | 13-01, 13-02 | Bounded deterministic generated-NROM replay at the installed app and relocated public-consumer boundaries | ✓ SATISFIED | Two independent canonical runs passed with fixed-guest-replay consumer proof, isolated relocation, matching app checkpoints 8/16/24, exact v0.1.20/profile identity and confirmed shutdown; `host_nes_input` 1/1. |
| RPLY-02 | 13-01, 13-02 | Reusable bounded profile-specific scenario input and one versioned evidence format | ✓ SATISFIED | Supplied 3-checkpoint scenarios are accepted and replayed through both boundaries; the exact-3 capture contract is documented and non-3 definitions are refused with a typed diagnostic before launch; the versioned report and comparison suite pass 56/56. |

No Phase 13 requirement is orphaned. Phase 13's documented contract is exactly 3 checkpoints (matching the installed app's capture), which is the accepted scope for this phase; later timing/frame/diagnostic/CI requirements are assigned to Phases 14-15.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `tests/installed-macos-host/replay_evidence.py` | 1647, 1664 | `verify`/`compare` print `schema=1` for a schema-2 report | ℹ️ INFO | Misleading diagnostic (IN-02 carry-forward). Non-blocking. |
| `scripts/check-macos-player.sh` | 788 | Consumer-skip runs emit `replay_capture: status=invalid reason=<error>` | ℹ️ INFO | Reads as corrupt capture when the app never ran (IN-03 carry-forward). Non-blocking; the reason field distinguishes the failure. |

The prior IN-01 "capped" docs wording is no longer present in `docs/native-macos-host.md`. No unreferenced `TBD`/`FIXME`/`XXX` debt markers were found in covered files (the only `XXXXXX` matches are `mktemp` templates). No new Step 7 blocker was raised, so no advisory entry was needed.

### Human Verification Required

None. All Phase 13 acceptance behavior is observable through generated-fixture contract, native app and relocated-consumer checks. This is an infrastructure/tooling phase with no user-facing manual step. Physical display output, system window capture, audio audibility and retail-title compatibility remain outside this phase.

### Gaps Summary

No gaps. The stale trigger was Phase 15's diagnostics-scoped edits to shared files, and independent re-verification shows they are behavior-neutral for replay: the diffs are additive (CMake targets/defines, docs section, doc-contract assertions) plus a dual-observer macro that is a no-op during replay because the diagnostics observer is nil. On this exact tree, two fresh canonical replay runs produced independently attributed, matching consumer/app checkpoint observations and compared equal; the 56-case contract suite, docs contract, native replay-context test, and rebuilt `host_nes_input` all pass. RPLY-01 and RPLY-02 remain satisfied.

---

_Verified: 2026-12-10T01:48:06Z_
_Verifier: Claude (gsd-verifier)_
