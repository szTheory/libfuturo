# Opt-in Atari 2600 and ColecoVision on macOS

The arm64 player supports two additional opt-in profiles over the ordinary native SDK. The default build does not acquire either provider. The public LibFuturo API and its single-buffer load request are shared by both routes.

| Route | Qualified configuration | Controls |
| --- | --- | --- |
| Atari 2600 `.a26` | twentysixhundo NTSC Color, F8 8 KiB board, 262-line frame cadence | Arrow keys and Z or Space for Fire |
| ColecoVision `.col` | ColecoLoco base NTSC, 8 KiB firmware and an 8, 16, 24, or 32 KiB flat cartridge. Qualified with the original replacement firmware and Gem Grid. | Arrow keys, Z or Space for the left fire button, and X for the right fire button |

For Atari 2600, use **File > Open Game** and select the cartridge. The fixed RGB24 raster and mono PCM come from the emulator's native clock stream. The profile rejects unsupported frame cadence. The palette is a display approximation.

For ColecoVision, use **File > Choose ColecoVision Firmware…** before opening a `.col` cartridge. The player retains the validated bytes until they are cleared or the app quits. Cancelling or selecting an unreadable or wrong-sized input leaves current playback and recording running. Once both inputs pass these checks, the player uses its ordinary replacement
path. The app does not ship firmware or game files. For a command-line open,
pass `--colecoloco-firmware <firmware>` together with `--content <cartridge.col>`.

## Build the candidate

Use the native macOS arm64 SDK and app targets. Set only the two matching flags for each provider you want.

```sh
cmake -S . -B build/wave2-sdk -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_BUILD_TYPE=Debug -DLIBFUTURO_ENABLE_MUHTARI=ON \
  -DLIBFUTURO_MUHTARI_API_REVISION=7 -DLIBFUTURO_ENABLE_GABBABOY=ON \
  -DLIBFUTURO_ENABLE_COGMASTER=ON -DLIBFUTURO_ENABLE_GENEWHIP=ON \
  -DLIBFUTURO_ENABLE_TWENTYSIXHUNDO=ON -DLIBFUTURO_ENABLE_COLECOLOCO=ON
cmake --build build/wave2-sdk --target libfuturo
cmake --install build/wave2-sdk --prefix "$PWD/build/wave2-sdk-installed"

cmake -S src/macos-host -B build/wave2-app -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTING=OFF \
  -DLF_MACOS_HOST_INSTALL_PREFIX="$PWD/build/wave2-sdk-installed" \
  -DLF_HOST_DUAL_PROFILE=ON -DLF_HOST_CORE_WAVE=ON \
  -DLF_HOST_TWENTYSIXHUNDO=ON -DLF_HOST_COLECOLOCO=ON
cmake --build build/wave2-app --target sign_libfuturo_player
```

The SDK installs provider identity records under `share/libfuturo/providers/` and the archives and notices it expects to resolve. Experimental NES uses its separate receipt-bound build. The opt-in routes do not claim other Atari board types, other console timings, ColecoVision keypad input, or commercial game compatibility.
