---
phase: 01-executable-synthetic-session
reviewed: 2026-11-01T17:37:26Z
depth: standard
files_reviewed: 20
files_reviewed_list:
  - .gitignore
  - CMakeLists.txt
  - include/libfuturo/libfuturo.h
  - src/synthetic.c
  - examples/synthetic/main.c
  - scripts/check.sh
  - tests/synthetic_session.c
  - tests/synthetic_oracle.h
  - tests/synthetic_boundaries.c
  - cmake/ExpectOracleFailure.cmake
  - cmake/NesturbatorProbe.cmake
  - tests/nesturbator_probe.c
  - docs/synthetic-profile.md
  - docs/nesturbator-seams.md
  - README.md
  - docs/development.md
  - docs/ci-activation.md
  - .github/workflows/native.yml
  - cmake/CheckWorkflow.cmake
  - LICENSE
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
status: clean
---

# Phase 01: Code Review Report

**Reviewed:** 2026-11-01T17:37:26Z
**Depth:** standard
**Files Reviewed:** 20
**Status:** clean

## Summary

The focused re-review confirms both findings from the prior report are
resolved. The trigger checker now rejects alternate event syntax, and the
public contract now states that audio and video spans must not overlap while
permitting adjacent spans. The supplied canonical-check evidence records all
14 CTests and the installed consumer route passing. No tests or builds were run
by this reviewer. The original finding descriptions remain below as resolved
history; the previous Phase 01 findings CR-01 and WR-01 through WR-03 remain
preserved in `01-REVIEW-DISPOSITION.md`.

## Narrative Findings (AI reviewer)

No current findings. The following historical findings were independently
checked against the current source and are resolved.

### CR-02: [RESOLVED — original severity: BLOCKER] Escaped YAML event key bypasses the manual-only gate

**Original issue:** The trigger checker recognized only literal bare keys and
quoted keys containing plain letters, digits, `_`, or `-`. A valid YAML event
key such as `"\u0070ush":` resolves to `push`, but did not match those
branches. With `workflow_dispatch:` present, the checker could accept a
workflow that also ran on pushes. The earlier negative controls did not cover
escaped keys.

**Resolution:** `cmake/CheckWorkflow.cmake:42-79` now accepts only the narrow
literal workflow structure and fails closed on other syntax inside `on:`.
`scripts/check.sh:61-69` passes negative-control text through `ENVIRON`, and
`scripts/check.sh:87-93` requires escaped-key and merge-key controls to be
rejected alongside the existing event-key controls.

**Evidence:** `evidence/refresh-check.log` records the authored workflow being
accepted and all five extra-event controls being rejected. The supplied
`evidence/refresh-required-results.tsv` records 14/14 CTests plus the installed
consumer save/restart route passing.

### WR-04: [RESOLVED — original severity: WARNING] Overlapping audio and video spans can corrupt successful output

**Original issue:** The public request had separate audio and video pointers
but no non-overlap precondition. If both pointed at the same four-byte region,
the synthetic implementation wrote audio and then overwrote it with video
while reporting both outputs valid.

**Resolution:** `include/libfuturo/libfuturo.h:98-101`,
`docs/contract.md:47-49`, and `docs/synthetic-profile.md:114` now make disjoint
audio/video spans a host precondition, explicitly permit adjacent spans, and
state that runtime overlap detection is not promised. The API no longer implies
that overlapping spans are a supported call.

**Evidence:** `tests/synthetic_boundaries.c:1188-1219` checks adjacent spans
with literal audio and video values and guard bytes. The supplied canonical
check evidence records the boundary CTest passing.

---

_Reviewed: 2026-11-01T17:37:26Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
