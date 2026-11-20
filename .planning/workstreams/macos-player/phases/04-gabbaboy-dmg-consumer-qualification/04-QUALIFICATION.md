# Phase 4 Qualification: GabbaBoy DMG Consumer

## Verdict

**PASS.** The selected GabbaBoy DMG profile passed fresh source-consumer and relocated installed-consumer checks against the effective LibFuturo build inputs recorded below. This qualifies the generated software fixture on macOS arm64 and opens the Phase 5 app-integration gate.

## Captured identity and scope

- **Attempt:** `libfuturo-macos-player-04.kvV03vgb` (started 2026-11-20T01:20:05+00:00)
- **Platform:** Darwin/arm64; macOS 26.6.2; Apple clang version 21.0.0 (clang-2100.1.1.101); SDK `/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk`
- **LibFuturo source commit at configure:** `5eab7771844b69a6e20b3a369df676e8f8d1054e`
- **Effective source fingerprint:** `sha256:0b36867114712f43a2322f7dd36c16171e9b8c2f25a52f9a7f23f1853c9fe429` over tracked, modified and untracked declared CMake/CMakeLists, cmake, src, include, scripts and tests inputs.
- **Core:** GabbaBoy 0.3.0 from `a3f3390451f9a893aa47475f15a722ada86daaa6` at `https://github.com/szTheory/gabbaboy.git`; profile `gabbaboy-dmg-v1` / configuration `gabbaboy-dmg-default`.
- **Build ID:** `sha256:fd54d4bff6a8c48f63e2888d1941e9c159b911daaf7a791ae8e1223684203df1`.

After the source and installed routes passed, Task 2 committed the tracked route record (`e3e224f`). That moved Git HEAD for planning/evidence only; `git diff --quiet` over `CMakeLists.txt`, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/` was clean between the captured commit and the evidence commit. Recomputing the effective input fingerprint still produced `0b36867114712f43a2322f7dd36c16171e9b8c2f25a52f9a7f23f1853c9fe429`. The two consumers therefore remain bound to the exact build inputs and commit shown above.

## Generated battery fixture

The source consumer emitted the project-authored image to `build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/dmg-mbc1-battery.gb`. An independent Python byte check found:

- 32,768 bytes; DMG flag `$00`; cartridge type `$03` (MBC1 + RAM + battery); ROM-size code `$00`; RAM-size code `$02` (8 KiB); no RTC.
- SHA-256: `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`.

The generated image is not checked in. The fixture record and bytes are retained under [`build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/fixture-check.json`](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/fixture-check.json) and the raw file in the local ignored evidence directory.

During evidence capture, a helper initially wrote its JSON sidecar to the ROM pathname. I re-emitted the image from the same source executable and independently rechecked the final raw bytes and digest before using the fixture in the qualification. The source and fixture inputs did not change.

## Consumer results

| Boundary | Result | Observations |
|---|---:|---|
| Fresh source consumer | **3/3 passed** | Base diagnostic: literal 160×144 video and stereo signed-16 PCM; input diagnostic: eight guest-visible buttons and STOP behavior; MBC1 battery fixture: full 8,192-byte RAM checkpoints, restore, and continuation. |
| Fault controls | **4/4 passed** | Wrong picture/audio/sample/progress expectations, battery progress/tail/identity errors, package provenance faults, and missing/substituted result evidence were rejected. |
| Relocated installed consumer | **41/41 passed** | The moved SDK resolved the exact package identity and matched the source fixture/build/profile observations. |

The source executable SHA-256 is `30ec15e01dc3352dfa6be6eaf73197bdb1c6f48aa59d61d8563cec953bb5f7df`; the independently built installed executable SHA-256 is `9ae66fe6e94bc2a08a17f31eade6ba230a1a45f2af1b65bc646857060077a75d`. Both are arm64 and their hashes differ. The installed package is `gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:34896d743d17ee3c55dd614933a2912a53a2aecbb6f72558815b871146e47672`. Its retained report is [`build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/relocation-reports/libfuturo-gabbaboy-relocate.KObljjvr/installed-route.report`](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/relocation-reports/libfuturo-gabbaboy-relocate.KObljjvr/installed-route.report), SHA-256 `8573940369cc1161b8dbd7f721fb151f79a99b43098b4519111eb89325ceb58b`.

The relocated child could read the moved installation while its process profile denied reads from the checkout, source build, and original stage. The report records outside reads as `passed,passed,passed` and child reads as `denied,denied,denied`.

## Execution and validation

The configure used the exact options saved in [`build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/configure.command.txt`](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/configure.command.txt), with the consumer object compiled before the dependency build. The source positives and controls used their filtered CTest registrations and retained JSON inventories, verbose logs, JUnit, and process exits. The installed route used the canonical `gabbaboy_installed_consumer` registration with its 1,200-second CTest timeout and exact 41-case nested result set.

The first installed-route attempt stopped before downstream execution because the command runner refused to nest macOS `sandbox-exec` (`sandbox_apply: Operation not permitted`). That failure and sandbox profile are preserved in `build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/diagnostic-first-attempt/`. I reran the same route with unchanged source and fixture inputs after lifting the outer command-runner restriction. The test’s own sandbox then enforced all three path denials and all 41 installed cases passed.

The temporary standard-library verifier passed against the final manifest. Changing an artifact digest and removing the required source-route row were both refused (exit 1). Results are retained at [`build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/validation-results.json`](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/validation-results.json); the verifier is also retained at `build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/verify-qualification.py`.

## Durable evidence

- Source and installed route record: [`evidence/source-route.json`](evidence/source-route.json)
- Hash-bound artifact manifest: [`evidence/qualification-manifest.json`](evidence/qualification-manifest.json)
- Manifest SHA-256: `9b7cc90aa8e010fc6a310df574f1d2bce36a4b123a79f4a6217c7e2ffe35dba0`
- Local raw evidence root: [`build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/`](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/)

The result is limited to the generated DMG software path on macOS arm64. It does not establish named-game compatibility, CGB support, hardware behavior, another platform, or release readiness. No macOS player app checks were run as part of this qualification.
