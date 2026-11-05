---
phase: quick-261104-r9m
plan: "01"
subsystem: developer-tooling
tags: [apple-clang, static-analysis, cmake]
requires: []
provides:
  - Opt-in analyzer that replays Apple Clang flags from CMake compile databases.
  - Local measurement and diagnostic triage for the SDK and native-host configurations.
affects: [developer-workflow, static-analysis]
actuals:
  tasks: 1
  commits: 2
tech-stack:
  added: [Python standard library]
  patterns: [compile-command-replay, advisory-diagnostics]
key-files:
  created:
    - scripts/analyze_compile_commands.py
    - .planning/quick/261104-r9m-evaluate-an-advisory-apple-clang-analyze/261104-r9m-PLAN.md
  modified:
    - docs/development.md
    - .planning/research/software-quality-audit-2026-11-04.md
    - .planning/STATE.md
key-decisions:
  - Keep analysis opt-in and local; do not add it to the canonical check or hosted CI.
  - Use generated compile commands and skip build-tree/dependency translation units.
patterns-established:
  - Findings remain advisory while malformed databases and failed compiler invocations fail the command.
requirements-completed: []
coverage:
  - id: ANALYZER-01
    description: The driver consumes CMake compile databases, analyzes first-party compile configurations, and reports findings and elapsed time.
    requirement: Quick task experiment
    verification:
      - kind: integration
        ref: .planning/quick/261104-r9m-evaluate-an-advisory-apple-clang-analyze/261104-r9m-SUMMARY.md#compile-database-run
        status: pass
    human_judgment: false
  - id: ANALYZER-02
    description: The analyzer remains opt-in and does not modify canonical verification or hosted CI.
    requirement: User scope constraint
    verification:
      - kind: other
        ref: .planning/quick/261104-r9m-evaluate-an-advisory-apple-clang-analyze/261104-r9m-SUMMARY.md#scope
        status: pass
    human_judgment: false
completed: 2026-11-04
status: complete
---

# Quick 261104-r9m Summary

**The compile-database analyzer is implemented as an opt-in local command. The run took 40.92 seconds and found two low-priority test cleanups plus two known heuristics; it found no new correctness defect.**

## Implementation

- Added `scripts/analyze_compile_commands.py`, using only Python's standard library. It replays the compiler and target-specific flags in CMake compile records, checks the compiler is Apple Clang, and analyzes only sources inside this checkout and outside each build tree.
- Findings do not fail the command. Invalid databases, missing compilers, and failed analysis invocations do.
- Documented the command and its limits in `docs/development.md`, and updated the software-quality audit with the run and its recommendation.

## Compile database run

Command:

```sh
python3 scripts/analyze_compile_commands.py \
  build/quick-261104-mjg-sdk/compile_commands.json \
  build/quick-261104-mjg-host/compile_commands.json
```

Apple Clang 21.0.0 analyzed 66 first-party compile records from the SDK and native-host build databases. It skipped 53 dependency/build-tree records, collapsed 12 duplicate invocations, and ran 54 distinct compile configurations across 31 source files. Total elapsed wall time was 40.92 seconds; all invocations succeeded and the process exited 0 with findings present.

There were seven warning headers at four distinct sites:

| Site | Triage |
| --- | --- |
| `tests/nesturbator_session.c:2420` | Redundant `fd = -1` after a successful close immediately before returning. Low-priority test-code cleanup. |
| `tests/nesturbator_load_corpus.c:2554` | A generation assignment is overwritten with zero before the loop that uses it. Low-priority test-code cleanup. |
| `tests/installed-macos-host/LFHostTests.m:814` | `retainedMutation = nil` releases a copied block before the weak-lifetime assertion. The assignment has an ARC lifetime side effect despite its value not being read. |
| `tests/installed-macos-host/LFContentReader.m:70` | Existing Cocoa heuristic recommends a non-void return for a private helper that writes an optional `NSError **`; it does not indicate a behavior defect. This warning appeared in four compile configurations. |

The earlier direct analyzer pilot found the nil argument in `main.m`; the compile-database scan after the fix reported no warning there. The expanded scan adds build-configuration coverage but its new findings are mostly low-value cleanup or heuristics.

## Recommendation

Keep the driver available for occasional local use. The earlier real nil-argument finding demonstrates potential value, while this broader run's roughly 41-second cost and low-signal findings do not justify running it in every canonical check or hosted CI job. No new dependency is needed.

## Verification

- `python3 -m py_compile scripts/analyze_compile_commands.py` — passed.
- `python3 scripts/analyze_compile_commands.py --help` — passed.
- Compile-database scan — exited 0, with all 54 analysis invocations successful; warnings remained advisory.
- `git diff --check` — passed.
- No application tests, canonical suite, hosted CI, or upstream repository operation was run.

## Scope

No hosted workflow or `scripts/check.sh` changes were made. The existing warnings were triaged and left unchanged. This result covers only the local macOS arm64 compile configurations in the two existing build trees; it does not qualify another platform or toolchain. Phase 9's release-evidence stop remains unchanged.

---
*Quick task: 261104-r9m*
*Recorded: 2026-11-04*
