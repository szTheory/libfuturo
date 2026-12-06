---
phase: 10-dmg-saves-and-ubuntu-acceptance
plan: "10-02"
status: complete
completed: 2026-12-06
requirements-completed: [QUAL-03, QUAL-04]
---

# Phase 10 plan 10-02

The installed player passed the original Ubuntu 24.04 x86_64 desktop journey. The run covered the real file picker, art and software playback for both profiles, window sizing and fullscreen, keyboard controls, successful and refused replacement, and a fresh-process DMG save. The desktop and audio baseline were restored, and the temporary SSH grant was removed and verified. [Native receipt](evidence/linux-player-native-desktop.json)

The maintainer-approved source-only branch triggered a successful GitHub Actions run for `694ccf8dba08e6f424b04788c954a4194b50ee93`. Its verified receipt ties the exact published checkout and workflow to the Ubuntu runner, pinned sources, generated fixtures, installed artifacts, and nine headless checks. [GitHub run](https://github.com/szTheory/libfuturo/actions/runs/47676397077) · [Hosted receipt](evidence/linux-player-hosted.json)

Native desktop and hosted headless qualification retain separate source and artifact identities.
