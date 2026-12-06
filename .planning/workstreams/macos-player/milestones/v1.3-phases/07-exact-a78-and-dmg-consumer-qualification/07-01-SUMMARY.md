---
phase: 07-exact-a78-and-dmg-consumer-qualification
plan: 01
subsystem: testing
tags: [linux, ubuntu-24.04, api-7, muhtari, a78, cmake, docker]
requires: []
provides:
  - Fail-closed Ubuntu 24.04 x86_64 target and path-denial preflight before source work.
  - Exact Muhtari API 7 A78 source and relocated installed-consumer proof using one run-owned fixture.
affects: [phase-07-plan-02, phase-08-ubuntu-desktop-feasibility]
actuals:
  tokens: not-measured
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Keep local source and relocated package evidence separate and bind both to one generated fixture digest.
    - Use read-only source and allowlist mounts, with run-owned writable build/output locations.
key-files:
  created:
    - scripts/check-linux-api7-profile-consumers.sh
    - tests/installed-consumer/relocate-linux-denied-stage.sh
  modified:
    - CMakeLists.txt
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/muhtari_session.c
    - cmake/ExpectMuhtariOracleFailure.cmake
key-decisions:
  - "Record the selected build-input fingerprint on the host before and after both routes; it covers CMakeLists.txt, cmake/, src/, include/, scripts/, and tests/. The container receives a read-only checkout and independently checks the exact Git commit."
  - "Bind the disposable toolchain to the pinned local Ubuntu image ID, and require its actual rootfs layers to extend that image's exact layers before reuse or qualification."
  - "Fail the route unless source and relocated fixture digests match and the required linked archive maps have identical names and SHA-256 values."
  - "Keep extra sources required only for CMake generation in the allowlist; build and run only the focused A78 installed-consumer targets."
patterns-established:
  - "The source link command comes from Ninja's target command output; installed consumer resolution is captured from its generated link command."
requirements-completed: [QUAL-02, VERIFY-06]
coverage:
  - id: D1
    description: Exact pinned Muhtari API 7 A78 profile passes the public source consumer against a single generated acceptance fixture.
    requirement: QUAL-02
    verification:
      - kind: integration
        ref: "scripts/check-linux-api7-profile-consumers.sh --profile a78; source CTest inventory and JUnit in evidence/linux-api7-a78-20261121T231716Z-34919"
        status: pass
    human_judgment: false
  - id: D2
    description: Relocated public package consumer reads only the moved package and allowlist while checkout, build, and original stage are denied.
    requirement: VERIFY-06
    verification:
      - kind: integration
        ref: "tests/installed-consumer/relocate-linux-denied-stage.sh --verify-consumer; relocated path probe and exact CTest results in evidence/linux-api7-a78-20261121T231716Z-34919"
        status: pass
    human_judgment: false
duration: not-measured
completed: 2026-11-21
status: complete
---

# Phase 7 Plan 01 Summary

**The pinned Muhtari API 7 A78 consumer passes from source and the relocated installed package on an isolated, emulated Ubuntu 24.04 x86_64 target.**

## Accomplishments

- Added a bounded preflight that measures the Docker daemon and Ubuntu image, checks Ubuntu 24.04 and x86_64 inside the container, and proves the probe can read its own prefix while checkout, build, and stage sentinels are denied.
- Added a disposable Ubuntu toolchain image provisioned from signed Ubuntu apt repositories. The local image, repository sources, and exact package versions are recorded; no image was pulled and no host package was installed.
- Bound the toolchain to the exact pre-existing local Ubuntu image ID through a run-owned tag and verified the resulting image's actual rootfs-layer prefix against that image. The label is descriptive only. This local image has no repository digest attached, so no remote image pull or new registry dependency was introduced.
- Passed one generated 16,512-byte A78 fixture with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256` to both routes. Source and relocated fixture hashes match.
- Made fixture identity an enforced pass gate. The route now stops before `status=passed` if the relocated fixture digest differs from the source digest or its size is not exactly 16,512 bytes.
- Passed the four exact API 7 source CTests and their four relocated counterparts. The relocated process positively read the moved package and allowlist, and denied the checkout, source build, and original stage before configure/build/test.
- Made archive identity an enforced pass gate. Both links must include `liblibfuturo.a`, `libmuhtari.a`, and `libnesturbator.a`, and their complete archive-name/SHA-256 maps must match.
- Bound every Docker command to the run's verified local `desktop-linux` Unix context, reject `DOCKER_HOST`/`DOCKER_CONTEXT` overrides before contacting a daemon, and copy the preflight record into each run report. An explicit `DOCKER_HOST` override negative control stopped before daemon access. The source runner and allowlisted consumer sources/helpers are mounted read-only; each copied input is compared byte-for-byte with the read-only checkout before configure/build.
- Validate each source and relocated consumer digest as exactly one 64-character lowercase SHA-256 value before a passed status can be written.
- Recorded source and installed consumer hashes, exact static archive paths and hashes, package/tool versions, Git source commit, the selected build-input fingerprint before/after each route, and local-only execution limits. The fingerprint covers `CMakeLists.txt`, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/`; it is not a full checkout fingerprint.

## Task Results

1. **Prove Linux target and path-denial route:** passed. The daemon is `linux/aarch64`; the target container is `linux/amd64` running Ubuntu 24.04 `x86_64` under emulation. The probe completed in under 30 seconds with network disabled, read-only root filesystem, and one read-only allowlist mount.
2. **Qualify the exact A78 consumer:** passed locally under emulation. Muhtari origin is `https://github.com/szTheory/muhtari.git`, version `0.10.0`, commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, profile `muhtari-ntsc-v1`, configuration `muhtari-ntsc-joystick-default`, API revision 7. Source and relocated routes each ran exactly four CTests; all passed. Linked `liblibfuturo.a`, `libmuhtari.a`, and the package's existing `libnesturbator.a` have identical hashes across source and relocated consumers. No Nesturbator consumer test was selected or claimed.

## Files Created or Modified

- `scripts/check-linux-api7-profile-consumers.sh` — preflight, toolchain record, source build/test, install/move, and evidence capture.
- `tests/installed-consumer/relocate-linux-denied-stage.sh` — read-only relocated-consumer boundary and exact test evidence.
- `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/muhtari_session.c`, and `cmake/ExpectMuhtariOracleFailure.cmake` — optional shared A78 fixture plumbing for source and installed consumers.

## Decisions and Adjustments

- The selected build-input fingerprint is generated on the host before and after the source and relocated routes. The source checkout is mounted read-only and its exact Git commit is independently checked in-container. Docker Desktop exposes some script executable bits differently inside Linux, so a second Linux-side fingerprint would incorrectly report a source change.
- CMake declares unrelated consumer targets before the focused A78 route; their small source/header set is present only so generation succeeds. Only the planned A78 targets are built and only the exact four-test regex is run.
- The source archive identity comes from Ninja's target command output because Ninja does not emit `link.txt`. The relocated consumer uses its generated `link.txt`.
- Buildx state is redirected into run-owned `/private/tmp` scratch with Docker's documented `BUILDX_CONFIG` setting after the sandbox denied a write under the user's home directory. The failed first provisioning attempt did not start a source fetch. Docker documents that mutable tags can resolve to new images and recommends digest pinning; because this preloaded local image had no repo digest, this route binds its local content ID and validates rootfs-layer ancestry instead ([Docker base-image guidance](https://docs.docker.com/build/building/best-practices/), [Dockerfile `FROM` reference](https://docs.docker.com/reference/dockerfile/)).

## Issues Encountered

- Initial driver syntax and link-command assumptions were corrected before acceptance.
- The first source attempt exposed Docker Desktop's mode translation; the next route used the read-only checkout, exact commit check, and selected build-input fingerprint before/after evidence.
- The first relocated configure needed the CMake-declared but unselected source files in its allowlist. After adding those, the exact four relocated tests passed. The adapter's top-level success return was then corrected and the complete route rerun successfully.
- The required review found a non-fatal unused Select-oracle local from the existing dirty diagnostic. It was removed without changing the oracle; the final source and relocated route passed after the removal, and the build log has no compiler warnings. Adversarial review also required byte-level copy binding, a pinned local Docker context, and strict binary-digest parsing; the final route includes these controls.

## Limits and Next Phase Readiness

This is local emulated Ubuntu x86_64 consumer evidence only. Hosted CI, a native Ubuntu machine/desktop, SDL windowing, device audio, hardware, and release gates remain unrun. At Plan 01 closeout, A78 media and battery-save behavior were not yet covered; Plan 02 adds the default A78 media refusal check. No host battery-save lifecycle is claimed. The DMG consumer plan (07-02) can now run independently using the established Linux preflight and evidence boundary.

**Task commits:** none. The affected source files already contained unrelated dirty edits; this work did not stage or commit whole-file diffs. Planning documents and evidence remain in the worktree.

**User setup required:** none.

---
*Phase: 07-exact-a78-and-dmg-consumer-qualification*
*Plan: 01*
*Completed: 2026-11-21*
