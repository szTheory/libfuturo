# Phase 4 Research: GabbaBoy DMG Consumer Qualification

## Finding

The checkout already contains the required qualification path; Phase 4 does not need another core or host implementation. The focused source route is the `gabbaboy_source_session` CTest backed by `tests/installed-consumer/gabbaboy_session.c`. The relocated route is `gabbaboy_installed_consumer`, which invokes `tests/installed-consumer/relocate-gabbaboy.sh`, stages and moves the installed package, denies checkout/build/staging reads to the independent consumer, and validates the exact installed result inventory.

The source consumer builds the selected DMG MBC1 battery ROM with `lf_build_gabbaboy_battery_fixture`; the independent battery oracle checks the guest-visible checkpoint and full RAM span. `tests/fixtures/gabbaboy/README.md` records the 32,768-byte generated image, header tuple (`$0147..$0149 = 03 00 02`), no-RTC MBC1 type, and digest `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`. The source and relocation reports bind that fixture and both consumers to the current LibFuturo commit/fingerprint and GabbaBoy pin.

## Recommended route

Use a new temporary build directory outside the repository so existing build state and unrelated working-tree files remain untouched. Match the canonical `scripts/check.sh` macOS arm64 configuration, capturing `git rev-parse HEAD` and `source_worktree_fingerprint` before configure. Confirm the CMake cache selects GabbaBoy `0.3.0` / `a3f3390451f9a893aa47475f15a722ada86daaa6` and enables the required dependencies.

Build `gabbaboy_source_consumer`, emit the generated DMG battery fixture with `--emit-battery-fixture`, then independently verify its length, SHA-256, and header bytes. Run the focused CTest set with the captured source identity in the environment:

```text
gabbaboy_source_session
gabbaboy_source_oracle_controls
gabbaboy_source_battery_oracle_controls
gabbaboy_installed_consumer
gabbaboy_package_controls
gabbaboy_result_controls
```

The installed consumer test runs its own exact 41-case relocated route, including the selected DMG media and wrong-oracle checks. Retain the CTest inventory/log/JUnit, source route output, installed route report, fixture bytes/digest, CMake cache identity, and source fingerprint. Write `04-QUALIFICATION.md` with the commands, machine/SDK, all source/package/fixture/binary identities, results, report hashes, and the exact scope limit.

## Why not the full repository check

`scripts/check.sh` is the canonical full local check and produces a consolidated identity record, but it also runs the installed macOS player route. Phase 4 must establish the DMG consumer gate before new app integration work. The focused CTest route exercises the same pinned source and relocated package boundary without starting player integration checks; A78 and host regression coverage belong to Phase 5.

## Evidence risks and controls

- Capture the effective source fingerprint before configuring/building and pass it to CTest so a moving input tree cannot be mistaken for the tested build.
- Reject any configured GabbaBoy revision/version mismatch before building.
- Generate the fixture from the compiled source consumer and check its raw bytes independently; do not rely only on a historical fixture digest.
- The relocation test requires macOS arm64 and `sandbox-exec`. If unavailable or if checkout/build/staging denial cannot be proven, report the route as blocked and do not start Phase 5.
- Keep all temporary build, stage, and diagnostic data outside tracked files. Only the phase report and compact required evidence should be retained in the workstream.

## Limits

This qualification establishes only the selected software DMG MBC1 battery route through source and relocated installed consumers on local macOS arm64. It does not establish player behavior, game compatibility, hardware behavior, other platforms, or release readiness.
