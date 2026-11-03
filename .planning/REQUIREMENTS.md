# Requirements: libfuturo

**Milestone:** v1.2 Native Interactive Host  
**Defined:** 2026-11-02  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

This milestone delivers an early local dogfood path through one native host and the existing `muhtari-ntsc-v1` profile. The project-authored diagnostic remains the deterministic automated fixture; the host itself must accept caller-supplied content without diagnostic-specific behavior. The evidence and rationale are in [v1.2 native-host scoping evidence](research/v1.2-native-host.md).

## v1 Requirements

### Installed Native Consumer

- [x] **HOST-01**: A separate macOS host can configure and link against a relocated installation of `libfuturo::libfuturo` without resolving headers, libraries, or dependencies from the source or build tree.
- [x] **HOST-02**: The host accepts a caller-supplied A78 path through only the default `muhtari-ntsc-v1` profile and does not require diagnostic-specific content or output; automated acceptance uses the project-authored Muhtari diagnostic.

### Interactive Session

- [x] **HOST-03**: The host presents Muhtari's 320 × 242 INDEX8 frames using a documented, deterministic host palette mapping while preserving the source pixel indices.
- [x] **HOST-04**: Keyboard input maps to every logical joystick control supported by the selected profile and is applied at the profile's documented advance-start sampling point.
- [x] **HOST-05**: Returned Muhtari signed-16 mono PCM at 48 kHz is delivered through the macOS audio path, and the audio callback makes no libfuturo calls.
- [x] **HOST-06**: The host keeps native event handling independent of serialized guest work, submits at most one frame per `lf_advance`, uses the profile's exact `39375000/656711` steady-state cadence, and respects the documented first-interval rule without synthesizing guest ticks.
- [x] **HOST-07**: Closing the host stops new scheduling and audio, waits for any in-flight guest call to return, then destroys the libfuturo instance and releases owned session/content buffers; unreadable or invalid content produces a controlled error and the same cleanup.

## Dogfood Path

After Phase 7, the maintainer can point the silent interactive host at a local A78 file accepted by the selected Muhtari profile and try it; Phase 8 adds audio. This is a dogfooding affordance, not a named-title completion gate or a supported-games claim. Automated acceptance continues to use the owned diagnostic. Keep user content outside the repository, logs, and planning artifacts.

## Future Requirements

Acknowledged routes that require a separate acceptance boundary and roadmap.

### Consumer Adoption

- **ADOPT-01**: A named downstream consumer such as Playstead integrates the installed libfuturo package through its actual product route.

### Machine State

- **STATE-01**: A named core/pin exposes a libfuturo machine-state contract with defined identity, sizing, restore, and rejection-without-session-damage behavior.
- **STATE-02**: Host-managed state-file durability, crash recovery, and cross-version or cross-core compatibility are defined and separately qualified.

### Timing and Input

- **TIME-01**: A named core/consumer can request bounded sub-frame work and submit ordered input events at defined guest-time points.

### Additional Consumers and Profiles

- **PLAT-01**: A real browser consumer is qualified for loading, cooperative scheduling, input, A/V, storage, and lifecycle.
- **PLAT-02**: Additional OS, architecture, controller, region, and core profiles are qualified against named consumers.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Playstead integration or independent adoption | v1.2 proves a standalone installed-package host; it does not establish a route in another product or authorize sibling work. |
| Machine snapshots or machine-state file handling | State restore and durable game-save persistence are separate contracts. |
| Finer-time work, timestamped input, or a GabbaBoy adapter | These change guest-time and input semantics and are independent from one-frame host pacing. |
| Browser/Wasm consumer | Browser scheduling, storage, audio restrictions, and lifecycle need an actual browser acceptance route. |
| SDL3 or another third-party host framework | The selected proof is one macOS host; Apple system frameworks are the recommended low-dependency route. Revisit if shared desktop support is selected. |
| Physical controller discovery, multiple core profiles, or another core | The milestone selects keyboard input and the existing Muhtari NTSC profile only. |
| Full player UX, broad game compatibility, or hardware accuracy | A local caller-supplied title enables dogfooding only when the pinned Muhtari profile accepts it; automated diagnostic checks and a single user-selected title do not establish general play quality, a compatibility list, or console accuracy. |
| Other-platform or hardware qualification | Local macOS arm64 is the only qualified target; no hardware check is authorized here. |
| Hosted CI, publication, or software release | The hosted-CI allowance is spent; release `0.1.0` remains unpublished. This milestone grants no new operational authority. |

## Traceability

The approved v1.2 roadmap assigns every requirement exactly once; implementation has not started.

| Requirement | Phase | Status |
|-------------|-------|--------|
| HOST-01 | Phase 7 | Complete |
| HOST-02 | Phase 7 | Complete |
| HOST-03 | Phase 7 | Complete |
| HOST-04 | Phase 7 | Complete |
| HOST-05 | Phase 8 | Complete |
| HOST-06 | Phase 7 | Complete |
| HOST-07 | Phase 7 | Complete |

**Coverage:**
- v1 requirements: 7 total
- Mapped to phases: 7
- Unmapped: 0

---
*Requirements defined: 2026-11-02*  
*Last updated: 2026-11-03 after dogfood-scope clarification and approved phase refinement; requirements remain unimplemented*
