# Phase 3: A78 Console Select Direct-Core Gate

**Outcome: PASSED after reconciling the sample-count criterion with the pinned core contract.**

The first harness run was rejected because it required 801 samples on every full frame. The exact pinned source documents that a full NTSC frame returns either 800 or 801 samples as the fractional remainder carries forward. The first run had already matched all three complete guest images and both negative controls. The revised gate accepts only 800 or 801 samples per successful full frame, keeps the complete-image oracle and both controls, and was rerun successfully before any public or host Select support changed.

The initial strict run remains recorded below as history. Its failed wrapper result is not the current gate outcome. The focused rerun produced the exact pass marker recorded at the end of this receipt.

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

## Initial strict-gate decision (historical)

The exact pin and both calibrated negative controls passed. The required positive gate did not: the release interval did not have the plan's required 801 samples, even though its guest-visible signal and full-frame marker matched the released expectation. The wrapper therefore returned nonzero and did not emit the successful `muhtari_select_gate: ... result=pass` marker.

This initial strict-gate outcome is generated-fixture evidence only. It does not qualify a named game or physical hardware. At the time of this first run, the public Select bit, adapter mapping, consumer integration, native menu, and user guide had not been changed. The corrected criterion and current gate result are recorded below.

## Reconciled criterion and focused rerun

The pinned `docs/embedding.md` documents 800 or 801 audio samples for a full NTSC frame. In `src/frame.c`, the core divides `audio_rem + elapsed * sample_num` by `sample_den` and carries the remainder into the next frame. Requiring exactly 801 on each interval would reject a valid frame and incorrectly treat the fractional cadence as evidence against the guest signal.

The corrected Plan 01 acceptance requires a successful core status, a complete 320 × 242 indexed image matching each independent expected frame, and 800 or 801 samples on each full frame. It still requires the 54-sample partial frame to be discarded, exact source identity, high/low/high observations and both expected ordinary mismatches. Plan structure and command failure conditions were rechecked before this focused rerun.

The rerun used the same configured arm64/API 7 build and exact Muhtari pin. `cmake --build build/macos-player-sdk --target check_muhtari_select_probe --parallel 2` completed successfully in 0.6 seconds. The positive child returned success and observed:

| Interval | Guest-visible pin | Samples | Full-frame marker | Result |
|---|---|---:|---|---|
| Baseline | high | 801 | `0x35` | Complete oracle match |
| Assertion | low | 801 | `0x62` | Complete oracle match |
| Release | high | 800 | `0x35` | Complete oracle match |

The 54-sample partial frame was discarded. The wrong-assertion and missing-release children both exited 1 with their intended full-frame diagnostics. The wrapper checked that each positive observation reported 800 or 801 samples, that the full-frame markers and sequence matched, and that the negative-control diagnostics named the intended intervals.

```text
muhtari_select_gate: pin=d5fd241e3f4d701d73867cc2e465c56a6fe6793d api=7 partial=discarded signal=high,low,high wrong-assertion=ordinary-mismatch missing-release=ordinary-mismatch result=pass
```

This pass qualifies only the generated guest through the exact pinned direct-core route. It unlocks Plan 02; API consumer and native host behavior remain subject to their own planned checks.
