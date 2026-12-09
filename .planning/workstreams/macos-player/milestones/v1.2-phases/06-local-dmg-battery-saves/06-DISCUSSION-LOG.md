# Phase 6: Local DMG Battery Saves - Discussion Log

> **Audit trail only.** Decisions are captured in `06-CONTEXT.md`; this log preserves alternatives considered during the autonomous discussion.

**Date:** 2026-11-20  
**Phase:** 6-local-dmg-battery-saves  
**Areas discussed:** Local save location and identity, restore refusal and write-failure behavior, save lifecycle and verification boundary

---

## Local save location and identity

| Option | Description | Selected |
|--------|-------------|----------|
| Application Support plus profile/content identity | Keeps saves out of user content folders and separates cartridge/profile identities. | ✓ Recommended |
| Sidecar next to the cartridge | Makes saves visible beside content but requires write access to arbitrary user folders and removable locations. | |
| One shared save file | Smallest storage model but cannot safely distinguish cartridges or profiles. | |

**Autonomous recommendation selected:** Use `Application Support/org.libfuturo.player/Battery Saves`, keyed by a digest of selected profile/configuration and exact cartridge bytes, with identity checked again in the record.

## Restore refusal and write-failure behavior

| Option | Description | Selected |
|--------|-------------|----------|
| Preserve old file, start fresh without persistence for that identity, and show one warning | Keeps the game usable without importing or overwriting incompatible data. | ✓ Recommended |
| Block cartridge opening until the save is repaired | Stronger refusal but prevents play and gives no in-app recovery path. | |

**Autonomous recommendation selected:** A malformed or mismatched save is never imported or overwritten. Start a fresh guest session, disable writes for that identity during the session, and report the restore refusal once.

| Option | Description | Selected |
|--------|-------------|----------|
| Preserve old save, report failure, and continue closing | Honors the user's close/quit action while ensuring the next process can load the last committed checkpoint. | ✓ Recommended |
| Veto close/quit so the user can keep playing or retry | Can retain in-memory progress but changes app shutdown semantics and may trap the user during persistent storage failure. | |

**Autonomous recommendation selected:** Keep the last valid record intact, show a single save-specific failure, and complete the requested orderly close or quit.

## Save lifecycle and verification boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Import before first guest work and atomically flush on orderly stop | Matches the approved restart requirement and serial session ownership. | ✓ Recommended |
| Write continuously during gameplay | Adds frequent disk work and crash-recovery semantics not required by the milestone. | |

**Autonomous recommendation selected:** Import after load but before the first positive advance. Export on serialized orderly stop, including content replacement, using a same-directory staged write and atomic replacement.

| Option | Description | Selected |
|--------|-------------|----------|
| Headless checks first plus one bounded hidden fresh-process app journey | Exercises save parsing and failure behavior cheaply, then proves the normal app restart boundary once. | ✓ Recommended |
| Run the entire native UI suite for each save case | Repeats unrelated picker, video, audio, and full-screen journeys for storage logic. | |

**Autonomous recommendation selected:** Run headless identity/envelope/write-failure checks first, then one hidden/background process-restart journey against the independent fixture oracle.

## the agent's Discretion

- Choose the envelope encoding/checksum and minimal filesystem injection seam.
- Select exact test target names and checkpoint literal values from the independent generated-guest oracle.
- Keep failure feedback specific and bounded; do not add a repeating alert loop or save-management UI.

## Deferred Ideas

- Machine snapshots and rewind remain out of scope.
- Save library/history, sync, and user-selected storage paths remain out of scope.

---

_Discussion completed autonomously from the accepted v1.2 scope; no user-facing choice remained unresolved._
