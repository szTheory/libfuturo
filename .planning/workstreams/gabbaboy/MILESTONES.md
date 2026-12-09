# GabbaBoy Core Profile Milestones

## v1.6 GabbaBoy CGB MBC1 Battery-Backed Save Persistence (Completed: 2026-11-19)

**Goal:** Qualify host-owned save and fresh-process restore for one generated native-CGB MBC1 `$03` cartridge with 32 KiB ROM and 8 KiB battery RAM through public source and relocated installed consumers.

**Audit:** Passed 11/11 requirements, 1/1 phase, 9/9 integration connections, and 5/5 end-to-end flows. Nyquist validation is compliant; no in-scope gaps or technical debt remain. See the [audit](milestones/v1.6-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.6-ROADMAP.md), and [archived requirements](milestones/v1.6-REQUIREMENTS.md).

**Qualification:** One generated native-CGB MBC1 `$03` fixture with 32 KiB ROM and 8 KiB battery RAM, pinned GabbaBoy v0.3.0, local macOS arm64 only. The final canonical route passed CTest 90/90 and required results 103/103; sequential API 8 passed source 17/17, installed 7/7, and required results 2/2. The upstream MBC1 evidence is DMG-scoped; no CGB MBC1 game or hardware claim is implied.

**Boundaries:** Keep CGB MBC1 media identity distinct from DMG MBC1 and CGB MBC5. Preserve all existing routes, public API/ABI, dependency pin, and default-off behavior. No RTC, rumble, snapshots, broader topology, hosted qualification, release, or Playstead interoperability is selected. See the [context](milestones/v1.6-MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md), and [roadmap](ROADMAP.md).

**What's next:** The selected independent project outcome is native macOS PAL playback in the separate `macos-player-pal` workstream; future GabbaBoy work remains selectable from the rolling product roadmap. No Git staging, commit, branch, worktree, tag, release, or sibling-repository operation was performed at closeout.

## v1.5 GabbaBoy CGB MBC5 Battery-Backed Save Persistence (Completed: 2026-11-15)

**Delivered:** Bounded host-owned battery save and fresh-process restore for one generated native-CGB MBC5 cartridge profile.

**Phases completed:** 1 phase, 4 plans, 8 tasks

**Key accomplishments:**
- Added native CGB MBC5 battery media with an independent 8 KiB oracle and source-consumer save/restart journey.
- Added topology, media, and save refusal matrices; a controlled replacement failure preserves the previous save for fresh-process recovery.
- Qualified the relocated installed consumer under checkout/build denial and bound reports to exact source, core, fixture, package, and consumer identities.
- Passed the canonical CTest and required-evidence routes plus sequential Muhtari API 8 compatibility; support wording records the tested boundary.

**Qualification:** Local macOS arm64 only, for the generated `$1B` / 32 KiB ROM / 8 KiB RAM fixture. See the [audit](milestones/v1.5-MILESTONE-AUDIT.md) and archived [phase evidence](milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/).

**Retrospective:** [v1.5 lessons](RETROSPECTIVE.md).

**Git range:** `c4a7261` → `74afa7d` changed 16 tracked files (+1,520/−92) in the committed implementation slice. Final qualification also used the dirty worktree snapshot recorded in the audit. No software release, tag, or publication was produced.

**What's next:** Select the next milestone from the rolling product roadmap; subsequent GabbaBoy phase numbering starts at 7.

---

## v1.4 GabbaBoy CGB Profile Current-Baseline Requalification (Shipped: 2026-11-15)

**Phases completed:** 1 phases, 6 plans, 13 tasks

**Audit:** Passed all 8 requirements, the 1 phase, 5 integration paths, and 4 end-to-end flow families with no in-scope gaps or technical debt. The final route passed 67/67 CTests, 80/80 required-result rows, and 19/19 installed GabbaBoy cases on local macOS arm64. No software release, tag, or publication was produced. See the [audit](milestones/v1.4-MILESTONE-AUDIT.md).

**Key accomplishments:**
- The current-source public consumer now exercises the pinned CGB profile with both generated ROM-header modes, independent pixel expectations, and bounded refusal/output checks.
- The relocated consumer now stages the required fixtures, requires all three installed CGB scenarios, and binds route evidence to the 19-test inventory.
- The CGB support record and contract assertions now state the fixture-only boundary; the single canonical run passed source cases but failed to establish relocated installed isolation.
- The MBC5 isolation preflight passed, but the sole canonical run exited 1 because two required source/installed identity rows failed validation.
- The source report now keeps target identity on its own line, and the one authorized canonical run passed all required evidence.
- The public CGB support record now points to the latest passing route recorded in the 05-06 addendum, with an exact-link guard and separate route and post-link fingerprints.

---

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
