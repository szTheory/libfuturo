---
phase: "04"
slug: "dmg-mbc5-battery-save-consumer-proof"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-14"
---

# Phase 04 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest |
| **Config file** | `CMakeLists.txt`; existing opt-in tree at `build/check` |
| **Quick run command** | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_'` after the MBC5 tests are registered |
| **Full suite command** | `bash scripts/check.sh`, then `bash scripts/check-muhtari-api8.sh` sequentially |
| **Estimated runtime** | Focused MBC5 preflight target: under 30 seconds, not yet measured. Historical v1.2 CTest times were 410.65 seconds for `scripts/check.sh` and 100.70 seconds for API 8; this phase has not run either route. |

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
| 04-01-01 | 01 | 1 | PROFILE-08, CONTENT-02 | T-04-01 | Exact `$1B` load metadata; unsupported topology does not replace active guest | CTest | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_(profile|admission)$'` | MISSING — Wave 0 | pending |
| 04-01-02 | 01 | 1 | MEDIA-03, MEDIA-04 | T-04-02 | Full-span caller copy; exact identity/extent; rejected import preserves guest and outputs | CTest | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_media$'` | MISSING — Wave 0 | pending |
| 04-01-03 | 01 | 1 | SAVE-04, SAVE-05, SAVE-06 | T-04-03 | Validate before import; import before advance; malformed save refusal; prior record survives controlled pre-rename failure | CTest | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_source_mbc5_save_restart$'` | MISSING — Wave 0 | pending |
| 04-01-04 | 01 | 1 | CONS-04 | T-04-04 | Relocated consumer uses moved artifacts only and binds fixture/package/source/oracle identity | CTest | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^gabbaboy_installed_mbc5_'` | MISSING — Wave 0 | pending |
| 04-01-05 | 01 | 1 | COMPAT-04, CI-03, DOC-04 | T-04-05 | Default-off, ROM-only/MBC1 and API regressions remain; required evidence cannot skip; support claim stays bounded | CTest + route | `bash scripts/check.sh`; after it passes, `bash scripts/check-muhtari-api8.sh` | Existing route; MBC5 rows pending Wave 0 | pending |

*The planner may refine names and split rows, but every requirement must remain mapped to automated checks and each runnable command must have an observable failure condition in the plan.*

---

## Wave 0 Requirements

- [ ] Add the independent `$1B` fixture, full-span literal oracle, and provenance/hash to the GabbaBoy fixture record.
- [ ] Add source and relocated-installed MBC5 consumer cases and register named required CTest/evidence rows; `--no-tests=error` must reject missing selections.
- [ ] Extend result validators so missing, failed, skipped, or mismatched MBC5 rows cannot satisfy the canonical aggregate.
- [ ] Keep any checkout/build denial inside the established per-process isolation mechanism; never change permissions on the live checkout or build path.

---

## Manual-Only Verifications

All phase behavior is expected to have automated verification. No maintainer-run test or subjective sign-off is needed.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Focused feedback target <30s; measured value recorded during execution
- [ ] `nyquist_compliant: true` set after the validation gaps are closed

**Approval:** pending
