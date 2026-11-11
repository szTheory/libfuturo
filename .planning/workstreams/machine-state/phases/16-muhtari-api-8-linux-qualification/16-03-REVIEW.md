---
phase: 16-muhtari-api-8-linux-qualification
reviewed: 2026-11-11T15:03:01Z
depth: deep
files_reviewed: 7
files_reviewed_list:
  - .github/workflows/muhtari-api8-linux.yml
  - cmake/CheckMuhtariApi8Workflow.cmake
  - tests/muhtari-api8-workflow-contract.cmake
  - CMakeLists.txt
  - scripts/check-muhtari-api8.sh
  - docs/muhtari-profile.md
  - cmake/ValidateMuhtariDocs.cmake
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
  necessity: 0
status: issues_found
---

# Phase 16-03: Code Review Report

**Reviewed:** 2026-11-11T15:03:01Z  
**Depth:** deep  
**Files Reviewed:** 7  
**Status:** issues_found

## Summary

The Linux workflow is narrowly scoped, read-only, pinned, time-bounded, and invokes the complete canonical command. Its structural checker and mutations cover the requested workflow changes. The documentation validator separates the native and browser identities, but it validates only the first matching H2 section for each identity and can miss later duplicate sections with contradictory claims.

## Narrative Findings (AI reviewer)

### WR-01 (WARNING): Duplicate profile sections can evade identity checks

**File:** `cmake/ValidateMuhtariDocs.cmake:30-47, 51-69`
**Issue:** The validator uses `string(FIND)` to select the first occurrence of each H2 heading, then checks only the text up to the next H2. It does not require either heading to be unique or inspect later matching sections. A second `## API 8 ... snapshot qualification` section placed after the browser section can claim the historical v0.11.1/source identity without entering either checked section; the global profile assertions do not reject those old identity strings. The docs contract can therefore pass while the same document contains a contradictory API 8 identity.
**Fix:** Require each identity heading to occur exactly once at an actual H2 line, or validate every section with that heading. Add a mutation control that appends a duplicate API 8 section with the historical identity and requires rejection.

---

_Reviewed: 2026-11-11T15:03:01Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: deep_
