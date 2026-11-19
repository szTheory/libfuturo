---
phase: 02-verified-macos-release-and-dogfood-install
plan: "01"
subsystem: release-packaging
tags: [macos, zip, archive-validation, product-bundle]
requires:
  - phase: 01-product-a78-playback-app
    provides: Product-owned arm64 app bundle and bounded launch supervisor
provides:
  - Local ZIP packaging with isolated extraction and bounded launch of the extracted product app
  - Fail-closed archive inspection and 17 calibrated rejection controls
affects: [macos-player-release, source-evidence, dogfood-install]
actuals:
  tokens: 8200
  tasks: 3
  commits: 1
tech-stack:
  added: []
  patterns: [system ditto ZIP flow, Python standard-library archive preflight, isolated build-tree staging]
key-files:
  created:
    - scripts/package-macos-player.sh
    - tests/installed-macos-host/check-product-archive.py
    - tests/installed-macos-host/check-product-archive-controls.sh
  modified:
    - scripts/check-macos-player.sh
key-decisions:
  - "Local package signatures establish integrity only; they do not qualify Developer ID distribution or notarization."
  - "The supervisor must observe the extracted app path, with staging constrained to the dedicated build tree."
requirements-completed: []
coverage:
  - id: D1
    description: "Package one local LibFuturo.app ZIP, inspect it, extract it to isolated staging, and launch that exact extracted app."
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --build && ./scripts/check-macos-player.sh --package"
        status: pass
    human_judgment: false
  - id: D2
    description: "Reject malformed or unsafe archives and mutated product bundles before they can qualify as a local package."
    verification:
      - kind: integration
        ref: "bash tests/installed-macos-host/check-product-archive-controls.sh"
        status: pass
    human_judgment: false
  - id: D3
    description: "Preserve the existing product bundle identity and product-only boundary checks."
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player.sh --tests 'product_bundle_boundary|product_bundle_boundary_controls'"
        status: pass
    human_judgment: false
duration: not measured
completed: 2026-11-12
status: complete
---

# Phase 2 Plan 01: Local product ZIP and staged launch

The product-only macOS app now has a repeatable local ZIP path that validates archive boundaries, extracts into an isolated build-tree staging directory, and launches the extracted app through the existing bounded supervisor. The archive and bundle checks label this as local development evidence; signing integrity is not treated as release qualification.

## Verification

- `./scripts/check-macos-player.sh --build` passed.
- `./scripts/check-macos-player.sh --package` passed, including extracted-bundle inspection and a bounded launch/clean shutdown. The archive SHA-256 was `21d39f726df69880492d87ca4b450da8e953917bf951cb66d639378dc3074810`.
- `bash tests/installed-macos-host/check-product-archive-controls.sh` passed: the valid archive was accepted, 17 altered archives were rejected for their expected reasons, and temporary validation data was removed.
- `./scripts/check-macos-player.sh --tests 'product_bundle_boundary|product_bundle_boundary_controls'` passed both tests.
- Shell syntax checks and `git diff --check` passed.

The first launch attempt inside the restricted environment failed in LaunchServices. The same environment also rejected an ordinary system app, so the narrow package launch check was repeated once outside that restriction; it passed. No broad unsandboxed test run was performed.

## Scope and remaining gates

This completes Plan 02-01 only. Requirements APP-01, REL-01, REL-02, and VERIFY-01 remain pending until Plan 02-02 establishes exact source/artifact evidence and the applicable hosted and Apple release gates. Nothing was published, tagged, or installed into `~/Applications`.

## Commit

- Package implementation: `e3fea01` (`feat(macos-player): package verified local app zip`)

## Next

Continue Plan 02-02 with local source/artifact evidence and fail-closed release preflight. Keep hosted qualification, notarization, publication, tag creation, and Applications installation pending until their recorded gates pass.

---
*Workstream: macos-player*
*Completed: 2026-11-12*
