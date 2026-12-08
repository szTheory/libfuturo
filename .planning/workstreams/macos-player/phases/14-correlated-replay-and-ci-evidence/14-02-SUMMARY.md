---
phase: 14-correlated-replay-and-ci-evidence
plan: "02"
subsystem: testing
tags: [macos, nes, replay, ci, diagnostics, privacy]

requires:
  - phase: 13-deterministic-nes-replay
    provides: Generated NROM scenario and independent relocated-consumer and installed-player oracles
provides:
  - Bounded, redacted local failure bundle for generated replay diagnostics
  - Failure-only native CI artifact upload from the canonical local replay path
  - Workflow contract checks for replay command, verifier, output path, upload gate, action pin, and retention
affects: [15-local-player-diagnostics]

actuals:
  tokens: 13752
  tasks: 2
  commits: 3

tech-stack:
  added: []
  patterns:
    - Retain only validated report, selected frames, and compact redacted logs after replay failure
    - Preserve the replay failure status independently from diagnostic packaging and artifact upload
    - Run a standard-library workflow contract checker in native CI preflight

key-files:
  created:
    - tests/installed-macos-host/check_replay_workflow.rb
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-SUMMARY.md
  modified:
    - scripts/check-macos-player.sh
    - tests/installed-macos-host/replay_evidence.py
    - tests/installed-macos-host/test_replay_evidence.py
    - .github/workflows/native.yml
    - docs/native-macos-host.md
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-PLAN.md

key-decisions:
  - Keep local diagnostics failure-only, private, bounded, and unuploaded.
  - Upload the exact validated diagnostics directory only when the canonical native replay step fails, with three-day retention.
  - Treat report images as diagnostic evidence; independent consumer and installed-player fixture checks remain authoritative.

patterns-established:
  - Successful replays remove their run-owned scratch; failed replays retain only an exact validated allowlist.
  - CI reuses the canonical replay command and verifier instead of duplicating the replay implementation in YAML.

requirements-completed: [TIME-01, FRAME-01, CI-01]

coverage:
  - id: D1
    description: Failed local replays retain a bounded, redacted diagnostics bundle while successful replays remove their scratch.
    requirement: CI-01
    verification:
      - kind: unit
        ref: python3 -B tests/installed-macos-host/test_replay_evidence.py
        status: pass
      - kind: integration
        ref: canonical --replay failure controls and failure-bundle validation
        status: pass
    human_judgment: false
  - id: D2
    description: Native CI runs the canonical replay and uploads only its exact failure diagnostics directory.
    requirement: CI-01
    verification:
      - kind: unit
        ref: /usr/bin/ruby tests/installed-macos-host/check_replay_workflow.rb .github/workflows/native.yml
        status: pass
      - kind: other
        ref: actionlint .github/workflows/native.yml and bash -n on the replay step
        status: pass
    human_judgment: false
  - id: D3
    description: Privacy bounds, failure status, and artifact retention are enforced by the report and workflow contracts.
    requirement: CI-01
    verification:
      - kind: unit
        ref: python3 -B tests/installed-macos-host/test_replay_evidence.py
        status: pass
      - kind: other
        ref: ./scripts/check-macos-player.sh --docs
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-08
status: complete
---

# Phase 14 Plan 02: Correlated Replay and CI Evidence Summary

**Failed NES replays now preserve compact local diagnostics, and native CI uploads the same validated bundle for three days.**

## Performance

- **Duration:** Not measured; work resumed from a shared-tree session.
- **Started:** Not recorded.
- **Completed:** 2026-12-08
- **Tasks:** 2
- **Files modified:** 7 implementation, test, and documentation files, plus this summary.

## Accomplishments

- Added failure-only local bundle retention with exact entry allowlists, schema and identity revalidation, private regular-file checks, log redaction, and per-file and total-size limits.
- Kept the original replay failure status even when evidence packaging succeeds or fails. Failed app checks retain available event, frame, and compact app-log evidence.
- Wired native CI to the same canonical replay and report verifier, then upload only the validated diagnostics directory when that replay step fails. The artifact uses the repository's existing pinned action and expires after three days.
- Added workflow mutation controls for the replay/verifier command, output ordering and paths, failure condition, action pin, missing-file policy, retention, and recurring preflight gate.

## Task Commits

1. **Task 1 tests:** `226d44d` — `test(14-02): add replay failure bundle controls`
2. **Task 1 implementation:** `3921f74` — `feat(14-02): retain validated replay failure evidence`
3. **Task 2:** `f6fe4a3` — `feat(14-02): upload replay diagnostics from native CI`

**Plan metadata:** recorded separately with this summary and security verification.

## Files Created/Modified

- `scripts/check-macos-player.sh` — captures app output and preserves validated failure evidence without masking replay errors.
- `tests/installed-macos-host/replay_evidence.py` — validates and publishes bounded redacted failure bundles.
- `tests/installed-macos-host/test_replay_evidence.py` — covers bundle contents, bounds, status preservation, cleanup, and invalid inputs.
- `tests/installed-macos-host/check_replay_workflow.rb` — checks native workflow wiring and negative controls.
- `.github/workflows/native.yml` — runs canonical replay and uploads only its failure bundle.
- `docs/native-macos-host.md` — documents local retention and the three-day CI artifact limit.
- `.planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-PLAN.md` — records the corrected native workflow checker invocation and pinned action contract.

## Decisions Made

- Keep local diagnostics on disk only after failure; do not add local upload behavior.
- Keep the CI artifact path bound to the exact replay step output and require both workflow failure and replay-step failure.
- Retain selected images for diagnosis without allowing them to override either independent fixture oracle.

## Deviations from Plan

None. Review findings were resolved within the accepted plan scope: the workflow checker now runs in native CI, and app failure output is retained when available.

## Issues Encountered

- A system-wide process listing was denied by the sandbox. The native integration control completed with `app-shutdown=confirmed`; its test process exited successfully. The task-specific temporary directory is scheduled for cleanup after closeout.
- The first local YAML extraction command selected a nonexistent job key; the corrected command selected `jobs.native`, and `actionlint`, YAML parsing, and replay-step shell parsing passed.

## Threat Flags

No unresolved threats were found in the Plan 14-02 register. See `14-02-SECURITY.md` for the threat-by-threat evidence and audit record.

## Checks Run

- `python3 -B tests/installed-macos-host/test_replay_evidence.py` — **PASS**, 49 tests.
- Native replay integration — **PASS**: two repeated runs matched; app shutdown was confirmed; a wrong checkpoint and app mismatch remained failures; failure bundles validated; successful scratch was removed; invalid bundles were refused.
- `/usr/bin/ruby -c tests/installed-macos-host/check_replay_workflow.rb` and the checker with native-only and optional Linux consistency inputs — **PASS**, 13 negative controls.
- `./scripts/check-macos-player.sh --docs` — **PASS**.
- `actionlint .github/workflows/native.yml`, YAML parsing, `bash -n` on the replay step, and `git diff --check` — **PASS**.

## User Setup Required

None.

## Next Phase Readiness

Plan 14-02 is implemented. Phase 14 still needs its phase-level goal verification and roadmap update before Phase 15 begins.

---
*Plan: 14-02*
*Completed: 2026-12-08*

## Self-Check: PASSED

The summary and workflow checker exist, and task commits `226d44d`, `3921f74`, and `f6fe4a3` are ancestors of the current HEAD.
