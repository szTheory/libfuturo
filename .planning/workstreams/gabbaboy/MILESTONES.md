# GabbaBoy Core Profile Milestones

## v1.3 GabbaBoy DMG MBC5 Battery-Backed Save Persistence (Shipped: 2026-11-14; audit: tech debt)

**Phases completed:** 1 phases, 4 plans, 5 tasks

**Key accomplishments:**
- The selected MBC5 cartridge uses LibFuturo's caller-owned media API with a mapper-specific identity and exact 8 KiB persistence span.
- A host-owned record restores in a fresh process before guest advancement, rejects malformed or mismatched records, and preserves the prior complete record after a controlled pre-rename failure.
- The source and relocated installed consumers pass the save, refusal, recovery, and independent oracle routes; the installed process cannot read checkout/build paths.
- The canonical route retains default-off, ROM-only/MBC1, API 7, and sequential Muhtari API 8 NTSC/PAL regressions without a CI topology change.

**Known traceability debt:** The canonical route requires the MBC5 profile and admission CTests, but `ValidateGabbaBoyResults.cmake` does not list them as separate source result rows. See the [audit](milestones/v1.3-MILESTONE-AUDIT.md) and [integration report](milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-INTEGRATION.md). No product requirement or flow is blocked.

---

## Completed

### v1.2 — DMG Battery-Backed Save Persistence (Completed 2026-11-13; bounded planning debt accepted)

**Phases completed:** 1 phase, 5 plans, 11 tasks

**Key accomplishments:**
- The DMG profile copies and restores an exact 8 KiB MBC1 battery image through the public API, with independent full-span and refusal checks.
- A host validates, commits, restores, and rejects a test-owned battery save across separate consumer processes while preserving the prior selected save after a controlled pre-rename failure.
- The relocated installed consumer proves the battery journey under checkout/build denial, and source/install evidence rejects mismatched artifacts and wrong battery oracles.
- The local macOS arm64 source and relocated consumer routes passed; all ten requirements, six integration seams, three end-to-end flows, and Nyquist validation passed.
- The audit records 18 spec-less assumptions, three descriptor-less prohibitions, and one unclassified fallback projection as accepted non-blocking planning/traceability debt.

See the archived [context](milestones/v1.2-MILESTONE-CONTEXT.md), [roadmap](milestones/v1.2-ROADMAP.md), [requirements](milestones/v1.2-REQUIREMENTS.md), [audit](milestones/v1.2-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/). No software release, tag, or publication was selected.

### v1.1 — CGB-CPU-E Profile Qualification (Completed 2026-11-13)

The optional/default-off CGB-CPU-E profile passed source and relocated-installed public-consumer qualification on local macOS arm64. The audit passed all ten requirements, five integration seams, three end-to-end flows, and Nyquist validation. No software release, tag, or publication was selected.

See the archived [context](milestones/v1.1-MILESTONE-CONTEXT.md), [roadmap](milestones/v1.1-ROADMAP.md), [requirements](milestones/v1.1-REQUIREMENTS.md), [audit](milestones/v1.1-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.1-phases/02-cgb-public-consumer-qualification/).

### v1.0 — Game Boy DMG Profile Qualification (Completed 2026-11-12)

The optional/default-off DMG profile passed source and relocated-installed-consumer qualification on local macOS arm64. All seven requirements and the phase were verified. No app bundle, software release, tag, or publication was selected.

See the archived [context](milestones/v1.0-MILESTONE-CONTEXT.md), [roadmap](milestones/v1.0-ROADMAP.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [audit](milestones/v1.0-MILESTONE-AUDIT.md), and [phase evidence](milestones/v1.0-phases/01-dmg-public-consumer-qualification/).
