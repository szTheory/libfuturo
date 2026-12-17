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
| Muhtari NTSC | Atari 7800 | `-DLIBFUTURO_ENABLE_MUHTARI=ON` | macOS arm64; see the [browser-host guide](docs/browser-host.md) for the browser route |
| Muhtari PAL | Atari 7800 | `-DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=8` | macOS arm64; see the [browser-host guide](docs/browser-host.md) for the browser route |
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
exact v0.3.0 source pin, generated ROM provenance, frame/input behavior,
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
