# Requirements: libfuturo

**Milestone:** OpenGSD v1.1 — Muhtari Second-Core Contract Proof  
**Defined:** 2026-11-02  
**Status:** All seven approved v1.1 requirements passed phase verification for the selected local macOS arm64 profile; milestone audit/archive remains pending.
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1.1 Requirements

This milestone tests whether the experimental public host contract transfers to one exact-pinned Muhtari profile through libfuturo's installed public consumer boundary. The selected profile is NTSC with a digital joystick and an owned, permitted battery-progress diagnostic. Requirements apply to the selected local macOS arm64 profile unless their criteria say otherwise. They do not qualify broad Atari compatibility or other targets.

### Profile and Real-Core Session

- [x] **CORE-09**: A host can query the selected profile's exact rational frame cadence, indexed 8-bit color-number video format and geometry, supported input and sampling semantics, audio format and bounds, and applicable limits; unsupported capabilities are explicit.
- [x] **REAL-03**: An integrator can create and load the selected NTSC digital-joystick Muhtari profile through the public C API using an exact reproducible public source pin and a permitted owned fixture; a refused load preserves the prior usable session.
- [x] **CORE-10**: A host can submit joystick state at the documented sample point, advance bounded frame work, and verify reported progress plus indexed video and audio results against independent expected values within declared buffer bounds.

### Host-Owned Persistent Progress

- [x] **SAVE-05**: A host can identify, copy, and import the selected profile's battery-backed media for the loaded content; incompatible identity or extent is rejected before changing active save data.
- [x] **SAVE-06**: A fresh host process can restore the prior process's committed battery bytes and verify continued diagnostic progress; a failed host commit preserves the previous durable save.

### Installed Consumer and Verification

- [x] **CONS-03**: A separate relocated consumer can build and run the Muhtari proof using installed public artifacts and declared dependencies without source-tree or sibling-checkout paths.
- [x] **AUTO-04**: The canonical local verification route includes the Muhtari installed-consumer and save/restart proof, distinguishes missing, skipped, failed, and unsupported results, and demonstrates that a deliberate output mismatch fails the independent oracle.

## Deferred Outcomes

These remain candidates on the rolling product roadmap and are not v1.1 requirements:

- Requalify a newer public Nesturbator source/package pin when one is available and has a material API or behavior change. This is migration evidence, not second-core evidence.
- Challenge finer-time input or machine-state semantics when a named consumer needs them or before making the corresponding compatibility promise; first verify a reproducible public source and fixture.
- Build a thin native playable host when physical input, pacing, presentation, or focus/lifecycle behavior is the next acceptance outcome.
- Qualify an actual browser consumer when a named browser use case and target exist; Wasm compilation alone is insufficient.
- Broaden independent adoption, core/device/region coverage, or compatibility guarantees only when named consumers and executable evidence justify them.

## Out of Scope

- Machine snapshots, rewind, rollback, replay, and arbitrary-point continuation. The reviewed Muhtari public API exposes selected RAM spans, not whole-machine serialization.
- Additional regions, controller families, or broad game-compatibility claims beyond the selected NTSC digital-joystick diagnostic profile.
- Player UI, physical hardware qualification, native-host delivery, browser execution, and other-platform qualification.
- Stable source API or binary ABI promises, independently installable native plugins, and crash isolation.
- Sibling repository edits, sibling CI/campaign/hardware operations, hosted CI dispatch, publication, and software release work.

## Traceability

All seven approved requirements map to exactly one owning phase in the approved v1.1 roadmap. Every requirement passed its owning phase's verification for the selected local macOS arm64 profile; the milestone audit/archive remains pending.

| Requirement | Phase | Status |
|---|---:|---|
| CORE-09 | Phase 5 | Complete |
| REAL-03 | Phase 5 | Complete |
| CORE-10 | Phase 5 | Complete |
| SAVE-05 | Phase 6 | Complete |
| SAVE-06 | Phase 6 | Complete |
| CONS-03 | Phase 5 | Complete |
| AUTO-04 | Phase 6 | Complete |

---
*Defined 2026-11-02 from the approved v1.1 Muhtari second-core outcome. See [decision research](research/v1.1-options.md) for the retained comparison, public-source findings, and authority limits.*
