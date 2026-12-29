# Profiles and platforms

The default build contains only the synthetic and Nesturbator profiles. The
others are opt-in through CMake flags. The Muhtari API 8 profile IDs are
`muhtari-ntsc-v2` and `muhtari-pal-v1`.

| Profile | System | Build flag | Qualified on |
| --- | --- | --- | --- |
| `synthetic-v1` | Conformance fixture, no console | default | macOS arm64 |
| Nesturbator (experimental) | NES | default | macOS arm64 |
| Muhtari NTSC | Atari 7800 | `-DLIBFUTURO_ENABLE_MUHTARI=ON` | macOS arm64; browser route in [browser-host.md](browser-host.md) |
| Muhtari PAL | Atari 7800 | `-DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=8` | macOS arm64; browser route in [browser-host.md](browser-host.md) |
| GabbaBoy | Game Boy (DMG) | `-DLIBFUTURO_ENABLE_GABBABOY=ON` | macOS arm64 |
| [Cogmaster](cogmaster-profile.md) | Master System and Game Gear | `-DLIBFUTURO_ENABLE_COGMASTER=ON` | macOS arm64 |
| [Genewhip](genewhip-profile.md) | Genesis | `-DLIBFUTURO_ENABLE_GENEWHIP=ON` | macOS arm64 |
| [twentysixhundo](macos-wave2.md) | Atari 2600, NTSC F8 8 KiB | `-DLIBFUTURO_ENABLE_TWENTYSIXHUNDO=ON` | macOS arm64, locally only |
| [ColecoLoco](macos-wave2.md) | ColecoVision base NTSC, user-supplied firmware, no keypad | `-DLIBFUTURO_ENABLE_COLECOLOCO=ON` | macOS arm64, locally only |

Limits:

- Atari 2600 and ColecoVision are qualified locally on macOS arm64 only, not by
  hosted CI.
- Linux is not qualified for this release.
- No hardware accuracy, broad game compatibility, stable ABI, or browser or
  Linux support for the new systems (Master System, Game Gear, Genesis, Atari
  2600, ColecoVision) is claimed.
- The released browser player includes Master System and Game Gear, built from a
  newer Cogmaster pin than the profile above. That is a play route with its own
  limits, in the [Cogmaster guide](cogmaster-profile.md#in-the-player), not a
  qualification of this profile in a browser.
- Cores are trusted libraries that run in the host process.

The synthetic profile is a conformance fixture; it does not emulate console
hardware or qualify hardware accuracy. Muhtari remains disabled in the base SDK
unless a consumer opts in, and a default-off installed consumer needs no Muhtari
artifacts or link dependency. GabbaBoy also remains disabled in the base SDK
unless a consumer opts in.

Pinned versions and digests are in [core-pins.md](core-pins.md). Per-core
behavior and limits are in the [Nesturbator guide](nesturbator-profile.md), the
[Muhtari guide](muhtari-profile.md), the [GabbaBoy guide](gabbaboy-profile.md),
the [Cogmaster guide](cogmaster-profile.md), the [Genewhip
guide](genewhip-profile.md), and the [wave 2 guide](macos-wave2.md).
