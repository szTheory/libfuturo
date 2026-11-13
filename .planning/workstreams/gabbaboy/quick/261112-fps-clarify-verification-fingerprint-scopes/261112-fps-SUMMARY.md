---
phase: quick-261112-fps
plan: "01"
subsystem: evidence-reporting
tags: [gabbaboy, nesturbator, evidence, ctest]
requires: []
provides:
  - Explicitly scoped fingerprint keys in future aggregate verification identity records.
  - A required focused regression for identity serialization and refusal cases.
affects: [verification-identity, gabbaboy-evidence, nesturbator-evidence]
actuals:
  tasks: 1
  commits: 1
plan_head_before: 7c1710b2a876d814dfe3bdc248067a9b79cb2943
plan_head_after: 0c3e462f207ce1419b9de41ea4d4f04fbf648f7f
tech-stack:
  added: []
  patterns: [scoped line-oriented evidence fields, required dependency-free shell control]
key-decisions:
  - "Keep existing route-local report fields stable; disambiguate only the aggregate identity record."
  - "Preserve the original archived evidence unchanged and record that the new labels apply to subsequent canonical runs."
requirements-completed: []
coverage:
  - id: Q1
    description: "Aggregate identity serialization distinguishes the Nesturbator battery snapshot fingerprint from the GabbaBoy source/build-input identity."
    verification:
      - kind: unit
        ref: "ctest --test-dir build/check --output-on-failure --no-tests=error -R '^verification_identity_fields$'"
        status: pass
      - kind: unit
        ref: "required-tests.txt vs scripts/check.sh expected inventory comparison (52 entries)"
        status: pass
    human_judgment: false
  - id: Q2
    description: "The helper rejects missing, duplicate, or malformed identity inputs; documentation and CMake contracts remain valid."
    verification:
      - kind: unit
        ref: "bash tests/verification_identity_fields.sh"
        status: pass
      - kind: unit
        ref: "cmake -P cmake/CheckContract.cmake"
        status: pass
      - kind: unit
        ref: "bash -n and shellcheck for helper/control scripts; git diff --check"
        status: pass
    human_judgment: false
duration: not measured
completed: 2026-11-12
status: complete
---

# Quick 261112-fps Summary

**Scoped the aggregate verification fingerprints so the Nesturbator battery snapshot and GabbaBoy build-input digest cannot be mistaken for each other.**

## Accomplishments

- Added `nesturbator_battery_snapshot_source_worktree_fingerprint` and `gabbaboy_source_build_inputs_fingerprint` to future aggregate identity records, with the GabbaBoy source commit alongside its digest.
- Kept existing source/installed route report keys unchanged; the route validator already checks that GabbaBoy pair against the declared-build-input fingerprint.
- Added a required CTest control for correct output plus missing, duplicate, and malformed inputs, and documented the aggregate keys.
- Preserved the already archived milestone evidence as historical output; no qualification claim or external gate changed.

## Checks

- `bash tests/verification_identity_fields.sh` — passed all positive and refusal cases.
- `cmake -S . -B build/check` — passed; existing pinned core checkouts were reused.
- `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^verification_identity_fields$'` — passed.
- Generated required-test manifest matched the canonical expected list (52 entries).
- `cmake -P cmake/CheckContract.cmake`, `bash -n`, targeted `shellcheck`, and `git diff --check` — passed.
- The full `./scripts/check.sh` canonical route was not rerun; the change affects report labels only and the new control ran directly.

## Commit

- `0c3e462f207ce1419b9de41ea4d4f04fbf648f7f` — `fix(evidence): label route fingerprint scopes`

## Limits

This fixes future `verification-identity.txt` output. The v1.0 archived report retains the original generic alias and remains valid because its route reports and validator agree. No full canonical qualification route, hosted CI, release, tag, or publication was run.
