---
phase: 17-support-report-generation-and-copy
fixed_at: 2026-12-10T17:52:07Z
review_path: $HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 17: Code Review Fix Report

**Fixed at:** 2026-12-10
**Source review:** `.planning/workstreams/macos-player/phases/17-support-report-generation-and-copy/17-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 2 (WR-01, WR-02)
- Fixed: 2
- Skipped: 0
- Out of scope this pass: IN-01 through IN-08 (Info findings)

## Fixed Issues

### WR-01: Privacy scan false-rejects real `monotonic_ns` values (100 s–1000 s uptime)

**Files modified:** `tests/installed-macos-host/diagnostics_evidence.py`, `tests/installed-macos-host/test_diagnostics_evidence.py`
**Commit:** 9deb750
**Applied fix:** Added `_MONOTONIC_NS_TOKEN` and masked the structured
`"monotonic_ns": <digits>` value before `_PRIVATE_IDENTIFIER` is applied in
`_scan_text`, alongside the existing SHA-256 digest mask. Absolute
`CLOCK_MONOTONIC` timestamps in `events.json`, `failure.json`, `report.json`,
and `events.jsonl` are timing data, not machine identifiers, so a freshly
booted host no longer produces a false `privacy-machine-identifier` rejection.
Added a complete-capture regression fixture
(`complete_with_twelve_digit_monotonic`) and a failure-bundle regression test,
both using realistic twelve-digit timestamps. The existing machine-identifier
rejection fixtures (e.g. `session123456789012`, MAC/email/IPv4 patterns) are
unchanged and still pass.

**Verification:** `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` (95 tests, OK) and `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` (2/2 passed). Ran in the main checkout (worktrees disabled via `workflow.use_worktrees=false`).

### WR-02: Path-free validation accepts newlines/control chars; the verifier then rejects the writer's own bundle

**Files modified:** `src/macos-host/LFHostDiagnostics.m`, `tests/installed-macos-host/LFHostDiagnosticsTests.m`
**Commit:** 535b281
**Applied fix:** `lf_diag_message_is_path_free` now rejects any character below
`0x20` and `0x7F` (DEL), matching the bounded-identity fields. A `core_message`
containing a newline, CR, or other control character is therefore omitted
fail-closed instead of being published as a multi-line `Message:` field that
`diagnostics_evidence.py` rejects. Extended `lf_test_failure_message_redaction`
with newline, CR, and control-character messages; it asserts those messages are
absent from `failure.json`, `report.json`, and `summary.txt`.

**Verification:** `ctest --test-dir build/macos-player-nes -R '^(host_diagnostics|diagnostics_evidence_contract)$' --output-on-failure` (2/2 passed) and `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` (95 tests, OK). Ran in the main checkout (worktrees disabled via `workflow.use_worktrees=false`).

## Skipped Issues

None.

---

_Fixed: 2026-12-10_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
