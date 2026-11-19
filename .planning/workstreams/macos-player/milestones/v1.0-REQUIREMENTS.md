# Requirements: macOS player v1.0

**Milestone:** v1.0 Native macOS A78 Dogfood App  
**Defined:** 2026-11-12  
**Core value:** An integrator or maintainer can run one selected real core through an understandable, bounded macOS host.

## v1 Requirements

### Product app

- [ ] **APP-01**: A macOS arm64 user can install and launch a product-owned LibFuturo `.app` from a gated release. Its bundle identity and version identify LibFuturo, it is not the relocated-consumer test harness, and its release archive contains no game content.
- [x] **APP-02**: The shipped app does not contain or expose test-only fault injection, evidence/progress file writing, forced-shutdown controls, or private test hooks. Any retained command-line content option is a documented user-facing path with the same validation as the picker.

### A78 host behavior

- [x] **HOST-01**: A user can open a caller-selected local A78 file through the app picker; canceling the initial picker leaves the app idle, while canceling a replacement picker preserves the active session. An accepted file loads through the selected `muhtari-ntsc-v1` profile. The app does not copy, bundle, or log the file contents or private path.
- [x] **HOST-02**: Empty, unreadable, non-regular, truncated, over-limit, or rejected content produces bounded accessible error feedback, frees the failed candidate exactly once, and leaves the app in a documented retryable state without leaking content bytes or private paths.
- [x] **INPUT-01**: Port 0 maps Arrow keys and Space; port 1 maps W/A/S/D and F. Held input clears on view/window/app focus loss, input is sampled at the documented guest boundary, and unmapped keys do not enter text handling.
- [x] **VIDEO-01**: The app presents the selected 320x242 raster with aspect-preserving nearest-neighbor scaling and letterboxing; its palette is identified as an emulator approximation, not calibrated hardware output.
- [x] **AUDIO-01**: The app sends profile-valid PCM through the macOS audio path with an accessible mute control and orderly audio/session shutdown.
- [x] **LIFECYCLE-01**: Replacing content, closing the window, quitting, and recovering from load failure stop new guest work, drain reserved work, release owned resources exactly once, and do not claim containment of a hung in-process core.

### Release and evidence

- [ ] **REL-01**: The release artifact contains the exact app and all required license/notice materials, is identity-bound to the tested LibFuturo source and selected released core, and is validated as the same bytes that are published.
- [ ] **REL-02**: Direct macOS distribution uses a valid Developer ID signature, hardened runtime and notarization ticket, or the release remains explicitly pending; an ad-hoc signature is not described as a Gatekeeper-ready public release.
- [ ] **VERIFY-01**: The agent-run canonical checks cover the production app source, installed app bundle, caller-content failure/retry, keyboard, production-view output, audio, lifecycle, package identity, notices, and relevant negative controls. The exact gated release artifact is copied to `~/Applications`, launched, and recorded by version and digest only after its release gates pass.
- [x] **DOC-01**: User guidance explains how to open their own A78 content and use the controls, states that the default profile has no save-media or snapshot support, names only the verified macOS target, and makes no named-game or broad compatibility claim.

## Out of Scope

| Feature | Reason |
|---|---|
| Bundled ROMs, title database, named retail-game or broad compatibility claims | The existing evidence uses a generated diagnostic; redistribution rights and individual title compatibility are not established. |
| HSC/SaveKey, persistent game saves, snapshots, rewind or crash/power-loss recovery | The selected `muhtari-ntsc-v1` default host profile provides no save-media route; these are separate host and core capabilities. |
| GabbaBoy DMG, Nesturbator NES, additional Muhtari profiles, browser, hardware, other architectures or OS targets | Each needs its own selected profile, host behavior and executable qualification. NES retains its independent release-bound receipt gate. |
| General-purpose multi-core player, content library, controller mapping UI, accounts, synchronization or updater service | This is one bounded local dogfood/reference app, not a full player product. |
| New public LibFuturo API/ABI or mandatory third-party runtime dependency | The existing public contract and macOS system frameworks suffice for this host scope unless phase research finds a proven gap. |
| Publishing from an unbound source/ref or bypassing unavailable signing credentials | Exact source/ref/workflow and macOS distribution identity are release gates; they do not block local implementation and verification. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| APP-01 | Phase 2 | Pending |
| APP-02 | Phase 1 | Passed |
| HOST-01 | Phase 1 | Passed |
| HOST-02 | Phase 1 | Passed |
| INPUT-01 | Phase 1 | Passed |
| VIDEO-01 | Phase 1 | Passed |
| AUDIO-01 | Phase 1 | Passed |
| LIFECYCLE-01 | Phase 1 | Passed |
| REL-01 | Phase 2 | Pending |
| REL-02 | Phase 2 | Pending |
| VERIFY-01 | Phase 2 | Pending |
| DOC-01 | Phase 1 | Passed |

**Coverage:** All 12 requirements are mapped exactly once. Phase 1's eight requirements passed their phase verification; Phase 2's four requirements remain pending gated release evidence.

---
*Requirements defined: 2026-11-12 from the maintainer's A78 dogfood selection and the current source/evidence audit.*
