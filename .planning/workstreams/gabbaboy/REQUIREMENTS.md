# GabbaBoy v1.1 Requirements — CGB-CPU-E Profile Qualification

**Status:** Selected; phase planning in progress.
**Workstream:** `gabbaboy`
**Scope source:** [v1.1 milestone context](MILESTONE-CONTEXT.md).

## v1 Requirements

### Profile declaration

- [ ] **PROFILE-04**: A consumer can select `gabbaboy-cgb-v1` with `gabbaboy-cgb-default` when the optional GabbaBoy build is enabled, and query exact source/build identity, frame/input semantics, video/audio formats, rate, extents, limits and supported capabilities.
- [ ] **PROFILE-05**: The selected profile reports 160x144 `LF_VIDEO_RGB24`, three bytes per pixel, byte order R/G/B, a 480-byte minimum stride, and the documented GabbaBoy frame cadence and frame-level input sampling without changing public struct layouts or enum values.
- [ ] **PROFILE-06**: ROM header mode selects native CGB or DMG-compatibility behavior inside the pinned CGB-CPU-E profile; the host has no separate mode toggle. Unsupported execution modes are rejected before committing a replacement load.

### Public consumer behavior

- [ ] **OUTPUT-01**: A project-owned generated CGB fixture produces completed RGB555 core frames that the adapter deterministically expands to RGB24 using the documented five-to-eight-bit channel mapping; row padding, capacity boundaries and untouched caller bytes are verified.
- [ ] **OUTPUT-02**: A source-built public consumer verifies frame progress, selected logical input, and bounded complete interleaved stereo S16 output against independent fixture-derived expectations.
- [ ] **OUTPUT-03**: Invalid, unsupported and over-limit inputs, insufficient output capacity and unsupported operations fail with the documented status and preserve the live guest continuation and caller spans where the public contract promises preflight preservation.

### Packaging and compatibility

- [ ] **CONS-02**: The selected CGB behavior passes independently in a source consumer and a relocated installed consumer using the same pinned core, generated fixture and identity-bound evidence; installed execution cannot reach the checkout or build tree.
- [ ] **COMPAT-02**: GabbaBoy remains absent from the default build, and the existing `gabbaboy-dmg-v1` route, API 7/default-off behavior, and Muhtari API 8 NTSC/PAL routes retain their established behavior and evidence.
- [ ] **CI-02**: The canonical check requires the CGB source/installed proof and negative controls, validates exact source/fixture/package identities, rejects missing or stale evidence, and keeps the existing workflow job count and dependency topology.

### Documentation and claim boundaries

- [ ] **DOC-02**: The public guide and support record describe the exact CGB-CPU-E software profile, RGB555-to-RGB24 conversion, selected fixture, local macOS arm64 evidence and exclusions without claiming CGB game-level compatibility, physical hardware accuracy, perceptual fidelity, persistence, snapshots, browser or other-platform support.

## Future requirements

- Additional released GabbaBoy core versions, CGB game-level or physical-hardware qualification, more operating systems and browser qualification.
- Host-managed battery save persistence and explicit RTC wall-clock catch-up policy.
- Fine-time input, machine snapshots, portable state formats, stable ABI guarantees, and additional CGB models.

## Out of scope

- Commercial game or BIOS fixtures, game-library compatibility claims, and physical/perceptual qualification; no such oracle is selected.
- Battery persistence, RTC catch-up, snapshots, sub-frame input, or public ABI/struct changes.
- Linux, Windows, browser, hosted, hardware, release, tag, publication, or sibling-repository operations.
- New production or test dependencies, a new CI job, speculative caching/sharding, or changes to unrelated workstream stops.

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-04 | Phase 2 | Pending |
| PROFILE-05 | Phase 2 | Pending |
| PROFILE-06 | Phase 2 | Pending |
| OUTPUT-01 | Phase 2 | Pending |
| OUTPUT-02 | Phase 2 | Pending |
| OUTPUT-03 | Phase 2 | Pending |
| CONS-02 | Phase 2 | Pending |
| COMPAT-02 | Phase 2 | Pending |
| CI-02 | Phase 2 | Pending |
| DOC-02 | Phase 2 | Pending |

All 10 requirements map exactly once to Phase 2, CGB Public Consumer Qualification. See [the v1.1 roadmap](ROADMAP.md) for observable success criteria and the selected source/installed, regression and documentation boundaries. No implementation or qualification result is claimed yet.
