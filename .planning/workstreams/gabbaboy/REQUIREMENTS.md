# v1.0 Requirements — Game Boy DMG Profile Qualification

**Status:** Selected scope; phase plan pending.

## Core profile

- [ ] **PROFILE-01**: A consumer can query an explicit GabbaBoy DMG-CPU-B profile and configuration and receive the exact pinned core/source identity, input mask, frame timing, 160x144 indexed shade output, stereo S16 audio rate/layout, content limits, and truthful supported capabilities.
- [ ] **PROFILE-02**: A consumer can load the milestone's project-owned generated DMG ROM and advance one frame at a time with input sampled at advance start, receiving exact documented guest progress and caller-owned outputs.
- [ ] **PROFILE-03**: A consumer can distinguish supported profile content and operations from unsupported inputs; rejected load and preflight boundary failures preserve live guest progress and caller output spans according to the public contract.

## Installed consumer and compatibility

- [ ] **CONS-01**: Separate source-build and relocated installed LibFuturo consumers can reproduce the same generated-ROM DMG metadata, input, video and stereo-audio assertions using only public APIs and the exact GabbaBoy v0.3.0 source pin.
- [ ] **COMPAT-01**: GabbaBoy is an opt-in, default-off statically linked profile; it adds no public struct or ABI change, preserves API 7/default-off and all existing Nesturbator/Muhtari profiles, and remains absent from CGB, snapshot, persistence and unqualified platform claims.
- [ ] **CI-01**: The new source and installed-consumer checks are mandatory in the existing canonical LibFuturo check path, with the existing single workflow/job topology retained and result failures/skips reported accurately.

## Documentation and provenance

- [ ] **DOC-01**: The profile guide identifies the exact released source, license/notices, frame/input behavior, scalar interleaved stereo sample-count semantics, shade-index output, local macOS arm64 evidence, and explicit CGB/persistence/platform/hardware limits.

## Milestone boundary

Milestone acceptance is local macOS arm64 source and relocated installed-consumer qualification with the existing compatibility suite. No hosted exact-source run, Linux/Windows/browser/hardware support, software release, tag, or publication is selected. A hosted result remains pending until an authorized source/ref/workflow mapping exists.
