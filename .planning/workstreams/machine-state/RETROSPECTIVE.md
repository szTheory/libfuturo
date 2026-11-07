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

## Cross-Milestone Trends

### Process Evolution

| Milestone | Plans | Tasks | Key Change |
|-----------|------:|------:|------------|
| v1.4 | 4 | 5 | Same-instance snapshots through source and relocated installed consumers |
| v1.5 | 4 | 9 | Battery-backed restore and host save-revision recovery |
| v1.6 | 6 | 12 | Battery-free restore across orderly process restart |
| v1.7 | 4 | 8 | Battery-backed restore across orderly process restart while retaining the newer host-selected save |

### Consumer-Boundary Evidence

| Milestone | CTests | Required results |
|-----------|-------:|-----------------:|
| v1.4 | 33 | 39 |
| v1.5 | 35 | 42 |
| v1.6 | 39 | 48 |
| v1.7 | 40 | 51 |

These counts reflect each milestone's larger acceptance scope; they are not a direct quality comparison.

### Top Lessons

1. Validate behavior through both the source consumer and the relocated installed artifact.
2. State identity, persistence, and durability boundaries explicitly and prove them at the consumer boundary.
