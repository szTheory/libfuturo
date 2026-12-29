# libfuturo

libfuturo is an open-source C interface between console emulator cores and the hosts that run them. FuturoPlayer is the reference player built on it.

## FuturoPlayer

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/futuroplayer-logo-on-dark.svg">
  <img src="docs/brand/futuroplayer-logo-on-light.svg" alt="FuturoPlayer" width="320">
</picture>

FuturoPlayer plays NES, Atari 7800, Game Boy, Game Boy Color, Master System, Game Gear, Mega Drive / Genesis, TurboGrafx-16 / PC Engine, WonderSwan / WonderSwan Color and Neo Geo Pocket Color games from files you already own, with battery saves, sound and fullscreen, a launcher with recently played games, controller support, and save states on NES, and on Game Boy and Mega Drive cartridges without a battery. The interface is available in English, French and German. The player engine also runs as a browser module you host yourself.

It opens `.nes`, `.a78`, headerless `.bin`, `.gb`, `.gbc`, `.sms`, `.gg`, `.md`, `.gen`, `.pce`, `.ws`, `.wsc`, `.ngc` and `.ngp` files; for a `.bin` it asks whether the cartridge is NTSC or PAL. It ships no games, no ROMs and no console firmware.

A few Game Boy cartridge types are refused, listed in the [Game Boy guide](docs/gabbaboy-profile.md#in-the-player).

Master System and Game Gear are in browser player 0.10.0; the desktop download below is older and does not include them yet. Many of their cartridges do not keep saves yet. A Master System save is kept only for a cartridge with 32 KiB of save RAM, not the more common 8 KiB. A Game Gear save is kept only for a cartridge that saves to an EEPROM chip, not to battery RAM. Neither system has save states, so when the player says a game doesn’t save your progress, it is gone when you leave the game. Details are in the [Master System and Game Gear guide](docs/cogmaster-profile.md#in-the-player).

Mega Drive / Genesis support covers NTSC cartridges up to 4 MiB as raw `.md` or `.gen` files. European (PAL) cartridges are refused. Battery saves work for the plain 8 KiB, 16-bit SRAM layout; cartridges that declare another save layout are refused, and cartridges with a battery offer no save states. It is an early core: expect some games not to run correctly. It is not yet in a released desktop or browser download.

TurboGrafx-16 and PC Engine support covers HuCard games of 128, 256, 384, 512, 768 or 1024 KiB, as raw `.pce` files without a copier header; there is no CD support. It keeps no saves and no save states, so progress is lost when you leave the game, and one session stops after about four and a half hours. A file named `(Japan)` or `(J)` runs as a PC Engine, any other as a TurboGrafx-16. The module needs WebAssembly memory64: the desktop app has it, as do current Chrome and Firefox; Safari does not. It is not yet in a released desktop or browser download.

WonderSwan and WonderSwan Color support covers cartridges up to 16 MiB with no save memory or 8 or 32 KiB of battery SRAM; cartridges that save to EEPROM, which includes many retail games, are refused. There are no save states, and games played with the console held upright are shown sideways. The arrows and d-pad are the X pad; W, A, S, D and the right stick are the Y pad. No Bandai firmware is needed: the module carries the CC0 [Metis IPL](https://github.com/asiekierka/metis-ipl) replacement. It is an early core, and it is not yet in a released desktop or browser download.

Neo Geo Pocket Color needs your own Color BIOS, a file of 65,536 bytes. The desktop app asks for it the first time and keeps a private copy on your computer; File > Choose Neo Geo Pocket Color BIOS replaces it. The browser module cannot read one, so these games need the desktop app. A game's save belongs to the BIOS it was made with. On this system Enter is the Option button, and there are no save states or rewind.

Open a game with File > Open Game…, by dragging the file onto the window, by double-clicking a `.nes` or `.a78` file, or from the command line.

Controls: arrows move. On NES and Game Boy, `Z` or `Space` is A and `X` is B. On Atari 7800, Master System and Game Gear, `Z` or `Space` is button 1 and `X` is button 2. On Mega Drive, `Z`, `X` and `C` are A, B and C. On PC Engine, `Z` or `Space` is I and `X` is II. On WonderSwan, the arrows are the X pad, `W`, `A`, `S`, `D` the Y pad, `Z` or `Space` A and `X` B. `Enter` is Start on NES, Game Boy and Game Gear, Pause on Master System, and Reset on Atari 7800. `Right Shift` is Select, and `P` pauses. `Escape` opens the in-game menu, as does the controller’s Home, Xbox or PS button when available. Start goes to the game. `Control`+`Command`+`F` toggles full screen. A standard game controller works.

The launcher shows your four most recent games. Choose **More** for the full history, **My Folders** to manage your library, or **Open a file…** to browse your games. **Show FPS** in Settings and Game settings displays the frame rate during play. Open a game and the picture takes the whole window; the rail of controls and the save line float over it and step back after a couple of seconds, returning when you move the pointer or reach for a control with the keyboard.

Saves are battery-backed game saves, kept in the app's profile folder between sessions (`~/Library/Application Support/LibFuturo Desktop` on macOS). NES games, and Game Boy cartridges without a battery, also take save states: open the in-game menu with the Pause button or `Escape`, then choose Save state or Restore state. A state is stored per game and is separate from the game's own battery save; it is restored only when you choose it. Mega Drive cartridges without a battery take save states too. Atari 7800, Master System, Game Gear, PC Engine and WonderSwan save states are not available yet and the menu says so.

This is a pre-release. What it does not do yet:

- Only the macOS build has been played end to end. The Windows and Linux builds have only been checked to start.
- Intel Macs, Windows on ARM and Linux distributions other than Ubuntu 24.04 are not covered.
- Updates are manual. The app performs no update check.

### Download and first run

The current download is the [desktop-v0.4.0 pre-release](https://github.com/szTheory/libfuturo/releases/tag/desktop-v0.4.0). This is the player, not the SDK.

- **macOS, Apple silicon:** download `FuturoPlayer-0.4.0-arm64.dmg`. The build is ad-hoc signed and not notarized, so Gatekeeper refuses the first open. Try to open it once, then go to System Settings, Privacy and Security, find Security, click Open Anyway, and confirm Open.
- **Windows, x64:** download `FuturoPlayer-0.4.0-x64.exe`. The installer is unsigned, so SmartScreen may warn. Choose More info, then Run anyway.
- **Linux, amd64, tested on Ubuntu 24.04:** download `FuturoPlayer-0.4.0-amd64.deb`. It installs the app and its AppArmor profile.

Updates are manual: download a newer desktop release and install it over this one. Signing and notarization are not in place yet.

Installing 0.2.3 over `LibFuturo Desktop.app` removes the retired bundle and leaves the native `LibFuturo.app` untouched. Saves stay in `~/Library/Application Support/LibFuturo Desktop`, so they survive the rename. Re-pin FuturoPlayer in the Dock; the old icon disappears with the old bundle.

To remove it, drag the app to the Trash on macOS, uninstall it from Settings on Windows, or remove the `libfuturo-desktop` package on Linux. Problems and questions go to [Issues](https://github.com/szTheory/libfuturo/issues).

For the browser module, download it from the [v0.10.0 release](https://github.com/szTheory/libfuturo/releases/tag/v0.10.0); how to host it and what it does not do is in the [browser host guide](docs/browser-host.md). A host application with its own library can drive it in [hosted mode](docs/player-host-contract.md#hosted-mode-today-contract-version-2), NES only.

## Build and check

The native macOS GUI is paused. Its [manual checks](docs/ci-activation.md) are separate from Electron releases. For native SDK qualification, run [`./scripts/check.sh`](scripts/check.sh). It builds the selected local macOS arm64 profile and runs the required CTest suite: installed real-core sessions, package-boundary checks and failure controls. Prerequisites, output locations, required modes and evidence limits are in [developer instructions](docs/development.md).

To qualify the separate browser package and host, run [`./scripts/check-browser-package.sh`](scripts/check-browser-package.sh) from a clean checkout. The prerequisites are in [developer instructions](docs/development.md); the eight-scenario inventory, report location and limits are in the [browser-host guide](docs/browser-host.md#reports-and-pass-interpretation).

The C examples are [`examples/synthetic/main.c`](examples/synthetic/main.c) and [`examples/muhtari/main.c`](examples/muhtari/main.c). They use the public SDK header at [`include/libfuturo/libfuturo.h`](include/libfuturo/libfuturo.h). The synthetic profile rules, formats, ownership, errors and literal session are in [`docs/synthetic-profile.md`](docs/synthetic-profile.md).

The public C examples cover the deterministic `synthetic-v1` profile and real-core profiles: Nesturbator for NES and optional Muhtari API 7 `muhtari-ntsc-v1` plus API 8 `muhtari-ntsc-v2` and explicitly selected `muhtari-pal-v1` Atari 7800 sessions, and optional GabbaBoy `gb-dmg-v1` DMG sessions.

The synthetic profile is a conformance fixture; it does not emulate console hardware or qualify hardware accuracy. Muhtari remains disabled in the base SDK unless a consumer opts in. GabbaBoy also remains disabled in the base SDK unless a consumer opts in.

The detailed [Muhtari profile guide](docs/muhtari-profile.md) records exact pins, measured scope and unsupported operations. The shared experimental source contract is in [docs/contract.md](docs/contract.md). The API is experimental. Source declarations may change; no stable binary or plugin ABI is promised.

The SDK also builds Genesis, Atari 2600 and ColecoVision cores. The released player does not offer those systems yet.

## Profiles and limits

The default build contains only the synthetic and Nesturbator profiles; the others are opt-in through CMake flags. A profile is one core, region and configuration that has been qualified. The full table and limits are in [docs/profiles.md](docs/profiles.md), with pinned versions and digests in [docs/core-pins.md](docs/core-pins.md).

## Claims and evidence

The selected real-core profiles and their measured public-consumer behavior are documented in the per-core guides, and the evidence and its limits are collected in [docs/claims.md](docs/claims.md). CI configuration and recorded hosted results are in [docs/ci-activation.md](docs/ci-activation.md). A local pass or workflow definition alone does not establish a hosted pass or required branch protection.

## Contributing

The canonical gate is [`./scripts/check.sh`](scripts/check.sh); prerequisites and evidence limits are in [docs/development.md](docs/development.md). The project rules for contributors are in [AGENTS.md](AGENTS.md).

libfuturo is Apache-2.0; see [LICENSE](LICENSE).

Cogmaster, Genewhip, GabbaBoy, Muhtari and Nesturbator are MIT licensed. AweBird, DuoSpool, twentysixhundo and ColecoLoco are Apache-2.0, and ColecoLoco's Z80 is also zlib. Several cores carry their own third-party notices. The [`notices/`](notices) directory holds the Cogmaster and Genewhip texts only. The others stay in their upstream sources, and the Atari 2600 and ColecoVision notices install with the SDK. No BIOS or commercial ROMs are included. Console names are descriptive; there is no affiliation with or endorsement by their owners.
