# Roadmap: libfuturo browser host

## Overview

The browser-host workstream has completed its local API 7 Mac reference-player milestone. The player uses the installed Muhtari v0.10.0/API 7 package with `muhtari-ntsc-v1` and `muhtari-ntsc-joystick-default`. The API 8 Linux/amd64 browser route remains separate regression evidence. No software release or tag was created.

## Milestones

- ✅ **v2.3 Mac Browser Player** — Completed 2026-11-22; four phases, ten plans, seventeen tasks. All nine requirements and six local flows are covered. Hosted exact-source qualification remains pending. See the [v2.3 archive](milestones/v2.3-ROADMAP.md), [requirements](milestones/v2.3-REQUIREMENTS.md), and [audit](milestones/v2.3-MILESTONE-AUDIT.md). No software release or tag.
- ⛔ **v2.2 Firefox Browser Host Qualification** — Phase 8 stopped on its one Firefox attempt at the trusted-input assertion; Firefox was not retried, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started. Preserve the stop. See the [v2.2 archive](milestones/v2.2-ROADMAP.md).
- ✅ **v2.1 PAL Playback in the Browser Host** — Local API 8 Chrome qualification completed on 2026-11-12; hosted exact-source qualification and branch protection remain unverified. See the [v2.1 archive](milestones/v2.1-ROADMAP.md).
- ✅ **v2.0 Browser Battery Save Persistence** — Local qualification completed on 2026-11-11. See the [v2.0 archive](milestones/v2.0-ROADMAP.md).
- ✅ **v1.9 Browser Host Real-Core Proof** — Completed on 2026-11-10. See the [v1.9 archive](milestones/v1.9-ROADMAP.md).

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

## Next

The next browser-host milestone has not been scoped. At the next milestone selection, compare this workstream with the full project portfolio before routing artifacts. Keep the hosted source/ref gate and Firefox stop intact until qualifying evidence changes them.
