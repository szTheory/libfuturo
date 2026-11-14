---
phase: 04-dmg-mbc5-battery-save-consumer-proof
plan: "02"
subsystem: testing
tags: [gabbaboy, mbc5, battery-save, envelope, restart]
requires:
  - phase: 04-dmg-mbc5-battery-save-consumer-proof
    provides: MBC5 public media copy/import and literal full-span oracle
provides:
  - MBC5 host-owned version-1 save envelope and fresh-process restore
  - Malformed, oversized, and pre-rename recovery source consumer controls
affects: [gabbaboy-save, installed-consumer]
tech-stack:
  added: []
  patterns:
    - Parameterized test-host save routes preserve the MBC1 identity as the existing route.
    - File-size validation rejects an over-limit save before envelope parsing or import.
key-files:
  created: []
  modified:
    - CMakeLists.txt
    - cmake/ExpectGabbaBoySaveRestart.cmake
    - tests/installed-consumer/gabbaboy_session.c
key-decisions:
  - "Keep the fixed version-1 envelope layout and select the mapper-specific identity from the tested route."
  - "Record writer and restorer process IDs and require them to differ."
  - "Keep the save envelope and host acknowledgment inside the test consumer; this is not a public save-file format."
requirements-completed: [SAVE-04, SAVE-05, SAVE-06]
coverage:
  - id: D1
    description: "A fresh source consumer validates and imports the exact MBC5 checkpoint before positive guest work, then reaches a second independent full-span literal."
    requirement: SAVE-04
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-v13-phase4 -R '^gabbaboy_source_mbc5_save_restart$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: "Malformed and mismatched records, including an actual 8,401-byte file, preserve the prior envelope, host acknowledgment, full live media, and continuation."
    requirement: SAVE-05
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-v13-phase4 -R '^gabbaboy_source_mbc5_save_envelope_refusals$' --output-on-failure --no-tests=error"
        status: pass
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy-v13-phase4 -R '^gabbaboy_source_mbc5_save_oracle_controls$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D3
    description: "A controlled pre-rename staging failure preserves the previous complete record and acknowledgment; a fresh process restores and continues it."
    requirement: SAVE-06
    verification:
      - kind: integration
        ref: "gabbaboy_source_mbc5_save_restart (includes failure writer and fresh recovery process)"
        status: pass
    human_judgment: false
duration: 36m
completed: 2026-11-14
status: complete
plan_head_before: e4e598f34400f76a371a811cc29f880fb6417452
plan_head_after: 1fcaebd
---

# Phase 04 Plan 02: MBC5 host save and restart

**A source consumer now saves and restores the generated MBC5 battery checkpoint through a host-owned envelope without changing the MBC1 envelope route.**

## Accomplishments

- Parameterized the host test helpers by fixture, mapper identity, and full-span media oracle while retaining the version-1 envelope fields and MBC1 default values.
- Added a separate MBC5 writer and restorer process. The route binds content SHA-256 `912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197`, profile/configuration, `gabbaboy-dmg-mbc5-battery-v1`, 8,192-byte extent, guest generation, and payload digest. Import happens before positive advancement; restored progress continues from literal 1 to literal 2.
- Added malformed-record checks for header/payload truncation, trailing data, invalid header/extent values, wrong content/profile/configuration/media, and payload digest. A private 8,401-byte file is rejected by the bounded read before parsing or import. Refusals preserve the prior record, mutable host acknowledgment, full live media, and matched continuation.
- Added pre-rename staged-prefix failure coverage, temporary-file cleanup, byte-identical prior record and acknowledgment checks, and a new restorer process. The marker claims only orderly pre-rename recovery.
- Registered MBC5 oracle negative controls for wrong progress, tail byte, and media identity.
- Repaired an existing MBC1 refusal regression control that had no matching command handler and a boolean failure path that could report failure as success. MBC1 save envelope and route markers remain unchanged.

## Verification

- `cmake -S . -B build/gabbaboy-v13-phase4 -DLIBFUTURO_ENABLE_GABBABOY=ON -DLIBFUTURO_ENABLE_MUHTARI=ON` passed in the clean scratch clone.
- `cmake --build build/gabbaboy-v13-phase4 --target gabbaboy_source_consumer --parallel 2` passed without compiler warnings.
- All 17 `gabbaboy_source_*` CTests passed in the clean scratch clone.
- After the independent review fix for acknowledgment preservation, the focused MBC1/MBC5 save and refusal controls passed 7/7.
- `git diff --check` passed. The restart report showed distinct writer/restorer PIDs and distinct failure/recovery processes.

## Review

The independent Luna review found one P2 gap: the earlier acknowledgment assertion reconstructed the host revision from the same value it was checking. The refusal path now passes a mutable acknowledgment through validated import and compares it to the original snapshot after malformed and oversized inputs. The reviewer rechecked the fix and found no remaining gap.

## Limits

This plan qualifies the generated DMG MBC5 `$1B` fixture with 32 KiB ROM and 8 KiB battery RAM through the source consumer. It does not claim broad MBC5, retail-game, hardware, other-platform, crash/power-loss, or public save-format support. Relocated installed qualification and the long canonical route remain for Plans 04-03 and 04-04.

## Task Commit

- `1fcaebd` — `feat(04-02): qualify MBC5 host save restart`
