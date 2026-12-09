# GabbaBoy CGB profile support record

`gabbaboy-cgb-v1` selects GabbaBoy v0.3.0's CGB-CPU-E software model at
source commit
[`a3f3390451f9a893aa47475f15a722ada86daaa6`](https://github.com/szTheory/gabbaboy/tree/a3f3390451f9a893aa47475f15a722ada86daaa6).
Its only configuration is `gabbaboy-cgb-default`. The profile is optional and
default-off, and coexists with the separate [`gabbaboy-dmg-v1` profile](../gabbaboy-profile.md).
It uses the existing public API without adding API, ABI, or enum changes, and
does not change the dependency pin.

## Profile and fixture scope

The CGB profile reports API revision 1 and behavior revision 3. It exercises
project-authored generated 32,768-byte fixtures for native-CGB ROM-only
graphics/input, DMG-compatibility ROM-only playback, native-CGB MBC5 battery
media, and the selected native-CGB MBC1 battery media. ROM-only fixtures have
no external RAM, battery, or RTC. The native graphics fixture displays
generated palette colors, responds to A input, and performs a KEY1/STOP speed
switch. Exact fixture digests, source/checker/oracle hashes, and independent
derivation are in the [fixture record](../../tests/fixtures/gabbaboy/README.md).

The native-CGB fixture and DMG-compatibility fixture are playback checks; the
battery-backed native-CGB fixtures exercise this profile's selected save
topologies.

| Property | Selected contract |
|---|---|
| Content | ROM-only fixtures are exactly 32,768 bytes with no external RAM, battery, or RTC; selected battery fixtures use the exact native-CGB MBC5 and MBC1 topologies below |
| Modes | Native CGB when selected by the header, or DMG compatibility when selected by the header; unsupported modes and cartridge features are refused |
| Video | 160×144 `LF_VIDEO_RGB24`; minimum row stride 480 bytes; red, green, blue byte order |
| Color conversion | Each RGB555 channel expands independently as `(c << 3) | (c >> 2)`; no rounding |
| Battery media | Native CGB MBC5 `$80/$1B/$00/$02` uses identity `gabbaboy-cgb-mbc5-battery-v1`; native CGB MBC1 `$80/$03/$00/$02` uses identity `gabbaboy-cgb-mbc1-battery-v1`; each selects 8,192 bytes |

The host owns palette presentation. The RGB24 mapping does not claim perceived
color or display accuracy.

## Native CGB MBC5 battery persistence

Only a native CGB cartridge with `$143=$80`, `$147=$1B`, `$148=$00`, and
`$149=$02` is selected. This is a 32 KiB ROM with exactly 8 KiB of
battery-backed RAM. The media identity `gabbaboy-cgb-mbc5-battery-v1` is
separate from the DMG MBC5 identity. The profile's `media_extent_bytes` remains
zero; the loaded cartridge selects its 8,192-byte caller-owned media span.

The host owns the complete save record, filesystem writes, and durable
acknowledgment. It validates the complete host record before import and restores
the media in a fresh process before the first positive advance. Guest media generation, host record revision, and durable acknowledgment are separate values.
A changed import advances guest generation once; an identical import
does not. The tested recovery boundary is an orderly replacement failure at
the pre-rename step followed by a fresh-process restore. This is not a public save
format or a crash/power-loss durability guarantee.

## Native CGB MBC1 battery persistence

Only a native CGB image with `$143=$80`, `$147=$03`, `$148=$00`, and
`$149=$02` is selected. This is a 32 KiB MBC1 ROM with exactly 8 KiB of
battery-backed RAM, no RTC, and no rumble. The identity
`gabbaboy-cgb-mbc1-battery-v1` is distinct from both DMG MBC1 and CGB MBC5.
The profile-level `media_extent_bytes` remains zero; the loaded cartridge
selects the 8,192-byte span. Other MBC1 banks, geometries, and feature
combinations are outside this selection.

The consumer owns the complete save record, record validation, filesystem
operations, and durable acknowledgment. It validates the full record before
import, copies the full media span into the fresh process, and imports before
the first positive guest advance. Guest media generation, host record revision,
and durable acknowledgment remain separate values. The controlled recovery
case fails replacement at the pre-rename step, preserves the previous envelope
and acknowledgment byte-for-byte, cleans the failed writer's staging file,
then restores the prior record in a fresh process before continuing. This tests
orderly recovery from that failure point; it does not promise power-loss or
crash durability.

The fixture is generated and not checked in. Its exact 32,768 bytes have SHA-256
`650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2`; the
independent oracle expects byte zero at literal progress checkpoints and
`$FF` at every other offset in the 8,192-byte span. The fixture record includes
the builder, checker, oracle, license provenance, and staged artifact hashes.

Qualification covers generated software fixtures through public source and
relocated installed consumers on local macOS arm64 with pinned GabbaBoy v0.3.0.
The [Phase 7 qualification record](../../.planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-QUALIFICATION.md)
contains the final MBC1 route outcome, tested identities, artifacts, and
timings. Phase 7 passed for the selected generated fixture: the canonical
source/installed route accepted 103/103 required results, and the sequential
API 8 compatibility route passed its source and installed checks on the same
source identity. This qualification remains limited to local macOS arm64 and
the exact generated fixture. Phase 6 qualification passed for its earlier CGB
MBC5 scope;
the [Phase 6 record](../../.planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md)
contains the exact tested identities and result. The [Phase 5 record](../../.planning/workstreams/gabbaboy/milestones/v1.4-phases/05-cgb-profile-current-baseline-requalification/05-06-QUALIFICATION.md)
is historical playback evidence and does not qualify battery persistence.

The CGB profile remains optional and default-off. The canonical local check
also retains the existing DMG ROM-only, MBC1 and MBC5 battery-save routes, the
API 7/default-off route, and Muhtari API 8 NTSC/PAL coverage; these remain
independently checked compatibility routes. The CGB support claims remain
limited to the tuples documented here.

## Evidence scope

The selected claims are fixture-level behavior through LibFuturo's public
source and relocated installed consumers, bound to the pinned core source,
generated fixture identity and installed package artifacts. Qualification is
limited to local macOS arm64 source-built and relocated-installed consumer
evidence. Phase 5 remains the historical CGB playback baseline. Phase 6's
current-source MBC5 battery evidence is recorded in the
[Phase 6 qualification record](../../.planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md).

This record does not claim physical hardware accuracy, perceptual color,
other mapper or bank geometries, compatibility-mode battery, RTC or rumble
behavior, machine snapshots, crash/power-loss durability, cross-process
locking, retail-game compatibility, browser support, another operating system
or CPU, hosted qualification, Playstead qualification, or release/tag/publication
qualification.

For DMG profile and package details, see the
[GabbaBoy profile guide](../gabbaboy-profile.md).
