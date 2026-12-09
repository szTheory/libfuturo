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
  commits: 6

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
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/REVIEW.md
    - .planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-REVIEW-DISPOSITION.md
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
4. **Review fixes (partial capture, PNG bounds, synchronized status):** `a23e4b5` — `fix(14): preserve partial replay evidence safely` and `a701856` — `test(14): cover partial replay evidence and event bounds`
5. **Review fixes (duration-overrun trim, advance lifecycle, CI replay-host build):** `0fd27ee` — `fix(14-02): bound overrun replay evidence and build the CI replay host`

**Plan metadata:** recorded separately with this summary and security verification.

## Files Created/Modified

- `scripts/check-macos-player.sh` — captures app output and preserves validated failure evidence without masking replay errors.
- `tests/installed-macos-host/replay_evidence.py` — validates and publishes bounded redacted failure bundles.
- `tests/installed-macos-host/test_replay_evidence.py` — covers bundle contents, bounds, status preservation, cleanup, and invalid inputs.
- `tests/installed-macos-host/check_replay_workflow.rb` — checks native workflow wiring and negative controls.
- `.github/workflows/native.yml` — builds the experimental NES replay host, runs the canonical replay, and uploads only its failure bundle.
- `docs/native-macos-host.md` — documents local retention, the three-day CI artifact limit, and the in-limit prefix for an overrun capture.
- `.planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-PLAN.md` — records the corrected native workflow checker invocation and pinned action contract.
- `.planning/workstreams/macos-player/phases/14-correlated-replay-and-ci-evidence/14-02-REVIEW-DISPOSITION.md` — records the review findings and their resolution.

## Decisions Made

- Keep local diagnostics on disk only after failure; do not add local upload behavior.
- Keep the CI artifact path bound to the exact replay step output and require both workflow failure and replay-step failure.
- Retain selected images for diagnosis without allowing them to override either independent fixture oracle.

## Deviations from Plan

- The plan assumed the existing native package build produced the experimental NES replay host. It does not: only the `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1` branch creates `build/macos-player-nes`. Added a canonical experimental build step before the replay step and extended `check_replay_workflow.rb` to require it. A clean local build measured 80 s, so the 20-minute job timeout is retained.
- WR-05 remains a documented, non-blocking test gap: the producer-side overrun trim is exercised only by a >15 s overrun. The validator-side duration bound and the failure-bundle controls are covered. Follow-up is recorded in [14-02-REVIEW-DISPOSITION.md](14-02-REVIEW-DISPOSITION.md).

## Issues Encountered

- The canonical replay integration's relocated-package privacy preflight uses `sandbox-exec`, which the default command sandbox denies. The harmless preflight and the integration both passed outside that sandbox; the terminal result is `result=pass`.
- The canonical experimental build's local CTest run reports three failures (`host_tracer`, `host_dmg_session`, `host_nes_session`). Those tests build from `tests/installed-macos-host/LFHostTests.m`, which carries large uncommitted changes from another workstream; the file is outside Phase 14's changed set and mapped checks. The Phase 14 replay, contract, workflow, and docs checks pass.
- The first local YAML extraction command selected a nonexistent job key; the corrected command selected `jobs.native`, and `actionlint`, YAML parsing, and replay-step shell parsing passed.

## Threat Flags

No unresolved threats were found in the Plan 14-02 register. See `14-02-SECURITY.md` for the threat-by-threat evidence and audit record.

## Checks Run

- `python3 -B tests/installed-macos-host/test_replay_evidence.py` — **PASS**, 55 tests.
- Canonical replay integration (unsandboxed; the nested `sandbox-exec` privacy preflight is denied in the default command sandbox) — **PASS**: `repeated=2 compare=pass app-shutdown=confirmed wrong-checkpoint=1 app=skipped app-checkpoint-mismatch=failed app-partial-evidence=retained failure-bundles=validated success-scratch=removed invalid=refused result=pass`.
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
