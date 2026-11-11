---
phase: 16-muhtari-api-8-linux-qualification
reviewed: 2026-11-11T16:42:17Z
depth: standard
files_reviewed: 2
files_reviewed_list:
  - cmake/ValidateMuhtariDocs.cmake
  - docs/muhtari-profile.md
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
  necessity: 0
status: resolved
---

# Phase 16: Code Review Report

**Reviewed:** 2026-11-11T16:42:17Z
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

The revised route-status assertions match the public guide: the complete macOS API 8 routes and API 7 regression are recorded as passed, while hosted Ubuntu qualification remains pending and the emulated Docker run is explicitly excluded. The leading-space scanner handles empty and all-space lines, allows up to three leading spaces for headings and fences, rejects four-space indentation, and leaves tabs for the four-column indentation check. The remaining issue is that section extraction does not use the same indentation rule as heading recognition, which weakens the scoped documentation assertions.

## Warnings

### WR-01: Section extraction ignores indented level-two headings

**File:** `cmake/ValidateMuhtariDocs.cmake:282`
**Classification:** WARNING
**Issue:** `require_unique_heading` recognizes headings after up to three leading spaces (line 246), but the API 8 section ends only at the literal `\n## `; the browser section uses the same boundary rule at line 304. A valid Markdown heading indented by one to three spaces is therefore recognized as a heading but does not terminate the preceding section. If a required API 8 claim is later moved under such a following section, it can still satisfy `_api8_profile_claims`, even though the assertion is intended to validate only the API 8 section. The current guide uses unindented section headings and keeps the new route-status claims in the API 8 section, so its present wording is consistent.
**Fix:** Find section boundaries line by line using the same `markdown_strip_leading_spaces` logic as `require_unique_heading`, and treat a line whose unindented form starts with `## ` and has at most three leading spaces as a boundary. Apply that helper to both API 8 and browser section extraction.

---

_Reviewed: 2026-11-11T16:42:17Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_

## Resolution

The validator now finds the next level-two heading line by line using the same
zero-to-three-leading-space rule as heading recognition. The API 8 and browser
sections both use that boundary scan. A mutation test moves a required API 8
claim beneath a three-space-indented heading and confirms it no longer
satisfies the API 8 scope. The focused four-test contract group passed on
macOS/CMake 4.4.3 and Ubuntu 24.04/CMake 3.28.3 in ARM-host linux/amd64
emulation. The emulated run is parser compatibility evidence, not native Linux
qualification.
