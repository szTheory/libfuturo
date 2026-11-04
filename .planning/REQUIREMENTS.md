# Requirements: libfuturo

**Milestone:** OpenGSD v1.3 — NES Through LibFuturo  
**Defined:** 2026-11-03  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

This milestone qualifies one released Nesturbator NTSC profile through a relocated installed LibFuturo consumer and LibFuturo-owned native host. The route uses one licensed gameplay scenario and an independent oracle. The exact release/profile/scenario receipt and required Nesturbator CI results are a hard entry gate; until they are evidenced, version-specific integration remains blocked. Requirements target one macOS arm64 profile if the accepted receipt supplies that artifact. They do not establish broad NES compatibility or qualify other targets.

## v1.3 Requirements

### Release Receipt and Eligibility

- [ ] **GATE-01**: An integrator can identify the exact Nesturbator source/package/build, version-bound profile and licensed scenario from a published receipt that records immutable package identity, profile/API/behavior/build identity, scenario digest, and permitted-use and notice terms.
- [ ] **GATE-02**: The release receipt records complete, passing exact-candidate and resulting-main hosted CI results; LibFuturo does not pin or qualify the version-specific route unless both results are present and match the selected release.

### Installed Release Consumer

- [ ] **PKG-01**: An integrator can build and run a separate macOS arm64 consumer against the exact released Nesturbator package and installed LibFuturo package after relocation, without resolving headers, libraries, or dependencies from the source tree, build tree, or staging area.

### Native Host and Gameplay

- [ ] **HOST-08**: A LibFuturo-owned native host can load the receipt's licensed scenario through the public `lf_*` API using the exact released profile, and reports unsupported behavior instead of relying on undeclared profile assumptions.
- [ ] **HOST-09**: The host applies the scenario's defined logical input sequence at the profile's documented sampling point and captures actual guest progress and profile-declared output within declared metadata and buffer limits.
- [ ] **GAME-01**: An independent LibFuturo-owned oracle verifies that the defined input sequence produces the scenario's expected observable gameplay progress and output at the host boundary; an upstream scenario runner is not the oracle.

### Evidence and Failure Controls

- [ ] **EVID-01**: The accepted run evidence binds the receipt and package digest, source/build/profile identities, scenario digest and license notice, installed LibFuturo package, consumer and host binaries, selected target, and run reports.
- [ ] **EVID-02**: The same acceptance path rejects a wrong package/profile identity, fixture or license mismatch, wrong gameplay result, invalid output metadata or capacity, missing/failed required evidence, and failed cleanup.
- [ ] **AUTO-05**: A maintainer can use the canonical local verification command to require the relocated gameplay route and its evidence controls, and the route fails closed on absent, failed, skipped, or mismatched results; upstream CI evidence is consumed from the receipt and is not triggered by LibFuturo.

### Timing and Lifecycle

- [ ] **PACE-01**: The host uses only cadence and format declared by the selected release profile; if cadence is absent, the accepted route is manually stepped and makes no real-time pacing claim.
- [ ] **HOST-10**: The host stops new work, drains any reserved core call, destroys the LibFuturo instance, and releases owned host/content resources in order on successful and failed scenario paths; the test harness confirms process exit.

## Deferred Outcomes

- Playstead adoption through its actual product route; this milestone proves only the LibFuturo-owned host.
- Browser execution, additional cores/profiles/platforms, and physical-device or hardware-accuracy qualification.
- Machine snapshots, rewind, replay, rollback, crash isolation, and stable API/ABI promises.
- Broad NES/game compatibility and software release work.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Version-specific integration before the complete receipt and required CI results exist | The release package, profile behavior, licensed scenario and upstream acceptance must be unambiguous before LibFuturo pins or qualifies it. Candidate-independent preparation may proceed, but is not NES qualification. |
| Building the candidate from a sibling checkout or mutable branch | It would not prove the released package selected for the public consumer boundary. |
| Use or redistribution of a scenario without receipt-backed permissions and notices | Access to a ROM does not establish permission to include it in tests, logs or releases. |
| Real-time pacing when the selected profile does not declare cadence | The NTSC label alone is not a timing contract. |
| Claims beyond one released profile, one licensed scenario and one selected native target | This route does not establish broad compatibility, other platforms, browser behavior or hardware accuracy. |
| Playstead, sibling-repository edits, upstream CI dispatch, hardware runs, publication or software release | These are separate product or authority boundaries and are not selected by this milestone. |

## Traceability

Phase assignments and initial statuses are recorded in the approved roadmap traceability below.

| Requirement | Phase | Status |
|-------------|-------|--------|
| GATE-01 | Phase 9 | Pending |
| GATE-02 | Phase 9 | Pending |
| PKG-01 | Phase 9 | Pending |
| HOST-08 | Phase 10 | Pending |
| HOST-09 | Phase 10 | Pending |
| GAME-01 | Phase 10 | Pending |
| EVID-01 | Phase 10 | Pending |
| EVID-02 | Phase 10 | Pending |
| AUTO-05 | Phase 10 | Pending |
| PACE-01 | Phase 10 | Pending |
| HOST-10 | Phase 10 | Pending |

**Coverage:**
- v1.3 requirements: 11 total
- Mapped to phases: 11
- Unmapped: 0

---
*Requirements defined: 2026-11-03 from the approved v1.3 milestone scope and research.*
