---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "01"
subsystem: environment-qualification
tags: [ubuntu-24.04, linux-desktop, target-access, blocker]
requires:
  - phase: 07-exact-a78-and-dmg-consumer-qualification
    provides: Exact A78 and DMG source/relocated-consumer evidence, kept separate from desktop qualification
provides:
  - Read-only target-access record with explicit native paths left unrun
  - Exact Ubuntu VM session trigger for a separate native feasibility plan
affects: [HOST-13, QUAL-05, macos-player-v1.3]
actuals:
  tokens: 3364
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [Keep target availability separate from target behavior and qualification]
key-files:
  created:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-ENVIRONMENT-GATE.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-01-SUMMARY.md
  modified:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-01-PLAN.md
key-decisions:
  - "Keep the phase stopped before native feasibility work until the isolated Ubuntu desktop trigger is met."
  - "Keep SDL 3.4.20 unselected; the local host inventory does not test desktop behavior."
patterns-established:
  - "Record access and behavior separately so absent target access cannot become a backend pass or failure."
requirements-completed: []
requirements-deferred: [HOST-13, QUAL-05]
coverage:
  - id: D1
    description: "The read-only availability record distinguishes the absent Ubuntu target from unrun native window, picker, and audio behavior and preserves the resume trigger."
    verification:
      - kind: other
        ref: ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-ENVIRONMENT-GATE.md; fresh uname/env/command and app-bundle inventory"
        status: pass
    human_judgment: false
status: blocked
---

# Phase 8 Plan 01: Ubuntu target-access gate

The read-only inventory confirms that the current Darwin/arm64 session has no accessible Ubuntu 24.04 x86_64 desktop session. A later machine-profile status read found the fixed-stack VM running with no expiry schedule; the fixed-stack certificate probe then confirmed the live DCV fingerprint matches the bootstrap record and closed SSM automatically. The certificate chain remains self-signed and requires owner trust approval before browser access. The evidence record leaves window/fullscreen, picker/event-loop, and audio behavior `not_run`; it does not qualify or disqualify SDL.

## What was checked

- Fresh OS, architecture, display-variable, VM/display command, and known app-bundle checks found no qualifying Ubuntu desktop session.
- No container, VM, browser, native app, or hardware was started. No system software was installed.
- The report links to the primary-source rationale in [Phase 8 research](08-RESEARCH.md).

## Incomplete acceptance

- **HOST-13 and QUAL-05 remain deferred.** The selected desktop window/fullscreen, picker/event-loop, and A78/DMG audio-stream paths were not run.
- Keep SDL 3.4.20 unselected and Phase 8 incomplete. Create and review a separate execution plan only after the trigger in [the environment gate](08-ENVIRONMENT-GATE.md) is met.
- **Resume trigger:** An accessible isolated Ubuntu 24.04 x86_64 VM desktop session with interactive compositor/display, session D-Bus and desktop portal backend, and an audio stream route. Resume with `$gsd-autonomous --only 8 --ws macos-player` only after this trigger is met. This current plan is only an access-gate record and cannot complete Phase 8.

## 2026-12-01 follow-up: DCV opened, guest session locked

The owner approved a browser-only exception for the exact live DCV leaf after the strict probe matched it to the VM's bootstrap record. The pinned Chrome for Testing build opened DCV in a task-owned temporary `HOME` and profile with `--use-mock-keychain`; no macOS trust or Keychain setting changed. The visible Ubuntu frame is at the local Ubuntu password prompt. The private bootstrap enables GDM auto-login but does not disable GNOME screen locking or define a guest password. Existing SSM access is limited to the fixed DCV port-forward. No password, guest shell, VM lifecycle operation, or policy change was used. The desktop trigger is still unmet; all Phase 8 native behavior remains `not_run`.
