# Phase 16 local qualification record

This record preserves the completed local checks for Plan 16-04. It does not
close Phase 16: the selected native Linux/x86_64 source and installed routes
and exact-source hosted CI remain outstanding.

## macOS arm64 API 8

- Command: `./scripts/check-muhtari-api8.sh` with no focus filter.
- LibFuturo commit: `079499f3a506f26fcb3a38e16e08ff252e174b19`; the checker recorded
  an empty tracked-worktree fingerprint.
- Selected core: Muhtari v0.12.0 at
  `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state
  format 1, profile `muhtari-ntsc-v2`, configuration
  `muhtari-ntsc-battery-diagnostic`.
- Run `api8-20261111T161705Z-49282` passed all 15 selected CTests. The
  independent source and relocated-installed reports both say `result=pass`;
  they contain 7 and 6 required route results respectively. CTest took 53.01
  seconds; the checker reports configure/build/install/CTest as 2/0/0/53
  seconds.
- Full reports, JUnit, inventory, artifact identities, link/package audits,
  test logs, and referenced build artifacts are preserved in
  [the API 8 evidence directory](evidence/16-04/macos-arm64-api8/).

## macOS arm64 API 7/default-off regression

- Command: `./scripts/check.sh`; process exit was 0.
- The run recorded LibFuturo commit
  `079499f3a506f26fcb3a38e16e08ff252e174b19`, 40/40 CTests, and 51/51 required
  result rows. Total CTest time was 217.48 seconds; the run identity is
  `libfuturo-relocate.L0Ks5l`.
- Its legacy identity field says `source_worktree=dirty` because the shared
  checkout contains pre-existing untracked user files. `git diff` had no
  tracked changes during the run. Those files were preserved and are not part
  of this source commit. The full log, identity, and required-result records
  are in [the API 7 evidence directory](evidence/16-04/macos-arm64-api7/).

## Linux/CMake compatibility checks

- The full local Docker route used `linux/amd64` emulation on a Docker
  `linux/aarch64` host, Ubuntu 24.04.5, and image
  `sha256:b757a4c1fc8be8e4760d8652cc39aa3379bd076f968834248d72b081144c3d3b`.
  It is diagnostic evidence, not native Linux qualification.
- That route returned exit 8: `muhtari_api8_supervisor_controls` hit its
  existing 60-second CTest bound under emulation, and the documentation
  contracts exposed that CMake 3.28 rejects the validator's zero-length
  leading-space regex on blank lines. The latter was fixed by scanning leading
  spaces explicitly in commit `079499f`; the failure and incomplete report
  are retained under
  [the ARM-host emulation evidence](evidence/16-04/linux-arm64-emulation/).
- After the fix and public guidance update, all four `muhtari-api8-contract`
  CTests passed on macOS/CMake 4.4.3 and Ubuntu 24.04/CMake 3.28.3 in
  linux/amd64 emulation. The final run includes a mutation that moves a
  required API 8 claim under a three-space-indented level-two heading and
  confirms the scoped contract rejects it. Logs are preserved in the
  [Mac evidence directory](evidence/16-04/macos-arm64-api8/) and
  [ARM-host emulation directory](evidence/16-04/linux-arm64-emulation/).
  The full emulated route was not retried or given a longer timeout.

## Acceptance boundary

The local macOS routes and cross-version documentation checks pass. The ARM
emulation timeout does not establish whether the supervisor control passes on
native x86_64. The required full Ubuntu 24.04/x86_64 route and its hosted
exact-source run remain pending; see [the hosted-CI gate](16-HOSTED-CI.md).
