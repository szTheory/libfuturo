# libfuturo

libfuturo is an open-source C interface between console emulator cores and the hosts that run them.

## FuturoPlayer

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/futuroplayer-logo-on-dark.svg">
  <img src="docs/brand/futuroplayer-logo-on-light.svg" alt="FuturoPlayer" width="320">
</picture>

FuturoPlayer plays NES and Atari 7800 games from local files, with saves and fullscreen, and the same player runs in a browser.

This is a pre-release. Only the macOS build is play-qualified; the Windows and Linux builds are launch-smoked once in CI.

### Download and first run

The current download is the [desktop-v0.1.0 pre-release](https://github.com/szTheory/libfuturo/releases/tag/desktop-v0.1.0), still named LibFuturo Desktop. The next release carries the FuturoPlayer name and icon.

macOS: download `LibFuturo-Desktop-0.1.0-arm64.dmg`. The build is ad-hoc signed and not notarized, so Gatekeeper refuses the first open. Open System Settings, go to Privacy and Security, find Security, click Open Anyway, and confirm Open.

Windows: download `LibFuturo-Desktop-0.1.0-x64.exe`. The installer is unsigned, so SmartScreen may warn. Choose More info, then Run anyway when that button is offered.

Linux: download `LibFuturo-Desktop-0.1.0-amd64.deb`. It installs the app and its AppArmor profile.

The Linux and Windows builds are launch-smoked only. Updates in 0.1.0 are manual: download a newer desktop release and install it over this one. The app performs no update check. The next release is planned to be Developer ID-signed, to use a hardened runtime, and to be notarized.

For browser play, see the [browser host guide](docs/browser-host.md).

## Build and check

From the repository root, run [`./scripts/check.sh`](scripts/check.sh). It configures and builds the selected local macOS arm64 profile, then runs the required CTest suite, including installed real-core sessions, package-boundary checks and failure controls. See [developer instructions](docs/development.md) for prerequisites, output locations, required modes and evidence limits.

To qualify the separate browser package and host, run [`./scripts/check-browser-package.sh`](scripts/check-browser-package.sh) from a clean checkout. The prerequisites are in [developer instructions](docs/development.md); the eight-scenario inventory, report location and limits are in the [browser-host guide](docs/browser-host.md#reports-and-pass-interpretation).

The C examples are [`examples/synthetic/main.c`](examples/synthetic/main.c) and [`examples/muhtari/main.c`](examples/muhtari/main.c). They use the public SDK header at [`include/libfuturo/libfuturo.h`](include/libfuturo/libfuturo.h). The synthetic profile rules, formats, ownership, errors and literal session are in [`docs/synthetic-profile.md`](docs/synthetic-profile.md).

The public C examples cover the deterministic `synthetic-v1` profile and real-core profiles: Nesturbator for NES and optional Muhtari API 7 `muhtari-ntsc-v1` plus API 8 `muhtari-ntsc-v2` and explicitly selected `muhtari-pal-v1` Atari 7800 sessions, and optional GabbaBoy `gabbaboy-dmg-v1` DMG sessions. The synthetic profile is a conformance fixture; it does not emulate console hardware or qualify hardware accuracy. Muhtari remains disabled in the base SDK unless a consumer opts in. GabbaBoy also remains disabled in the base SDK unless a consumer opts in.

The detailed [Muhtari profile guide](docs/muhtari-profile.md) records exact pins, measured scope and unsupported operations. The shared experimental source contract is in [docs/contract.md](docs/contract.md). The API is experimental. Source declarations may change; no stable binary or plugin ABI is promised.

## Profiles and limits

The default build contains only the synthetic and Nesturbator profiles; the others are opt-in through CMake flags. The full table and limits are in [docs/profiles.md](docs/profiles.md), with pinned versions and digests in [docs/core-pins.md](docs/core-pins.md).

## Claims and evidence

The selected real-core profiles and their measured public-consumer behavior are documented in the per-core guides, and the evidence and its limits are collected in [docs/claims.md](docs/claims.md). CI configuration and recorded hosted results are in [docs/ci-activation.md](docs/ci-activation.md). A local pass or workflow definition alone does not establish a hosted pass or required branch protection.

## Contributing

The canonical gate is [`./scripts/check.sh`](scripts/check.sh); prerequisites and evidence limits are in [docs/development.md](docs/development.md). The project rules for contributors are in [AGENTS.md](AGENTS.md). Maintainers with private-repository access can [enable OpenGSD planning](docs/private-planning.md); a normal public clone can build and run the verification gates as-is.

Cogmaster, Genewhip, GabbaBoy, Muhtari and Nesturbator are MIT licensed. twentysixhundo and ColecoLoco are Apache-2.0; ColecoLoco's Z80 is also under the zlib license. Several cores carry their own third-party notices. The [`notices/`](notices) directory holds the Cogmaster and Genewhip texts only. The others stay in their upstream sources, and the notices for the Atari 2600 and ColecoVision providers are installed with the SDK. No BIOS or commercial ROMs are included. Console names are descriptive; there is no affiliation with or endorsement by their owners.
