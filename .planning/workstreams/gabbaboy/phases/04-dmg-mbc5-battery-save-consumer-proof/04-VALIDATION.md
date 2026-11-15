---
phase: "04"
slug: "dmg-mbc5-battery-save-consumer-proof"
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-11-14"
---

# Phase 04 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest |
| **Config file** | `CMakeLists.txt`; dedicated opt-in tree at `build/gabbaboy-v13-phase4` |
| **Quick run command** | `ctest --test-dir build/gabbaboy-v13-phase4 --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_'` after the MBC5 tests are registered |
| **Full suite command** | `bash scripts/check.sh`, then `bash scripts/check-muhtari-api8.sh` sequentially |
| **Measured runtime** | `scripts/check.sh`: 302.14 seconds CTest; API 8: 73.58 seconds CTest. MBC5 short preflight passed before the canonical run. |

---

## Sampling Rate

- **After every task commit:** Run the focused source MBC5 CTest selection above; once installed checks exist, include the matching installed MBC5 selection.
- **After every plan wave:** Run the complete source and relocated installed MBC5 route for the changed wave.
- **Before `$gsd-verify-work`:** Run `bash scripts/check.sh`, followed sequentially by `bash scripts/check-muhtari-api8.sh`.
- **Max feedback latency:** Keep focused source feedback below 30 seconds where practical; the historical full local route exceeded 400 seconds, so run short preflights first.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 04-01-01 | 01 | 1 | PROFILE-08, CONTENT-02, MEDIA-03 | T-04-01 | Query capability/revisions and load exact topology; assert copy identity, span, and load-relative generation | CTest | `ctest --test-dir build/gabbaboy-v13-phase4 --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_media$'` | Registered and executed | pass |
| 04-01-02 | 01 | 1 | CONTENT-02, MEDIA-03, MEDIA-04 | T-04-02 | Unsupported replacement and refused calls preserve active guest, full span, generation, and caller outputs | CTest | `ctest --test-dir build/gabbaboy-v13-phase4 --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_(profile|admission|media|refusals)$'` | Registered and executed | pass |
| 04-02-01 | 02 | 2 | SAVE-04 | T-04-03 | Host-owned record restores in a distinct process before positive advance; second literal checkpoint | CTest | `ctest --test-dir build/gabbaboy-v13-phase4 --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_save_restart$'` | Registered and executed | pass |
| 04-02-02 | 02 | 2 | SAVE-05 | T-04-03 | Malformed and over-limit records refuse before import and preserve prior record/guest | CTest | `ctest --test-dir build/gabbaboy-v13-phase4 --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_(save_envelope_refusals|save_oracle_controls)$'` | Registered and executed | pass |
| 04-02-03 | 02 | 2 | SAVE-06 | T-04-04 | Controlled pre-rename failure preserves the old record for fresh-process restore | CTest | `ctest --test-dir build/gabbaboy-v13-phase4 --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_save_restart$'` | Registered and executed | pass |
| 04-03-01 | 03 | 3 | CONS-04 | T-04-05 | Relocated media/save route uses moved artifacts with checkout/build access denied and license/provenance binding | CTest | `sh tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5` | Registered and executed | pass |
| 04-03-02 | 03 | 3 | CONS-04 | T-04-06 | Missing, failed, skipped, duplicate, or identity-mismatched route evidence fails validation | CMake control | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake` | Registered and executed | pass |
| 04-04-01 | 04 | 4 | DOC-04 | T-04-08 | Guide/support record state exact fixture, rights, ownership, import order, and limits | Node test | `node --test tests/browser/browser-docs-contract.test.mjs` | Existing | pass |
| 04-04-02 | 04 | 4 | COMPAT-04, CI-03 | T-04-07 | Canonical source/install checks require all evidence; API 8 runs sequentially | Full local route | `bash scripts/check.sh`, then `bash scripts/check-muhtari-api8.sh` | Existing; exact source rows complete | pass |
| 04-04-03 | 04 | 4 | COMPAT-04, CI-03, DOC-04 | T-04-07, T-04-08 | Final reports match exact source, fixture/license, package, consumer, and local platform | CMake control | `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P tests/gabbaboy_result_controls.cmake` | Existing | pass |

*The planner may refine names and split rows, but every requirement must remain mapped to automated checks and each runnable command must have an observable failure condition in the plan.*

---

## Wave 0 Requirements

- [x] Add the independent `$1B` fixture and full-span literal oracle; record generated ROM/source/provenance digests and Apache-2.0 `LICENSE` identity.
- [x] Add source and relocated-installed MBC5 consumer cases and register named required CTest/evidence rows; `--no-tests=error` must reject missing selections.
- [x] Extend result validators so missing, failed, skipped, or mismatched MBC5 rows cannot satisfy the canonical aggregate.
- [x] Keep relocated checkout/build denial inside the established per-process isolation mechanism; never change permissions on the live checkout or build path.
- [x] Configure the dedicated focused build path and use a clean temporary clone for final exact-commit canonical checks.

---

## Manual-Only Verifications

All phase behavior is expected to have automated verification. No maintainer-run test or subjective sign-off is needed.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Focused feedback target <30s; scoped result-controls and docs checks completed under 30 seconds
- [x] `nyquist_compliant: true` set after the validation gaps are closed

**Approval:** automated validation complete; no manual-only sign-off required.
