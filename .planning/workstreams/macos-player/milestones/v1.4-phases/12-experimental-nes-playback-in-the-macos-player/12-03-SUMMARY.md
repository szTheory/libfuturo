---
phase: 12-experimental-nes-playback-in-the-macos-player
plan: "03"
subsystem: native-macos-player
tags: [macos, appkit, nesturbator, nes, installed-consumer, local-install]
requires:
  - phase: 12-experimental-nes-playback-in-the-macos-player
    provides: Exact Nesturbator package pin, native NES playback and interaction harness
provides:
  - Product-only Experimental NES bundle and guide with exact profile, package, notices, controls, timing and persistence limits
  - Canonical no-install macOS arm64 qualification evidence for Nesturbator v0.1.15
  - Safe installer staging readback and preservation evidence
affects: [macos-player, phase-12-verification, local-install]
actuals:
  tokens: null # Cannot isolate this plan's character diff from overlapping pre-existing working-tree changes.
  tasks: 2
  commits: 0
plan_head_before: dc1c827fe587ebc2726a37ec2cd573e021c4f3ea
plan_head_after: dc1c827fe587ebc2726a37ec2cd573e021c4f3ea
tech-stack:
  added: []
  patterns: [product-only experimental bundle, fail-closed install preflight, installed-consumer evidence]
key-files:
  created:
    - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/experimental-nes-native.json
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/CMakeLists.txt
    - scripts/check-macos-player.sh
    - tests/installed-macos-host/run-native-smoke.sh
    - tests/installed-macos-host/check-product-boundary.py
    - docs/native-macos-host.md
    - docs/nesturbator-profile.md
key-decisions:
  - "Keep NES explicitly experimental while the v0.1.15 release receipt remains unavailable."
  - "Preserve the active Applications instance and defer the real replacement."
patterns-established:
  - "Read back bundle identity, executable digest, signature and notices after each isolated successful staging install."
  - "Keep generated game fixtures private and retain only a fixture digest when the harness reports one."
requirements-completed: [PLAYER-01, PLAYER-02, PLAYER-03, PLAYER-04, PLAYER-05]
coverage:
  - id: D1
    description: "Pinned Nesturbator v0.1.15 package passes the exact package smoke and moved-prefix public consumer."
    requirement: PLAYER-01
    verification:
      - kind: integration
        ref: "check-nesturbator-package.sh --smoke; canonical experimental build"
        status: pass
    human_judgment: false
  - id: D2
    description: "Native NES playback presents the verified first frame and audio through the product host."
    requirement: PLAYER-02
    verification:
      - kind: e2e
        ref: "native_nes_playback; canonical CTest 27/37"
        status: pass
    human_judgment: false
  - id: D3
    description: "Controls, native picker Cancel, replacement input release, retry and live audio pass."
    requirement: PLAYER-03
    verification:
      - kind: e2e
        ref: "native_nes_interaction; canonical CTest 28/37"
        status: pass
    human_judgment: false
  - id: D4
    description: "Experimental profile, limits, notices, timing and no-ROM bundle boundary are documented and verified."
    requirement: PLAYER-04
    verification:
      - kind: integration
        ref: "product_documentation; product_bundle_boundary; canonical CTest 1/37 and 3/37"
        status: pass
    human_judgment: false
  - id: D5
    description: "Cancel and invalid replacement preserve safe retry behavior without stale session state or private paths."
    requirement: PLAYER-05
    verification:
      - kind: e2e
        ref: "native_nes_interaction; canonical CTest 28/37"
        status: pass
    human_judgment: false
  - id: D6
    description: "The exact signed candidate is built and verified; Applications replacement is explicitly deferred while the current app is active."
    verification:
      - kind: manual_procedural
        ref: "experimental-nes-native.json: install.status"
        status: pass
    human_judgment: false
    rationale: "The prior active-app deferral was directly established by process and installer evidence. Plan 12-05 later installed the exact passing v0.1.20 candidate and verified the installed bundle; no user judgment is required."
duration: 83min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 3: Experimental NES delivery and local install summary

**The signed Experimental NES candidate passed the exact Nesturbator v0.1.15 consumer and all 37 native checks; Applications replacement was deferred because the current player is active.**

## Performance

- **Duration:** 83 minutes
- **Started:** 2026-12-07T08:52:00Z
- **Completed:** 2026-12-07T10:15:00Z
- **Tasks:** 2
- **Plan files:** 8 including the evidence record

## Accomplishments

- Kept the macOS route explicitly experimental, pinned to Nesturbator v0.1.15 and `nesturbator-ntsc-v1`, with required notices, host timing and persistence limits.
- Passed the exact package smoke, moved-prefix consumer, product-only checks and all 37 CTests, including native playback, active-session Cancel, held-input release, retry, audio and full-screen layout.
- Added isolated installer readback and preservation checks. The exact signed candidate is at [build/macos-player-product-only-nes/libfuturo_player.app]($HOME/projects/libfuturo/build/macos-player-product-only-nes/libfuturo_player.app), but it was **not installed**.

## Task Commits and Working-Tree Scope

- **Task 1 — delivery boundary and guide:** source and documentation changes remain uncommitted because the touched files contain overlapping pre-existing staged/unstaged work. No unrelated hunks were staged.
- **Task 2 — qualification and evidence:** the sanitized record is written at [experimental-nes-native.json]($HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/experimental-nes-native.json). No commit was created; preserving the existing shared index and unrelated work took priority.
- **Plan metadata:** no commit. HEAD remains `dc1c827fe587ebc2726a37ec2cd573e021c4f3ea`.

## Files Created or Modified

- [LFHostApplication.m]($HOME/projects/libfuturo/src/macos-host/LFHostApplication.m) — native NES Cancel and replacement behavior; safe generic-versus-NES error classification.
- [CMakeLists.txt]($HOME/projects/libfuturo/tests/installed-macos-host/CMakeLists.txt), [run-native-smoke.sh]($HOME/projects/libfuturo/tests/installed-macos-host/run-native-smoke.sh), and [check-product-boundary.py]($HOME/projects/libfuturo/tests/installed-macos-host/check-product-boundary.py) — native interaction/full-screen checks and product boundary proof.
- [check-macos-player.sh]($HOME/projects/libfuturo/scripts/check-macos-player.sh) — fail-closed product checks and isolated installer readbacks.
- [native-macos-host.md]($HOME/projects/libfuturo/docs/native-macos-host.md) and [nesturbator-profile.md]($HOME/projects/libfuturo/docs/nesturbator-profile.md) — experimental route, controls and limitations.
- Sanitized evidence record linked above.

## Verification

- Canonical no-install experimental build: **37/37 CTests passed**.
- Exact Nesturbator package smoke and relocated public consumer: passed.
- NES native interaction: real AppKit Cancel callback preserved the active session, picture and audio; a held mapped key was released at replacement; retry and live audio passed.
- Full-screen NES with visible/accessibility help and long basename: passed.
- Isolated installer staging: first and repeat readbacks passed; preflight rejection and a post-preflight staging-directory failure preserved the prior fake app.
- The final `native_open_retry` issue was a product classification bug: the selected basename was cleared before checking its extension, so a nil extension compared as `NSOrderedSame`. Capturing the nonempty `.nes` classification first restored the generic A78 alert copy. The focused test and final canonical run passed after the fix.

## Reviews and Open Limitations

- **Code review:** no confirmed product defect. Warning WR-01 remains: rollback after the old bundle has moved to backup was not failure-injection-tested; the plan forbids changing the pre-existing installer.
- **Security review:** T-12-09 remains an operational limitation. The unchanged installer checks for a running app before staging but does not check again immediately before moving the bundle. The active app was detected, so the installer was not invoked.
- **Impeccable/UI:** the earlier visual review was completed. The final error-classification fix does not change layout; native and full-screen assertions passed.
- The active `~/Applications/LibFuturo.app` instance remains untouched. After closing it, run `./scripts/install-macos-player-local.sh` once from the repository root for this exact candidate, and do not launch another player instance until it completes. The known T-12-09 startup race remains: the unchanged installer does not recheck process activity immediately before replacement.
- Nesturbator’s provider receipt is still unavailable. This does not qualify formal NES support; the app and documentation continue to say **Experimental NES**.

## Threat Flags

| Flag | File | Description |
|---|---|---|
| threat_flag: T-12-09 | `scripts/install-macos-player-local.sh` | The unchanged installer has no final active-process recheck immediately before replacement; real install remains deferred. |

## Next Phase Readiness

Playback behavior and the exact local candidate are verified. The app replacement remains deferred while the installed process is active and T-12-09 is open. The candidate is not present in Applications.

---
*Phase: 12-experimental-nes-playback-in-the-macos-player*
*Completed: 2026-12-07*


## Final requalification update

The v0.1.15 candidate and active-app installation deferral described above are historical. Plan 12-05 refreshed the package to the already-published v0.1.20 release, completed the host-capable native qualification, installed the exact candidate at `~/Applications/LibFuturo.app`, read it back against the candidate, and closed the app. The final state and artifact identities are recorded in `12-05-SUMMARY.md` and `evidence/experimental-nes-v0120-native.json`.
