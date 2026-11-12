---
phase: 01-dmg-public-consumer-qualification
plan: "04"
subsystem: packaging
tags: [cmake, gabbaboy, installed-consumer, relocation]

requires:
  - phase: 01-03
    provides: Public DMG source route with input, refusal, boundary, and wrong-oracle checks.
provides:
  - Colocated relocatable GabbaBoy package with exact version/source identity and notices.
  - Six installed consumer checks against a moved package, including an unsanitized link/run.
  - Default-off package proof and missing/substituted source/package controls.
affects: [01-05-canonical-required-results, 01-06-canonical-compatibility]

actuals:
  tokens: 8200
  tasks: 2
  commits: 1

tech-stack:
  added: []
  patterns: [colocated-static-core-package, moved-prefix-consumer, package-substitution-controls]

key-files:
  created:
    - cmake/GabbaBoyConfig.cmake.in
    - cmake/ExpectGabbaBoyPackage.cmake
    - tests/installed-consumer/gabbaboy_disabled.c
    - tests/installed-consumer/relocate-gabbaboy.sh
  modified:
    - CMakeLists.txt
    - cmake/libfuturoConfig.cmake.in
    - cmake/CheckContract.cmake
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/gabbaboy_session.c
    - docs/gabbaboy-profile.md

key-decisions:
  - "Install only the pinned GabbaBoy core, public header, package metadata, and required notices. The upstream subdirectory is excluded from the install route, so its runner and demo fixtures remain out of the SDK."
  - "Create the imported GabbaBoy::core target from a colocated package config and validate its archive location through the existing exact-identity helper."
  - "Keep the package default-off and verify both absent artifacts and a usable base profile from an independent installed consumer."
  - "Treat paths containing spaces as a full downstream build/run case; a pipe-containing prefix is configure-validated because the active Unix Makefiles generator splits pipe characters in dependency paths."

patterns-established:
  - "Use the exact same public session, fixture, and literal oracle for source and moved installed routes."
  - "During the relocated route, make the checkout and source build inaccessible while the downstream consumer configures, builds, and runs."
  - "For package identity controls, check generic and configuration-specific imported archive locations, redirects, caller-supplied package directories, missing artifacts, and tampered dependency clones."

requirements-completed: [CONS-01, COMPAT-01, PROFILE-03, DOC-01]
coverage:
  - id: D1
    description: The enabled installed package resolves the exact GabbaBoy core and passes the shared public session, input/STOP, refusal, boundary, wrong-oracle, and unsanitized downstream link checks after relocation.
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_installed_consumer$' --verbose --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: A fresh default-off install acquires no GabbaBoy source or artifacts and supports the existing base profile through a public consumer.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_package_modes$' --verbose --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D3
    description: Package substitution, missing archive/config, source override, and tampered-origin/revision/worktree controls fail closed.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^gabbaboy_package_controls$' --verbose --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D4
    description: The profile guide now documents the qualified installed route, optional package contents, local target scope, and remaining unqualified targets.
    requirement: DOC-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/gabbaboy -R '^contract_traceability$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false

duration: 30min
completed: 2026-11-12
status: complete
---

# Phase 1 Plan 04: Relocated package and default-off controls

**GabbaBoy now ships as a relocatable optional package, and the shared public route passes from its moved install on macOS arm64.**

## Accomplishments

- Added `GabbaBoyConfig.cmake` metadata and an imported `GabbaBoy::core` archive with path and version/source identity checks colocated beside LibFuturo.
- The GabbaBoy-specific install payload contains the static core, public header, exact source/version metadata, upstream MIT license, and third-party notices. The upstream runner and demo fixtures are absent.
- Reused the shared DMG session/fixture/oracle for six checks from a moved install. The checkout and build tree were inaccessible during downstream configure, build, and CTest; package resolution and archive/executable hashes are retained in the route report.
- Added fresh default-off install checks, space/pipe prefix controls, redirect/foreign-directory checks, generic and Debug target substitution tests, missing archive/config tests, and source override/origin/revision/worktree controls on disposable copies.
- Updated the profile guide and contract traceability to distinguish the passing local installed route from canonical and cross-target qualification.

## Verification

- Relocated installed consumer: six of six checks passed in 15.04 seconds. Report: [`installed-route.report`](../../../../../build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.V7z2R1gh/installed-route.report).
- `gabbaboy_package_modes` passed in 14.70 seconds; `gabbaboy_package_controls` passed in 26.39 seconds.
- Seven source regressions passed in 2.12 seconds: session, input/STOP, refusals, boundaries, wrong-oracle controls, cumulative overflow, and contract traceability.
- `sh -n tests/installed-consumer/relocate-gabbaboy.sh` and `git diff --check` passed.

This route qualifies the exact pinned source and generated public fixture on local macOS arm64. Canonical required-result integration and the full compatibility route remain for Plans 05–06; other platforms and broad retail-game compatibility remain unqualified. No macOS app bundle was produced, so there was nothing to install into Applications for dogfooding.

## Task commit

- `9722614` — `feat(gabbaboy): qualify relocated installed package`

## Next plan

Plan 05 adds the source and installed GabbaBoy evidence to the existing canonical required-result path and makes malformed or incomplete proof fail closed.

---
*Phase: 01-dmg-public-consumer-qualification*
*Completed: 2026-11-12*
