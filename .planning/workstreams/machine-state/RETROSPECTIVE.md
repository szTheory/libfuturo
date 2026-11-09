# Project Retrospective — machine-state workstream

*A living workstream record updated after each milestone.*

## Milestone: v1.6 — Battery-Free Fresh-Process Snapshot Restore

**Shipped:** 2026-11-07  
**Phases:** 2 | **Plans:** 6 | **Tasks:** 12 | **Sessions:** not recorded

### What Was Built

- Qualified battery-free snapshot capture and restore across an orderly process restart for the exact Nesturbator profile.
- Proved the workflow through both a source consumer and a relocated installed consumer.
- Bound restore identity to exact builds, native format, profile, configuration/options, and loaded-content digest.
- Added independent continuation and refusal-preservation evidence, plus capability checks before every source and installed A/B snapshot path.
- Aligned the public contract and Nesturbator profile with the qualified route and its storage and portability limits.

### What Worked

- The source and relocated installed consumers exercised the public API at both checkout and shipped-package boundaries.
- Literal continuation oracles and wrong-oracle controls made restore success independent of the restore run's own reported values.
- Required-result controls checked missing, mismatched, failed, and malformed evidence alongside the positive route.
- The v1.6 audit identified the remaining capability-discovery and contract gaps; a focused closure phase resolved them before archival.

### What Was Inefficient

- Capability discovery at all four actual Process A/B entry points and the exact public-header exception were identified only in the closeout audit. Recording them in the initial acceptance criteria would have avoided a late closure phase and verification refresh.
- The closure plan took 327 minutes, about 70% of the milestone's 466 recorded plan minutes. The main opportunity is to check API declaration, capability gates, and every consumer entry path together during initial planning.

### Patterns Established

- Cross-process restore identity binds stable build and content fields; a per-instance load epoch remains same-instance protection only.
- A fresh-process qualification proves Process A checkpoint close and exit before Process B starts, then checks byte identity and independent continuation.
- Refusal is accepted only when the receiver's later literal continuation is preserved.
- Installed evidence is tied to relocated package and consumer artifacts without checkout or staging dependencies.

### Key Lessons

1. Include capability discovery at each real operation entry point in acceptance criteria, not only the core snapshot calls.
2. Treat orderly restart, storage durability, and portability as separate claims with separate evidence.
3. Keep audit closure narrow: the 13.1 phase corrected the identified gaps without broadening the qualified profile or durability promise.

### Cost Observations

- Model mix and session count were not recorded in the workstream artifacts.
- The six plans record 466 minutes of execution; 13.1 accounts for 327 minutes.
- The final canonical local gate passed 39/39 CTests and 48/48 required results.

---

## Milestone: v1.7 — Battery-Backed Fresh-Process Restore and Save Recovery

**Completed:** 2026-11-07
**Phases:** 1 | **Plans:** 4 | **Tasks:** 8 | **Sessions:** not tracked

### What Was Built

- Combined the exact battery-backed restore behavior with an orderly fresh-process A/B lifecycle.
- Kept the newer selected host save and acknowledgment intact through restore and a controlled pre-rename failure, then committed the restored bytes only after exact reopen/readback.
- Required separate identity-bound source and relocated installed consumer evidence, including repeated-refusal preservation and wrong-oracle controls.
- Reconciled the public contract, profile documentation, plan validation, phase verification, and milestone audit to the same exact qualification boundary.

### What Worked

- The phase reused the established source/installed consumer and relocation pipelines without adding a test framework or dependency.
- Independent literal machine/media oracles and explicit host-save custody checks made the two-process behavior observable at both public consumer boundaries.
- The final canonical run followed the focused post-review checks, restoring one internally consistent set of report paths and hashes for closeout.
- Automated source and installed checks supplied all acceptance feedback; no maintainer UAT was needed.

### What Was Inefficient

- A focused CTest after an earlier canonical run overwrote a canonical report path, which required reconciling evidence and running the full canonical gate again. Keep the final canonical run last when build-directory report files are mutable.
- The first milestone audit record was placed in the archive directory instead of the GSD pre-archive path; the dry-run exposed this before archival, and the record was moved to the supported source path.

### Patterns Established

- Check the complete receiver/save preservation vector immediately after each consecutive rejected restore.
- Treat canonical run identities and report hashes as mutable build outputs; refresh their documentation only after the last run.
- Keep automated integration, code review, security, and goal verification agent-owned; leave user time for choices automation cannot establish.

### Key Lessons

1. Run the canonical gate last when focused checks write into the same report directory.
2. Resolve the current phase and workstream artifact paths before writing audit records, then validate the archive with a dry-run.
3. Keep milestone completion distinct from software release: do not create a tag or publish when the accepted scope excludes release.

### Cost Observations

- Model mix and session count were not recorded consistently.
- The four plan summaries record 153 minutes of execution; review, verification, final gate, audit, and archival time are excluded.
- Delivery range `ba04328` → `454dc20` is one day and changes 39 tracked paths (+6,435/−251); closeout/archive commits follow that qualification commit.
- The final canonical local gate passed 40/40 CTests and 51/51 required results; CTest runtime was 168.60 seconds. No tests were rerun during the milestone audit or archive.
- No dependency was added; the work reused the existing pinned core and relocation route.

---

## Milestone: v1.8 — Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof

**Completed:** 2026-11-09

**Phases:** 1 | **Plans:** 5 | **Tasks:** 13 | **Sessions:** not tracked

### What Was Built

- Qualified one exact Muhtari v0.11.1 API 8 profile through the public LibFuturo interface while preserving API 7 and default-off behavior.
- Proved the battery-backed orderly A/B restart route with host-selected R3 custody, restore of the R2 snapshot, refusal-preservation controls, and independent frame, video, audio, and battery-span expectations.
- Ran the proof through separate source and relocated installed consumers, each with route-specific artifact-bound evidence.
- Aligned the public contract, profile documentation, validation records, and evidence limits with the accepted local macOS arm64 scope.

### What Worked

- The shared public consumer and existing relocation pipeline supported API 8 qualification without adding a dependency or another test framework.
- Separate source and installed reports, independent output oracles, and adversarial evidence controls prevented one route from substituting for the other.
- The final API 8 and API 7 routes, phase verification, integration review, and milestone audit were agent-run. No user UAT remained.
- A focused verification refresh updated the phase fingerprint after the resolved-note marker changed; named snapshot and fresh-process checks passed again without repeating unchanged full suites.

### What Was Inefficient

- Two API 7 local test harness issues were found by final checks: an audio smoke startup race and a battery-load refusal route near its former 30-second limit. The harness now waits for a valid render-time sample and uses a measured finite 60-second bound; the canonical route passed afterward.
- GSD initially retained stale roadmap plan counts because the active workstream heading did not match the milestone parser's expected structure. Normalizing the milestone heading let the phase completion command record 5/5 plans and 100% progress.
- The milestone dry-run task rollup reported 11 because it read task counts from four summary bodies and missed Plan 15-05's two `actuals.tasks`; the archive entry was corrected to the 13 tasks recorded across all five plan summaries.
- Resolved verification notes without explicit status markers remained open in the pre-close scan. Adding `Status: resolved` preserved their history and made the audit state accurate.

### Patterns Established

- Preserve API-version distinctions at package, profile, and consumer boundaries; qualify a newer API without changing the established default.
- Require separate identity-bound source and relocated installed evidence for each route.
- Keep verification dependencies flat; this milestone needed no new package or test framework.
- In `deferred-items.md`, use an explicit `Status: resolved` marker after fixing and verifying an item.

### Key Lessons

1. Measure host-test startup and refusal bounds from observed behavior, keep them finite, and retain a failure signal for missing output.
2. Keep mutable report outputs route-local and run final canonical qualification after focused controls.
3. Check roadmap syntax against the workstream-aware GSD parser before relying on derived completion counts.

### Cost Observations

- Model mix and session count were not recorded consistently.
- Four plan summaries record 270 minutes of execution; Plan 15-05 says its duration was not reliably measured across resumed execution.
- Final qualification passed 12/12 API 8 source tests, 6/6 relocated installed tests, 40/40 API 7 CTests, and 51/51 required-result rows. The full API 7 CTest run took 168.10 seconds.
- No dependency was added; the phase reused the pinned core, CMake/CTest routes, and existing consumer infrastructure.

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Plans | Tasks | Key Change |
|-----------|------:|------:|------------|
| v1.4 | 4 | 5 | Same-instance snapshots through source and relocated installed consumers |
| v1.5 | 4 | 9 | Battery-backed restore and host save-revision recovery |
| v1.6 | 6 | 12 | Battery-free restore across orderly process restart |
| v1.7 | 4 | 8 | Battery-backed restore across orderly process restart while retaining the newer host-selected save |
| v1.8 | 5 | 13 | Added one exact API 8 battery-backed profile proof through separate source and relocated installed consumers |

### Consumer-Boundary Evidence

| Milestone | CTests | Required results |
|-----------|-------:|-----------------:|
| v1.4 | 33 | 39 |
| v1.5 | 35 | 42 |
| v1.6 | 39 | 48 |
| v1.7 | 40 | 51 |
| v1.8 | 40 | 51 |

These counts reflect each milestone's larger acceptance scope; they are not a direct quality comparison.

### Top Lessons

1. Validate behavior through both the source consumer and the relocated installed artifact.
2. State identity, persistence, and durability boundaries explicitly and prove them at the consumer boundary.
3. Keep each route's evidence identity distinct, and carry explicit resolved status in historical deferred notes.
