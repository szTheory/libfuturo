---
phase: 07-exact-a78-and-dmg-consumer-qualification
reviewed: 2026-12-06T17:28:09Z
depth: standard
files_reviewed: 9
files_reviewed_list:
  - CMakeLists.txt
  - cmake/ExpectMuhtariOracleFailure.cmake
  - scripts/check-linux-api7-profile-consumers.sh
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/relocate-linux-denied-stage.sh
  - tests/installed-consumer/muhtari_session.c
  - scripts/validate-linux-api7-qualification.py
  - scripts/source-worktree-fingerprint.sh
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 07: Code Review Report

## December 6 refresh

The scoped review found one validator warning. The targeted re-review found no open issues after the fix.

### WR-14: Native Docker receipts rejected by the validator

The route already checked execution mode against the preflight daemon architecture, but an earlier guard also required emulation. Report creation and validation assumed emulation as well. The corrected validator derives the shared execution mode from both validated preflights and rejects a contradictory report target. Copied receipts exercised the native metadata path and rejection of mixed and contradictory modes. The live run uses emulation. [Validator](../../../../../scripts/validate-linux-api7-qualification.py)

## November 22 review

**Reviewed:** 2026-11-22T00:37:46Z  
**Depth:** standard  
**Files Reviewed:** 5  
**Status:** clean

## Summary

The validator parses with Python 3.8 grammar, uses suffix slicing, and contains no remaining Python 3.9-only APIs identified in this review. Latest-attempt selection sorts strict run-start IDs instead of filesystem modification times; its negative control gives a later run ID older mtimes and confirms that the incomplete attempt is rejected. The refreshed report selects A78 `linux-api7-a78-20261122T003337Z-84957` and DMG `linux-api7-dmg-20261122T003417Z-3119`; route and preflight IDs match. Both routes have the same current selected-input fingerprint (`1625a07e…e05cbc403`), which was independently recomputed from the checkout. Their reports retain exact passing source and relocated test inventories, matching fixtures and archives, and external work as not run. All findings are resolved.

## Narrative Findings (AI reviewer)

No open findings.

### Resolved Findings

- **CR-01 (BLOCKER, resolved):** The main runner rejects `DOCKER_HOST` and `DOCKER_CONTEXT`, verifies a local Unix context and pins Docker calls to it. The adapter independently checks and pins context for direct invocation.
- **CR-02 (BLOCKER, resolved):** The validator recomputes the selected-input fingerprint and requires it to match the report and route evidence. The current fingerprint matches both final routes and `07-QUALIFICATION.json`.
- **WR-01 (WARNING, resolved):** Toolchain identity binds the run-owned tag to the pinned local image ID and validates actual rootfs layer ancestry.
- **WR-02 (WARNING, resolved):** A78 and DMG fixture gates validate strict SHA-256 syntax, exact byte counts and source/relocated equality before passing.
- **WR-03 (WARNING, resolved):** Source and relocated archive maps are validated and compared exactly, including required core archives.
- **WR-04 (WARNING, resolved):** Fingerprint evidence names the selected input scope rather than claiming full-checkout coverage.
- **WR-05 (WARNING, resolved):** Failed path-isolation probe output is retained and its path recorded.
- **WR-06 (WARNING, resolved):** Fingerprint-gate failures preserve status, captured values and scratch/evidence locations.
- **WR-07 (WARNING, resolved):** The pre-existing unused Select-oracle local was removed; it was not a Phase 7 defect.
- **WR-08 (WARNING, resolved):** The unused embedded-runner fingerprint parameter and argument were removed.
- **WR-09 (WARNING, resolved):** The relocated-consumer adapter applies local Unix context checks for direct invocations.
- **WR-11 (WARNING, resolved):** The validator requires preflight evidence to match the selected run ID and compares the copied record to the run-scoped record.
- **WR-12 (WARNING, resolved):** Python 3.8-compatible suffix slicing replaced `str.removesuffix()`; the inspected validator uses no other Python 3.9-only APIs.
- **WR-13 (WARNING, resolved):** Latest-run selection no longer relies on mutable filesystem mtimes. The validator orders strict run-start IDs and its negative control proves that a later incomplete attempt with regressed mtimes prevents an older pass from being selected.

The refreshed qualification report records the current fingerprint, correct run-bound preflight target metadata, exact A78 (4 source/4 relocated) and DMG (7/7) inventories, nine rejected mutation controls including latest-attempt selection, and hosted/desktop/hardware and DMG save lifecycle as not run.

---

_Reviewed: 2026-11-22T00:37:46Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_
