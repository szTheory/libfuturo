# Phase 3: A78 Console Select Direct-Core Gate

**Outcome: FAILED — Phase 3 remains stopped at the direct-core gate.**

The exact pinned Muhtari API 7 core and generated guest produced the guest-visible Select pin sequence high, low, high. Both deliberate negative controls produced ordinary, interval-specific oracle mismatches. The third successful steady-state advance returned 800 audio samples; this plan requires 801 samples for every steady-state interval. No successful gate marker is recorded, and no later Phase 3 plan may expose Select until this gate is resolved through replanning.

## Source and build identity

| Field | Observed value |
|---|---|
| Muhtari origin | `https://github.com/szTheory/muhtari.git` |
| Muhtari source revision | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` |
| Source worktree | Clean before and after the probe |
| Muhtari version | `0.10.0` |
| Muhtari API | `7` |
| CMake | `4.4.3` |
| C compiler | `/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang` |
| macOS SDK | `/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk` |
| Architecture | `arm64` |
| Build options | `BUILD_TESTING=ON`, Muhtari enabled, API 7, GabbaBoy disabled |
| Probe linkage | Directly to `muhtari::muhtari`; no LibFuturo adapter or public API |

The configure command completed successfully. CMake reported 0.9 seconds for configure and wrote the requested dedicated SDK build. The focused target command took 0.15 seconds wall time, including compilation and all three child runs.

```sh
cmake -S . -B build/macos-player-sdk -DCMAKE_BUILD_TYPE=Debug -DCMAKE_C_COMPILER="$(xcrun --find clang)" -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_SYSROOT="$(xcrun --show-sdk-path)" -DBUILD_TESTING=ON -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=7 -DLIBFUTURO_ENABLE_GABBABOY=OFF
cmake --build build/macos-player-sdk --target check_muhtari_select_probe --parallel 2
```

## Positive generated-fixture result

The probe loaded the project-owned 16 KiB linear A78 fixture through the no-BIOS fast-boot path. The first partial frame completed successfully with 54 samples; its video was discarded and not used as pulse evidence. Each steady-state `muhtari_run_frame` returned success. The independent oracle compared all 320 × 242 indexed pixels on each of the three steady frames.

| Interval | Submitted Select state | Guest-visible D1 | Samples | Full-frame marker | Result |
|---|---|---|---:|---:|---|
| Initial partial | released | discarded | 54 | discarded | Successful advance; not pulse evidence |
| Baseline | released | high | 801 | `0x35` | Oracle matched |
| Assertion | asserted | low | 801 | `0x62` | Oracle matched |
| Release | released | high | 800 | `0x35` | Oracle matched; required sample count failed |

The observed guest signal is high/low/high. The probe exited with harness status 2 because the final successful full frame produced 800 samples instead of the required 801. The pinned embedding documentation allows full-frame outputs of 800 or 801 samples; this receipt preserves the plan's stricter criterion and does not treat 800 as a pass.

## Negative controls

Both controls used the same generated guest, direct core, input submission, frame advance, and whole-frame oracle as the positive invocation. Only the planned input state was altered.

| Control | Child exit | Ordinary comparator diagnostic |
|---|---:|---|
| `--wrong-assertion` | 1 | `muhtari_select_oracle: interval=assertion row=0 pixel=0 expected=0x62 observed=0x35` |
| `--missing-release` | 1 | `muhtari_select_oracle: interval=release row=0 pixel=0 expected=0x35 observed=0x62` |

The missing-release control reaches the release comparison with 800 samples and still reports the intended ordinary whole-frame mismatch. Setup, core status, timeout, and comparator outcomes use distinct exit paths.

## Gate decision

The exact pin and both calibrated negative controls passed. The required positive gate did not: the release interval did not have the plan's required 801 samples, even though its guest-visible signal and full-frame marker matched the released expectation. The wrapper therefore returned nonzero and did not emit the successful `muhtari_select_gate: ... result=pass` marker.

This is generated-fixture evidence only. It does not qualify a named game or physical hardware. The public Select bit, adapter mapping, consumer integration, native menu, and user guide remain unimplemented by this gate plan; later plans stay blocked until the acceptance criterion is explicitly reconciled and the gate is rerun under an approved plan.
