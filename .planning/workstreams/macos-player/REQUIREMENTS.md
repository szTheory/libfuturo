# Requirements: macOS player v1.1 — A78 Console Select Support

**Defined:** 2026-11-19  
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1 Requirements

Requirements for this milestone. Each will map to exactly one roadmap phase.

### Public input and core adapter

- [ ] **INPUT-02**: A consumer can set A78 console Select using logical input bit `0x00020000` in the existing `lf_input` layout, and LibFuturo accepts and advertises that capability only for the normal `muhtari-ntsc-v1` profile and configuration.
- [ ] **ADAPT-01**: On the selected Muhtari API 7 route, the adapter maps the Select input bit to `MUHTARI_SWITCH_SELECT` at the existing guest-input sampling boundary so the core receives the console switch on the intended advance.

### Native player control

- [ ] **HOST-03**: A user with a ready, advancing `muhtari-ntsc-v1` session can invoke an accessible `Game > Select` menu action without a keyboard shortcut; the action is unavailable when there is no supported ready session or the session is paused.
- [ ] **HOST-04**: One accepted Select action produces a pulse for one successful guest advance and releases Select on the next successful guest advance. A non-advancing or failed operation does not silently consume a pending pulse; terminal failure or session replacement clears it safely. Repeated activation while one pulse is pending is coalesced and cannot extend the pulse.

### Independent verification and regression

- [ ] **VERIFY-02**: An agent-run generated A78 fixture and independent oracle prove guest-visible active-low Select is released before the action, asserted for the intended steady-state advance, and released on the next successful advance through both a source consumer and a relocated installed consumer.
- [ ] **VERIFY-03**: Automated checks invoke the actual native menu action and verify its availability, accessibility label, and lack of a keyboard shortcut, as well as pulse, pause, non-advancing, failure, repeated-activation, and session-replacement behavior.
- [ ] **REG-01**: The canonical focused route proves existing buttons, directions, Reset, API 8, PAL, diagnostic, and Muhtari-disabled/default-off behavior remain unchanged; it uses no new production dependency.

### User guidance

- [ ] **DOC-02**: User guidance explains how to invoke Select from the Game menu, when it is available, and that it is a console control for the selected profile; it does not claim named-title, physical-hardware, or broader compatibility.

## Future Requirements

Acknowledged possible follow-ups, not part of this milestone's roadmap.

### Additional player controls or profiles

- **HOST-05**: A user can map Select to a keyboard key or physical controller after a separate conflict and hardware-scope decision.
- **PROFILE-01**: A user can access console Select through another core/profile after its own source and consumer evidence proves support.

## Out of Scope

| Feature | Reason |
|---|---|
| Select on PAL, API 8, diagnostic, or default-off routes | The existing API 7 mask is shared by NTSC/PAL; this milestone adds Select only to the normal A78 NTSC profile. These routes remain regression controls. |
| Keyboard shortcut, configurable mappings, or physical controller support | No conflict-free key or hardware acceptance scope was selected; the accessible menu action covers this milestone. |
| Saves, snapshots, bundled content, named-game compatibility, or hardware claims | These are independent capabilities and are not established by the generated Select fixture. |
| Playstead integration or dependency | The maintainer has parked Playstead until they signal it is ready to drive or unblock work. |
| A78 v1.0 signed release, publication, or notarized installation | Exact source/ref/workflow mapping and notarization access remain separate pending release gates. |
| New runtime dependency, public structure field, ABI layout change, core upgrade, or sibling-repository operation | Existing input storage and pinned Muhtari support are sufficient; the selected work is confined to this repository and the public consumer boundary. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| INPUT-02 | Phase 3 | Pending |
| ADAPT-01 | Phase 3 | Pending |
| HOST-03 | Phase 3 | Pending |
| HOST-04 | Phase 3 | Pending |
| VERIFY-02 | Phase 3 | Pending |
| VERIFY-03 | Phase 3 | Pending |
| REG-01 | Phase 3 | Pending |
| DOC-02 | Phase 3 | Pending |

All 8 v1 requirements are mapped exactly once.

---
*Requirements defined: 2026-11-19 after maintainer approval of the complete requirements set.*
*Last updated: 2026-11-19 for macos-player v1.1 milestone start.*
