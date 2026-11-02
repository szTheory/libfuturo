---
phase: 01-executable-synthetic-session
reviewed: 2026-11-02T01:43:24Z
depth: standard
files_reviewed: 18
files_reviewed_list:
  - CMakeLists.txt
  - README.md
  - cmake/CheckInstrumentationScope.cmake
  - cmake/ExpectNesturbatorLoadFailure.cmake
  - cmake/NesturbatorInstrumented.cmake
  - cmake/ValidateRequiredResults.cmake
  - docs/development.md
  - docs/nesturbator-profile.md
  - docs/nesturbator-seams.md
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/nesturbator_adapter.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/nesturbator_load.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/nesturbator_load_cases.h
  - tests/nesturbator_load_corpus.c
  - tests/nesturbator_load_support.h
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
status: clean
---

# Phase 01: Code Review Report

**Reviewed:** 2026-11-02T01:43:24Z
**Depth:** standard
**Files Reviewed:** 18
**Status:** clean

## Summary

This focused re-review confirms WR-05 is resolved. The checker now tokenizes
compile commands, rejects ASan/UBSan disable flags and frame-pointer removal,
and has four contradictory-flag controls. The maintainer-supplied verification
reports all 10 instrumentation controls passing, 20/20 CTests, and 22/22
required result rows; this reviewer did not rerun tests. The prior review
timestamp was 2026-11-01T23:52:01Z. Its review history and resolved findings
remain below, and the previous Phase 01 findings CR-01 and WR-01 through WR-03
remain preserved in `01-REVIEW-DISPOSITION.md`.

## Current-source recheck — 2026-11-01

Rechecked the seven Phase 02 changes overlapping Phase 01's reviewed surface at
source commit `e23ed6f7b078fc1b0bb104390b115bea78bfd4bb`. The public media
contract now scopes its write generation to a successful content load; the
adapter captures that baseline and rejects a decreasing source counter before
subtracting or copying output. The CMake test target uses the instrumented core,
while the ordinary installed archive remains separate. Required-result
registration, documentation, and the current test records agree. The exact
source run records all 20 CTests and both required installed-consumer checks
passing. No new findings were identified. This is a local source review and
does not extend the historical hosted result.

The shared seam guide's outdated sentence saying CORE-03 and REAL-01 awaited
verification was corrected to match the current Phase 02 report's bounded
scope. The broader parser-safety limit remains explicit.

## Narrative Findings (AI reviewer)

### WR-05: [RESOLVED — original severity: WARNING] Instrumentation scope accepted contradictory disabling flags

**Original issue:** The instrumented-unit check only searched for the positive
`-fsanitize=address,undefined` and `-fno-omit-frame-pointer` substrings. A
compile command could also contain a later `-fno-sanitize=address`,
`-fno-sanitize=all`, or `-fomit-frame-pointer`, while the checker still
accepted that record.

**Resolution:** `cmake/CheckInstrumentationScope.cmake:94-114` tokenizes the
compiler command, requires the positive sanitizer and frame-pointer flags, and
rejects `-fno-sanitize=address`, `-fno-sanitize=undefined`,
`-fno-sanitize=all`, and `-fomit-frame-pointer`. Four synthetic controls cover
those contradictory cases at `cmake/CheckInstrumentationScope.cmake:265-278`
and `:369-372`. `CMakeLists.txt:221-225` and `scripts/check.sh:418-424` now
require the updated ten-control marker.

**Evidence:** The maintainer-supplied focused control run passed all 10 cases;
the supplied canonical run reports 20/20 CTests and 22/22 required rows. No
tests were run by this reviewer.

The following historical findings were independently checked against the
current source and are resolved.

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

_Reviewed: 2026-11-02T01:43:24Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
