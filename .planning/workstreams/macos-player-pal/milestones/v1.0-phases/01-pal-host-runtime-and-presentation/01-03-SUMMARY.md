---
phase: pal-host-runtime-and-presentation
plan: "03"
subsystem: ui
tags: [macos, appkit, pal, display, input, testing]

requires:
  - phase: pal-host-runtime-and-presentation
    provides: PAL session metadata and profile-sized audio path from Plans 01-01 and 01-02.
provides:
  - Profile-sized 320×292 AppKit frame presentation and final-row controls
  - PAL-only directional/Button 1 inputs and capability help
  - API 7 controls/display regression evidence
affects: [PAL-02, PAL-03, PAL-05, PAL-07, PAL-08, PAL-11]

actuals:
  tokens: null # Not measured; the no-Git boundary prevented diff-based sizing.
  tasks: 3
  commits: 0

tech-stack:
  added: []
  patterns:
    - Display surfaces and aspect fitting use explicit profile dimensions.
    - PAL input is masked at the AppKit input-state boundary and again at the session boundary.
    - PAL controls and limitations are exposed through Help and accessibility copy.

key-files:
  created: []
  modified:
    - scripts/check-macos-player-pal.sh
    - src/macos-host/LFDisplayAdapter.h
    - src/macos-host/LFDisplayAdapter.m
    - src/macos-host/LFHostApplication.m
    - src/macos-host/LFInputState.h
    - src/macos-host/LFInputState.m
    - src/macos-host/LFHostSession.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFDisplayTests.m
    - tests/installed-macos-host/LFInputTests.m
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/run-native-smoke.sh
    - docs/native-macos-host.md

key-decisions:
  - "Keep the PAL app separate from the API 7 app and preserve API 7 Button 2 and Reset controls."
  - "Describe PAL palette output as approximate and generated-diagnostic-only; make no hardware or retail-title claim."

patterns-established:
  - "PAL display geometry is sourced from the validated frame dimensions through AppKit capture."
  - "The PAL companion has no Button 2 or Reset mapping and names unsupported media/save/snapshot features in accessible help."

requirements-completed: [PAL-02, PAL-03, PAL-05, PAL-07, PAL-08]

coverage:
  - id: D1
    description: "The visible PAL AppKit view presents a complete 320×292 frame, including row 291, with geometry and truncation controls."
    requirement: PAL-05
    verification:
      - kind: integration
        ref: "host_display"
        status: pass
      - kind: automated_ui
        ref: "host_pal_view"
        status: pass
    human_judgment: false
  - id: D2
    description: "PAL exposes directional input and Button 1, blocks Button 2 and Reset, and explains unsupported capabilities and approximate colors."
    requirement: PAL-03
    verification:
      - kind: unit
        ref: "host_pal_controls"
        status: pass
      - kind: automated_ui
        ref: "host_pal_view"
        status: pass
      - kind: other
        ref: "./scripts/check-macos-player-pal.sh --docs"
        status: pass
    human_judgment: false
  - id: D3
    description: "The API 7 app retains its NTSC display, two-button mappings, and Reset behavior."
    requirement: PAL-02
    verification:
      - kind: integration
        ref: "API 7 host_display, host_input, and host_input_session"
        status: pass
      - kind: other
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
  - id: D4
    description: "PAL failure, replacement, stop, app close/quit, and load-error shutdown drain session resources exactly once."
    requirement: PAL-08
    verification:
      - kind: integration
        ref: "host_pal_session, host_audio_pal, and native_lifecycle"
        status: pass
    human_judgment: false

duration: not-recorded
completed: 2026-11-19
status: complete
---

# Plan 03: PAL presentation, controls, and user guidance

**The PAL companion presents the full 320×292 frame, forwards only supported controls, and explains its current limits.**

## Accomplishments

- Passed profile dimensions through indexed pixels, RGBA conversion, AppKit layer sizing, and captured production-view geometry.
- Added independent PAL pixel checks for rows 0, 146, and 291, plus negative controls for 242-row truncation and a corrupted final row.
- Configured the PAL app to expose directional input and Button 1 only, omit Reset from Game, and show accessible PAL capability help.
- Updated the native player guide with PAL profile, control, unsupported-feature, palette, and diagnostic-evidence limits.
- Kept API 7 product identity, its Button 2 and Reset controls, and its NTSC display behavior as regression controls.

## Verification

- Rebuilt PAL targets (`installed_macos_host`, `libfuturo_player`, `host_display`, `host_pal_controls`, `host_pal_session`, and `native_smoke_supervisor`) from the existing package prefix; no app was installed.
- PAL `ctest -R '^(host_display|host_pal_controls|host_pal_session)$'` — passed, 3/3.
- API 7 `host_display`, `host_input`, and `host_input_session` — passed, 3/3; the session test includes keyboard Reset and its one-frame menu pulse.
- `./scripts/check-macos-player-pal.sh --docs` and `./scripts/check-macos-player.sh --docs` — passed.
- Final out-of-sandbox PAL `ctest -R '^(host_pal_view|native_lifecycle)$'` — passed, 2/2. The production view reported 320×292 geometry, rows 0/146/291, mask `0xF1F1`, supported-only controls, Help present, Reset absent, and exact app cleanup. The lifecycle check passed advance-close, advance-quit, and load-error-close cases.
- Earlier app-view runs exposed two incorrect test expectations: the PAL diagnostic was seeded with fire input, and an NTSC transition-color check ran in PAL mode. The PAL smoke now uses neutral input and the NTSC-only transition check is excluded from PAL. The final current-source app run passed.

## Deviations and remaining limits

- The canonical `check-muhtari-api8.sh` source/relocation qualification remains unrun because that route invokes Git and the maintainer's no-Git boundary remains active. Host tests used the existing API 8 cache/prefix; this is not an independent source-identity qualification.
- No hosted CI, release, publication, sibling-repository operation, app installation, Git command, or commit was performed.
- PAL hardware calibration, retail-title compatibility, and broader game support remain outside the claims and scope of this phase.

## Phase readiness

Plans 01-01, 01-02, and 01-03 have summaries and passing in-scope local checks. PAL-04 through PAL-08 and the API 7 regression requirement are covered across the three summaries. The remaining milestone work is product packaging/qualification, including PAL bundle identity and exact-source gating.
