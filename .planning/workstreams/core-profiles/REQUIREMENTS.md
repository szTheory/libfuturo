# Requirements: libfuturo core-profiles v1.0

**Milestone:** v1.0 Muhtari PAL Profile Qualification  
**Defined:** 2026-11-11  
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1 Requirements

### Profile contract

- [x] **PROFILE-01**: A host integrator can query a separately named Muhtari API 8 PAL profile and its joystick-default configuration, with the exact released core/build identity, 320x292 INDEX8 video, 48 kHz mono audio, 962-sample maximum frame capacity, and the released PAL rational frame rate.
- [x] **PROFILE-02**: A host integrator can create and load the PAL profile with an explicit PAL region selection and receive complete 292-row video and correctly bounded first-partial and steady-frame audio through the existing public `lf_*` API, without changing public API/ABI or NTSC defaults.
- [x] **PROFILE-03**: A host integrator receives explicit refusal for unknown or cross-profile PAL configuration, unsupported PAL snapshot requests, and insufficient destination buffers before those failures advance the guest or publish partial output; a failed load preserves the previous live profile state.

### Installed consumer and compatibility

- [x] **CONS-01**: Independent source-build and relocated installed consumers prove the exact PAL metadata and generated-fixture video/audio/timing oracle through only public LibFuturo APIs; their evidence binds the exact Muhtari release, profile, configuration, fixture, binaries and run results.
- [x] **COMPAT-01**: Existing Muhtari API 7/default-off behavior and the API 8 `muhtari-ntsc-v2` snapshot route continue to pass their canonical regressions; snapshots remain unsupported for the PAL profile.
- [ ] **CI-01**: The existing canonical API 8 check and required result validator include the PAL source and relocated-installed route on the selected macOS arm64 and Linux/x86_64 targets, with no scenario retry or duplicate CI job. Hosted evidence must bind the exact current source and workflow ref.

### Documentation

- [ ] **DOC-01**: The public profile guide describes the exact released Muhtari PAL route, selected configuration, geometry, cadence, audio bounds, supported targets actually verified, unsupported snapshots, and the limits on hardware/gameplay claims.

## Future requirements

- Browser PAL playback, additional Muhtari regions or expansion configurations, other cores, more operating systems/architectures, PAL machine snapshots, and broader Atari 7800 gameplay evidence require separate scoped outcomes and exact consumer evidence.

## Out of Scope

| Feature | Reason |
|---|---|
| Public API/ABI, snapshot format or common profile schema changes | Existing fields express this one profile; no demonstrated need for a broader contract change. |
| PAL snapshots, battery-save recovery, crash/power-loss recovery or portable state | The current snapshot route is qualified only for the exact NTSC profile and fixture. |
| Browser UI, browser portability or physical PAL hardware calibration | This milestone proves the core profile through the native installed consumer boundary only. |
| Retail-game or broad PAL compatibility claims | One generated diagnostic fixture does not establish them. |
| Muhtari repository edits, upstream CI, copied dependencies or new production dependencies | The released core is consumed as-is; project-owned generated content and existing infrastructure suffice. |
| Additional CI jobs, scenario retries, release tags or publication | Reuse the canonical route; publication requires the established exact-artifact release gates. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| PROFILE-01 | Phase 1 | Complete |
| PROFILE-02 | Phase 1 | Complete |
| PROFILE-03 | Phase 1 | Complete |
| CONS-01 | Phase 1 | Complete |
| COMPAT-01 | Phase 1 | Complete |
| CI-01 | Phase 2 | Pending |
| DOC-01 | Phase 2 | Pending |

**Coverage:** 7/7 v1 requirements mapped exactly once; 0 unmapped. All five Phase 1 requirements (PROFILE-01, PROFILE-02, PROFILE-03, CONS-01, COMPAT-01) are implemented and verified in `phases/01-pal-public-consumer-proof/01-VERIFICATION.md`. CI-01 and DOC-01 remain assigned to Phase 2. Native Linux/hosted CI-01 qualification still requires the exact tested source commit to map to an authorized remote ref containing the selected workflow.

---
*Requirements defined: 2026-11-11*  
*Last updated: 2026-11-11 after milestone selection*
