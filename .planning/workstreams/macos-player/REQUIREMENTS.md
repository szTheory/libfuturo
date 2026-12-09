# Requirements: LibFuturo macOS Player

**Workstream:** `macos-player`

**Defined:** 2026-12-07

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Milestone v1.5 Requirements

### Replay

- [x] **RPLY-01**: A maintainer can run a bounded deterministic input script through the installed macOS player using the exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` profile and a generated NROM fixture; an independent fixture oracle checks expected core output through the public installed-consumer boundary.
- [x] **RPLY-02**: The replay workflow accepts profile-specific fixture, input-script, and expected-result definitions while emitting one versioned evidence format, so a later core can reuse the harness without adding a core in this milestone.

### Timing and frames

- [x] **TIME-01**: A replay or diagnostic report records bounded monotonic timestamps for input receipt and sampling, advance start and completion, frame and audio output, invalidation, rendering, and audio submission, with identifiers that distinguish guest frame/advance events from host callbacks.
- [x] **FRAME-01**: A diagnostic run can save selected core-output frames and, when useful, LibFuturo app-rendered frames as bounded timestamped images or a frame sequence correlated with the event report. The evidence describes the core/render path and does not claim WindowServer, physical-display, or input-to-photon results.

### Local diagnostics

- [x] **DIAG-01**: A user can explicitly start and stop a bounded local diagnostic session in the macOS player and create an inspectable bundle containing a human-readable summary, versioned machine-readable events, relevant build/core/profile identity, failure details, and selected visual evidence.
- [x] **DIAG-02**: Diagnostic events are written incrementally so an abnormal player exit can leave the bounded session evidence already recorded; this is best-effort correlation, not an operating-system crash-dump or crash-handler service.

### Privacy and recurring checks

- [x] **PRIV-01**: Diagnostic output excludes ROM/save bytes, raw local content paths, credentials, and unrelated machine identifiers by default; user-selected content is identified without exposing its path, and the bundle stays local until the user inspects and chooses to share it.
- [x] **CI-01**: The canonical local replay check is reusable in CI with generated or rights-cleared content, and a failing run preserves compact redacted logs, structured events, and selected frames as workflow artifacts without requiring system screen-recording permission.

## Future Requirements

- System-level exact-window capture, only if a reproduced issue remains unresolved by core-output, app-render, and timing evidence and the added capture answers a specific question.
- Encoded video, only if the bounded timestamped frame sequence proves insufficient for a concrete diagnostic workflow.
- Additional core profiles, platforms, and their independent package, rights, installed-consumer, and host qualification after this reusable replay/report foundation.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Automatic uploads, network listeners, remote control, or a persistent background recorder | The accepted workflow is local and explicitly user-triggered; these add separate security and operational boundaries. |
| Raw ROM/save data or raw local content paths in reports | Diagnostics must not expose user content or filesystem details by default. |
| Default macOS desktop/window recording or a screen-capture permission prompt | Core-output and app-render evidence are the default; system capture is reconsidered only under the decision rule above. |
| A new emulator core, broad NES/title compatibility, hardware latency claims, another platform, or a public release | This milestone builds reusable diagnostics around the existing qualified Experimental NES route. |
| A required third-party codec or logging dependency | Existing host and platform facilities should be evaluated first; dependencies need a concrete demonstrated benefit. |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| RPLY-01 | Phase 13 | Complete |
| RPLY-02 | Phase 13 | Complete |
| TIME-01 | Phase 14 | Complete |
| FRAME-01 | Phase 14 | Complete |
| DIAG-01 | Phase 15 | Complete |
| DIAG-02 | Phase 15 | Complete |
| PRIV-01 | Phase 15 | Complete |
| CI-01 | Phase 14 | Complete |

**Coverage:**
- Milestone v1.5 requirements: 8 total
- Mapped to phases: 8
- Unmapped: 0

---
*Requirements defined: 2026-12-07*
*Last updated: 2026-12-07 after mapping the approved v1.5 requirements to the proposed roadmap*
