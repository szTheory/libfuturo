---
phase: 02-verified-macos-release-and-dogfood-install
plan: "02"
subsystem: release-qualification
tags: [macos, github-actions, codesign, notarization, dogfood]
requires:
  - phase: 02-verified-macos-release-and-dogfood-install
    provides: Local ZIP packaging, archive controls, and staged app launch
provides:
  - Local source/profile/bundle/archive evidence with exact hashes
  - Fail-closed source/ref/workflow gate and recurring product checks in the existing native job
  - Signing, notarization, publication, and Applications-install path that stops safely while gates are missing
affects: [macos-player-release, native-ci, local-dogfood]
actuals:
  tokens: 9000
  tasks: 3
  commits: 1
tech-stack:
  added: []
  patterns: [stdlib JSON evidence, read-only GitHub Actions gate, fail-closed release stages]
key-files:
  created:
    - scripts/check-macos-player-source-gate.sh
    - scripts/record-macos-player-release-evidence.py
    - scripts/release-macos-player.sh
  modified:
    - .github/workflows/native.yml
    - scripts/check-macos-player.sh
    - scripts/package-macos-player.sh
    - docs/native-macos-host.md
key-decisions:
  - "The recurring hosted route checks package extraction and product boundaries without launching a GUI app; the bounded LaunchServices launch remains an agent-run local check because the hosted GUI session is unqualified."
  - "A source gate requires an explicitly authorized repository/ref/workflow mapping and the exact player commands in that workflow; missing mapping remains pending and never triggers a run."
  - "Local ad-hoc signing is integrity evidence only. Publication and ~/Applications installation remain gated on exact source qualification and notarization."
requirements-completed: []
coverage:
  - id: D1
    description: "Record local source commit/fingerprint, Muhtari API 7 pin, product identity, notice hashes, linked images, signature class, and ZIP digest without serializing content paths or game bytes."
    verification:
      - kind: integration
        ref: "./scripts/release-macos-player.sh --preflight"
        status: pass
    human_judgment: false
  - id: D2
    description: "Require the selected native workflow and its exact player package/boundary commands before accepting a hosted run for the same clean source commit."
    verification:
      - kind: integration
        ref: "./scripts/check-macos-player-source-gate.sh --controls"
        status: pass
      - kind: other
        ref: "actionlint .github/workflows/native.yml"
        status: pass
    human_judgment: false
  - id: D3
    description: "Stop signing, publication, tag creation, and Applications installation when release inputs or external gates are unavailable."
    verification:
      - kind: integration
        ref: "./scripts/release-macos-player.sh --sign-and-notarize"
        status: pass
      - kind: integration
        ref: "./scripts/release-macos-player.sh --publish-and-install"
        status: pass
    human_judgment: false
duration: not measured
completed: 2026-11-12
status: halted
---

# Phase 2 Plan 02: Source evidence and gated release path

The local release path now records exact source and artifact facts, and the single native CI job builds and checks the product ZIP and boundary controls. A read-only source gate rejects mismatched or unsuccessful runs and requires the product checks in the workflow itself. Signing, notarization, publication, tag creation, and `~/Applications` installation are implemented behind explicit gates.

## Verification

- `python3 scripts/record-macos-player-release-evidence.py` passed and recorded commit `1851a18e0194ea83b2e017f64f72dee621cdb826`, a dirty-worktree fingerprint, Muhtari `0.10.0` / source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` / API 7 / `muhtari-ntsc-v1`, app `org.libfuturo.player` version `0.1.0` arm64, the notice hashes, linked images, ad-hoc signature classification, and local ZIP digest `d1de3370adb0b67c9552114780ef622c7666bf378ddd355599b2e81f280821d7`. Evidence is under ignored build output and labeled local-development-only.
- `./scripts/check-macos-player-source-gate.sh --controls` passed one exact-source positive case and 14 mismatch/refusal cases. The real gate reports `pending` because no authorized source/ref/workflow mapping exists; it did not query or dispatch a hosted run.
- `actionlint .github/workflows/native.yml`, `shellcheck` on the modified shell scripts, Python AST parsing, shell syntax, and `git diff --check` passed.
- The hosted artifact-only package route `./scripts/check-macos-player.sh --package --skip-launch` passed; the 17 archive rejection controls, both product-bundle boundary tests, and the docs contract passed.
- The full local `./scripts/check-macos-player.sh --package` route passed: the extracted app showed its picker under the bounded supervisor and shut down cleanly. This check ran once outside the restricted sandbox because LaunchServices was rejected there even for an ordinary system app.
- `./scripts/release-macos-player.sh --preflight` reported the current source as dirty, hosted-source mapping pending, Developer ID identity available, and notarization profile deferred. The sign/notarize and publish/install entry points returned pending without external side effects.

## Halt reason and remaining gates

This plan is halted at the intended release gate. The shared source worktree contains other in-progress changes, the checkout has no authorized remote/ref/workflow mapping, and notarization credentials remain unverified. No hosted run, Apple submission, release tag, publication, or `~/Applications` installation occurred. The actual signing/notarization and published/installed artifact path therefore remain unverified; no Phase 2 requirement is marked complete. Continue independent LibFuturo work now and resume this release path only when its exact source mapping and Apple credentials are available.

## Commit

- Local evidence, CI coverage, and gated release tooling: `1851a18` (`feat(macos-player): gate signed release and dogfood install`)

## Next

Keep the macOS release pending without repeating unchanged discovery. Continue the next independent project-owned roadmap outcome; no maintainer action is needed for this handoff.

---
*Workstream: macos-player*
*Completed: 2026-11-12; halted at external release gates*
