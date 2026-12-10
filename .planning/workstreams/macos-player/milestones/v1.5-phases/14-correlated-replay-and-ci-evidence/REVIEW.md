---
phase: 14-correlated-replay-and-ci-evidence
reviewed: 2026-12-09T00:34:23Z
depth: standard
files_reviewed: 10
files_reviewed_list:
  - .github/workflows/native.yml
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - src/macos-host/LFHostApplication.m
  - src/macos-host/LFHostSession.m
  - tests/installed-macos-host/LFHostSessionTesting.h
  - tests/installed-macos-host/check_replay_workflow.rb
  - tests/installed-macos-host/replay_evidence.py
  - tests/installed-macos-host/test_replay_app_context.py
  - tests/installed-macos-host/test_replay_evidence.py
findings:
  critical: 1
  warning: 1
  info: 1
  total: 3
  necessity: 0
status: issues_found
---

# Phase 14: Code Review Report

**Reviewed:** 2026-12-09T00:34:23Z
**Depth:** standard
**Files Reviewed:** 10
**Status:** issues_found

## Summary

Re-reviewed the Phase 14 diff plus the uncommitted fixes in `LFHostApplication.m`, `replay_evidence.py`, and `test_replay_evidence.py`. The five prior findings are closed by evidence: the app trims an over-limit incomplete capture to the 15-second prefix and retains only frames linked to retained frame events; the validator now requires both `advance-completed` and `frame-output` before the next `advance-started` and applies the duration bound to incomplete captures; the new tests cover both ordering boundaries.

I re-ran the cheap checks: `python3 -B tests/installed-macos-host/test_replay_evidence.py` (55/55), the Ruby workflow contract (pass, 13 negative controls), `./scripts/check-macos-player.sh --docs` (pass), `git diff --check` (pass), and `bash -n scripts/check-macos-player.sh` (pass). I did not re-run the native integration, per instruction.

Two new defects remain. The native CI replay step has no build prerequisite for the experimental NES host, so it fails on a clean runner. The app-side trim added for CR-01 has no automated control. One documentation gap is recorded.

## Prior Findings Disposition

| Finding | Status | Evidence |
|---|---|---|
| CR-01: duration-overrun partial capture not trimmed | **Resolved** | `src/macos-host/LFHostApplication.m:1804-1863` trims `events` to the first prefix within 15 s and filters `frames` to records whose boundary/advance/sequence/callback/timestamp key matches a retained `frame-output` or `render-completed` event. `tests/installed-macos-host/replay_evidence.py:324-326` rejects any over-limit event stream, complete or incomplete. The key construction matches the producer: core frame and `frame-output` share `replayEventNS` and `NSNull` callback; app frame and `render-completed` share `renderCompleteNS` and callback id (`LFHostApplication.m:6048-6053`, `6137-6142`, `3148-3166`). |
| WR-01: overlapping guest advances accepted | **Resolved** | `tests/installed-macos-host/replay_evidence.py:295-302` rejects an `advance-started` while the previous advance lacks `advance-completed`/`frame-output`; `test_replay_evidence.py:871-896` is the negative control. The producer also rejects a start when `_testNESReplayEventStage != 0` (`LFHostApplication.m:5950-5953`). |
| WR-02: PNG decompression bounds | **Resolved** | `replay_evidence.py:173-185` bounds output to `expected_size + 1`, rejects `unconsumed_tail`, `unused_data`, non-EOF, and non-exact length. `test_replay_evidence.py:937-958` covers expansion, trailing data, and truncation. |
| WR-03: unsynchronized capture/shutdown snapshots | **Resolved** | `LFHostApplication.m:1888-1902` snapshots events/frames/observations under `@synchronized(self)`; `:1964-1966` sets completion under the same monitor; `:3559-3563` reads completion/failure under the monitor; `:1794-1795` snapshots the arrays under the monitor before publication. |
| WR-04: next advance accepted before prior `frame-output` | **Resolved** | `replay_evidence.py:295-302` requires the set `{"advance-completed", "frame-output"}` for `last_started_advance` before accepting the next start. `test_replay_evidence.py:898-923` places the next start after `advance-completed` but before `frame-output` and expects `event-lifecycle-overlap`. Render callbacks remain free to complete later. |

## New Findings

### CR-02: Native CI replay step cannot run on a clean runner (missing experimental-host build)

**Severity:** BLOCKER
**File:** `.github/workflows/native.yml:44`, `.github/workflows/native.yml:73`, `scripts/check-macos-player.sh:404-408`, `scripts/check-macos-player.sh:611-620`
**Issue:** The replay step requires the experimental NES host under `build/macos-player-nes`, but the workflow never builds it. `native.yml:44` runs `./scripts/check-macos-player.sh --build` without `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1`. `check-macos-player.sh:405-407` then takes the non-experimental branch and builds `build/macos-player`, `build/macos-player-sdk`, and `build/macos-player-product-only` only. The replay step at `native.yml:73` invokes `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ... --replay`, which at `check-macos-player.sh:611-620` requires `build/macos-player-nes/installed_macos_host.app`, `build/macos-player-nes/nesturbator-fixture-emitter/nesturbator_package_consumer`, `build/macos-player-nes/native_smoke_supervisor`, and `build/macos-player-nes/CTestTestfile.cmake`. That directory is created only by `build_experimental_nes_player` (`check-macos-player.sh:861`, `:918`, `:1023`), which is reachable only through the `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1` branch. Neither `scripts/check.sh` nor `tests/installed-consumer/relocate-consumer.sh --macos-host` creates it (the latter builds into `/private/tmp/libfuturo-relocate.*`). On a clean GitHub runner `build/macos-player-nes` is absent, so the replay step exits 1 with "replay requires the prebuilt experimental test app, fixture emitter, supervisor, and CTest configuration"; the verifier then fails because no report exists, and the upload step fails its `if-no-files-found: error` policy. The job cannot pass. The current workflow contract does not catch this because `check_replay_workflow.rb` only checks the replay command text and output wiring, not the build prerequisite.
**Fix:** Add the missing prerequisite before the replay step, for example:
```yaml
- name: Build the experimental NES replay host
  run: LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --build
```
(or have the replay step build on demand). Re-check the 20-minute job timeout and the Nesturbator package download/build cost against the added step, and extend `check_replay_workflow.rb` to assert that the experimental build runs before `phase14_replay`.

### WR-05: The CR-01 app-side trim has no automated control

**Severity:** WARNING
**File:** `src/macos-host/LFHostApplication.m:1804-1863`, `tests/installed-macos-host/test_replay_evidence.py:925-934`, `tests/installed-macos-host/test_replay_evidence.py:1458-1484`, `tests/installed-macos-host/test_replay_evidence.py:1590-1620`
**Issue:** The new trim is the CR-01 fix, but only the validator side is tested. `test_incomplete_event_capture_still_obeys_duration_limit` (`test_replay_evidence.py:925-934`) feeds an over-limit incomplete capture to `validate_capture_evidence` and expects `event-duration`; it never exercises `publishNESReplayCaptureStatus`. The integration's partial-capture control (`test_replay_evidence.py:1458-1484`, `:1590-1620`) triggers an app-checkpoint RGB mismatch at advance 20, which produces a short incomplete capture with both events and frames; it does not produce a >15 s overrun, so the trim loop and frame-link filtering are not executed. The DoS mitigation recorded as closed in `14-02-SECURITY.md` T-14-05 therefore has no automated regression control on the producer side.
**Fix:** Add a focused control that injects a synthetic over-limit event/frame sequence into the publish path (a native test hook, or a small ObjC test around `publishNESReplayCaptureStatus`) and asserts that the retained events end within 15 s and that only linked frames are published. Alternatively, extend the canonical integration with a duration-overrun control that asserts the retained prefix.

### IN-01: Documentation omits overrun-prefix retention

**Severity:** INFO
**File:** `docs/native-macos-host.md:225-228`
**Issue:** The docs say capture must finish within 15 seconds and that a cap failure sets `capture_status` to `incomplete`, but they do not describe the new behavior: an over-limit incomplete capture is trimmed to the in-limit event prefix and only frames linked to retained frame events are published. A reader could expect an overrun capture to be discarded.
**Fix:** Add one sentence after the 15-second sentence: an incomplete capture that exceeds the bound is retained as its in-limit event prefix, with only the frames linked to that prefix.

## Verdict

The uncommitted fixes genuinely close CR-01, WR-01, WR-02, WR-03, and WR-04; I traced the trim keys and the validator ordering against the producer and found no remaining correctness gap in those paths. The Phase 14 code paths are sound, but the phase is not ready to merge: the new native CI replay step cannot pass on a clean runner until its experimental build prerequisite is added (CR-02), and the CR-01 trim lacks an automated control (WR-05). The docs gap (IN-01) is minor.

---

_Reviewed: 2026-12-09T00:34:23Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
