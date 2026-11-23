---
phase: 10-api-7-web-package-and-relocated-consumer
plan: 01
subsystem: browser-package
tags: [emscripten, api7, package, relocated-consumer]
status: complete
key-files:
  modified:
    - CMakeLists.txt
    - cmake/libfuturoWebConfig.cmake.in
    - tests/web-package/CMakeLists.txt
    - tests/browser/profile-contract.test.mjs
    - scripts/check-browser-package.sh
    - scripts/check-browser-host-worktree.sh
  created:
    - tests/installed-consumer/api7-web-consumer/CMakeLists.txt
    - tests/installed-consumer/muhtari_api7_web_consumer.c
    - tests/installed-consumer/muhtari_web_fixture.h
    - tests/installed-consumer/muhtari_reset_fixture.h
decisions:
  - Keep API 7 package identity limited to muhtari-ntsc-v1 and muhtari-ntsc-joystick-default.
  - Validate Reset and Select through guest-visible output oracles, not sampled-input echo alone.
---

# Phase 10 Plan 10-01: API 7 Web package and relocated consumer

Added an API 7 Web package identity and an isolated downstream consumer that links the relocated package through installed public headers, then verifies profile, fixture output, input mapping, capabilities, and mismatch behavior.

## Local evidence

The final `api7-package` snapshot records checkout HEAD `aec85b889c6a8cc6952cd3f72fbc1f6969505a31`, synthetic source revision `dd5ae934033fb78d511d84167bb767db1ac2480c`, and synthetic tree `3c3365de51bc7acac455d27e9f83aa6c6747fa3f`. The package/consumer route used pinned `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894` for Linux/amd64.

The installed package reports Muhtari `0.10.0`, source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, API 7, ABI 1, behavior 6, profile `muhtari-ntsc-v1`, and configuration `muhtari-ntsc-joystick-default`. Its build ID is `sha256:67619c491a9d0a6bc6b98336d26fe02496448185e7416e068be573b917b2bc94`; installed config SHA-256 is `c68b3089a949231ee8ce6b7d24eaa48c7d88d2e15890b52359f05c3972c3ed9e`; Web archive SHA-256 is `379d9078da4b92511d5ced938b348fbac123a81546d1502e3efe6afd1103d68e`; Muhtari archive SHA-256 is `24077869d44d223f744ac06204ccd7029199bbc3a1ef79dd1eefca6eb523f2f4`.

The main generated A78 fixture is 16,512 bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`. The consumer matched the 54-sample first-frame PCM oracle `fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b` and the 801-sample steady-frame oracle `2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e`. All 16 generated two-button combinations passed. Separate Reset D0 and Select D1 guests each matched released/held/released full-frame pixel oracles. Media-copy and snapshot capabilities, PAL, API 8 profile/configuration, and API 8 expected package metadata were refused; a rejected configuration left the live session running.

The downstream compile database and link command used relocated headers and archives only. The API 8 expected-metadata negative control failed at CMake package identity validation before consumer compilation. The final report binds the consumer source SHA-256 `a54a0c9373d05c3400755d5956339102ca44e6b08e87770737ff5b72d9a47120`, JavaScript SHA-256 `47c62cd66f8a46bfc09ce06e58ce19fdeeb0145dbfc23a791cf5ce7ab55c0a94`, and Wasm SHA-256 `dbdb8d69fe5666c252aa69e6f90307f094f9aa97f71146e209b107b4f5ef5d5e`.

## Checks

- **bash -n scripts/check-browser-package.sh scripts/check-browser-host-worktree.sh** — passed.
- **node --test tests/browser/profile-contract.test.mjs** — 10 passed.
- Host C syntax check with `-std=c17 -Wall -Wextra -Werror` — passed.
- `git diff --check` — passed.
- `scripts/check-browser-host-worktree.sh api7-package` — passed. The route configured and built the API 7 package, passed package graph/export checks, installed and relocated it, configured and linked the isolated consumer, verified denied checkout/build/staging paths, executed the Node/Wasm consumer, and passed the API 8 metadata refusal control.

The first route attempt reached Node/Wasm consumer execution and failed with a memory-access error after the new diagnostics enlarged nested stack use. The diagnostic output buffers were moved to shared static storage; the next bounded run passed through guest-visible Reset and Select checks and completed with exit status 0.

Adversarial review also caught a combined failure path that labelled Reset/Select regressions as two-button failures. The consumer now reports the failing switch oracle by name, and the contract test pins those diagnostics.

## Limits and preservation

Evidence is local to the isolated dirty-worktree snapshot. Browser runtime qualification, hosted CI, hardware, publishing, tags, and release were not run. API 8 package behavior was checked by its contract tests; its full package route remains for the canonical workflow. The API 7 changes and this summary remain uncommitted because this delegated task was explicitly required to preserve the shared dirty worktree and not write Git state. No sibling repository was modified.

The combined browser profile/workflow contract run had 19 passes and one existing native-route digest expectation failure: test `the canonical native route remains byte-identical` reports actual `a30982ecd679285c46b8a3afdaab817cfd255271b00b6d905a73e92a7436f740` against expected `7a737aef3027a1246a0caec1e3ae309aec0b6194bb940b4c25e2490c711a86ce` in `tests/browser/workflow-contract.test.mjs`. The focused API 7 profile contract and final API 7 package route pass. No API 8 product substitution was made.
