# GabbaBoy CGB profile support record

`gabbaboy-cgb-v1` selects GabbaBoy v0.3.0's CGB-CPU-E software model at
source commit
[`a3f3390451f9a893aa47475f15a722ada86daaa6`](https://github.com/szTheory/gabbaboy/tree/a3f3390451f9a893aa47475f15a722ada86daaa6).
Its only configuration is `gabbaboy-cgb-default`. The profile is optional and
default-off, and coexists with the separate [`gabbaboy-dmg-v1` profile](../gabbaboy-profile.md).
It uses the existing public API without adding API, ABI, or enum changes, and
does not change the dependency pin.

## Profile and fixture scope

The phase qualification route exercises two
project-authored generated 32,768-byte ROM-only images: one native-CGB fixture
and one DMG-compatibility fixture. They have no external RAM, battery, RTC, or
copied commercial game data. The native fixture displays generated palette
colors, responds to A input, and performs a KEY1/STOP speed switch. The second
image selects DMG-compatibility mode through its cartridge header. Exact
fixture digests and independent derivation are in the
[fixture record](../../tests/fixtures/gabbaboy/README.md).

| Property | Selected contract |
|---|---|
| Content | Exactly 32,768 bytes; ROM-only; no external RAM, battery, or RTC |
| Modes | Native CGB when selected by the header, or DMG compatibility when selected by the header; unsupported modes and cartridge features are refused |
| Video | 160×144 `LF_VIDEO_RGB24`; minimum row stride 480 bytes; red, green, blue byte order |
| Color conversion | Each RGB555 channel expands independently as `(c << 3) | (c >> 2)`; no rounding |

The host owns palette presentation. The RGB24 mapping does not claim perceived
color or display accuracy.

The CGB profile remains optional and default-off. The canonical local check
also retains the existing DMG ROM-only, MBC1 and MBC5 battery-save routes, the
API 7/default-off route, and Muhtari API 8 NTSC/PAL coverage; these remain
separate compatibility behavior, not added CGB capabilities.

## Evidence scope

The selected claim is fixture-level behavior through LibFuturo's public source
and relocated installed consumers, bound to the pinned core source, generated
fixture identity and installed package artifacts. Qualification is limited to
local macOS arm64 source-built and relocated-installed consumer evidence. See
the [Phase 5 qualification record](../../.planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-05-QUALIFICATION.md)
for the exact run and identities.

This record does not claim physical hardware accuracy, perceptual color,
CGB game-save persistence, RTC behavior, machine snapshots, game-level compatibility,
browser support, another operating system or CPU, hosted qualification, or
release/tag/publication qualification.

For DMG profile and package details, see the
[GabbaBoy profile guide](../gabbaboy-profile.md).
