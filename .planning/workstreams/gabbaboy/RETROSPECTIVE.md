# GabbaBoy Core Profiles Retrospective

*A workstream-scoped record of delivery lessons for future GabbaBoy milestones.*

## Milestone: v1.5 — GabbaBoy CGB MBC5 Battery-Backed Save Persistence

**Completed:** 2026-11-15; audited and archived 2026-11-16  
**Phases:** 1 | **Plans:** 4 | **Tasks:** 8 | **Sessions:** not measured

### What Was Built

- Added native CGB MBC5 battery media for one generated `$1B` cartridge with 32 KiB ROM and 8 KiB battery RAM.
- Added host-owned save/restart coverage, including fresh-process restoration, malformed-record refusals, and recovery after a controlled replacement failure.
- Qualified source and relocated installed consumers under the exact local macOS arm64 boundary; recorded fingerprint-bound reports and bounded support guidance.

### What Worked

- Cheap fixture, staged-header, and changed-consumer preflights caught failures before the long native route.
- Source and installed consumers used an independent full-span oracle, distinct processes, and the existing checkout/build denial control.
- Retaining exact source fingerprints and report hashes made the final route reproducible and kept historical failures separate from passing evidence.
- The native macOS host was the right execution environment for the Darwin-specific per-process denial gate.

### What Was Inefficient

- Earlier runs exposed the restricted execution context and missing staged headers; the causes were fixed, and the remaining scoped routes passed. The details are preserved in the [qualification record](milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md).
- GSD's archive preview counted four tasks for four plans. The summaries record two tasks per plan, so the milestone record was corrected to eight tasks.
- Git metadata writes were denied by the Codex sandbox even though the `.git` files had ordinary owner-write permissions. A narrow escalation for named archive paths resolved the closeout without staging product-source edits.

### Patterns Established

- Bind qualification to the exact source fingerprint, core revision, fixture digest, installed package, consumer artifacts, and target.
- Keep the no-tag policy explicit in the active workstream config; do not rely on the shared project default being inherited.
- Use Docker Desktop for Linux-targeted checks, but use the native Mac for Darwin-specific sandbox and process-denial evidence. A Linux container on macOS cannot establish those host-kernel behaviors.
- Compare generated milestone statistics with completed plan summaries before archiving.

### Key Lessons

1. Identify whether Git writes are blocked by the agent sandbox or by filesystem permissions before changing repository permissions. Request the narrowest escalation and stage only intended archive files.
2. Use containers when the target contract is Linux and the required evidence is portable. For macOS-specific APIs, AppKit, or process sandbox behavior, run on macOS and record the host identity; Docker Desktop's Linux VM is not a substitute.
3. Keep the host-owned save record, guest media generation, and durable acknowledgment as separate concepts. Restore in a fresh process before the guest advances.
4. Treat milestone-tool counts as generated metadata that still needs a cross-check against plan summaries and the accepted requirements map.

### Cost Observations

- Model mix: not measured.
- Sessions: not reliably counted.
- Notable: final canonical CTest took about 214 seconds; API 8 took about 72 seconds. The available timing evidence did not justify changing CI topology. Docker and a VM were not used for the final macOS qualification.

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Sessions | Phases | Key Change |
|-----------|----------|--------|------------|
| v1.4 | not measured | 1 | Requalified the optional CGB playback profile through source and relocated installed consumers. |
| v1.5 | not measured | 1 | Added CGB MBC5 persistence with fresh-process restore and a bounded macOS qualification. |

### Cumulative Quality

| Milestone | Canonical Evidence | Coverage | Dependency Additions |
|-----------|-------------------|----------|----------------------|
| v1.4 | 67/67 CTests; 80/80 required results; 19/19 installed cases | 8/8 requirements | 0 |
| v1.5 | 75/75 CTests; 88/88 required results; API 8 17/17 | 11/11 requirements | 0 |

### Top Lessons (Verified Across Milestones)

1. Source and relocated-installed consumer evidence should be paired to exact artifacts and independently checked before making a support claim.
2. A generated-fixture software qualification supports only the named profile and host target; broader game, hardware, platform, or hosted claims need separate evidence.
