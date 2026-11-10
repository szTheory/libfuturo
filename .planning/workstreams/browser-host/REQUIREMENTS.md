# Requirements: libfuturo

**Milestone:** v1.9 Browser Host Real-Core Proof  
**Defined:** 2026-11-09  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1 Requirements

### Build and Package

- [x] **BUILD-01**: A separate, opt-in Emscripten build provides the exact Muhtari v0.11.1 API 8 `muhtari-ntsc-v2` profile without fetching or linking Nesturbator, while the existing native default and its required tests remain unchanged.
- [x] **BUILD-02**: A browser-target LibFuturo package has its own exported target and identity; a separate C consumer builds from its installed and relocated artifacts using only the public `lf_*` API and the exact Muhtari pin.
- [x] **BUILD-03**: The browser consumer links to JavaScript and WebAssembly artifacts with recorded toolchain and link settings; profile and build identity are checked before content is loaded.

### Browser Host

- [x] **HOST-01**: The browser host accepts a user-selected local A78 file, checks the profile content limit before copying bytes to WebAssembly memory, and refuses malformed or oversized content without guest progress while allowing a valid retry.
- [x] **HOST-02**: Browser keyboard input maps to the selected profile's supported logical buttons, clears held buttons on blur/hidden/stop, and drives bounded guest advances paced by the profile's rational cadence; hidden time does not cause catch-up work.
- [x] **HOST-03**: The browser presents the selected profile's indexed video through Canvas 2D and matches frozen independent pixel/frame expectations for the generated fixture.
- [x] **HOST-04**: The browser sends the selected profile's PCM through a bounded Web Audio graph started by explicit user action; produced samples and graph activity match frozen independent expectations, and audio interruption is handled without stale queued output.
- [x] **HOST-05**: Stop, page hiding, and page restoration leave the session paused or destroyed as specified, clear input, stop audio, cancel scheduled work, and destroy the LibFuturo instance exactly once with no later calls through stale callbacks.

### Verification and Documentation

- [ ] **VERIFY-01**: One canonical local command builds and relocates the Emscripten package, serves the final JavaScript/WebAssembly artifacts over HTTP, runs the public consumer in one pinned Chromium build, and binds the report to source, core, profile/configuration, fixture, toolchain, artifacts, browser, and test results.
- [ ] **VERIFY-02**: A required Linux CI browser job runs the same canonical command and fails on a missing, skipped, cancelled, failed, mismatched, or unexpectedly retried required result; it does not replace or weaken the existing native macOS gate.
- [ ] **DOC-01**: Consumer instructions and profile documentation describe the exact qualified route and honest limits, including session-only battery media, one browser/target, no physical-audio claim, and no stable ABI or cross-browser promise.

## v2 Requirements

Deferred pending separate scope and evidence.

### Browser and Persistence Expansion

- **BROWSER-01**: User-owned battery saves persist across page reload through an identity-bound IndexedDB contract with verified transaction completion and refusal preservation.
- **BROWSER-02**: Browser machine snapshots restore across page recreation with explicit build/profile/content identity and host-owned commit semantics.
- **BROWSER-03**: Additional browser engines, operating systems, gamepad/touch input, and mobile devices qualify through named consumer routes.
- **BROWSER-04**: GPU-backed rendering, workers, shared memory, and real-time audio worklets are added only after a measured need and their lifecycle/security obligations are accepted.

## Out of Scope

| Feature | Reason |
|---------|--------|
| NES/Nesturbator qualification | Its v1.3 released-package gate remains separate and blocked; this milestone uses the released Muhtari API 8 profile. |
| Persistent browser saves, snapshots, sync, or crash/power-loss recovery | They introduce a distinct browser storage and durability contract; this proof keeps battery media in memory for one session. |
| Physical speaker qualification | The automated browser graph proves Web Audio processing, not audible device output. |
| Multi-browser, Safari, mobile, or broad WebAssembly portability claims | One named Chromium route cannot qualify other browser/OS combinations. |
| WebGL/WebGPU, threads, service workers, UI frameworks, remote loading, or account services | No current browser consumer need justifies these dependencies and deployment obligations. |
| Public ABI stabilization or software release | This is an experimental browser consumer proof, not a compatibility or publication decision. |
| Sibling-repository edits, upstream operations, or NES CI | The route is LibFuturo-owned and independent from those external gates. |

## Traceability

Every v1 requirement is assigned to exactly one phase in the [v1.9 roadmap](ROADMAP.md). Status remains pending until implementation and verification establish completion.

| Requirement | Phase | Status |
|-------------|-------|--------|
| BUILD-01 | Phase 1 | Complete |
| BUILD-02 | Phase 1 | Complete |
| BUILD-03 | Phase 1 | Complete |
| HOST-01 | Phase 2 | Complete |
| HOST-02 | Phase 2 | Complete |
| HOST-03 | Phase 2 | Complete |
| HOST-04 | Phase 2 | Complete |
| HOST-05 | Phase 2 | Complete |
| VERIFY-01 | Phase 3 | Pending |
| VERIFY-02 | Phase 3 | Pending |
| DOC-01 | Phase 3 | Pending |

**Coverage:** 11 v1 requirements; 11 mapped; 0 unmapped; 0 duplicate phase assignments.

---
*Requirements defined: 2026-11-09*  
*Last updated: 2026-11-09 after Plan 02-01 verification*
