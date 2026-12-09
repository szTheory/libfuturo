# Phase 1 Discussion Log: PAL Host Runtime and Presentation

**Date:** 2026-11-19  
**Mode:** Autonomous recommendations, based on the maintainer-authorized PAL companion architecture.

| Area | Recommendation selected | Rationale |
|---|---|---|
| Package boundary | Separate API 8 PAL companion; keep API 7 app intact. | API 8 cannot preserve API 7's Button 2 and Reset behavior, and dual linking is unsupported. |
| Runtime profile | PAL-only companion; no selector. | Avoid representing two package revisions as runtime-switchable in one process. |
| Host scaling | Make geometry, cadence, and audio capacity profile-aware. | PAL differs from current NTSC constants at all three output seams. |
| Input | Expose only PAL-supported input; omit Button 2 and Reset. | API 8 PAL input mask excludes those controls. |
| Display claims | Reuse current indexed display with explicit approximate-color caveat. | The PAL profile has no calibrated palette or pixel-aspect contract. |
| Verification | Focused PAL host checks plus unchanged API 7 regression. | Confirms new path and guards existing behavior without duplicating the canonical core route. |

No additional product decision remains open in this phase.

