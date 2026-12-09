# Requirements: Additive Playstead LibFuturo Runtime (v1.5)

## Runtime selection

- [ ] **RUNTIME-01**: A user can explicitly choose LibFuturo when creating a new session for the qualified DMG MBC1 route.
- [ ] **RUNTIME-02**: Existing sessions continue to resolve to their existing mGBA runtime and records unless the user explicitly creates a new LibFuturo session.
- [ ] **RUNTIME-03**: Each LibFuturo record is bound to the exact core/build, LibFuturo package, profile/effective configuration, content digest, and relevant save or snapshot format identity.

## Durable record ownership

- [ ] **RECORD-01**: Battery-save line identity distinguishes the runtime owner for the same content while retaining the existing mGBA line and all of its revisions and acknowledgments.
- [ ] **RECORD-02**: Machine-state history and manual head/slot selection distinguish the runtime owner while retaining existing mGBA state revisions and selections.
- [ ] **RECORD-03**: Battery-backed game saves and whole-machine snapshots remain separate records with independent capture, persistence, selection, and recovery behavior.
- [ ] **RECORD-04**: A wrong-runtime, wrong-content, or unsupported-profile save/state operation is refused before the selected durable record or its acknowledgment changes.

## Exact qualified consumer journey

- [ ] **JOURNEY-01**: The exact relocated installed LibFuturo package supports the selected generated or licensed DMG MBC1 route without depending on the source checkout or build tree.
- [ ] **JOURNEY-02**: A LibFuturo session can create, close, reopen, and restore its own battery-backed save and whole-machine snapshot through fresh runtime sessions.
- [ ] **JOURNEY-03**: Restoring an earlier machine snapshot preserves a newer selected battery-save revision until the user explicitly selects and verifies a replacement.
- [ ] **JOURNEY-04**: The end-to-end journey and negative controls leave existing mGBA save/state bytes, revision IDs, selections, and acknowledgments unchanged.

## Limits

- Selected route only: `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, local macOS arm64.
- No mGBA conversion, aliasing, or migration; no worker/sandbox; no additional profiles, systems, platforms, hardware, crash/power-loss guarantees, or broad compatibility claims.
- The maintainer authorized Phase 13 Playstead source writes and isolated local/server fixture tests and migration-recovery runs. Live-database access, app stand-up, deployment, release, hardware, and Phase 14 operational runs are outside that authorization.

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| RUNTIME-01 | Phase 14 | Pending |
| RUNTIME-02 | Phase 13 | Pending |
| RUNTIME-03 | Phase 14 | Pending |
| RECORD-01 | Phase 13 | Pending |
| RECORD-02 | Phase 13 | Pending |
| RECORD-03 | Phase 13 | Pending |
| RECORD-04 | Phase 13 | Pending |
| JOURNEY-01 | Phase 14 | Pending |
| JOURNEY-02 | Phase 14 | Pending |
| JOURNEY-03 | Phase 14 | Pending |
| JOURNEY-04 | Phase 14 | Pending |

**Coverage:** All 11 v1.5 requirements map exactly once. Phase 13 owns five persistence requirements; Phase 14 owns six, including exact installed-package identity binding. Implementation and verification remain pending.
