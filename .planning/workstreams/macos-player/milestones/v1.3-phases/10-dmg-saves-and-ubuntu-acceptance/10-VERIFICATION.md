---
phase: 10-dmg-saves-and-ubuntu-acceptance
verified: 2026-12-06
status: passed
score: 4/4 requirements verified
covered_files:
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/10-01-PLAN.md
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/10-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/10-02-PLAN.md
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/10-02-SUMMARY.md
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/10-VALIDATION.md
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/evidence/linux-player-headless.json
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/evidence/linux-player-hosted.json
  - .planning/workstreams/macos-player/phases/10-dmg-saves-and-ubuntu-acceptance/evidence/linux-player-native-desktop.json
covered_digest: "v4:sha256:be39f71664f61c020eb11bda31404b4db2fc7c04436a99987da5530b10ac2d2d"
---

# Phase 10 verification

- **SAVE-08** passed in the installed-player container with fresh-process restore, controlled short-write preservation, and refusal of stale and mismatched records. The real Ubuntu run wrote DMG battery RAM on orderly quit and updated the matching record after a fresh player process.
- **QUAL-03** passed on the original Ubuntu 24.04 x86_64 GDM/X11 fixture. The installed player opened and canceled the real picker, accepted a game, rejected a bad replacement, replaced A78 with DMG, resized and toggled fullscreen, handled keyboard pause and mute, and played through the software audio path. The run verified the original console and audio baseline after closing.
- **DOC-04** is documented in the Linux player guide and checked against production controls and observed behavior.
- **QUAL-04** passed on GitHub Actions for commit `694ccf8dba08e6f424b04788c954a4194b50ee93` on `automation/phase10-linux-player`. The receipt passed archive digest, checkout/workflow/ref, runner, core, SDL archive, fixture, and installed artifact checks. [GitHub run](https://github.com/szTheory/libfuturo/actions/runs/47676397077) · [Hosted receipt](evidence/linux-player-hosted.json)

The original fixture's temporary SSH grant was removed and verified after acceptance. There is no pending template transport journal. [Native receipt](evidence/linux-player-native-desktop.json) · [Headless receipt](evidence/linux-player-headless.json) · [Validation status](10-VALIDATION.md)
