---
phase: 11-mac-browser-player-and-qualification
reviewed: 2026-11-22T20:58:01Z
depth: standard
files_reviewed: 8
files_reviewed_list:
  - examples/web-player/index.html
  - examples/web-player/player.css
  - examples/web-player/player.mjs
  - scripts/check-browser-host-worktree.sh
  - scripts/check-browser-macos-player.sh
  - tests/browser/mac-player-build.test.mjs
  - tests/browser/mac-player-host.test.mjs
  - tests/browser/mac-player.mjs
findings:
  critical: 0
  warning: 4
  info: 0
  total: 4
  necessity: 0
status: issues_found
---

# Phase 11: Code Review Report

**Reviewed:** 2026-11-22T20:58:01Z  
**Depth:** standard  
**Files Reviewed:** 8  
**Status:** issues_found

## Summary

Reviewed the eight requested current-source files against the Phase 11 plans, summaries, UI contract, saved qualification evidence, and `.planning/skills/libfuturo-workflow/SKILL.md`. No critical correctness or security issue was found in the player lifecycle or API 7 browser route. Four warnings remain: both cleanup handlers can stop early after one cleanup failure, the native picker text is clipped at narrow width in the recorded Mac capture, and the qualification route does not exercise the required Shift+Tab case. The worktree helper cleanup concern was already recorded in the Phase 10 review and remains present here.

## Narrative Findings (AI reviewer)

## Warnings

### WR-01: Snapshot cleanup is skipped when evidence preservation fails

**Severity:** WARNING  
**File:** `scripts/check-browser-host-worktree.sh:122-125`  
**Issue:** The `EXIT` trap runs `preserve_evidence` before removing `SNAPSHOT_DIR`. With `set -e`, a failed evidence copy or directory creation exits the trap before `rm -rf "$SNAPSHOT_DIR"`, leaving the full temporary source snapshot behind. This same issue is documented in the Phase 10 review and persists in the current file.
**Fix:** Run evidence preservation and snapshot deletion independently, capture both statuses, and return an error only after the deletion attempt has completed.

### WR-02: One cleanup error skips the remaining temporary-input cleanup

**Severity:** WARNING  
**File:** `scripts/check-browser-macos-player.sh:60-65`  
**Issue:** The `EXIT` trap removes fixtures, the extracted Chrome bundle, and the partial download in sequence. Because the script enables `set -e`, a failure removing the first existing path terminates the function, so later paths are not attempted. For example, a fixture removal error can leave the extracted browser bundle and partial archive in the run/cache directories.
**Fix:** Attempt every cleanup independently, collect the failures, and report cleanup as incomplete after all paths have been processed.

### WR-03: Native file-picker text clips at narrow width

**Severity:** WARNING  
**File:** `examples/web-player/index.html:29-37`; `examples/web-player/player.css:68-87,156-165`  
**Issue:** The native file input remains a full-width inline control with a platform-localized selector button and filename area. The current native Mac 320px capture records the French-localized picker text truncating beside the English page label, making this control harder to read in a supported narrow layout. The page label and accessible name help, but do not make the visible native text fit.
**Fix:** Keep the native file chooser and its accessible name, while making the visible page-level action concise and allowing adjacent picker/status text to wrap or reflow so a longer system-localized label remains readable.

### WR-04: Qualification does not exercise the required Shift+Tab behavior

**Severity:** WARNING  
**File:** `tests/browser/mac-player.mjs:711-723`  
**Issue:** The UI contract requires Shift+Tab to leave the playfield without being captured. The qualification sends plain Tab and Escape, then sends `KeyZ` with `modifiers: 1` (the CDP Alt modifier); it never sends Shift+Tab. Its `modified_key_unhandled` result can therefore pass without checking the specified reverse-focus navigation behavior.
**Fix:** Dispatch Shift+Tab through CDP with the Shift modifier bit, then assert the event was not prevented and focus moved to the expected preceding control. Keep the separate modified-game-key assertion for Alt/Ctrl/Meta/Shift as needed.

---

_Reviewed: 2026-11-22T20:58:01Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_
