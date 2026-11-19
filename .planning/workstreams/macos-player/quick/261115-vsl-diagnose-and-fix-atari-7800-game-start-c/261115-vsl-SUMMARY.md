---
phase: quick-261115-vsl
plan: "01"
subsystem: macos-host
tags: [macos, atari-7800, muhtari, controls]
requires: []
provides:
  - API 7 exposes and maps a dedicated Muhtari console Reset input.
  - The macOS player supports held R and a one-frame Game > Reset (Command-R) pulse.
  - Generated-fixture consumer and host tests cover Reset and automatic release.
affects: [macos-player, core-profiles]
actuals:
  tokens: 8370
  tasks: 3
  commits: 0
tech-stack:
  added: []
  patterns:
    - Menu Reset pulses are consumed by the existing serialized frame advance.
key-files:
  created:
    - .planning/workstreams/macos-player/quick/261115-vsl-diagnose-and-fix-atari-7800-game-start-c/261115-vsl-SUMMARY.md
  modified:
    - cmake/ValidateMuhtariDocs.cmake
    - docs/muhtari-profile.md
    - examples/muhtari/main.c
    - include/libfuturo/libfuturo.h
    - src/macos-host/LFHost.h
    - src/macos-host/LFHostApplication.m
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFInputState.m
    - src/muhtari_adapter.c
    - tests/installed-consumer/muhtari_save.c
    - tests/installed-consumer/muhtari_session.c
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostInputTests.m
    - tests/installed-macos-host/LFHostTests.m
    - docs/native-macos-host.md
key-decisions:
  - Keep Reset profile-scoped to API 7 `muhtari-ntsc-v1`; preserve API 8 `muhtari-ntsc-v2` and the web diagnostic masks.
  - Send the menu action as one Reset sample on the next serialized guest frame, then release it without an extra advance.
  - Keep Commando title behavior unqualified because this task must not rerun the private-ROM reproduction.
requirements-completed: []
coverage:
  - id: D1
    description: API 7's public profile advertises and maps a separate console Reset switch while rejecting unsupported bits.
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --build (installed-consumer=pass)"
        status: pass
      - kind: documentation
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
  - id: D2
    description: R holds Reset; Game > Reset (Command-R) sends one sampled Reset pulse and the following sample is released.
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$' (3/3 passed)"
        status: pass
    human_judgment: false
  - id: D3
    description: The native player guide documents Reset without claiming title compatibility.
    verification:
      - kind: documentation
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
duration: 10m
completed: 2026-11-15
status: complete
---

# Quick 261115-vsl: Atari 7800 Reset Controls

The selected API 7 profile now maps console Reset separately from controller buttons, and the macOS player exposes it through held **R** and **Game > Reset (⌘R)**.

## Accomplishments

- Added public input bit 16 for the API 7 `muhtari-ntsc-v1` console Reset switch. API 8 remains at `0xF1F1`; the web diagnostic profile remains at `0xF1`.
- Added the R key and a conventional Game menu Reset command. The menu command queues a pulse for one ordinary serialized frame; later frames sample the released state.
- Extended generated-fixture consumer and native-host checks for the public Reset bit, keyboard hold/release, menu pulse/release, and menu title/action/shortcut.
- Updated the Muhtari example, save consumer, profile reference, native player guide, documentation validator, and host test output contract.
- Rebuilt and updated `~/Applications/LibFuturo.app`.

## Verification

- `./scripts/check-macos-player.sh --docs` — `product_documentation: result=pass`.
- `./scripts/check-macos-player.sh --build` — product-only, installed-consumer, notices, and content-free checks passed; local app install passed at `~/Applications/LibFuturo.app`.
- Read-only executable comparison — the installed app binary matches the product-only build.
- `./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$'` — 3/3 passed: `host_input`, `host_input_session`, and `native_open_retry`.
- Scoped `git diff --check HEAD` over the task-owned code, tests, and docs — passed.

The diff-size figure in `actuals.tokens` is `33,480` characters divided by four across the current task-owned paths. Those files already contained preserved uncommitted edits when this execution started, so the figure includes those existing hunks as well as this task's changes.

## Scope Adjustment and Issues

The plan was expanded after implementation inspection to include the API 7 example and installed save-consumer assertions, plus `tests/installed-macos-host/CMakeLists.txt`: its CTest output contract was updated from 16 to 20 samples for the new Reset/release cases. API 8 and the web diagnostic mask remain unchanged. The standalone `host_input` target also needed the installed public include directory after the key mapper began using the public Reset symbol. The first build exposed that missing include path; adding it resolved the build failure.

The workspace sandbox initially blocked staging the local app under `~/Applications`. The authorized build was rerun with the required filesystem access and the installer completed. The workstream's temporary sequential-work setting was restored to `workflow.use_worktrees: true` after execution. No files were staged or committed because `.git` is read-only here and target files overlap preserved changes from the earlier macOS Quit task; the shared dirty worktree was preserved as directed.

## Remaining Limits

The private Commando ROM was not rerun. Reset is verified through generated project fixtures and menu wiring, but Commando's title-specific start behavior remains unqualified. The guide makes no named-title compatibility claim.

No user setup is needed. The updated local app is ready for the maintainer to try with their own game file.

## Self-Check: PASSED

The summary exists, the scoped diff check passes, and the final docs/build/test chain completed successfully. Commit verification was unavailable because `.git` is read-only in this environment; staging overlapping target files would also capture preserved changes from the earlier macOS Quit task.
