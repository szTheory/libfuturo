# LibFuturo Player for Ubuntu

The Linux reference player opens local Atari 7800 and DMG Game Boy content through the installed LibFuturo SDK. The selected environment is Ubuntu 24.04 LTS on x86_64, with SDL 3.4.20. The selected SDK profiles are Muhtari `muhtari-ntsc-v1` with `muhtari-ntsc-joystick-default` and GabbaBoy `gabbaboy-dmg-v1` with `gabbaboy-dmg-default`. Content must pass its profile's loader. CGB-only games are outside the supported profiles.

Build the standalone target in `src/linux-player` with CMake. Set
`LIBFUTURO_PACKAGE_PREFIX` to the installed SDK with both exact profiles,
`LIBFUTURO_SDL3_ARCHIVE` to the verified SDL source archive, and
`LIBFUTURO_SDL3_LIBRARY` to the qualified SDL shared library. Install the
target with `cmake --install` to get the executable, SDL runtime and notices
in one prefix.

For a headless check, run `scripts/check-linux-player.sh` with
`LIBFUTURO_LINUX_PLAYER_WORKDIR` pointing at the prepared Ubuntu SDK build
cache and set `LIBFUTURO_SDL3_ARCHIVE` and
`LIBFUTURO_SDL3_RUNTIME` to the qualified SDL files. The check uses dummy
SDL drivers and generated content. It builds and moves an installed
package without opening a desktop.

## Open and play

Start `libfuturo-player` from the installed package. Press **Ctrl+O** to choose a local game from Ubuntu's file picker or give the executable a local path as its only argument. Canceling a picker or choosing a rejected file leaves the current game available. A status message in the window title explains why a failed operation could not proceed.

| Control | Atari 7800 | Game Boy |
| --- | --- | --- |
| Arrow keys | Player 1 directions | Directions |
| Z (or Space) / X | Player 1 Buttons 1 / 2 | A / B with Z / X |
| W A S D, F / G | Player 2 directions and Buttons 1 / 2 | |
| Return | | Start |
| Shift | | Select |
| F2 | Console Select | |
| F5 | Console Reset | Restart, retaining battery RAM |
| R (hold) | Console Reset switch | |

Press **P** to pause or resume, **M** to toggle mute, **F11** to enter or leave fullscreen, **F1** for help, **Ctrl+W** to close the game, and **Ctrl+Q** to quit. The player clears held inputs when focus leaves its window. It preserves each profile's raster aspect ratio when scaling. If the audio device is unavailable, the title reports it and play can continue.

## Game Boy battery saves

Battery-backed DMG content uses local files in `$XDG_DATA_HOME/libfuturo-player/saves/`, or `~/.local/share/libfuturo-player/saves/` when `XDG_DATA_HOME` is unset or relative. The player restores a save for the exact matching cartridge and profile before gameplay and writes it when you close, replace, or quit the game. If a save cannot be read or verified, the player refuses to open that cartridge and leaves the save intact. A failed write or a newer save from another session preserves the previous record. Check the data directory before retrying. Saves cover cartridge battery RAM and normal shutdown. The player has no machine snapshots or cross-platform save-file guarantee.

## Qualification

The installed player passed on the original Ubuntu 24.04 x86_64 GDM/X11 fixture. The run covered real file selection, cancel and replacement, resize, fullscreen, keyboard pause and mute, the software playback path, and orderly quit with a DMG battery save carried into a fresh process. The container check separately covered held-key release, profile PCM, and save failure controls. This evidence covers the two selected profiles with generated diagnostic content. Hosted results, named-title compatibility, other Linux setups, and physical audibility remain unverified.
