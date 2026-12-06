---
phase: 10-dmg-saves-and-ubuntu-acceptance
plan: "10-01"
status: complete
completed: 2026-12-06
requirements-completed: [SAVE-08, DOC-04]
---
# Phase 10 plan 10-01

The player stores matching DMG battery RAM under the XDG data path. A candidate restores before its first frame. Normal close, replace and quit commit after serialized guest work stops. The save record binds profile, configuration, exact cartridge bytes and media identity, and checks payload integrity. The writer stages before atomic rename and checks the selected revision before committing.

The Ubuntu x86_64 container test generated a battery fixture, advanced and saved it in one process, restored the exact bytes without guest progress in a fresh process, and confirmed that an injected short staging write preserved those bytes. Another process resumed from the selected save, advanced the fixture, reset guest time while retaining RAM, and saved successfully. Stale-writer, malformed-record and cross-identity refusal cases also passed. The [player guide](../../../../../docs/linux-player.md) documents the controls, local recovery, and supported platform boundary.

Native installed desktop and hosted exact-source acceptance remain in [Plan 10-02](10-02-PLAN.md).
