# libfuturo

libfuturo is an experimental C interface for integrating console emulator cores
with hosts. Its public C examples cover the deterministic `synthetic-v1`
profile and real-core profiles: Nesturbator for NES and optional Muhtari API 7
`muhtari-ntsc-v1` plus API 8 `muhtari-ntsc-v2` and explicitly selected
`muhtari-pal-v1` Atari 7800 sessions, and optional GabbaBoy
`gabbaboy-dmg-v1` DMG sessions. The synthetic profile is a conformance
fixture; it does not emulate console hardware or qualify hardware accuracy.
Muhtari remains disabled in the base SDK unless a consumer opts in. GabbaBoy
also remains disabled in the base SDK unless a consumer opts in.

## Profiles and platforms

The default build contains only the synthetic and Nesturbator profiles. The
others are opt-in through CMake flags.

| Profile | System | Build flag | Qualified on |
| --- | --- | --- | --- |
| `synthetic-v1` | Conformance fixture, no console | default | macOS arm64 |
| Nesturbator (experimental) | NES | default | macOS arm64 |
| Muhtari NTSC | Atari 7800 | `-DLIBFUTURO_ENABLE_MUHTARI=ON` | macOS arm64; browser route described below |
| Muhtari PAL | Atari 7800 | `-DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=8` | macOS arm64; browser route described below |
| GabbaBoy | Game Boy (DMG) | `-DLIBFUTURO_ENABLE_GABBABOY=ON` | macOS arm64 |
| [Cogmaster](docs/cogmaster-profile.md) | Master System and Game Gear | `-DLIBFUTURO_ENABLE_COGMASTER=ON` | macOS arm64 |
| [Genewhip](docs/genewhip-profile.md) | Genesis | `-DLIBFUTURO_ENABLE_GENEWHIP=ON` | macOS arm64 |
| [twentysixhundo](docs/macos-wave2.md) | Atari 2600, NTSC F8 8 KiB | `-DLIBFUTURO_ENABLE_TWENTYSIXHUNDO=ON` | macOS arm64, locally only |
| [ColecoLoco](docs/macos-wave2.md) | ColecoVision base NTSC, user-supplied firmware, no keypad | `-DLIBFUTURO_ENABLE_COLECOLOCO=ON` | macOS arm64, locally only |

Limits:

- Atari 2600 and ColecoVision are qualified locally on macOS arm64 only, not by
  hosted CI.
- Linux is not qualified for this release.
- No hardware accuracy, broad game compatibility, stable ABI, or browser or
  Linux support for the new systems (Master System, Game Gear, Genesis, Atari
  2600, ColecoVision) is claimed.
- Cores are trusted libraries that run in the host process.

Build from a git clone: a source archive reports its revision as `unversioned`.
Do not recurse submodules, because the `.planning` pointer is private.

## Core versions

| Core | Version | Source commit | Archive or tarball SHA-256 | Status |
|---|---|---|---|---|
| Cogmaster | `v0.31.0` | `4c744bd956cce682c0b96d853e50c04f3868eec6` | `e9436231adbc9e03a2e1b26e44e012fc4686e566b001227d7514c0658074afcc` | Current |
| Genewhip | `v0.6.0` (pre-release) | `c21102c7f8283e53cc4b035b0763aaeb9fcbfb8e` | `af19c54cb941db0f5aceba4b1793c45a59853e2f2f1ed10edb3991e2e5f60ea5` | Current |
| GabbaBoy | `v0.5.0` | `c2a32389046334deaa2b3004b0bf1e2268777510` | `6a66861e0acb5f06f27930922da12b23a36853ee5f0ed1643921507e88794fc8` | Current |
| Muhtari, API 8 | `v0.18.1` | `a051a3b3e3da1464c92d1e8084465411cb1f228d` | `2a33e06aacfc592ca481a32863ee105b2c044cd18ea51b5e55af7a4b8aa13079` | Current |
| Muhtari, API 7 | `v0.10.0` | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | `379f5948cd2029ed489fdd075d84b7675df61d2bf69c102e6c4bea722247d812` | Held: no newer release offers API 7 |
| Nesturbator, experimental package | `v0.1.33` | `08333b81439d586cb9ca24863fcd955123831d1f` | `cca9cef4a904ffeef43a6558dff3fa4ecd5704fa91ca0f150bef91f1dff6dfb3` | Current |
| Nesturbator, source route | `v0.1.12` | `2338608ab184f040620a30d17756f5e06a42d4e3` | `1f91c2f0d65ef9f30ebef0bea4669035dc7e9908678f4c6e7a5ae2866b79a70d` | Held: the qualified battery snapshot route is tied to this build |
| twentysixhundo | `v0.8.0-preview.1` | `e7e0a34e666864ff7b904fda1752562ba1dacd98` | `8c079be0396262e68b35923670d83af060a110e4b0032fc7810bbdd46fce3468` | Unchanged in 0.4.0 |
| ColecoLoco | `v0.6.0-preview.1` | `4b836b4029601d013a03caefb1a65b8e88407781` | `0af008ab26e773f028960791887dadee66127df1af2cfabe912231f33a567101` | Unchanged in 0.4.0 |

The SHA-256 is of the pinned release archive for Cogmaster, Genewhip and the
Nesturbator package, and of the source tarball for the others. GitHub does not
promise stable bytes for generated source tarballs.

Details and holds: [`docs/core-pins.md`](docs/core-pins.md).

## Try the local consumer

From the repository root, run [`./scripts/check.sh`](scripts/check.sh). It
configures and builds the selected local macOS arm64 profile, then executes the
required CTest suite, including installed real-core sessions, package-boundary
checks, and failure controls.
See [developer instructions](docs/development.md) for prerequisites, output
locations, required modes, and evidence limits.

To qualify the separate browser package and host, run
[`./scripts/check-browser-package.sh`](scripts/check-browser-package.sh) from a
clean checkout. The exact prerequisites, seven scenarios, report location and
limits are in the [browser-host guide](docs/browser-host.md).

The C examples are [`examples/synthetic/main.c`](examples/synthetic/main.c)
and [`examples/muhtari/main.c`](examples/muhtari/main.c). They use the public SDK header at
[`include/libfuturo/libfuturo.h`](include/libfuturo/libfuturo.h). The synthetic
profile rules, formats, ownership, errors, and literal session are in
[`docs/synthetic-profile.md`](docs/synthetic-profile.md).

## Compatibility and evidence

Maintainers with private-repository access can [enable OpenGSD planning](docs/private-planning.md). A normal public clone can build and run the verification gates as-is.

The API is experimental. Source declarations may change; no stable binary or
plugin ABI is promised. `synthetic-v1` defines its own behavior and in-memory
media identity; it does not establish compatibility with real cores, durable
save formats, or machine snapshots.

The selected real-core profiles, limits, and measured public-consumer behavior
are in [`docs/nesturbator-profile.md`](docs/nesturbator-profile.md) and
[`docs/muhtari-profile.md`](docs/muhtari-profile.md). The shared experimental
source contract is in [`docs/contract.md`](docs/contract.md). The
[`seam and fixture provenance record`](docs/nesturbator-seams.md) names the
exact source pin and project-authored generated-cartridge recipe. The real
consumer loads that NROM, samples input, advances complete frames, and checks
literal RGB24 and silent PCM output through the public C boundary. Its failure
modes test refused loads, bounded output, and the terminal JAM state.

The Muhtari consumers load project-authored diagnostics and verify selected
NTSC and PAL profiles, raw INDEX8 output, PCM, cadence, refused-load
continuation and profile-specific limits. The detailed
[Muhtari profile guide](docs/muhtari-profile.md) records exact pins, measured
scope and unsupported operations. The public
[`muhtari_host` example](examples/muhtari/main.c) uses the same declared profile
metadata and host-owned buffers. It does not apply a palette or claim battery
recovery.

The optional [GabbaBoy DMG profile guide](docs/gabbaboy-profile.md) records the
exact v0.5.0 source pin, generated ROM provenance, frame/input behavior,
indexed shade output and interleaved stereo limits. Its source and relocated
installed consumers check the same independent fixture oracle. The selected
route is local macOS arm64 only; it does not claim CGB, hardware accuracy,
battery persistence, snapshots, or broad retail-game compatibility.

The local route also verifies game-save restoration across fresh processes,
recovery from a controlled pre-rename write failure, and the same journey from
a relocated SDK/core installation. This does not establish OS-crash or
power-loss durability. The Muhtari base-package check also proves that a
default-off installed consumer needs no Muhtari artifacts or link dependency.
No other target or hardware accuracy is qualified.

The native and Linux browser GitHub Actions workflows are configured for pull
requests, pushes to `main`, manual dispatch, and merge-queue checks. See
[CI activation](docs/ci-activation.md) for workflow details and the recorded
hosted results. A local pass or workflow definition alone does not establish a
hosted pass or required branch protection.

## Third-party cores

Cogmaster, Genewhip, GabbaBoy, Muhtari and Nesturbator are MIT licensed.
twentysixhundo and ColecoLoco are Apache-2.0; ColecoLoco's Z80 is also under the
zlib license. Several cores carry their own third-party notices. The
[`notices/`](notices) directory holds the Cogmaster and Genewhip texts only. The
others stay in their upstream sources, and the notices for the Atari 2600 and
ColecoVision providers are installed with the SDK. No BIOS or commercial ROMs
are included. Console names are descriptive; there is no affiliation with or
endorsement by their owners.
