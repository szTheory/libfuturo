---
phase: 14-correlated-replay-and-ci-evidence
verified: 2026-12-09T15:39:34Z
status: passed
score: 5/6 must-haves verified (1 accepted, fail-closed test gap)
covered_files:
  - .github/workflows/native.yml
  - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-01-PLAN.md
  - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-PLAN.md
  - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-SUMMARY.md
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/check_replay_workflow.rb
  - tests/installed-macos-host/replay_evidence.py
  - tests/installed-macos-host/test_replay_app_context.py
  - tests/installed-macos-host/test_replay_evidence.py
covered_digest: "v4:sha256:09519e50da20a877ebd4874813e07a3739da7424b6105e27db1653cb8a54cad8"
behavior_unverified: 1
overrides_applied: 1
re_verification:
  previous_status: passed
  previous_score: 5/6
  gaps_closed: []
  gaps_remaining: []
  regressions: []
behavior_unverified_items:
  - truth: "An incomplete replay capture that exceeds the 15-second bound is published as its in-limit event prefix with only the frames linked to retained frame-output/render-completed events."
    test: "Trigger a real >15 s overrun incomplete capture through publishNESReplayCaptureStatus (native hook or a duration-overrun integration control) and assert the retained events end within 15 s and only linked frames are published."
    expected: "The published replay-events.json carries an event prefix ending within 15 s and a frames array containing only records whose boundary/advance/sequence/callback/timestamp key matches a retained frame-output or render-completed event."
    why_human: "No automated test exercises the producer-side trim branch; the validator-side duration bound is tested and fail-closes an untrimmed overrun, but the trim itself is only executed by a >15 s overrun that the current integration does not generate (review WR-05, deferred non-blocking)."
human_verification:
  - test: "Exercise the producer-side >15 s overrun trim in publishNESReplayCaptureStatus."
    expected: "Retained events end within the 15 s bound and only frames linked to retained frame-output/render-completed events are published; a broken trim must not yield a passing report."
    why_human: "The trim branch has no automated control. The validator rejects any over-limit stream, so a broken trim fails closed rather than producing a false pass, but the documented behavior (SECURITY T-14-05, docs IN-01) is not behaviorally proven."
---

# Phase 14: Correlated Replay and CI Evidence Verification

**Phase Goal:** A maintainer can diagnose a generated replay locally or from CI by correlating sampled input, guest progression, audio submission, and the app's rendering behavior.

**Verified:** 2026-12-09T15:39:34Z
**Status:** passed (all four success criteria delivered; the one residual producer-side trim test gap is accepted as fail-closed and non-blocking — see Accepted Override)
**Re-verification:** Yes — refresh of the 2026-12-09T00:49:50Z report after the covered `LFHostSession.m` digest changed. Only `src/macos-host/LFHostSession.m` changed since the verified commit (`2399f76`); commit `363c4ac` ("fix(host): schedule audio once per advance") removed the duplicate pre-Phase14 audio schedule that submitted every advance's audio twice. The remaining single schedule at `LFHostSession.m:1026-1035` still rejects the advance on schedule failure, and the audio-output/audio-submitted observer events remain. The experimental suite now passes 41/41 and the default `host_tracer` and `host_dmg_session` tests pass. Truth statuses are unchanged from the prior report; the source change does not touch event capture, validation, or wiring.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The report records bounded monotonic timestamps for input receipt/sampling, advance start/completion, frame and audio output, invalidation, rendering, and audio submission, with guest advance/frame identities distinct from host callback identities. | ✓ VERIFIED | `replay_evidence.py:67-72` enumerates all 11 event types; `_validate_event_stream` (188-326) enforces monotonic non-decreasing `monotonic_ns`, ordered `event_seq`, distinct `guest_advance_id`/`guest_frame_sequence` vs `host_callback_id`, render/invalidation/audio callback uniqueness, and rejects a host callback claiming guest progress. Producer emits each at source callbacks: `LFHostSession.m:767` (input-received), `:860` (input-sampled), `:836` (advance-started), `:865` (core-advance-started), `:982` (audio-output), `:989` (audio-submitted), `:945` (advance-completed), `:1141` (invalidation-scheduled); `LFHostApplication.m:3128/3161` (render-started/completed), `:6137` (frame-output). Contract tests (55/55) plus recorded integration cover the ordering and identity gates. |
| 2 | Three selected core-output and app-rendered PNG pairs are openable, bounded, timestamped, boundary-identified, and cross-linked to report events. | ✓ VERIFIED | `_validate_frame_records` (329-383) requires exactly 3 core/app pairs at advances 8/16/24, fixed relative filenames `{core,app}-frame-0N.png`, `rgba8`, dimensions ≤1024, digest/length, and core `(256,240)`/app callback identity. `_validate_frame_event_links` (386-402) binds each core frame to `frame-output` and each app frame to `render-completed` at the same timestamp. Producer writes metadata-free, ImageIO-reopened PNGs (`LFHostApplication.m:183-296`, `:298-356`) and rejects missing/duplicate/unlinked frames. |
| 3 | Capture stops at the defined time, frame-count, and size limits; over-limit evidence cannot produce a passing report, and images stay diagnostic while independent fixture oracles decide correctness. | ✓ VERIFIED | Limits `MAX_REPLAY_DURATION_SECONDS=15`, `MAX_EVENT_COUNT=2048`, `MAX_FRAME_PAIRS=3`, `MAX_IMAGE_DIMENSION=1024`, `MAX_IMAGE_BYTES=2 MiB`, `MAX_REPORT_BYTES=512 KiB`, `MAX_EVIDENCE_BYTES=16 MiB` (`replay_evidence.py:26-38`). `_validate_event_stream:324` rejects an over-limit stream for any capture status; frame/report/bundle caps enforced before publication; contract tests cover each (`test_capture_schema_event_count_and_duration_limits_are_enforced`, `test_selected_frame_pairs_and_dimension_limits_are_enforced`, `test_png_metadata_digest_file_and_bundle_limits_are_rejected`). `validate_report:1029-1037` requires both independent boundaries and `capture_status=complete` for a pass; a passing image capture cannot change either oracle. |
| 4 | The same canonical replay command runs locally and in native CI against generated NROM without requesting screen-recording permission. | ✓ VERIFIED | `native.yml:50-81` builds the experimental NES host, then runs the exact local `--replay` command and `replay_evidence.py verify ... --expect-app-checkpoints 3 --require-fixed-consumer`; `check_replay_workflow.rb` enforces command/verifier/order/pin/retention (15 negative controls, pass). No `ScreenCaptureKit`/`CGWindowListCreateImage`/`CGDisplayStream`/screen-capture access API appears in the replay path; capture uses the app-owned `captureProductionViewForFrame` layer seam (`LFHostApplication.m:645/813/828`). Docs state software-only boundaries (`docs/native-macos-host.md:238-239`). |
| 5 | A failed replay stays failed and retains only a bounded, redacted allowlist (report/events, selected frames, compact logs) bound to the checked build/profile; missing evidence or an unexpected skip fails; success removes scratch and the harness cleans up its app process. | ✓ VERIFIED | `write_failure_bundle`/`verify_failure_bundle` (`replay_evidence.py:1461-1567`) enforce exact entries, private regular files, redacted logs (128 KiB each), 16 MiB total, and revalidation; `_validate_failed_report` (1448-1458) requires a failed outcome and distinct run identities. `run_replay` (`check-macos-player.sh:784-805`) preserves the original nonzero status regardless of packaging; app skipped after consumer pass yields `app=None` → fail. Report binds `release` (package/receipt/release_tag/core_build_id/profile_id) and app executable SHA before/after plus bundle id. Recorded integration: `wrong-checkpoint=1 app=skipped app-checkpoint-mismatch=failed app-partial-evidence=retained failure-bundles=validated success-scratch=removed invalid=refused result=pass`; app shutdown confirmed. |
| 6 | An incomplete capture that exceeds the 15-second bound is published as its in-limit event prefix with only the frames linked to retained events. | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | Implemented at `LFHostApplication.m:1804-1863` (trim events to first prefix within 15 s, filter frames to keys matching retained `frame-output`/`render-completed`) and documented (`docs/native-macos-host.md:229-231`, SECURITY T-14-05). No automated test exercises this branch: the validator-side bound is tested (`test_incomplete_event_capture_still_obeys_duration_limit`), and the integration partial-capture control produces a short incomplete capture, not a >15 s overrun. Review WR-05 records this as a deferred non-blocking gap. A broken trim fails closed because `_validate_event_stream:324` rejects any over-limit stream. |

**Score:** 5/6 truths verified (1 present and wired, behavior not exercised)

### Success Criteria Scoring

| Criterion | Status | Note |
|---|---|---|
| SC1 — monotonic bounded timestamps and guest/host callback correlation | ✓ Met | Truth 1 |
| SC2 — openable bounded core/app images correlated with report, diagnostic-only | ✓ Met | Truths 2-3; overrun-prefix retention sub-behavior is the one unverified item (Truth 6) |
| SC3 — same canonical replay local/CI, no screen recording, failure retains redacted evidence bound to build/profile | ✓ Met | Truths 4-5 |
| SC4 — automated rejection of inconsistent evidence, exact failure-artifact allowlist, cleanup | ✓ Met | Truth 5; contract + workflow checks |

All four success criteria are delivered. The single residual is a fail-closed, documented, non-blocking test gap on the producer-side overrun trim (Truth 6).

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/installed-macos-host/replay_evidence.py` | Versioned event/frame report validation, image metadata, bounded caps, private publication, failure-bundle retention | ✓ VERIFIED | 1,650 lines; report schema v2, capture schema v1, event/frame validators, PNG parser, caps, redaction, atomic publication. Wired into `check-macos-player.sh` and the workflow verifier. |
| `tests/installed-macos-host/test_replay_evidence.py` | Contract + integration controls | ✓ VERIFIED | 55 active tests, 0 skipped; includes failure-bundle allowlist, redaction, bounds, status preservation, and opt-in `--integration`. |
| `tests/installed-macos-host/test_replay_app_context.py` | Native replay-context probe | ✓ VERIFIED | Valid private context plus 8 malformed and 5 unsafe-capture refusals; registered as CTest `native_nes_replay_context_validation`. |
| `src/macos-host/LFHostSession.m` | Test-only monotonic event observation | ✓ VERIFIED | Observer events for input/advance/audio/invalidation; clock uses `CLOCK_MONOTONIC`. The `363c4ac` refresh removed a duplicate pre-Phase14 audio schedule; one schedule per advance remains and still rejects on failure (`:1026-1035`). |
| `src/macos-host/LFHostApplication.m` | Test-only event/frame capture, trim, publication | ✓ VERIFIED | Event records, core/app PNG capture, duration trim, synchronized publish/completion. |
| `scripts/check-macos-player.sh` | Canonical `--replay` orchestration + failure retention | ✓ VERIFIED | `run_replay` validates destination, builds contexts, runs consumer then app, aggregates/validates report, retains failure bundle, removes success scratch. |
| `.github/workflows/native.yml` | Canonical replay gate + failure-only artifact upload | ✓ VERIFIED | Experimental build prerequisite, canonical replay + verifier, failure-only pinned upload, 3-day retention. |
| `tests/installed-macos-host/check_replay_workflow.rb` | Workflow contract checker | ✓ VERIFIED | 200 lines; asserts command/verifier/order/output/pin/retention/build-prerequisite; 15 negative controls pass. |
| `tests/installed-macos-host/LFHostSessionTesting.h` | Test observer contract | ✓ VERIFIED | Declares observer block, event enum, and replay-enable/testing methods; guarded by `LF_HOST_SESSION_TESTING`. |
| `docs/native-macos-host.md` | Report format, limits, capture boundaries, retention | ✓ VERIFIED | Documents schema v2, `ns`, filenames, caps, software-only boundaries, failure bundle, 3-day CI retention; `--docs` check passes. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `LFHostSessionTesting.h` | `LFHostSession.m` | `LFHostSessionObserver` contract and replay-enable method | ✓ WIRED | Session emits the observer events the header declares; replay gating via `enableReplayEvidenceForTesting`. |
| `LFHostApplication.m` | `replay_evidence.py` | `native_replay_evidence:` and `nes-replay-result:` lines parsed into the report | ✓ WIRED | `check-macos-player.sh:713-735` parses exactly one of each and validates run/digest/observations; `replay-events.json` validated via `validate_capture_evidence`. |
| `replay_evidence.py` | `check-macos-player.sh` | Canonical `--replay` aggregation + `retain-failure` | ✓ WIRED | `run_replay` imports and calls `validate_report_destination`, `prepare_replay`, `write_replay_report`, `validate_capture_evidence`, and `retain-failure`. |
| `.github/workflows/native.yml` | `check-macos-player.sh` | Replay step runs the canonical command and verifier | ✓ WIRED | Ruby checker enforces exact strings and ordering; docs check and actionlint recorded pass. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| Replay events | `events` | Session/app observer callbacks at source call sites | Yes | ✓ FLOWING |
| Selected frames | `frames` | Core `displaySurface.rgbaBytes` and app `captureProductionViewForFrame` layer | Yes | ✓ FLOWING |
| Consumer boundary | `consumer` | Relocated public consumer evidence projected by `consumer_boundary_from_evidence` | Yes | ✓ FLOWING |
| Report outcome | `outcome` | `prepare_replay` derives from both boundaries + `capture_status` | Yes | ✓ FLOWING |
| Failure bundle | `replay.diagnostics` | `write_failure_bundle` copies validated report/frames and sanitized logs | Yes | ✓ FLOWING |

No static/hardcoded data path substitutes for the real callbacks.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Event/frame contract, bounds, privacy, bundle allowlist | `python3 -B tests/installed-macos-host/test_replay_evidence.py` | `Ran 55 tests ... OK` | ✓ PASS (re-run this refresh) |
| Native workflow contract + 15 negative controls | `/usr/bin/ruby tests/installed-macos-host/check_replay_workflow.rb .github/workflows/native.yml .github/workflows/linux-player.yml` | `replay_workflow_contract: status=pass negative_controls=15` | ✓ PASS (re-run this refresh) |
| Documentation contract | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS (re-run this refresh) |
| Experimental macOS player suite (post audio-schedule fix) | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --build` | 100% tests passed out of 41 | ✓ PASS (supplied fresh evidence; not re-run) |
| Default host build/tests | `./scripts/check-macos-player.sh --build` | pass; `host_tracer` and `host_dmg_session` pass | ✓ PASS (supplied fresh evidence; not re-run) |
| Canonical replay integration (post audio-schedule fix) | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ... --integration` | `repeated=2 compare=pass app-shutdown=confirmed wrong-checkpoint=1 app=skipped app-checkpoint-mismatch=failed app-partial-evidence=retained failure-bundles=validated success-scratch=removed invalid=refused result=pass` | ✓ PASS (supplied fresh evidence; not re-run) |

Per instruction, the native integration and full experimental build were not re-run in this refresh; their post-fix results are cited as fresh phase-execution evidence. The earlier report's three `LFHostTests.m` failures were resolved by the audio-schedule fix: the experimental suite now passes 41/41 and the default `host_tracer`/`host_dmg_session` tests pass.

### Probe Execution

| Probe | Command or setup | Result | Status |
|---|---|---|---|
| — | No `probe-*.sh` script is declared by either plan. | The canonical `--replay` integration is the phase's runnable probe; recorded result above. | N/A (recorded) |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| TIME-01 | 14-01, 14-02 | Bounded monotonic timestamps for input/advance/frame/audio/invalidation/render/audio-submission with guest vs host identifiers | ✓ SATISFIED | Truths 1; validator + producer + integration. |
| FRAME-01 | 14-01, 14-02 | Selected bounded timestamped core/app frames correlated with the report; software-only claim | ✓ SATISFIED | Truths 2-3; images openable/correlated/capped; docs state software-only. |
| CI-01 | 14-01, 14-02 | Canonical local replay reusable in CI; failing run retains compact redacted logs/events/frames without screen-recording permission | ✓ SATISFIED (code) | Truths 4-5; workflow checker, unit tests, recorded integration. Note: `REQUIREMENTS.md` still shows CI-01 unchecked and the traceability table "Pending" — expected bookkeeping to be updated after this verification. |

No Phase 14 requirement is orphaned.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---:|---|---|
| `tests/installed-macos-host/test_replay_evidence.py` | TIME-01, FRAME-01, CI-01 | 55 | 0 | 0 | Value and multi-step behavior | PASS |
| `tests/installed-macos-host/test_replay_app_context.py` | FRAME-01 | 1 native probe (8 malformed + 5 unsafe) | 0 | 0 | Type/value + process refusal | PASS (recorded native pass) |
| `tests/installed-macos-host/check_replay_workflow.rb` | CI-01 | 15 negative controls | 0 | 0 | Structural contract | PASS |
| `src/macos-host/LFHostApplication.m` trim | FRAME-01 | 0 | — | — | — | WARNING — producer trim branch has no automated control (WR-05) |

**Disabled tests on requirements:** 0
**Circular patterns detected:** 0 (integration runs real consumer/app binaries; contract tests synthesize records only to exercise the validator)
**Insufficient assertions:** 0

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|
| — | — | None | — | No unreferenced `TBD`/`FIXME`/`XXX` debt markers, skipped tests, stubbed result paths, or hollow data props in the Phase 14 changed files. The `XXXXXX` matches are `mktemp` templates, not debt markers. |

### Decision Coverage

No `14-CONTEXT.md` exists for this phase, so there are no trackable `<decisions>` entries (0/0). The accepted scope and flagged assumptions are recorded in both plans.

### Human Verification Required

#### 1. Producer-side overrun trim

**Test:** Trigger a real >15 s overrun incomplete capture through `publishNESReplayCaptureStatus` (a native test hook, or extend the integration with a duration-overrun control).
**Expected:** Retained events end within the 15 s bound and only frames linked to retained `frame-output`/`render-completed` events are published; a broken trim must not yield a passing report.
**Why human:** No automated control exercises the trim branch (WR-05). The validator rejects any over-limit stream, so a broken trim fails closed rather than producing a false pass, but the documented behavior is not behaviorally proven.

### Accepted Override

**Decision (2026-12-08, maintainer):** Accept the producer-side overrun-trim test gap (WR-05) as a documented, fail-closed, non-blocking limitation and mark Phase 14 verified.

**Rationale:** The validator (`replay_evidence.py:324-326`) rejects any event stream over 15 seconds for both complete and incomplete captures, so a broken trim cannot produce a passing report. The trim is defense-in-depth for evidence retention, not a correctness or security gate. The 2,048-event cap makes a real >15 s overrun reachable only when the app stalls, so an end-to-end control would need a new stall-injection path; a unit control would need the private trim extracted into a testable helper and a new seam.

**Follow-up:** When the shared host test source is next edited, extract the trim into a pure helper and add a focused unit control. The workstream STATE records this concern.

### Gaps Summary

No goal-blocking gaps. The codebase delivers all four Phase 14 success criteria: the correlated event/frame report with distinct guest/host identities (TIME-01), three bounded timestamped core/app PNG pairs correlated to the report (FRAME-01), and the same canonical replay in local and native CI with failure-only redacted evidence retention and no screen-recording permission (CI-01). The only residual is one producer-side behavior — trimming an over-limit incomplete capture to its in-limit event prefix — that is implemented, documented, and fail-closed by the tested validator, but has no automated control. The code review already recorded this as WR-05 "deferred (non-blocking)". A human decision is requested to accept the documented gap or add a focused control. Bookkeeping note: `REQUIREMENTS.md` (CI-01 unchecked, traceability "Pending") and `ROADMAP.md` (Phase 14 marked complete with 2/2 plans) are expected to be updated after this verification.

---

_Verified: 2026-12-09T15:39:34Z_
_Verifier: Claude (gsd-verifier)_
