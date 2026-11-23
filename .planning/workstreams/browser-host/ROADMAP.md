# Roadmap: libfuturo browser host

## Overview

The browser-host workstream maintains bounded local qualification routes with explicit cleanup and process evidence. Completed milestones establish only their named browser, platform, profile, and source boundaries; they do not imply broader compatibility or a software release.

## Milestones

- ✅ **v2.4 Browser Host Reliability Closeout** — Completed 2026-11-23; 1 phase, 2 plans, 4 tasks. All three requirements passed. T-11-13 is carried as accepted medium, non-blocking debt. No software release or tag. See the [roadmap](milestones/v2.4-ROADMAP.md), [requirements](milestones/v2.4-REQUIREMENTS.md), and [audit](milestones/v2.4-MILESTONE-AUDIT.md).
- ✅ **v2.3 Mac Browser Player** — Completed 2026-11-22; four phases, ten plans, seventeen tasks. The local API 7 Mac route and separate API 8 Linux regression passed; hosted exact-source qualification remains pending. See the [roadmap](milestones/v2.3-ROADMAP.md), [requirements](milestones/v2.3-REQUIREMENTS.md), and [audit](milestones/v2.3-MILESTONE-AUDIT.md).
- ⛔ **v2.2 Firefox Browser Host Qualification** — Stopped at its one Firefox attempt; Firefox was not retried, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started. Preserve the stop. See the [archive](milestones/v2.2-ROADMAP.md).
- ✅ **v2.1 PAL Playback in the Browser Host** — Local API 8 Chrome qualification completed 2026-11-12; hosted exact-source qualification and branch protection remain unverified. See the [archive](milestones/v2.1-ROADMAP.md).
- ✅ **v2.0 Browser Battery Save Persistence** — Local qualification completed 2026-11-11. See the [archive](milestones/v2.0-ROADMAP.md).
- ✅ **v1.9 Browser Host Real-Core Proof** — Completed 2026-11-10. See the [archive](milestones/v1.9-ROADMAP.md).

## Phases

<details>
<summary>✅ v2.4 Browser Host Reliability Closeout — completed 2026-11-23</summary>

- [x] Phase 13: Qualification Cleanup and Process Exit — 2/2 plans; verification 4/4; completed 2026-11-23.

**Outcome:** All three requirements passed; Nyquist validation is compliant; integration found four connected flows and no blockers. WR-01 and WR-02 are closed.

**Accepted debt:** T-11-13 remains medium and non-blocking. If Docker CLI exit/close is unobserved after bounded termination, qualification fails closed but cannot prove the operating system retired the direct child.

**Limits:** The bounded API 7 Docker route observed both CLI exits and exact container absence, then failed browser readiness because the preserved bundle lacked a player factory export. It does not qualify the player and was not repeated. Hosted exact-source binding remains pending; the Firefox stop remains in force; the previous full suite reached 89/90 CTests and failed at the unrelated app-bundle notice check, and was not rerun.

**Archive:** [roadmap](milestones/v2.4-ROADMAP.md), [requirements](milestones/v2.4-REQUIREMENTS.md), and [audit](milestones/v2.4-MILESTONE-AUDIT.md). No software release or tag was created.

</details>

No unblocked successor milestone is selected while the documented Linux desktop and exact-source gates remain unavailable. Reassess the full product portfolio when a target or source/ref gate changes.
