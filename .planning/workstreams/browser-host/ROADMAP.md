# Roadmap: libfuturo browser host

## Overview

The local browser-host qualification tooling should clean up resources owned by the run after a failure and report what it actually observed about the Docker CLI child. v2.4 addresses the three open findings from the [v2.3 audit](milestones/v2.3-MILESTONE-AUDIT.md). See the [requirements](REQUIREMENTS.md) and [upstream research](research/v2.4-browser-host-reliability/SUMMARY.md).

## Milestones

- 🚧 **v2.4 Browser Host Reliability Closeout** — Phase 13.
- ✅ **v2.3 Mac Browser Player** — Completed 2026-11-22; four phases, ten plans, seventeen tasks. All nine requirements and six local flows are covered. Hosted exact-source qualification remains pending. See the [v2.3 archive](milestones/v2.3-ROADMAP.md), [requirements](milestones/v2.3-REQUIREMENTS.md), and [audit](milestones/v2.3-MILESTONE-AUDIT.md). No software release or tag.
- ⛔ **v2.2 Firefox Browser Host Qualification** — Phase 8 stopped on its one Firefox attempt at the trusted-input assertion; Firefox was not retried, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started. Preserve the stop. See the [v2.2 archive](milestones/v2.2-ROADMAP.md).
- ✅ **v2.1 PAL Playback in the Browser Host** — Local API 8 Chrome qualification completed on 2026-11-12; hosted exact-source qualification and branch protection remain unverified. See the [v2.1 archive](milestones/v2.1-ROADMAP.md).
- ✅ **v2.0 Browser Battery Save Persistence** — Local qualification completed on 2026-11-11. See the [v2.0 archive](milestones/v2.0-ROADMAP.md).
- ✅ **v1.9 Browser Host Real-Core Proof** — Completed on 2026-11-10. See the [v1.9 archive](milestones/v1.9-ROADMAP.md).

## v2.4 — Browser Host Reliability Closeout

## Phases

- [x] **Phase 13: Qualification Cleanup and Process Exit** - Attempt all owned cleanup after failures and require evidence of Docker CLI exit and log completeness. Plans complete; goal verification passed 4/4. (completed 2026-11-23)

## Phase Details

### Phase 13: Qualification Cleanup and Process Exit

**Goal**: Maintainers can trust the local qualification result to show cleanup failures and distinguish observed Docker CLI exit from incomplete logs.

**Depends on**: Nothing (first phase of v2.4).

**Requirements**: CLEAN-01, CLEAN-02, PROC-01

**Success Criteria** (what must be TRUE):

1. When preserving evidence fails, the worktree wrapper still attempts to remove its temporary snapshot. An existing route failure survives, and a preservation or deletion failure is reported when the route otherwise succeeds.
2. When removal of a Mac player temporary input fails, cleanup attempts the remaining paths owned by the run and reports the failure while preserving any original route failure. Unrelated paths and the shared browser cache remain intact.
3. The supervisor reports Docker CLI exit and stdio closure separately. It can report a known exit with incomplete logs and never sends another signal once exit is observed. A signal request or container ID cannot establish process exit. Existing checks still require exact container identity and confirmed absence.
4. After the termination deadline, missing exit evidence is reported as unknown and the result fails. A command that timed out remains failed even if exit is later observed, and missing required logs cannot yield a pass.

**Plans**: 13-01 covers shell cleanup; 13-02 covers Docker child lifecycle. Each plan has focused local checks.
- [x] 13-01-PLAN.md
- [x] 13-02-PLAN.md

**Verification**: Start with shell and Node syntax checks. Use isolated scratch inputs and injected failures for shell cleanup, controlled process events for timeout and error paths, and one small real Node child to confirm exit before stdio closure. If integration wiring changes, consider a single bounded existing API 7 headless route only within the approved run scope. The focused checks establish the exceptional paths without a live Docker hang. The separate hosted gate, Firefox stop, visible browser and Keychain work, project-wide suite failure, and release remain outside v2.4.

## Progress

| Phase | Plans Complete | Status | Completed |
|---|---|---|---|
| 13. Qualification Cleanup and Process Exit | 2/2 | Complete    | 2026-11-23 |

## Phase History

<details>
<summary>✅ v2.3 Mac Browser Player — completed 2026-11-22</summary>

- [x] Phase 10: API 7 Web Package and Relocated Consumer — 2/2 plans; verification 4/4 (completed 2026-11-21).
- [x] Phase 11: Mac Browser Player and Qualification — 6/6 plans; verification 8/8 (completed 2026-11-22).
- [x] Phase 12: Mac Browser Player UI Clarity Follow-up — 1/1 plan; verification 15/15 (completed 2026-11-22).
- [x] Phase 12.1: Fix localized picker status at 320 CSS pixels — 1/1 plan; verification 3/3 (completed 2026-11-22).

**Outcome:** All nine requirements are complete, all four Nyquist records are compliant, and the integration audit connects nine requirement paths and six local end-to-end flows. The visible API 7 Mac Chrome route passed 10/10 scenarios; the separate Linux/amd64 API 8 route passed 8/8. The routes use different source trees and are not a same-tree pair.

**Limits carried forward:** Hosted exact-source binding is pending. The prior project-wide `scripts/check.sh` run failed 89/90 CTests at the unrelated installed macOS bundle notice check and was not rerun. The Firefox stop remains in force. The native report records mock-Keychain mode but does not prove system-Keychain isolation.

**Technical debt retained:** WR-01 and WR-02 cleanup warnings, the open medium T-11-13 Docker close-observation limitation, and the unrelated project-wide check failure remain documented in the [milestone audit](milestones/v2.3-MILESTONE-AUDIT.md).

</details>
