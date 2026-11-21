# Requirements: libfuturo Browser Host

**Milestone:** v2.3 Mac Browser Player
**Defined:** 2026-11-20
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v2.3 Requirements

### Web Package and Consumer

- [ ] **BUILD-05**: A pinned Emscripten build produces a distinct Muhtari v0.10.0/API 7 Web package identity for exact source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, profile `muhtari-ntsc-v1`, and configuration `muhtari-ntsc-joystick-default`; its declared capabilities match API 7 and the existing API 8 package identity and output remain unchanged.
- [ ] **HOST-11**: A relocated downstream C consumer, with checkout/build/staging paths denied, can load and validate the API 7 package through the public LibFuturo Web API, confirm the exact profile/configuration and supported input mask, and exercise a generated A78 fixture; it does not assume API 8 PAL, battery-media, or snapshot capabilities.

### Local Browser Player

- [ ] **HOST-12**: A user can serve the installed API 7 package's static reference player on a loopback HTTP origin, select one local `.a78` file through a labeled native picker, receive a useful refusal/retry state for invalid or unsupported input, and start a valid session without uploading or persisting the file bytes, filename, or path.
- [ ] **HOST-13**: The player waits for asynchronous Wasm readiness, displays the exact API 7 profile's output, maps only supported directions/two-button/Reset/Select controls, starts or resumes Web Audio from an explicit user gesture with truthful blocked/interrupted status, and supports pause/resume, hidden-page cleanup, stop, and clean reopen without stale input, frame, or audio callbacks.
- [ ] **ACCESS-01**: The player has named native controls, a polite status announcement, visible keyboard focus, a keyboard path out of the playfield, focused-only game-key capture, held-key clearing on focus/page/session transitions, and usable layout at 320 CSS-pixel width and 200% zoom; this scoped check does not claim complete WCAG conformance or screen-reader access to arbitrary game imagery.

### Qualification, CI, and Guidance

- [ ] **VERIFY-07**: One unfiltered local qualification route exercises the installed API 7 player in visible pinned Chrome for Testing on macOS arm64 using a generated lawful fixture and an isolated temporary browser profile; evidence binds exact source/core/profile/configuration, Emscripten build and package, fixture/oracle, consumer and served-artifact digests, Chrome/macOS identities, HTTP origin/MIME, individual outcomes, and strict final validation. Missing, failed, skipped, cancelled, stale, or mismatched evidence cannot pass.
- [ ] **VERIFY-08**: The existing Linux/amd64 API 8 Chrome route still runs its full eight scenarios and existing independent oracles as a separate qualification row; it is not replaced by or merged with API 7/macOS evidence, and the v2.2 Firefox stop is not retried or reclassified.
- [ ] **CI-03**: The canonical Linux browser workflow builds and validates the API 7 package/relocated-consumer feasibility path while preserving the API 8 regression route without duplicate builds; hosted status is accepted only for the exact tested source, authorized ref, workflow, and artifacts, with absent binding reported as pending.
- [ ] **DOC-05**: Browser-host guidance describes the API 7 NTSC player tuple and local-file/no-save contract, visible macOS Chrome evidence, separate API 8 Linux Chrome regression, and all unqualified browser/platform/title limits. It makes no PAL, durable-save, public-hosting, Firefox, Safari, mobile, hardware, physical-audio, broad game-compatibility, or cross-platform claim.

## Future Requirements

### Additional Browser Targets and Features

- **BROWSER-01**: Qualify another browser engine, operating system, or mobile target through a separately scoped exact consumer route and repeatable evidence.
- **BROWSER-02**: Add API 8 profiles, browser saves, gamepad/remapping, or other player behavior only when a concrete user or integrator gap is identified and the profile's public capabilities support it.

## Out of Scope

| Feature | Reason |
|---|---|
| Firefox v2.2 retry or completion | Preserve its one-attempt stop, unqualified requirements, and independent future decision. |
| API 8 or API 7 PAL, browser battery saves, IndexedDB, or machine snapshots in the selected player | The selected API 7 default profile is NTSC and has no exposed browser save capability; the existing API 8 route remains separate regression evidence. |
| Public website, PWA, account/library service, uploads, analytics, or cloud saves | This milestone proves a local static player, not hosting or content custody. |
| Framework, bundler, web server, browser automation, storage, or worker dependency | Existing HTML/CSS/Canvas/Web Audio, Node built-ins, and pinned Emscripten tooling should suffice; a dependency needs concrete measured benefit. |
| Safari, Firefox, Windows, mobile, broad browser/OS matrix, GPU, speaker output, hardware, or general A78 title compatibility claims | The evidence is limited to one generated fixture, API 7 profile, visible Chrome/macOS row, and the separately retained API 8 Linux regression. |
| Release, tag, publication, or downstream adoption claim | No matching source/ref/release artifact gate is selected by this milestone. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| BUILD-05 | Phase 10 | Pending |
| HOST-11 | Phase 10 | Pending |
| CI-03 | Phase 10 | Pending |
| HOST-12 | Phase 11 | Pending |
| HOST-13 | Phase 11 | Pending |
| ACCESS-01 | Phase 11 | Pending |
| VERIFY-07 | Phase 11 | Pending |
| VERIFY-08 | Phase 11 | Pending |
| DOC-05 | Phase 11 | Pending |

**Coverage:** All nine requirements are mapped once, three to Phase 10 and six to Phase 11. Acceptance remains pending execution and evidence.

---
*Requirements defined after the project-wide portfolio review and cross-role API 7/API 8 browser-player synthesis dated 2026-11-20.*
