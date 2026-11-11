---
phase: quick-261111-lkt
verified: 2026-11-11T21:13:53Z
status: passed
score: 4/4 must-haves verified
covered_files:
  - .planning/workstreams/core-profiles/quick/261111-lkt-harden-api8-source-worktree-fingerprints/261111-lkt-PLAN.md
  - .planning/workstreams/core-profiles/quick/261111-lkt-harden-api8-source-worktree-fingerprints/261111-lkt-SUMMARY.md
  - CMakeLists.txt
  - scripts/check-muhtari-api8.sh
  - scripts/source-worktree-fingerprint.sh
  - tests/installed-consumer/relocate-muhtari-api8.sh
  - tests/muhtari_api8_source_fingerprint_controls.sh
covered_digest: "v4:sha256:bcd343bc385d27149710393230a251c01e4ef072cd2bfd7d58ed72b289d0d422"
behavior_unverified: 0
overrides_applied: 0
---

# Quick 261111-lkt Verification Report

**Goal:** Make API 8 source identity change whenever tracked or untracked build inputs in the declared source roots change.
**Verified:** 2026-11-11T21:13:53Z
**Status:** Passed

## Must-haves

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | API 8 source and relocated-installed reports fingerprint the same complete tracked and untracked input set. | VERIFIED | Both route scripts call `source_worktree_fingerprint`; the helper enumerates `CMakeLists.txt`, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/`. The fresh unfiltered run emitted source and installed reports with the same nonempty fingerprint, `sha256:c2db2b6be9c41414ad6bd30f95dbc155dcbba4841eaacd3a77aedf715d953ffe`. |
| 2 | Tracked edits and untracked additions in each declared root change the digest. | VERIFIED | The required `muhtari_api8_source_fingerprint_controls` CTest passed in the fresh route. Its output records six tracked and six untracked mutations, staging stability, ignored-input inclusion, out-of-root exclusion, fail-closed behavior, deterministic repeats, and hidden sentinel bytes. |
| 3 | Evidence does not reveal source contents. | VERIFIED | The helper emits only the validated 64-character digest; temporary records contain paths, file type/mode, symlink target, and per-file digests. The control confirms its unique source sentinel appears in neither successful nor failed helper output. Route reports contain identity fields and digests only. |
| 4 | Existing report shape, identity checks, dependency surface, and CI job inventory remain intact. | VERIFIED | Source and installed reports retain the existing `source_commit`, `source_worktree_fingerprint`, and `build_fingerprint` fields and pass the required-result validator. The task changed no workflow or dependency manifest; the new control is registered in the existing API 8 CTest inventories. |

## Artifacts and wiring

All five planned artifacts exist and are substantive. All four planned links are present: both route generators and the temporary-repository control source the shared helper, and CMake registers the control in the required API 8 contract inventory.

## Verification evidence

- `./scripts/check-muhtari-api8.sh` — passed on macOS arm64, against source commit `9b15ecca701db382582c4b420a2b0891c9906620`; source and installed route results both passed. The API 8 required test set passed 17/17 in the source build and 7/7 in the relocated installed consumer. Both reports bind the same build fingerprint and source worktree fingerprint.
- Fresh evidence: `build/muhtari-api8/evidence/api8-20261111T211112Z-19824/` (`run_id=api8-20261111T211112Z-19824`). Both required source/installed result rows were registered, enabled, executed, proven, and passed.
- `verify.artifacts` — 5/5 passed. `verify.key-links` — 4/4 verified.
- Static scope check: the implementation changed only `CMakeLists.txt`, the two existing API 8 route scripts, and the helper/control; no CI workflow or dependency manifest changed.

This verifies the exact local API 8 route on macOS arm64. It does not qualify Linux or hosted CI. No manual verification is needed for this tooling change.

---

_Verified: 2026-11-11T21:13:53Z_
_Verifier: gsd-verifier_
