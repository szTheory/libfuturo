---
phase: 07-exact-a78-and-dmg-consumer-qualification
plan: 02
subsystem: testing
tags: [linux, ubuntu-24.04, api-7, a78, dmg, qualification, docker]
requires:
  - phase: 07-exact-a78-and-dmg-consumer-qualification
    provides: Fail-closed local Ubuntu target/path-denial preflight and exact A78 source/relocated consumer route.
provides:
  - Exact GabbaBoy DMG source and relocated installed-consumer qualification.
  - Combined evidence validator binding both profiles, route identities, and latest-attempt status.
  - Complete 11-row API coverage matrix with explicit unsupported and unrun boundaries.
affects: [phase-07-verification, phase-08-ubuntu-desktop-feasibility]
actuals:
  tokens: not-measured
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Recompute the selected source-input fingerprint at report validation time.
    - Bind copied and run-scoped preflight evidence to the selected route ID and exact emulated target.
key-files:
  created:
    - scripts/validate-linux-api7-qualification.py
    - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-QUALIFICATION.json
  modified:
    - scripts/check-linux-api7-profile-consumers.sh
    - tests/installed-consumer/relocate-linux-denied-stage.sh
    - tests/installed-consumer/muhtari_session.c
    - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-QUALIFICATION.md
    - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-COVERAGE.md
    - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-VALIDATION.md
key-decisions:
  - "Treat the refreshed local Docker Ubuntu x86_64 routes as local emulated evidence only; desktop, hosted, hardware, and DMG save lifecycle remain unrun."
  - "Keep DMG snapshot capability marked supported while leaving snapshot lifecycle unrun; capability reporting is not lifecycle qualification."
  - "Use Python 3.8-compatible suffix parsing because the wrapper accepts any python3 and this evidence helper needs no newer runtime."
  - "Order attempts by UTC run-start identity rather than filesystem mtime so a late-finishing older run cannot hide a newer failed preflight."
patterns-established:
  - "Latest-run selection considers failed, incomplete, unsupported, and run-scoped preflight artifacts, and uses the timestamp embedded in the run ID."
  - "Evidence validation recomputes the selected source fingerprint and cross-binds route, preflight, target, package, fixture, binary, and result identities."
requirements-completed: [QUAL-02, VERIFY-06]
coverage:
  - id: D1
    description: Exact A78 and DMG profiles pass source and relocated installed public consumers with generated fixtures and refusal controls.
    requirement: QUAL-02
    verification:
      - kind: integration
        ref: "scripts/check-linux-api7-profile-consumers.sh --profile a78; evidence/linux-api7-a78-20261122T003337Z-84957"
        status: pass
      - kind: integration
        ref: "scripts/check-linux-api7-profile-consumers.sh --profile dmg; evidence/linux-api7-dmg-20261122T003417Z-3119"
        status: pass
    human_judgment: false
  - id: D2
    description: Combined evidence validates exact source, package, fixture, consumer, target, test, and latest-attempt identities and rejects contradictions.
    requirement: VERIFY-06
    verification:
      - kind: integration
        ref: "scripts/check-linux-api7-profile-consumers.sh --validate-evidence; 07-QUALIFICATION.json"
        status: pass
      - kind: other
        ref: "07-REVIEW.md"
        status: pass
    human_judgment: false
duration: not-measured
completed: 2026-11-21
status: complete
---

# Phase 7 Plan 02 Summary

**The exact A78 and DMG API 7 source and relocated consumers pass, with current source identity and evidence contradictions checked before qualification is reported.**

## Accomplishments

- Added the A78 default media refusal check: copy and import return `LF_UNSUPPORTED`; output bytes and metadata remain unchanged. The source and relocated routes both exercise it.
- Ran the exact DMG source and relocated public-consumer inventories. Each route passed all seven focused tests, including generated battery-media behavior and refusal controls.
- Added a standard-library evidence validator that recomputes the selected source-input fingerprint, binds both route and preflight records to their run IDs and target, and chooses attempts by UTC run-start IDs rather than mutable filesystem timestamps.
- Regenerated the local qualification report and updated the 11-row API matrix. Nine deliberate source, profile, package, fixture, binary, preflight-target, result, fingerprint, and latest-attempt contradictions were rejected. The latest-attempt control makes an older passing run look newer by filesystem mtime and confirms the newer unsupported attempt is selected and rejected.
- Updated the reviewer report after resolving the Python 3.8 portability warning and the adversarial latest-attempt ordering finding. Both final reviews are clean; local hosted, Ubuntu desktop, hardware, and DMG save-file lifecycle remain unrun.

## Task Results

1. **Qualify DMG source and relocated consumers:** passed. Exact GabbaBoy 0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, profile `gabbaboy-dmg-v1`, and configuration `gabbaboy-dmg-default` passed 7/7 source and 7/7 relocated tests. Run: `linux-api7-dmg-20261122T003417Z-3119`.
2. **Bind profile results and reject contradictory evidence:** passed. The current source fingerprint is `1625a07eec958ea5c28c3d8e06e57ccb136c1678cfe4a6d07f57073e05cbc403`. A78 passed 4/4 source and 4/4 relocated tests in run `linux-api7-a78-20261122T003337Z-84957`; the combined report selects both runs and rejects all nine contradiction controls.

## Evidence Limits

The exact target is Ubuntu 24.04 x86_64 in pinned local `linux/amd64` Docker under emulation by the `linux/aarch64` Docker Desktop daemon. This is local source/relocated package evidence. It is not native desktop, hosted CI, hardware, DMG save-file lifecycle, or snapshot lifecycle evidence. The native Chrome/Keychain safety stop, Firefox one-attempt stop, NES receipt gate, Playstead pause, and hosted exact-source binding remain unchanged.

## Closeout

No new dependency was added. No native browser or Keychain action occurred. Production and evidence files remain in the existing shared dirty worktree; no commit was made because staging shared tracked-file diffs would include unrelated work. The worktree was not cleaned or reset.

---
*Phase: 07-exact-a78-and-dmg-consumer-qualification*
*Plan: 02*
*Completed: 2026-11-21*
