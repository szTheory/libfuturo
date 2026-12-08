---
phase: 13-deterministic-nes-replay
verified: 2026-12-08T17:55:19Z
status: passed
score: 4/4 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-01-PLAN.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-02-PLAN.md
  - .planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-02-SUMMARY.md
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - scripts/check-nesturbator-package.sh
  - src/macos-host/LFHostApplication.m
  - tests/installed-consumer/nesturbator-package/session.c
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/product-app-supervisor.m
  - tests/installed-macos-host/replay_evidence.py
  - tests/installed-macos-host/run-native-smoke.sh
  - tests/installed-macos-host/test_replay_app_context.py
  - tests/installed-macos-host/test_replay_evidence.py
covered_digest: "v4:sha256:8cd79382e8136d3119fa99af98f6365c51d6f1fb01da0b179ed001f020b15760"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 4/4
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 13: Deterministic NES Replay Verification

**Phase Goal:** A maintainer can reproduce one generated NES input scenario on the installed player and independently verify the result from exact public artifacts.

**Verified:** 2026-12-08T17:55:19Z
**Status:** passed
**Refresh:** The only post-verification source change is commit `e8770c9` in `scripts/check-macos-player.sh`. It removes the replay attempt's private scratch directory before returning the existing missing-build preflight error. The updated review and plan summary record a disposable probe reaching this branch and confirming cleanup. Static inspection confirms the cleanup targets the attempt's unique directory and runs before the failure return. No test or native app was rerun for this refresh, as directed. The phase goal and RPLY-01/RPLY-02 acceptance criteria are unchanged.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A bounded, valid scenario can drive deterministic guest advances through the test-built installed app bundle; its result records the pinned profile/build, expected checkpoints, and repeatable outcomes. | ✓ VERIFIED | `replay_evidence.py` bounds and validates scenario files, then emits one canonical snapshot and digest. `LFHostApplication.m` validates the replay context and live profile, sets input before sampling, checks ordered advances and every RGB pixel/audio sample at requested checkpoints, and emits run-attributed observations. The native smoke supervisor binds the test bundle and executable digest and confirms shutdown. The accepted Phase 13 context explicitly selects the exact test-built app bundle and does not require installation into `~/Applications`. Existing phase execution recorded the two-run integration pass. |
| 2 | A fresh relocated consumer uses the pinned public package and independently checks generated fixture input, guest progress, video, and audio facts; checkout/build dependence or mismatched output fails. | ✓ VERIFIED | `session.c::run_replay` creates the project-authored NROM in memory, checks its exact size/digest and live profile, calls public `lf_set_input`/`lf_advance` for each guest unit, checks full visible frames, stride/canaries, sample counts and silence, and emits observations only after `lf_destroy`. `check-nesturbator-package.sh` runs the executable through the isolated moved-prefix stage and adds replay evidence only after the exact package, receipt, release and isolation controls pass. |
| 3 | App evidence is independently attributable to the checked app run and confirms scripted input reached the active session, output matches fixture expectations, and playback closes cleanly. | ✓ VERIFIED | The canonical coordinator derives separate `consumer:` and `app:` run IDs from one validated scenario digest. The app observer checks `AdvanceStarted → InputSampled → CoreAdvanceStarted → AdvanceFinished`, exact sampled masks, frame sequence/generation, full RGB output and PCM silence/counts. Report validation requires the test bundle ID, unchanged executable digest, matching app/run identity, and confirmed supervisor termination. |
| 4 | A caller can supply a profile-specific bounded definition and receive one versioned evidence format; invalid input, identity mismatch, or differing output cannot produce a passing aggregate. | ✓ VERIFIED | `load_definition` accepts only bounded regular files, unique-key JSON and supported fields/profile/fixture; `prepare_replay` and `validate_report` require both independent boundaries, exact scenario and release identities, distinct run IDs, and observations matching the supplied expectations. Comparison requires equal guest observations and fresh IDs. The focused contract tests exercise those gates; the phase integration recorded two matching success runs, a wrong-RGB consumer failure at checkpoint 1 with the app skipped, and early invalid-profile refusal. The post-verification missing-build branch now also removes its owned scratch before returning the preflight error, confirmed by the disposable cleanup probe. |

**Score:** 4/4 truths verified (0 present but behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/installed-macos-host/replay_evidence.py` | Versioned scenario, context, report and comparison contract | ✓ VERIFIED | Substantive schema and identity validators; used by both canonical orchestration and contract tests. |
| `scripts/check-macos-player.sh` | Canonical replay entry point | ✓ VERIFIED | Validates a single snapshot, derives contexts, runs consumer first, conditionally runs the app, aggregates exact results, and removes attempt-owned scratch before missing-build refusal. |
| `scripts/check-nesturbator-package.sh` | Pinned release and relocated consumer verifier | ✓ VERIFIED | Validates release receipt and relocation controls; runs replay through the isolated stage before publishing evidence. |
| `tests/installed-consumer/nesturbator-package/session.c` | Actual public API guest replay and generated NROM oracle | ✓ VERIFIED | Performs bounded fixed advances and validates observed public API output. |
| `src/macos-host/LFHostApplication.m` | Test-app context validation and app replay observations | ✓ VERIFIED | Validates the live profile/context and ordered session events; records checkpoint output and controlled shutdown. |
| `tests/installed-macos-host/run-native-smoke.sh` | Bounded app launch, identity and cleanup | ✓ VERIFIED | Passes replay context only to the NES playback test bundle and uses the owned supervisor/lifecycle checks. |
| `tests/installed-macos-host/product-app-supervisor.m` | Exact test process supervision and refusal checks | ✓ VERIFIED | Product-only probes reject test-only replay arguments; supervisor reports the exact bundle process termination. |
| `tests/installed-macos-host/test_replay_evidence.py` | Report/scenario regression tests and real integration route | ✓ VERIFIED | Contains 30 active contract cases and a separate opt-in integration route through the canonical command. |
| `tests/installed-macos-host/test_replay_app_context.py` | Native context type and bounds control | ✓ VERIFIED | Exercises valid context and eight malformed type/version/PCM cases; registered in CTest with a timeout. |
| `tests/installed-macos-host/CMakeLists.txt` | Canonical replay/context CTest wiring | ✓ VERIFIED | Registers `native_nes_playback` and the focused replay-context validator. |
| `tests/installed-macos-host/check-product-boundary.py` | Product-only rejection of test options | ✓ VERIFIED | Confirms the shipping executable rejects replay and test-only arguments. |
| `docs/native-macos-host.md` | Maintainer command and evidence contract documentation | ✓ VERIFIED | Describes exact build/replay commands, supported generated fixture scope and evidence boundaries. |

All listed artifacts exist, contain substantive behavior, and are wired into the canonical test path. No data-rendering artifacts are claimed as user-facing application content.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `scripts/check-macos-player.sh` | `scripts/check-nesturbator-package.sh` | Same validated scenario snapshot, digest and consumer run ID | ✓ WIRED | Canonical replay passes the private context and evidence path to the package verifier, then aggregates its result. |
| `scripts/check-nesturbator-package.sh` | `tests/installed-consumer/nesturbator-package/session.c` | Validated primitive arguments through the isolated moved-prefix execution stage | ✓ WIRED | The verifier reads the allowlisted C output only after successful release, package and isolation checks. |
| `scripts/check-macos-player.sh` | `tests/installed-macos-host/run-native-smoke.sh` | CTest `native_nes_playback` with the app context | ✓ WIRED | CMake registers the test with the smoke launcher; the canonical replay selects it only after consumer success. |
| `tests/installed-macos-host/run-native-smoke.sh` | `src/macos-host/LFHostApplication.m` | Supervised test-bundle launch arguments and private context path | ✓ WIRED | Replay is passed only to the test-built NES playback bundle; the product-only binary rejects that option. |
| `src/macos-host/LFHostApplication.m` | `src/macos-host/LFHostSession.m` | Session observer ordering around sample and advance calls | ✓ WIRED | Session emits `AdvanceStarted` before reading buttons, then `InputSampled`, `CoreAdvanceStarted`, and `AdvanceFinished`; the observer validates the same order. |
| `tests/installed-macos-host/replay_evidence.py` | Consumer and app observations | Shared scenario digest plus separate boundary contexts and run IDs | ✓ WIRED | The shell coordinator parses and validates both actual outputs through the common report contract. |

The automated source-link heuristic missed several links because the edges cross CTest names, scripts, and supervised launch arguments. Manual tracing above confirms those links are active; no unresolved wiring gap remains.

### Data-Flow Trace

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| Scenario file → replay contexts | Bounded guest advances, button masks and fixture-owned expectations | Caller definition validated by `load_definition`; canonical copy is re-read and hashed | Yes | ✓ FLOWING |
| Consumer context → consumer observations | Public API input, guest units, pixels and audio | Relocated executable calls `lf_set_input` and `lf_advance` on Nesturbator | Yes | ✓ FLOWING |
| App context → app observations | Sampled input, guest sequence, frame and audio checkpoints | Test app's live `LFHostSession` observer | Yes | ✓ FLOWING |
| Boundary outputs → report outcome | Release/package, scenario/run identity and observed checkpoints | Allowlisted consumer evidence plus supervised CTest output | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Passing aggregate requires two distinct evidence boundaries | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py ReplayEvidenceContractTests.test_default_report_passes_with_both_distinct_boundaries` | 1 named contract test passed | ✓ PASS |
| Changed expectations cannot relabel old observations as success | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py ReplayEvidenceContractTests.test_changed_expectation_does_not_relabel_old_guest_observation_as_pass` | 1 named contract test passed | ✓ PASS |
| Repeat comparison requires equal guest facts and fresh run IDs | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py ReplayEvidenceContractTests.test_compare_requires_same_guest_facts_and_fresh_boundary_ids` | 1 named contract test passed | ✓ PASS |
| Actual app/consumer integration and negative controls | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 python3 -B tests/installed-macos-host/test_replay_evidence.py --integration` | Recorded phase execution output: `repeated=2 compare=pass app-shutdown=confirmed wrong-checkpoint=1 app=skipped invalid=refused scratch=removed result=pass` | ✓ PASS |

The goal-verification pass did not relaunch the native app. Existing phase execution also recorded the focused context CTest passing after the CTest exit-status fix. The canonical 41-test build passed 40/41 on its first invocation; `native_full_screen_nes` missed window activation but exited cleanly, and its single targeted retry passed 1/1. Each of the 41 tests therefore has a passing run, although the suite did not pass in one invocation. Local app installation was skipped as configured; Phase 13's accepted context uses the exact test-built bundle for replay verification.

### Probe Execution

| Probe | Command or setup | Result | Status |
|---|---|---|---|
| Missing-build replay preflight cleanup | Disposable canonical replay attempt with the prebuilt app/helper prerequisite unavailable; follow-up recorded in `13-02-SUMMARY.md` and `13-REVIEW.md` | Reached the missing-build refusal and confirmed the attempt-owned replay scratch directory was removed; shell syntax check passed. | PASS |

Neither plan declares a `probe-*.sh` script. This one-off probe covers the only source change after the earlier verification; the prior integration and CTest evidence remains applicable to the unchanged replay behavior.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| RPLY-01 | 13-01, 13-02 | Bounded deterministic generated-NROM replay at the app and relocated public-consumer boundaries | ✓ SATISFIED | Independent observed checkpoints, exact v0.1.20 package/profile identity, repeated integration result, and controlled mismatch refusal. |
| RPLY-02 | 13-01, 13-02 | Reusable bounded profile-specific scenario input and one versioned evidence format | ✓ SATISFIED | Strict scenario and report validators, contract regressions, comparison controls, and documented canonical command. |

No Phase 13 requirement is orphaned. Later requirements for timing, saved frames, opt-in diagnostics, privacy and CI artifact retention are assigned to later phases and are outside this goal.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---:|---|---|
| `tests/installed-macos-host/test_replay_evidence.py` | RPLY-01, RPLY-02 | 30 contract tests; 3 selected tests rerun here; opt-in integration path | 0 | 0 | Value and multi-step behavior | PASS |
| `tests/installed-macos-host/test_replay_app_context.py` | RPLY-02 | 1 CTest with valid and 8 malformed contexts | 0 | 0 | Type/value | PASS; focused CTest pass is recorded from phase execution |
| `tests/installed-consumer/nesturbator-package/session.c` | RPLY-01 | Exercised by canonical consumer integration | 0 | 0 | Public API behavioral and value checks | PASS; integration result recorded from phase execution |

No disabled requirement tests or circular expected-output generation were found. The unit helpers that assemble boundary examples only test report aggregation; the separate integration path calls the canonical command and actual consumer/app binaries, so the synthetic records are not the sole evidence for guest behavior.

**Disabled tests on requirements:** 0
**Circular patterns detected:** 0
**Insufficient assertions:** 0

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None | — | No unreferenced debt markers, test skips, stubbed result paths, or disconnected replay artifacts found. The one `return NULL` in the checkpoint helper is the explicit invalid-output rejection path. |

### Decision Coverage

The supported decision-coverage check reported no trackable decisions in `13-CONTEXT.md` (0/0). Its replay-boundary choices are visible in the implementation and active plan.

### Human Verification Required

N/A — this phase's acceptance is fully observable through generated-fixture contract and integration checks. It does not require a subjective UI-quality judgment or installation into the maintainer's Applications folder.

### Gaps Summary

No goal-blocking gaps. Phase 13 establishes the exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` generated-NROM path only; it does not establish broad NES compatibility, timing/frame capture, diagnostics, CI retention, or a public report API. Those are outside this phase's accepted requirements. Runtime evidence confirms every canonical CTest passed individually, but one full-suite invocation had a transient window-activation failure followed by a passing targeted retry. This refresh preserves that 40/41 plus focused retry distinction and did not rerun tests or launch the app.

---

_Verified: 2026-12-08T17:55:19Z_
_Verifier: the agent (gsd-verifier)_
