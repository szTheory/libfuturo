# Phase 4 Current-Source Refresh After Phase 6

**Result: PASS.** This refresh binds the selected GabbaBoy DMG consumer proof to the current LibFuturo inputs used for v1.2 closeout. It preserves the original Phase 4 gate and the earlier [post-Phase 5 refresh](04-POST-PHASE5-REFRESH.md) as historical records.

## Qualified identity

- Run: `libfuturo-macos-player-04.v20261120T230904Z`, started 2026-11-20 at 23:09 UTC.
- LibFuturo commit: `cef893e39ad5e4c5aa9b09bf37059b12bf1f2883`.
- Effective source fingerprint: `sha256:4006eba6c44fddd76e58eadd4824028b8e8db7a936e49a1e21ce544ac2e9fe5a`.
- Target: Darwin arm64, macOS 26.6.2, Apple clang 21.0.0, macOS SDK 26.5, CMake/CTest 4.4.3.
- Core: GabbaBoy 0.3.0, `https://github.com/szTheory/gabbaboy.git`, revision `a3f3390451f9a893aa47475f15a722ada86daaa6`; profile/configuration `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`.
- Muhtari package identity: API 7, version 0.10.0, revision `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.
- Source/installed build ID: `sha256:cb318f206fde20fa5c0ec240ff663979e69e77256fb37213e8f3620ab6b7740a`.

## Fixture and results

The independently checked generated fixture is 32,768 bytes, DMG flag `$00`, cartridge/ROM/RAM tuple `$03/$00/$02`, 8 KiB battery RAM, no RTC, SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`.

| Boundary | Result | Evidence |
|---|---:|---|
| Source consumer | 3/3 passed in 0.41 s | Input/STOP, literal 160×144 video and stereo signed-16 PCM, and MBC1 battery checkpoint/restore/continuation. |
| Oracle, package and result controls | 4/4 passed in 52.75 s | Wrong oracle values and malformed, missing, failed or substituted package/result proof were rejected. |
| Relocated installed consumer | 41/41 passed; outer registered CTest passed in 39.67 s | Independent moved-package configure/build/run with checkout, source-build and original-stage reads denied to the downstream child. |

The source consumer is arm64, SHA-256 `c0698c11da4277ad59b820dc2af93e73ddb30f89c8d3b5d476264e8627bfd234`. The independently built installed consumer is arm64, SHA-256 `6bd68271f74df3a66d39f7c3ef7a9b415dfcc9c4a7251dc3fbff8d5847e1106f`. The installed package identity is `gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:bc679e3ca71b477d3031492974a63f653ef3f8f7548de3e207c249c49ddee093`.

## Commands and validation

The attempt configured a fresh Darwin/arm64 build with the pinned public dependency sources, compiled the exact consumer object before its target, then ran only the Phase 4 source cases, four declared controls, and the canonical installed-consumer registration. The retained script used these command lines with bounded process-group execution:

```sh
RUN_ROOT=$(cat build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/run-root.txt)
RAW_ROOT=build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z
cmake -S . -B "$RUN_ROOT/build" -G 'Unix Makefiles' \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_C_COMPILER="$(xcrun --find clang)" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_SYSROOT="$(xcrun --show-sdk-path)" \
  -DFETCHCONTENT_QUIET=OFF -DBUILD_TESTING=ON \
  -DLIBFUTURO_ENABLE_MUHTARI=ON \
  -DLIBFUTURO_MUHTARI_API_REVISION=7 \
  -DLIBFUTURO_ENABLE_GABBABOY=ON
make -C "$RUN_ROOT/build" -f CMakeFiles/gabbaboy_source_consumer.dir/build.make \
  CMakeFiles/gabbaboy_source_consumer.dir/tests/installed-consumer/gabbaboy_session.c.o
cmake --build "$RUN_ROOT/build" --target gabbaboy_source_consumer --parallel 2
ctest --test-dir "$RUN_ROOT/build" --no-tests=error \
  -R '^gabbaboy_source_(session|input_stop|battery_media)$' \
  --verbose --output-on-failure --output-junit "$RUN_ROOT/source.junit.xml"
ctest --test-dir "$RUN_ROOT/build" --no-tests=error \
  -R '^gabbaboy_(source_(oracle_controls|battery_oracle_controls)|package_controls|result_controls)$' \
  --verbose --output-on-failure --output-junit "$RUN_ROOT/controls.junit.xml"
LIBFUTURO_EXPECTED_SOURCE_COMMIT=cef893e39ad5e4c5aa9b09bf37059b12bf1f2883 \
LIBFUTURO_EXPECTED_SOURCE_FINGERPRINT=4006eba6c44fddd76e58eadd4824028b8e8db7a936e49a1e21ce544ac2e9fe5a \
ctest --test-dir "$RUN_ROOT/build" --no-tests=error \
  -R '^gabbaboy_installed_consumer$' --verbose --output-on-failure \
  --output-junit "$RUN_ROOT/installed-consumer-elevated.junit.xml"
cmake -P "$RAW_ROOT/validate-installed.cmake"
python3 "$RAW_ROOT/verify-qualification.py" evidence/qualification-manifest.json
```

Long commands used the bounded process-group runner. The first installed attempt stopped before downstream execution because the default command sandbox refused nested `sandbox-exec` (`sandbox_apply: Operation not permitted`). A single denied-read probe with the retained profile reproduced that restriction. Running that probe outside the outer wrapper correctly denied checkout reads; the canonical installed CTest was then retried once with the outer wrapper lifted. Its own child sandbox still enforced all three required denials, and all 41 cases passed. Both the failed diagnostic and successful current-source result are retained.

The canonical `ValidateGabbaBoyResults.cmake` accepted the copied installed report. The Python standard-library verifier rehashed all 82 declared artifacts and checked run/source/build/fixture/package identities, exact CTest inventories and outcomes, process facts and path-denial evidence. A changed digest and a removed required source-route row were both rejected with exit 1. Results are in `manifest-validation-results.json`.

## Durable evidence and limits

- [Current source and installed route record](evidence/source-route.json)
- [Hash-bound artifact manifest](evidence/qualification-manifest.json)
- [Mutation and manifest-validation results](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/manifest-validation-results.json)
- [Retained raw evidence](../../../../../build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/)

This qualifies the generated DMG software route on macOS arm64. It does not establish named-game compatibility, CGB support, physical-hardware behavior, other platforms, signing/notarization, or release readiness. No hosted CI or app GUI suite was run for this headless consumer refresh.
