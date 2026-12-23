# libfuturo

libfuturo is an open-source C interface between console emulator cores and the hosts that run them. FuturoPlayer is the reference player built on it.

## FuturoPlayer

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/futuroplayer-logo-on-dark.svg">
  <img src="docs/brand/futuroplayer-logo-on-light.svg" alt="FuturoPlayer" width="320">
</picture>

FuturoPlayer plays NES and Atari 7800 games from files you already own, with battery saves, sound and fullscreen. The upcoming 0.2.0 adds a redesigned launcher, a recently-played row, controller state and per-game save states on NES. The player engine also runs as a browser module you host yourself.

It opens `.nes`, `.a78` and headerless `.bin` files; for a `.bin` it asks whether the cartridge is NTSC or PAL. It ships no games and no ROMs.

Open a game with File > Open Game…, by dragging the file onto the window, by double-clicking a `.nes` or `.a78` file, or from the command line.

Controls: arrows move. On NES, `Z` or `Space` is A and `X` is B. On Atari 7800, `Z` or `Space` is button 1 and `X` is button 2. `Enter` is Start on NES and Reset on Atari 7800. `Right Shift` is Select, and `P` pauses. `Escape` opens the in-game menu, and a standard controller's Start button does too. `Control`+`Command`+`F` toggles full screen. A standard game controller works.

Saves are battery-backed game saves, kept in the app's profile folder between sessions (`~/Library/Application Support/LibFuturo Desktop` on macOS). The published 0.1.0 has no save states. The upcoming 0.2.0 adds NES save states: open the in-game menu with the Pause button or `Escape`, then choose Save state or Restore state. A state is stored per game and is separate from the game's own battery save; it is restored only when you choose it. Atari 7800 save states are not available yet and the menu says so.

This is a pre-release. What it does not do yet:

- Only the macOS build has been played end to end. The Windows and Linux builds have only been checked to start.
- Intel Macs, Windows on ARM and Linux distributions other than Ubuntu 24.04 are not covered.
- Updates are manual. The app performs no update check.

### Download and first run

FuturoPlayer is the product name from the next release onward. **FuturoPlayer 0.2.0 is the upcoming release and is not published yet.** The current published download is still the [desktop-v0.1.0 pre-release](https://github.com/szTheory/libfuturo/releases/tag/desktop-v0.1.0) from 2026-12-22: its files carry the retired `LibFuturo-Desktop-0.1.0-*` names and install as `LibFuturo Desktop.app`. This is the player, not the SDK. The next release carries the FuturoPlayer name, the app icon and `FuturoPlayer-*` artifacts; its download names are not final until it is published.

- **macOS, Apple silicon:** download `LibFuturo-Desktop-0.1.0-arm64.dmg`. The build is ad-hoc signed and not notarized, so Gatekeeper refuses the first open. Try to open it once, then go to System Settings, Privacy and Security, find Security, click Open Anyway, and confirm Open.
- **Windows, x64:** download `LibFuturo-Desktop-0.1.0-x64.exe`. The installer is unsigned, so SmartScreen may warn. Choose More info, then Run anyway.
- **Linux, amd64, tested on Ubuntu 24.04:** download `LibFuturo-Desktop-0.1.0-amd64.deb`. It installs the app and its AppArmor profile.

Updates in 0.1.0 are manual: download a newer desktop release and install it over this one. The next release is planned to be signed and notarized.

When the FuturoPlayer release ships, move in this order: quit the running app, install FuturoPlayer, launch it once from Applications, and the installer removes the retired `LibFuturo Desktop.app` while leaving the native `LibFuturo.app` untouched. Saves stay in `~/Library/Application Support/LibFuturo Desktop`, so they survive the rename. Re-pin FuturoPlayer in the Dock; the old icon disappears with the old bundle.

To remove it, drag the app to the Trash on macOS, uninstall it from Settings on Windows, or remove the `libfuturo-desktop` package on Linux. Problems and questions go to [Issues](https://github.com/szTheory/libfuturo/issues).

For the browser module, how to host it and what it does not do, see the [browser host guide](docs/browser-host.md).

## Build and check

From the repository root, run [`./scripts/check.sh`](scripts/check.sh). It builds the selected local macOS arm64 profile and runs the required CTest suite: installed real-core sessions, package-boundary checks and failure controls. Prerequisites, output locations, required modes and evidence limits are in [developer instructions](docs/development.md).

To qualify the separate browser package and host, run [`./scripts/check-browser-package.sh`](scripts/check-browser-package.sh) from a clean checkout. The prerequisites are in [developer instructions](docs/development.md); the eight-scenario inventory, report location and limits are in the [browser-host guide](docs/browser-host.md#reports-and-pass-interpretation).

The C examples are [`examples/synthetic/main.c`](examples/synthetic/main.c) and [`examples/muhtari/main.c`](examples/muhtari/main.c). They use the public SDK header at [`include/libfuturo/libfuturo.h`](include/libfuturo/libfuturo.h). The synthetic profile rules, formats, ownership, errors and literal session are in [`docs/synthetic-profile.md`](docs/synthetic-profile.md).

The public C examples cover the deterministic `synthetic-v1` profile and real-core profiles: Nesturbator for NES and optional Muhtari API 7 `muhtari-ntsc-v1` plus API 8 `muhtari-ntsc-v2` and explicitly selected `muhtari-pal-v1` Atari 7800 sessions, and optional GabbaBoy `gabbaboy-dmg-v1` DMG sessions.

The synthetic profile is a conformance fixture; it does not emulate console hardware or qualify hardware accuracy. Muhtari remains disabled in the base SDK unless a consumer opts in. GabbaBoy also remains disabled in the base SDK unless a consumer opts in.

The detailed [Muhtari profile guide](docs/muhtari-profile.md) records exact pins, measured scope and unsupported operations. The shared experimental source contract is in [docs/contract.md](docs/contract.md). The API is experimental. Source declarations may change; no stable binary or plugin ABI is promised.

The SDK also builds Game Boy, Master System, Game Gear, Genesis, Atari 2600 and ColecoVision cores. The desktop player does not offer those systems yet.

## Profiles and limits

The default build contains only the synthetic and Nesturbator profiles; the others are opt-in through CMake flags. A profile is one core, region and configuration that has been qualified. The full table and limits are in [docs/profiles.md](docs/profiles.md), with pinned versions and digests in [docs/core-pins.md](docs/core-pins.md).

## Claims and evidence

The selected real-core profiles and their measured public-consumer behavior are documented in the per-core guides, and the evidence and its limits are collected in [docs/claims.md](docs/claims.md). CI configuration and recorded hosted results are in [docs/ci-activation.md](docs/ci-activation.md). A local pass or workflow definition alone does not establish a hosted pass or required branch protection.

## Contributing

The canonical gate is [`./scripts/check.sh`](scripts/check.sh); prerequisites and evidence limits are in [docs/development.md](docs/development.md). The project rules for contributors are in [AGENTS.md](AGENTS.md).

libfuturo is Apache-2.0; see [LICENSE](LICENSE).

Cogmaster, Genewhip, GabbaBoy, Muhtari and Nesturbator are MIT licensed. twentysixhundo and ColecoLoco are Apache-2.0, and ColecoLoco's Z80 is also zlib. Several cores carry their own third-party notices. The [`notices/`](notices) directory holds the Cogmaster and Genewhip texts only. The others stay in their upstream sources, and the Atari 2600 and ColecoVision notices install with the SDK. No BIOS or commercial ROMs are included. Console names are descriptive; there is no affiliation with or endorsement by their owners.
