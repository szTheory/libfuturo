---
phase: 02-cgb-public-consumer-qualification
plan: 03
subsystem: packaging-and-verification
tags: [gabbaboy, cgb, installed-consumer, evidence, macos]
requires:
  - phase: 02-01
    provides: CGB source profile and independent generated-fixture oracle
  - phase: 02-02
    provides: mode, refusal, continuation and buffer-boundary behavior
provides:
  - Relocated installed CGB consumer proof with exact source/fixture/package identity
  - Required CGB result rows and wrong-oracle/identity rejection controls
  - Public profile support limits and fixture provenance
affects: [future-gabbaboy-profiles, product-roadmap, release-planning]
actuals:
  tokens: 9500
  tasks: 3
  commits: 0
tech-stack:
  added: []
  patterns: [reuse the canonical installed route and fail-closed result validator, scope route fingerprints from their authoritative reports]
key-files:
  created:
    - docs/support/gabbaboy-cgb-v1.md
  modified:
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-gabbaboy.sh
    - cmake/ValidateGabbaBoyResults.cmake
    - cmake/ExpectGabbaBoyOracleFailure.cmake
    - cmake/CheckWorkflow.cmake
    - tests/gabbaboy_result_controls.cmake
    - scripts/check.sh
    - scripts/verification-identity-fields.sh
    - tests/verification_identity_fields.sh
    - docs/gabbaboy-profile.md
    - tests/fixtures/gabbaboy/README.md
key-decisions:
  - "Add CGB source and installed evidence to the current required route and existing CI job; do not add jobs, dependencies, caching or sharding without measured value."
  - "Keep hosted current-profile evidence unsupported because the checkout has no matching remote/ref binding."
  - "Treat this SDK/profile milestone as non-installable; no app bundle or product release was produced."
requirements-completed: [CONS-02, COMPAT-02, CI-02, DOC-02]
coverage:
  - id: D1
    description: The same CGB consumer cases pass from a relocated installed package with checkout/build access unavailable.
    requirement: CONS-02
    verification:
      - kind: e2e
        ref: "scripts/check.sh#installed_gabbaboy_cgb route; build/check/verification-identity.txt"
        status: pass
    human_judgment: false
  - id: D2
    description: Required-result validation accepts matching source/installed reports and rejects stale or deliberately altered CGB evidence.
    requirement: CI-02
    verification:
      - kind: integration
        ref: "scripts/check.sh#55 CTests and required_result_validation 68/68"
        status: pass
    human_judgment: false
  - id: D3
    description: Profile and fixture documentation distinguish local CGB-CPU-E generated-fixture proof from unqualified games, hardware and platforms.
    requirement: DOC-02
    verification:
      - kind: other
        ref: "scripts/check.sh#contract_traceability; scripts/check-muhtari-api8.sh#docs-contract tests"
        status: pass
    human_judgment: false
duration: "not reliably measured across the active sessions"
completed: 2026-11-13
status: complete
---

# Plan 02-03 Summary

**Relocated installation now proves the same generated CGB modes and failure boundaries with identity-bound evidence and bounded support claims.**

## Accomplishments

- Extended the installed consumer to nine downstream cases and paired its report with the source route and selected fixture.
- Added CGB rows to the canonical required-result validator and channel/mode/count/progress negative controls.
- Kept the native CI workflow topology unchanged while updating its source contract to match the already-present macOS player build step.
- Added support and fixture-provenance documentation limited to local macOS arm64 CGB-CPU-E generated-fixture evidence.

## Task Commits

No task commits were made during execution; changes remained in the shared worktree pending phase review and scoped closeout.

## Decisions Made

- Reused the existing installed-consumer route and validators instead of creating a separate workflow or dependency.
- Used the battery source report—not the required-result TSV—as the authoritative source for its scoped fingerprint, while preserving the TSV as outcome rows.
- Did not dispatch hosted CI because the checkout has no remote/ref binding for the exact tested source.
- No software release or Applications install is due: this milestone produces an SDK/profile and no user-facing `.app` artifact.

## Deviations from Plan

### Auto-fixed issues

1. **Workflow contract drift:** `cmake/CheckWorkflow.cmake` rejected the tracked workflow's existing player package/archive step. Updated the checker to match the actual workflow contract without changing the workflow.
2. **Fingerprint input mismatch:** the identity helper received `required-results.tsv`, which has route rows and no source fingerprint. It now extracts the single fingerprint from the source battery report and leaves outcome rows in their original table.
3. **Proof marker drift:** the required-result marker still named the previous three-case identity-control output. Updated it to match the four explicit malformed/missing/duplicate controls.

These were found by the canonical route. Focused helper tests and the final canonical pass now cover the corrected evidence shape.

## Verification

- Final `./scripts/check.sh`: 55/55 CTests, all three relocated installed consumer routes passed, required results 68/68.
- Final `./scripts/check-muhtari-api8.sh`: 17/17 CTests across NTSC/PAL profile, installed, contract and evidence checks.
- Native app launch testing ran outside the sandbox per project guidance. No hosted CI or product release was run.
- The final canonical route includes the isolated and unsandboxed LaunchServices host subsets, merged in canonical evidence order. The final host evidence was accepted by the required-result validator.

## Review Follow-up and Recovery

- Fixed WR-01 by guarding the audio boundary test's produced-sample and sentinel loops before indexing the caller buffer.
- Fixed WR-02 by correcting the validator's source-consumer count comment and updating the public guide to the current 10 source / 9 installed cases and local qualification scope.
- The first final `scripts/check.sh` run passed all 55 CTests but found a stale expected-proof marker: the host evidence control now reports `launchservices-stage`. Added that marker, passed the focused `required_result_controls` test, then passed one final canonical rerun with all 68 required rows.
- The checkout/build path-isolation regression was removed from live directory permissions. Current tests use a per-process deny profile; permission restoration probes run only against disposable scratch directories. `.planning/WORKFLOW.md` records this default and the reason Docker is unsuitable for native macOS host checks.

## Efficiency and Lessons

- Final canonical CTest time was 244 seconds; configure/build took 2/4 seconds, and the three additional relocated routes took 45/34/23 seconds. API 8 CTest time was 72.45 seconds, with configure/build/install at 1/1/0 seconds. The slowest canonical cases were the native host route (67.16 seconds) and Nesturbator load corpus (55.97 seconds). These are local measurements and do not establish a hosted critical-path bottleneck or a safe caching/sharding win.
- A short workflow-contract and identity-helper preflight before the canonical app/recovery suite would have caught the stale checker/manifest wiring earlier. Keep those cheap contract controls ahead of the expensive route.
- Keep structured route outcomes and source identity in separate artifacts: result TSVs are not source reports. Read each identity field from its authoritative report and emit only the scoped key into the aggregate.
- The macOS host tests use Apple frameworks and LaunchServices behavior. Keep the three argument-driven LaunchServices cases unsandboxed and the other installed host tests path-isolated; do not substitute Docker for native verification.

## Next Phase Readiness

All selected Phase 2 acceptance is agent-verifiable and complete for local macOS arm64. Hosted CI, other platforms, CGB games, hardware accuracy, persistence, snapshots and app/release qualification remain outside this milestone.

---
*Plan: 02-03 — CGB Public Consumer Qualification*
*Completed: 2026-11-13*
