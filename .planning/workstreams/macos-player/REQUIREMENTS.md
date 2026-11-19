# Requirements: macOS player v1.2 — Unified Reference Player: GabbaBoy DMG

**Defined:** 2026-11-19  
**Workstream:** `macos-player`  
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1 Requirements

Each requirement maps to exactly one roadmap phase.

### Exact-source qualification

- [ ] **QUAL-01**: A maintainer can run a fresh, reproducible qualification of the selected GabbaBoy v0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6` and the `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` profile against the current LibFuturo tree; the gate records source, package, fixture, consumer, and result identities and refuses mismatches.
- [ ] **VERIFY-04**: An independently checked, project-generated 32 KiB DMG MBC1 battery fixture (type `$03`, 8 KiB RAM, no RTC) proves the selected profile's expected input, video, and stereo-audio behavior through both a source consumer and a relocated installed consumer before app integration starts.

### Profile-aware macOS host

- [ ] **HOST-05**: A user can open an A78 or supported DMG image in the same macOS reference app; the app selects the corresponding profile/session route and continues to support the existing A78 workflow.
- [ ] **HOST-06**: A user sees the DMG profile's 160×144 image with the correct profile-defined pixel colors and scaling in the production view, while existing A78 presentation remains correct.
- [ ] **HOST-07**: A user can control DMG directions, A, B, Start, and Select with the documented fixed keyboard map; held inputs are released when focus is lost or the session closes.
- [ ] **HOST-08**: The macOS player submits GabbaBoy's signed 16-bit stereo, 48 kHz output through its audio path without channel loss or format misinterpretation, while preserving the existing A78 audio behavior.
- [ ] **HOST-09**: A user can enter and leave standard macOS full-screen during active A78 or DMG play without replacing/resetting the session or losing guest progress.
- [ ] **REG-02**: The player preserves its verified A78 controls, pause/resume, mute, reset, open/close, and ordered shutdown behavior, and does not claim or expose a GabbaBoy CGB route.

### Local battery-backed game saves

- [ ] **SAVE-07**: A user's progress in the selected battery-backed DMG route survives a normal app close and fresh process restart using local host-managed storage bound to the cartridge content and profile.
- [ ] **VERIFY-05**: A generated guest independently proves the save survives a fresh process; wrong-content/profile identities are refused without replacing valid data, and failed writes preserve the prior committed save.

### User guidance

- [ ] **DOC-03**: The player guide explains how to open the supported A78 and DMG content, the fixed DMG keyboard map, local battery-save behavior, full-screen use, and the exact profile/fixture limits without making named-game or broad compatibility claims.

## Future Requirements

Acknowledged possible follow-ups; not part of this milestone.

- **HOST-10**: Users can rebind keys or select physical controllers after a separate conflict, accessibility, and hardware scope decision.
- **STATE-01**: Users can save and restore machine snapshots under an explicit identity-bound policy that protects newer game-save revisions from snapshot rewind.
- **PROFILE-01**: The reference player can offer GabbaBoy CGB or another core/profile after its exact source, media, consumer, and host requirements are separately qualified.
- **PORT-01**: A profile-aware reference host is qualified on Linux, Windows, browser, or constrained targets such as PSP through each target's own installed consumer route.

## Out of Scope

| Feature | Reason |
|---|---|
| Per-console application or bundle | The accepted product direction is one profile-aware player per supported platform to avoid duplicate UI, packaging, and release paths. |
| Machine snapshots, rewind, run-ahead, rollback, or portable state files | Restoring a machine snapshot can rewind cartridge RAM. This needs a separate identity and save-revision policy; battery-backed game saves are the only persistence feature in this milestone. |
| CGB profile, physical controllers, user key rebinding, or Settings UI | These need separate profile/hardware/accessibility scope. This milestone uses a fixed keyboard map for the selected DMG route. |
| Library management, content import/catalogue, accounts, cloud sync, save history, advanced visual filters, plugins, or a universal host UI framework | These are richer frontend or separately evidenced host capabilities, outside the spartan reference player's accepted role. |
| Playstead runtime integration or dependency | Playstead remains parked; future launchers integrate the public LibFuturo API directly. |
| Linux, Windows, browser, PSP, Steam Deck, or any non-macOS qualification | Platform targets need their own evidence. A macOS result does not establish portability. |
| Hardware testing, named-title compatibility, public release, tag, signing, or publication | The scope is local software behavior with generated fixtures. The separate v1.0 macOS release gates remain pending. |
| Upstream/sibling repository writes, builds, CI, or operational runs | Prior project inspection was read-only; those repositories' own gates and workflows remain independent. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| QUAL-01 | Pending roadmap | Pending |
| VERIFY-04 | Pending roadmap | Pending |
| HOST-05 | Pending roadmap | Pending |
| HOST-06 | Pending roadmap | Pending |
| HOST-07 | Pending roadmap | Pending |
| HOST-08 | Pending roadmap | Pending |
| HOST-09 | Pending roadmap | Pending |
| REG-02 | Pending roadmap | Pending |
| SAVE-07 | Pending roadmap | Pending |
| VERIFY-05 | Pending roadmap | Pending |
| DOC-03 | Pending roadmap | Pending |

All 11 v1 requirements await phase assignment by the roadmapper.
