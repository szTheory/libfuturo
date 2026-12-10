---
phase: "13"
slug: "deterministic-nes-replay"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-07"
---

# Phase 13 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest; C public consumer and Objective-C/AppKit host tests |
| **Config file** | `tests/installed-consumer/nesturbator-package/CMakeLists.txt`; `tests/installed-macos-host/CMakeLists.txt` |
| **Quick run command** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'host_nes_session|host_nes_input'` after the test build exists |
| **Full suite command** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build`, `python3 -B tests/installed-macos-host/test_replay_evidence.py --integration`, and the focused replay-context CTest |
| **Estimated runtime** | Focused tests under 30 seconds after build; native build and package qualification are longer, bounded phase-gate checks |

---

## Sampling Rate

- **After every task commit:** Run the changed file's syntax/contract check or focused CTest; once the native test build exists, run the quick command above.
- **After every plan wave:** Run both the relocated consumer oracle and the installed-player playback/interaction smoke against the same generated fixture and script.
- **Before `$gsd-verify-work`:** Run the canonical experimental NES player build/test route and the relocated public-consumer verifier after the final change.
- **Max feedback latency:** 30 seconds for focused tests; longer integration checks remain bounded by the existing smoke/package timeouts.

---

## Per-Requirement Verification Map

| Requirement | Behavior | Test Type | Automated Command | File Exists | Status |
|-------------|----------|-----------|-------------------|-------------|--------|
| RPLY-01 | Exact pinned consumer independently checks generated NROM output; relocated prefix cannot use checkout/build; installed app replays bounded inputs at fixed guest advances, matches expected checkpoints, and exits cleanly. | Consumer integration + native app smoke | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 python3 -B tests/installed-macos-host/test_replay_evidence.py --integration`; canonical CTests `native_nes_playback` and `native_nes_interaction` | Yes | ✅ covered |
| RPLY-02 | Valid profile-specific scenarios emit one versioned report; malformed, ambiguous, and mismatched inputs fail before a passing report is written. | Contract + integration + native context probe | `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py`; `ctest --test-dir build/macos-player-nes --output-on-failure -R '^native_nes_replay_context_validation$'`; replay integration | Yes | ✅ covered |

---

## Wave 0 Requirements

- [x] Define a small bounded input-script and expected-checkpoint representation shared by the profile consumer and app smoke.
- [x] Add fixed guest-advance input and output assertions to the installed-player replay path.
- [x] Define and validate the versioned replay-level report with exact package/profile/build and fixture identity, script/checkpoints, separate consumer/app results, and overall outcome.
- [x] Add negative controls for malformed or oversized scenario input and mismatched identity/output; verify no success report is emitted.
- [x] Extend the canonical local check path to run the relocated consumer and native replay smoke without a parallel acceptance runner.

The canonical 41-test build passed 40 tests on its first run; one full-screen test missed window activation and its isolated retry passed. The replay integration then passed its two repeated success runs, wrong-output failure, and early invalid-definition refusal. The focused context-validation CTest passed after removing the output-regex override so a nonzero script exit cannot be masked.

---

## Manual-Only Verifications

All Phase 13 behaviors have automated verification. Physical display output, system window capture, audio audibility, and broad retail-title compatibility are outside this phase.

---

## Validation Sign-Off

- [x] All tasks have an automated verification command or a Wave 0 dependency
- [x] Sampling continuity: no 3 consecutive tasks without automated verification
- [x] Wave 0 covers all missing validation references
- [x] No watch-mode flags
- [x] Feedback latency remains bounded by the existing focused-test and smoke timeouts
- [x] `nyquist_compliant: true` set in frontmatter after completed validation

**Approval:** automated coverage reviewed; no human-only Phase 13 checks remain.

## Validation Audit 2026-12-08

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
