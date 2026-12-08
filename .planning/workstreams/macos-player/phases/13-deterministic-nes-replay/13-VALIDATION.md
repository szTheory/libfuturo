---
phase: "13"
slug: "deterministic-nes-replay"
status: draft
nyquist_compliant: false
wave_0_complete: false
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
| **Full suite command** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build`, followed by the relocated consumer verifier and NES playback/interaction smoke checks |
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
| RPLY-01 | Exact pinned consumer independently checks generated NROM output; relocated prefix cannot use checkout/build; installed app replays bounded inputs at fixed guest advances, matches expected checkpoints, and exits cleanly. | Consumer integration + native app smoke | `./scripts/check-nesturbator-package.sh --verify --evidence <task-temp>/consumer.json`; `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'native_nes_playback|native_nes_interaction'` | Consumer and smoke exist; fixed-step app replay is Wave 0 work | ⬜ pending |
| RPLY-02 | Valid profile-specific fixture/script/expected-checkpoint definitions emit one versioned replay report that preserves independent consumer/app results; malformed and mismatched inputs fail before success evidence is written. | Contract + integration | Add and run a focused report/scenario contract test, then run both RPLY-01 boundary commands | Existing consumer JSON exists; shared scenario/report contract is Wave 0 work | ⬜ pending |

---

## Wave 0 Requirements

- [ ] Define a small bounded input-script and expected-checkpoint representation shared by the profile consumer and app smoke.
- [ ] Add fixed guest-advance input and output assertions to the installed-player replay path.
- [ ] Define and validate the versioned replay-level report with exact package/profile/build and fixture identity, script/checkpoints, separate consumer/app results, and overall outcome.
- [ ] Add negative controls for malformed or oversized scenario input and mismatched identity/output; verify no success report is emitted.
- [ ] Extend the canonical local check path to run the relocated consumer and native replay smoke without a parallel acceptance runner.

---

## Manual-Only Verifications

All Phase 13 behaviors have automated verification. Physical display output, system window capture, audio audibility, and broad retail-title compatibility are outside this phase.

---

## Validation Sign-Off

- [ ] All tasks have an automated verification command or a Wave 0 dependency
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification
- [ ] Wave 0 covers all missing validation references
- [ ] No watch-mode flags
- [ ] Feedback latency remains bounded by the existing focused-test and smoke timeouts
- [ ] `nyquist_compliant: true` set in frontmatter after completed validation

**Approval:** pending
