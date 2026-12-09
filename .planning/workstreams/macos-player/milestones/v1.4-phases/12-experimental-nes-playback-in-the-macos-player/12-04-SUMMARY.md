---
phase: 12-experimental-nes-playback-in-the-macos-player
plan: "04"
subsystem: macos-player-package
tags: [nesturbator, cmake, provider-receipt, relocated-consumer]
requires:
  - phase: 12-experimental-nes-playback-in-the-macos-player
    provides: Experimental NES host API and exact package consumer boundary
provides:
  - Pinned Nesturbator v0.1.20 package plus schema-v3 provider receipt validation
  - Installed receipt and receipt-bound package integrity checks in the public SDK config
  - Sanitized release, attestation, relocated-consumer, and refusal evidence
affects: [macos-player, phase-12-plan-05, release-package-verification]
actuals:
  tokens: null # Shared pre-existing staged and unstaged changes prevent isolating this plan's character diff.
  tasks: 1
  commits: 0
plan_head_before: dc1c827fe587ebc2726a37ec2cd573e021c4f3ea
plan_head_after: dc1c827fe587ebc2726a37ec2cd573e021c4f3ea
tech-stack:
  added: []
  patterns: [private checked receipt copy, receipt-bound package member hashes, relocated public consumer]
key-files:
  created:
    - cmake/NesturbatorReleaseReceipt.cmake
    - .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer.json
  modified:
    - CMakeLists.txt
    - cmake/NesturbatorReleasePackage.cmake
    - cmake/libfuturoConfig.cmake.in
    - scripts/check-nesturbator-package.sh
    - tests/installed-consumer/nesturbator-package/CMakeLists.txt
    - tests/installed-consumer/nesturbator-package/session.c
key-decisions:
  - "Pin both immutable v0.1.20 release assets and validate the receipt before extraction or import."
  - "Keep upstream attestation results distinct from local verifier results in evidence."
  - "Keep NES experimental; the package receipt does not replace independent host qualification."
patterns-established:
  - "Copy and hash the receipt privately before parsing it, then hash receipt-bound members under the canonical extracted package root."
  - "Export the installed receipt identity through the relocatable SDK config and verify it from a moved-prefix consumer."
requirements-completed: [PLAYER-06]
coverage:
  - id: D1
    description: "Exact v0.1.20 archive and receipt pass pinned schema, source, package, rights, notice, and no-ROM checks; malformed inputs are refused."
    requirement: PLAYER-06
    verification:
      - kind: integration
        ref: "scripts/check-nesturbator-package.sh --verify"
        status: pass
    human_judgment: false
  - id: D2
    description: "A relocated public SDK consumer links the exact arm64 provider and exercises generated NROM video and audio behavior."
    requirement: PLAYER-06
    verification:
      - kind: integration
        ref: "scripts/check-nesturbator-package.sh --smoke; scripts/check-nesturbator-package.sh --verify"
        status: pass
    human_judgment: false
duration: 39min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 4: Receipt-bound v0.1.20 package and relocated consumer summary

**Nesturbator v0.1.20 passed the receipt-bound package gate, relocated SDK consumer, public release checks, and refusal controls.**

## Performance

- **Duration:** 39 min
- **Started:** 2026-12-07T16:21:37Z
- **Completed:** 2026-12-07T17:00:10Z
- **Tasks:** 1
- **Files modified:** 9, including the summary and sanitized evidence

## Accomplishments

- Added dependency-free CMake validation for the schema-v3 provider receipt. The package gate verifies both pinned asset hashes, checks source and release bindings, rights and notice identities, and confirms ROM bytes are excluded before extracting or importing the provider.
- Installed the exact receipt beside the provider and exported its relative path and digest through the relocatable LibFuturo package config. Package load rechecks the receipt and its bound members.
- Ran the moved-prefix public consumer with source checkout, package build tree, and original stage denied. It exercised generated NROM content and passed the expected RGB24 frame and silent-audio oracle.
- Verified the published release metadata and source run, including the macOS arm64 build and upstream archive and receipt attestation steps. The final elevated verifier also locally verified both asset attestations; these results are recorded separately.
- Confirmed the evidence contains only sanitized identities and results. The historical Phase 11 v0.1.15 evidence was not changed.

## Verification

- Independent cached artifact hashes matched the pinned archive and receipt identities.
- Direct CMake package configuration passed against the exact archive and receipt.
- `bash -n scripts/check-nesturbator-package.sh` passed.
- `bash scripts/check-nesturbator-package.sh --smoke` passed.
- `bash scripts/check-nesturbator-package.sh --verify --evidence .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer.json` passed.
- The verifier passed wrong-archive, missing/modified/symlinked receipt, disabled-package-mode, malformed/wrong-source/wrong-package/ROM-in-archive receipt, architecture, relocated metadata/receipt/notice/archive tampering, legacy config, foreign target, stale import location, and ambient-provider controls.
- Evidence self-inspection found no stale v0.1.15 claims or private paths.

## Task Commits

No commits were made. The parent execution boundary explicitly required preserving the shared staged and unstaged worktree without staging or committing; the plan changes and evidence remain reviewable in the working tree.

## Files Created/Modified

- `cmake/NesturbatorReleaseReceipt.cmake` validates the fixed provider receipt and package member hashes.
- `CMakeLists.txt` and `cmake/NesturbatorReleasePackage.cmake` pin and verify the v0.1.20 archive/receipt pair.
- `cmake/libfuturoConfig.cmake.in` exports and checks the installed receipt identity and bound files.
- `scripts/check-nesturbator-package.sh` verifies public metadata, local/upstream attestations, relocated use, and refusal controls.
- `tests/installed-consumer/nesturbator-package/CMakeLists.txt` and `session.c` check the moved package identity and public behavior.
- `evidence/nesturbator-v0120-consumer.json` records sanitized package, release, attestation, consumer, and refusal results.

## Decisions Made

- The release workflow's attestation ref is `refs/heads/main`, matching the published push run and source commit; the release tag is independently pinned to that same commit.
- Local archive and receipt attestation verification succeeded in the final host-capable run. Earlier unprivileged calls could not initialize Sigstore; the evidence records the result of the final successful verifier run and preserves the upstream workflow evidence separately.
- Formal NES support remains unqualified until independent LibFuturo host qualification is complete.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Use the canonical extracted root and checked receipt file during member validation**
- **Found during:** Package configure preflight
- **Issue:** The first trace showed receipt-member validation constructing `/docs/provider-ntsc.json`, so configuration stopped before member hashing.
- **Fix:** Read the private checked receipt inside the validator and build member paths from the canonical package root; subsequent exact package configuration and smoke passed.
- **Files modified:** `cmake/NesturbatorReleaseReceipt.cmake`, `cmake/NesturbatorReleasePackage.cmake`
- **Verification:** Direct CMake package configure and full package verifier.

**2. [Rule 1 - Bug] Bind local attestation verification to the published release workflow ref**
- **Found during:** Full package verification
- **Issue:** The checker requested `refs/tags/v0.1.20`, while the pinned successful release-source run is a push from `main`.
- **Fix:** Verify against `refs/heads/main` and assert the public run's branch; keep the source commit and both artifact digests pinned.
- **Files modified:** `scripts/check-nesturbator-package.sh`
- **Verification:** The final full verifier locally verified the archive and receipt attestations.

**3. [Rule 1 - Bug] Avoid shared bounded-run label clobbering**
- **Found during:** Full package verification
- **Issue:** The shared runner overwrote the attestation function's `label`, causing the checker to look for a doubled log suffix and exit before writing evidence.
- **Fix:** Use a distinct `artifact_label` and recognize the actual local Sigstore initialization error form.
- **Files modified:** `scripts/check-nesturbator-package.sh`
- **Verification:** Full verifier completed and atomically published the evidence.

**Total deviations:** 3 auto-fixed bugs. No scope expansion; no native player build or app installation/launch was performed.

## Self-Check: PASSED

The summary and sanitized evidence exist, the evidence parses as JSON, all reported verifier statuses match the captured run, and no plan-owned scratch remains after cleanup.
