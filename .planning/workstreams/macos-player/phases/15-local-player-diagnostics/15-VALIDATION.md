---
phase: "15"
slug: "local-player-diagnostics"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-09"
---

# Phase 15 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest (native) + Python `unittest` (evidence contract) |
| **Config file** | `tests/installed-macos-host/CMakeLists.txt`; build dir `build/macos-player-nes` for the experimental NES route |
| **Quick run command** | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` (Wave 0 creates it) |
| **Full suite command** | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'diagnostics\|replay_evidence_contract\|product_bundle_boundary'` |
| **Estimated runtime** | Focused evidence tests under 30 seconds; native diagnostics journey bounded by the existing smoke/supervisor timeouts |

---

## Sampling Rate

- **After every task commit:** Run the changed file's contract test or focused CTest.
- **After every plan wave:** Run the full suite command above.
- **Before `/gsd-verify-work`:** Full suite must be green, plus the canonical `./scripts/check.sh` on a quiet tree.
- **Max feedback latency:** 30 seconds for focused tests; native journeys remain bounded by the existing supervisor timeouts.

---

## Per-Requirement Verification Map

| Requirement | Behavior | Test Type | Automated Command | File Exists | Status |
|-------------|----------|-----------|-------------------|-------------|--------|
| DIAG-01 | Start/stop from the Game menu; off by default; footer reflects recording; clean bundle with summary/events/identity/frames | Native integration | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ❌ Wave 0 | ⬜ pending |
| DIAG-01 | Bundle schema, bounds, frame linkage, digest, summary lines | Unit | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | ❌ Wave 0 | ⬜ pending |
| DIAG-01 | Product binary contains the controls and approved copy; no test macros | Product static | `ctest -R '^product_bundle_boundary$'` after extending `check-product-boundary.py` | ✅ extend existing | ⬜ pending |
| DIAG-02 | Interrupted run leaves a readable sidecar plus `INCOMPLETE`; distinguishable from a complete capture | Native integration | `ctest -R '^native_diagnostics$'` (interrupt mode) | ❌ Wave 0 | ⬜ pending |
| PRIV-01 | Summary, logs, sidecars, and metadata omit raw bytes, content paths/filenames, content-derived identifiers, credentials, and unrelated machine identifiers | Unit + static | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` privacy cases; `check-product-boundary.py` linkage scan | ❌ Wave 0 | ⬜ pending |
| PRIV-01 | Bundle stays local; no upload, network listener, or screen-recording prompt | Static + native | `check-product-boundary.py` (no Network/ScreenCaptureKit linkage or socket symbols); installed-player check | ✅ extend existing | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `tests/installed-macos-host/test_diagnostics_evidence.py` — bundle schema, bounds, frame linkage, digest, summary, and privacy cases
- [ ] `tests/installed-macos-host/run-native-diagnostics.sh` — supervisor-driven success/limit/write-failure/interrupt/start-failure journeys
- [ ] `native_diagnostics` CTest registration and the `--test-diagnostics` app mode
- [ ] Extend `tests/installed-macos-host/check-product-boundary.py` — diagnostics method/copy presence, compile-record checks, no ScreenCaptureKit/Network linkage or socket symbols

---

## Manual-Only Verifications

All Phase 15 behaviors have automated verification. Physical window capture, encoded video, upload/sharing, and system screen-recording permission remain outside this phase.

---

## Validation Sign-Off

- [ ] All requirements have an automated verification command or a Wave 0 dependency
- [ ] Sampling continuity: no 3 consecutive tasks without automated verification
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency remains bounded by the existing focused-test and supervisor timeouts
- [ ] `nyquist_compliant: true` set in frontmatter after completed validation

**Approval:** pending
