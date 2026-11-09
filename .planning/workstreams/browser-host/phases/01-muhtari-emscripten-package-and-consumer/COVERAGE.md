# API Coverage — Muhtari API 8 at the LibFuturo adapter boundary

> This matrix covers the Muhtari capabilities required by the Phase 1 browser consumer. The package compiles the existing adapter as a whole; this matrix does not claim browser behavior for capabilities not exercised by this phase.

| capability | decision | reason |
|---|---|---|
| Read Muhtari API/build versions and resolve LibFuturo profile identity | INTEGRATE | Required to report the exact selected profile/build before content can be loaded. |
| Create/destroy profile instance after identity query | INTEGRATE | Required to prove the installed public consumer starts and releases the exact core; public `lf_create` selects only a profile. |
| Read selected core information needed to validate the profile identity | INTEGRATE | Required to verify the configured core matches the expected route before content load. |
| Probe and load A78 content, including malformed-content refusal | OPT-OUT | Phase 1 establishes the identity gate before loading; actual file-selection/content behavior is Phase 2. |
| Set logical input and advance frames with video/audio outputs | OPT-OUT | Browser input, pacing, rendering and audio are Phase 2 host behavior. |
| Inspect, copy or import battery-backed media | OPT-OUT | This package phase does not implement browser session-media handling; the behavior is assigned to the Phase 2 host journey. |
| Capture or restore machine snapshots | OPT-OUT | Browser snapshots are excluded from v1.9; machine-state persistence remains host-owned and outside this route. |

The matrix is bounded to the existing LibFuturo adapter's Muhtari API 8 usage and this phase's accepted consumer boundary. It does not imply that an Emscripten compile qualifies every Muhtari API operation in a browser.
