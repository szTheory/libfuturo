---
phase: 06-multi-profile-browser-consumer
plan: "02"
subsystem: browser-host
tags: [PAL, NTSC, Wasm, IndexedDB, TDD]

# Dependency graph
requires:
  - phase: 06-01
    provides: Public NTSC/PAL profile selection and exact metadata accessors in the installed consumer bridge
provides:
  - Metadata-driven PAL raster, cadence, audio, input, and no-storage browser host path
  - Released PAL color oracle and relocated MIT/BSD attribution
  - Generation-safe stopped-profile cleanup with fresh content and audio state
affects: [browser-host phase 06-03, browser-host phase 7]

# Actuals (#2632), measured from the plan diff at the six task commits
actuals:
  tokens: 25679.5
  tasks: 2
  commits: 6
plan_head_before: b5751d51c47f01462c9307c3b09e1311772b9ec3
plan_head_after: 3fed3d9d3aec1b7a7cdb9d366132e8637c724313

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Exact public profile descriptors drive host dimensions, timing, input, audio, and capabilities
    - Independent release-pinned PAL color oracle validates the complete rendered raster
    - Session generations make old async continuations inert across stopped profile changes

key-files:
  created:
    - tests/browser/fixtures/muhtari-pal-v0.12.0-palette.json
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-02-tdd-red/task1-selector.json
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-02-tdd-red/task1-pal-path.json
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-02-tdd-red/task2-audio-resume.json
    - .planning/workstreams/browser-host/phases/06-multi-profile-browser-consumer/evidence/06-02-tdd-red/task2-audio-clock.json
  modified:
    - tests/web-consumer/consumer-host.js
    - tests/web-consumer/consumer.html
    - tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md
    - tests/browser/battery-save-contract.test.mjs
    - tests/browser/profile-contract.test.mjs

key-decisions: []
patterns-established:
  - "Profile validation precedes File properties and bytes; active extents come from the validated descriptor."
  - "PAL capability refusal happens before media identity, copy/import, digest, or IndexedDB entry."
  - "A profile transition detaches the old AudioContext and schedules new audio from its own clock."

# Phase-level acceptance remains pending until 06-03 exercises the relocated Wasm consumer.
requirements-completed: []
coverage:
  - id: D1
    description: "Native NTSC-default selector validates selected public profile metadata before reading local content."
    requirement: HOST-06
    verification:
      - kind: unit
        ref: "node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs — selector and invalid-metadata contracts"
        status: pass
    human_judgment: false
  - id: D2
    description: "PAL host renders the complete release-pinned raster with rational cadence, bounded mono audio, and the offered input subset while retaining NTSC color sentinels."
    requirement: HOST-07
    verification:
      - kind: unit
        ref: "node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs — PAL raster/audio/cadence and NTSC palette contracts"
        status: pass
    human_judgment: false
  - id: D3
    description: "PAL save controls explain the capability limit and every PAL media, identity, digest, and IndexedDB entry is refused."
    requirement: HOST-08
    verification:
      - kind: unit
        ref: "node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs — forbidden-entry, runtime-error, and stop contracts"
        status: pass
    human_judgment: false
  - id: D4
    description: "Stopped profile changes invalidate file, digest, restore, audio-resume, and save acknowledgments, clear output state, and require fresh content."
    requirement: HOST-06
    verification:
      - kind: unit
        ref: "node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs — profile lifecycle contracts"
        status: pass
    human_judgment: false

# Metrics
duration: 55min
completed: 2026-11-12
status: complete
---

# Phase 06 Plan 02: Selectable PAL Browser Host Summary

**Muhtari’s released PAL profile now drives the browser raster, rational audio cadence and capability boundary, with stale session work retired on profile changes.**

## Performance

- **Duration:** 55 minutes (start approximated from the 06-01 completion/session timestamp; an executor start timestamp was not persisted)
- **Started:** 2026-11-12T02:10:03Z
- **Completed:** 2026-11-12T03:04:37Z
- **Tasks:** 2
- **Files modified:** 6
- **Fast verification:** Task 1 passed 40/40 in 0.39 seconds; its post-commit tracer rerun passed 40/40 in 0.38 seconds. Task 2 passed 236/236 in 7.50 seconds.

## Accomplishments

- Added a visibly labeled native NTSC/PAL selector, validated all host-used fields against the selected public descriptor, and refused invalid metadata before any `File.size`, byte read, or guest advance.
- Rendered all 320×292 PAL pixels against 256 independently pinned `palette_warm_pal` RGB values; checked the exact 3,546,894/71,051 cadence, the 960/962/961/962/961/962 first six sample counts, the 962-sample bound, queue capacity, and offered PAL input subset. Existing NTSC colors are guarded by fixed output sentinels.
- Kept PAL saves visibly unavailable and verified zero PAL media identity/copy/import, digest, store creation, or IndexedDB entry through content load, guest frames, runtime error, and Stop.
- Made profile changes invalidate file/digest/restore/save continuations, destroy a loaded guest once, clear content and audio state, and require a fresh file. Stale AudioContext resumes are detached and suspended; new-profile audio starts against the new context clock.
- Preserved an NTSC transaction that had already begun; its required readonly readback may finish, but the stale completion cannot acknowledge or start another mutating operation in the PAL session.

## PAL Oracle Provenance

The 256 expected entries come from Muhtari v0.12.0’s released [`host/palette.c`](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/host/palette.c), pinned at revision `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, SHA-256 `d48f699211ee046cd3921894036686fe7f741b0c56e169d6ac4c97e3476b419b`. The test fixture is independent of the host’s candidate table. The relocated notice retains the MIT attribution, complete BSD-3-Clause terms for the upstream a7800 source, and the palette-approximation limit.

## Task Commits

1. **Task 1 RED:** `baf5cad` — selector/provenance contract; `43145bc` — complete PAL host-path contract.
2. **Task 1 GREEN and tracer:** `8ded53d` — metadata-driven PAL browser host.
3. **Task 2 RED:** `e88bbda` — stale profile-transition contracts; `db2b1ae` — new AudioContext clock reset regression.
4. **Task 2 GREEN:** `3fed3d9` — stale profile work retirement.

The plan ledger records six commits from `b5751d51c47f01462c9307c3b09e1311772b9ec3` through `3fed3d9d3aec1b7a7cdb9d366132e8637c724313`.

## Verification

- `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs` — **40 passed, 0 failed**; rerun after the Task 1 commit for the tracer feedback gate.
- `node --test tests/browser/battery-save-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` — **236 passed, 0 failed** after Task 2 and the final source change.
- `git diff --check` — passed before the Task 2 implementation commit.
- TDD RED records for the selector, PAL bridge path, stale AudioContext resume, and profile audio-clock reset were accepted by `gsd_run check tdd-red-evidence` as `RED_EVIDENCE_OK`; each named target failed its intended behavior assertion. Full TAP reports and classifier records are preserved under `evidence/06-02-tdd-red/`.

## Evidence Boundary

These results exercise the real JavaScript host in Node’s VM against controlled bridge and storage contracts. They do not prove the relocated C/Wasm package or pinned Chrome path. That installed-consumer run remains in 06-03. Hosted CI also remains pending because the checkout has no configured remote and no exact authorized source/ref/workflow mapping; no hosted job was dispatched.

## Deviations from Plan

**Plan-metric ledger correction:** The existing `.git/gsd-plan-head-before-06-02` belonged to an older plan with the same phase/plan number. It pointed to a 2026-11-02 commit and would have counted 577 unrelated commits. I replaced it with this run’s verified pre-plan HEAD (`b5751d5`, the parent of the first RED commit), then measured the six current task commits. No unrelated tracked or untracked files were staged.

## Known Stubs

None found in files created or modified by this plan.

## Self-Check: PASSED

Summary and all six plan artifacts exist; all six task commits are ancestors of the current HEAD.
