# Requirements: macOS player v1.3 — Linux Profile-Aware Reference Host

**Defined:** 2026-11-21
**Workstream:** `macos-player`
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

This milestone qualifies one Linux target: Ubuntu 24.04 LTS x86_64. The exact pins, boundary, and evidence limits are in the [milestone context](MILESTONE-CONTEXT.md) and [research synthesis](research/v1.3-linux-profile-aware-host/SUMMARY.md). SDL 3.4.20 remains a candidate pending native feasibility evidence.

## v1 Requirements

Each requirement maps to exactly one roadmap phase.

### Exact-source consumer qualification

- [ ] **QUAL-02**: A maintainer can freshly qualify the pinned Muhtari v0.10.0/API 7 A78 profile and GabbaBoy v0.3.0 DMG profile through source and relocated installed public consumers, with generated fixtures, independent behavior oracles, and recorded source/package/fixture/consumer identities.
- [ ] **VERIFY-06**: The consumer gate detects incorrect profile/configuration, malformed or unsupported content, stale/original-prefix access, and contradictory results without relying on filenames or fixture labels.

### Linux profile-aware host

- [ ] **HOST-11**: A user can choose local A78 or supported DMG content in one Linux reference app, and the app routes only after bounded content validation against the exact public profile; cancel and failed replacement leave the current session usable.
- [ ] **HOST-12**: A user sees profile-correct A78 and DMG output and can use the documented fixed keyboard maps; held input is released on focus loss, replacement, and close.
- [ ] **HOST-13**: A user receives the selected profile's audio through the qualified Linux stream path with the expected sample format, rate, and channels; unavailable or lost audio is reported truthfully, with no claim of physical audibility.
- [ ] **HOST-14**: A user can pause/resume, mute, reset, and enter/leave standard fullscreen without corrupting guest progress; replacement, close, and quit stop callbacks and retire the serialized session in a safe order.
- [ ] **SAVE-08**: A user's selected DMG battery-backed progress survives normal close and a fresh process using local XDG data storage bound to the exact profile and cartridge identity; restore precedes guest advance, export follows guest work, and refusal or write failure preserves the last valid record.

### Native Linux acceptance and guidance

- [ ] **QUAL-05**: A maintainer can run a bounded native Ubuntu 24.04 x86_64 backend qualification that records window/fullscreen, real picker open/cancel/retry/quit, and selected-profile audio-stream behavior; mocked or headless-only results are not reported as desktop acceptance.
- [ ] **QUAL-03**: A maintainer can qualify the complete player journey on Ubuntu 24.04 x86_64, including real picker open/cancel/retry/replacement and orderly quit, recording exact tool, package, source, fixture, binary, and result identities separately from headless or hosted evidence.
- [ ] **DOC-04**: The player guide explains supported A78 and DMG profiles, fixed keyboard controls, local DMG save behavior, Ubuntu 24.04 x86_64 scope, recovery, and the limits of the evidence without implying broader compatibility.
- [ ] **QUAL-04**: Hosted Linux acceptance is recorded only when the exact tested LibFuturo commit is present on an authorized remote ref containing the selected workflow and the result is bound to the exact cores, package, fixtures, consumers/player binary, and Ubuntu/tool identities.

## Future Requirements

- Linux support beyond Ubuntu 24.04 x86_64; other architectures, compositors, handhelds, or physical-audio qualification.
- Windows profile-aware player qualification, promoted only when demand and feasibility evidence justify it.
- Additional cores/profiles, CGB, physical controllers, user key remapping, settings UI, machine snapshots, rewind, save history, or cross-platform save interoperability.
- Broader Linux launcher, library/catalogue, accounts, cloud sync, or Playstead integration.

## Out of Scope

| Feature | Reason |
|---|---|
| Locking SDL 3.4.20 before its real desktop window/dialog/audio feasibility gate | Research identifies material callback, event-loop, XDG Portal/DBus, and audio-device questions that documentation and headless checks cannot settle. |
| Linux distributions or architectures beyond Ubuntu 24.04 x86_64 | A single target keeps evidence supportable and prevents unsupported portability claims. |
| Physical hardware, controller, or audible-output claims | The accepted evidence is generated software behavior and the tested stream path only. |
| CGB, additional profiles, named-title compatibility, or arbitrary media | Each requires separate exact-source, fixture, consumer, and host qualification. |
| Machine snapshots, rewind, save-history, or cross-platform battery-save interoperability | These change save semantics and need separate identity, revision, and portability decisions. |
| Public release, tag, or publication | This milestone delivers local qualification; release remains behind its existing exact-source and authority gates. |
| Sibling repository writes or operational runs | Their workflows and safety stops remain independent. |

## Traceability

| Requirement | Phase | Status |
|---|---:|---|
| QUAL-02 | Phase 7 | Pending |
| VERIFY-06 | Phase 7 | Pending |
| HOST-13 | Phase 8 | Pending |
| HOST-11 | Phase 9 | Pending |
| HOST-12 | Phase 9 | Pending |
| HOST-14 | Phase 9 | Pending |
| QUAL-05 | Phase 8 | Pending |
| SAVE-08 | Phase 10 | Pending |
| QUAL-03 | Phase 10 | Pending |
| DOC-04 | Phase 10 | Pending |
| QUAL-04 | Phase 10 | Pending |
