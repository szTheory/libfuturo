---
phase: 13-deterministic-nes-replay
reviewed: 2026-12-08T17:09:57Z
depth: standard
files_reviewed: 12
files_reviewed_list:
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
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 13: Code Review Report

**Reviewed:** 2026-12-08T17:09:57Z
**Depth:** standard
**Files Reviewed:** 12
**Status:** clean

## Summary

Re-review of commits `d8765e6`, `ebfc188`, and `e8770c9`, plus the current CTest registration, confirmed that the three previously reported findings and the CTest exit-handling concern are resolved. The report parser and boundary parsers reject duplicate keys; the app context parser rejects non-number values; malformed checkpoint evidence returns a validation error; the focused CTest relies on the Python script's exit status; and replay scratch is removed before the missing-build preflight fails. The Python contract suite passed 30 tests, and the focused native context-validation CTest passed 1/1. The maintainer's exact missing-build preflight probe confirmed scratch removal; this follow-up review did not rerun tests.

## Resolved Findings

- **CR-01 — Resolved:** `unique_json_object` rejects duplicate keys in report, context, consumer, and app result parsing. `test_report_reader_rejects_duplicate_top_level_and_nested_json_keys` covers conflicting report fields.
- **WR-01 — Resolved:** `lf_nes_replay_number_is_integer` now requires an NSNumber backed by a non-floating CFNumber. The native context test exercises string, null, array, dictionary, boolean, float, string schema version, and floating PCM values; its CTest passed.
- **WR-02 — Resolved:** checkpoint-count validation checks app, observations, and checkpoint container types before access. `test_checkpoint_count_cli_fails_cleanly_for_malformed_failed_report` verifies a malformed report returns a normal failure diagnostic.
- **WR-03 — Resolved:** `native_nes_replay_context_validation` no longer sets `PASS_REGULAR_EXPRESSION`, so CTest gates success on the Python test process exit code. The focused CTest passed 1/1 with the current registration.
- **Replay preflight cleanup — Confirmed:** `run_replay` removes the private scratch directory on the missing-build branch before calling `fail`. Scratch is created earlier in the same function, so the cleanup targets the attempt's generated directory; the reported missing-build probe confirmed it was removed.

## Narrative Findings (AI reviewer)

No remaining findings.

---

_Reviewed: 2026-12-08T17:09:57Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
