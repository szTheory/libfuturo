# Cogmaster SMS II and Game Gear profiles

LibFuturo exposes one narrowly qualified Cogmaster configuration:

- Profile: `sms-ntsc-v1`
- Configuration: `sms2-export-ntsc-fm-off`
- Machine: SMS II, export region, NTSC video, FM audio expansion disabled
- Input sampling: once at the start of each frame advance
- Time unit: one guest frame; the adapter accepts one work unit per advance
  and reports zero overshoot
- Video: 256 × 192 RGB24, with a minimum row stride of 768 bytes
- Audio: 48,000 Hz, mono, interleaved native-endian signed 16-bit samples;
  callers provide capacity for 802 samples, and a frame produces 801 or 802
- Content limit: 1 MiB plus an optional 512-byte copier header

The reported frame rate is the exact rational `1640625 / 27379` frames per
second. Output is fixed to the full 256 × 192 frame. The adapter stages video
and audio and publishes them only after the core returns the expected full
frame and valid audio. Unsupported core output is refused without exposing a
partial frame.

## Identifier names

Profile and save-format identifiers start with `sms-` and `gg-`: they name the
machine, so a later change of core does not strand stored saves. `core_id` still
reports `cogmaster`, the core that runs them. Development builds before the first
player release used `cogmaster-*` identifiers. A battery save stored in one of
those formats is refused and left unchanged.

## In the player

The browser player's release build and the desktop app built on it carry Master
System and Game Gear as one module, built by
[`scripts/build-web-cogmaster.sh`](../scripts/build-web-cogmaster.sh) from
Cogmaster v0.44.1 (`ce0bbf73fff659c30f5f651fee43f42b46245302`). The native
packages keep their own v0.31.0 pin, and the installed-package sections of this
guide describe that pin. In the player, Game Gear audio is averaged to mono and
neither system offers save states or rewind.

Saves are kept for two cartridge kinds only, and only when the core's cartridge
table recognizes the image:

| System | Kept | Not kept yet |
| --- | --- | --- |
| Master System | 32 KiB battery RAM | 8 KiB battery RAM, the more common size |
| Game Gear | 128-byte EEPROM | battery RAM of any size |

For a cartridge whose save is not kept, the player says the game does not save
your progress. A save made inside such a game is lost when you leave it. An
image the table does not know, such as a modified or homebrew one, keeps no
save either.

## Input mapping

The public button mask is `0x0003F3F3`. Bits 0 and 1 are P1 buttons 1 and 2;
bits 4 through 7 are P1 up, down, left, and right. P2 uses the same layout in
bits 8, 9, and 12 through 15. Bit 17 is the console Pause input. Bit 16 is the
console Reset input: a transition from released to pressed issues one Cogmaster
soft reset. Holding Reset across frame advances does not issue another reset;
release it before the next reset edge. Other bits are rejected as
`LF_INVALID_ARGUMENT`.

## Refusals and bounds

An unknown profile identifier is an invalid argument. An unrecognized
configuration, unavailable pinned runtime tuple, or unsupported loaded video
mode returns `LF_UNSUPPORTED`. Content larger than the profile limit and an
advance requesting more than one frame return `LF_LIMIT_EXCEEDED`. Invalid
structure sizes, input bits, pointers, and strides return
`LF_INVALID_ARGUMENT`; insufficient video or audio capacity returns
`LF_BUFFER_TOO_SMALL`; allocator failure returns `LF_RESOURCE_EXHAUSTED`.
Runtime failures during an advance restore the core to its saved pre-advance
state. Output buffers are written only after the complete frame and audio pass
validation.

## Installed identity

The enabled macOS arm64 build verifies the Cogmaster v0.31.0 release archive
and the extracted `lib/libcogmaster.a` derivative. The enabled install places
the archive under `CMAKE_INSTALL_LIBDIR`, the LibFuturo receipt under
`CMAKE_INSTALL_DATADIR/libfuturo/cogmaster/`, and the verbatim license and
third-party notices under
`CMAKE_INSTALL_DATADIR/licenses/cogmaster/`. With the default GNU install
directories these are `lib/libcogmaster.a`,
`share/libfuturo/cogmaster/v0.31.0.json`, and `share/licenses/cogmaster/`.
When the install directories are overridden with relative paths, the installed
receipt records the configured library path and the package checks those same
colocated paths. Package configuration checks the colocated digests and the
runtime tuple before exposing the imported
`cogmaster::cogmaster` target. A changed, missing, escaping, or foreign archive
is rejected during configure. Disabled installs remain independent of
Cogmaster. The archive, receipt, notices, and runtime tuple contribute to the
LibFuturo build identity when the profile is enabled.

Each Cogmaster configure re-extracts the archive after verifying its pinned
SHA-256, so a modified extracted header is replaced before it can be reused by
a later configure.

The receipt records the pinned tag and commit, upstream archive digest, local
archive derivative digest, observed runtime tuple, and notice digests. These
identify package inputs; they do not establish compatibility or behavior for
commercial software.

## Generated SMS battery fixture

`tests/installed-consumer/fixtures/cogmaster-v0.22.0-battery.sms` is the
65,536-byte test ROM generated from the Cogmaster v0.22.0 tag. The upstream
[`battery.asm`](https://github.com/szTheory/cogmaster/blob/v0.22.0/tests/roms/src/battery.asm)
uses the shared
[`battery.link`](https://github.com/szTheory/cogmaster/blob/v0.22.0/tests/roms/src/battery.link),
[`header.inc`](https://github.com/szTheory/cogmaster/blob/v0.22.0/tests/roms/src/header.inc),
and
[`mailbox.inc`](https://github.com/szTheory/cogmaster/blob/v0.22.0/tests/roms/src/mailbox.inc).
Cogmaster's [`ASSET_POLICY.md`](https://github.com/szTheory/cogmaster/blob/v0.22.0/ASSET_POLICY.md)
allows generated fixtures from its MIT sources. The existing verbatim MIT
grant and copyright attribution are retained at
[`notices/cogmaster/LICENSE`](../notices/cogmaster/LICENSE).
The direct and public tests link Cogmaster's `cogmaster-library-macos-arm64.zip`
release asset from v0.31.0 (148,558 bytes, SHA-256
`e9436231adbc9e03a2e1b26e44e012fc4686e566b001227d7514c0658074afcc`), whose
static library SHA-256 is
`f79dbe9df15b0e9dc6366f4297177e2e46a435379185da39d9e9a2aefad76822`; the
runtime tuple is library 0.31.0, API 19, ABI 1, behavior 22, and state 19.
The tracked fixture files remain the ones generated from v0.22.0.
The pinned inputs are recorded in
[`CorePins.cmake`](../cmake/CorePins.cmake) and the
[`v0.31.0 identity receipt`](receipts/cogmaster-v0.31.0.json).

## Game Gear profile

The second qualified configuration is `gg-ntsc-v1`, with default
configuration `gg-export-ntsc-native-fm-off`. It selects the export NTSC Game
Gear mode with native FM disabled. The public image is RGB24 at 160 × 144,
cropped from field coordinates (48, 24) in a 256 × 192 field. Input is sampled
at the start of each one-frame advance. Its public mask is `0x000200F3`: bits
0 and 1 are P1 buttons 1 and 2, bits 4 through 7 are P1 up, down, left and
right, and bit 17 is logical Start. Player 2 and other bits are unsupported.
The adapter maps the six P1 controls through Cogmaster's native port 1 mapping.
Audio is 48,000 Hz, native-endian signed 16-bit interleaved stereo. The caller
provides capacity for 802 stereo frames (1,604 scalar values); a completed
frame produces 801 stereo frames (1,602 scalar values). Other core mode or
timing tuples are refused.

The source and installed consumer checks use the generated 16,384-byte Game
Gear fixture and checked-in video, PCM, and Start observations. The oracle
controls mutate expected observations and confirm those mismatches are
rejected. The fixture ROM SHA-256 is
`7356da171996c9eead717a4b8e77ee51499e8c64780ba42bbf7cc8e1538c03b1`. It is
test-only and is staged beside the consumers rather than installed in the
SDK.

## Qualified SMS battery media

For the classified Sega battery board in the SMS II profile, the public media
identity is `sms-sega-sram-v1` and its exact extent is 32,768 bytes.
The adapter exposes it only when both the pinned core's probe and live battery
report identify the supported board and exact extent. An unclassified image
and unsupported persistence geometry return `LF_UNSUPPORTED` for media copy
and import. A short copy destination returns `LF_BUFFER_TOO_SMALL`; wrong
identity returns `LF_UNSUPPORTED`; an incorrect extent or import after the
first positive guest advance returns `LF_INVALID_ARGUMENT`.

`lf_copy_media` makes an independent copy into caller-owned storage. Its
`guest_generation` reports profile-defined guest media changes; it is not a
host save revision or durability acknowledgment. `lf_import_media` borrows the
source only for the call, is allowed after load and before positive guest
work, and does not count as a guest write. Serialize calls on an instance.
The host owns save-file replacement, staging, verification, and its own
durability decisions; these in-memory API calls do not promise filesystem or
power-loss durability.

The public contract test covers the supported fixture and an unclassified
image. The separate-process consumer exercises import, continued guest writes,
and recovery after a deliberately failed 97-byte staged replacement. That
test demonstrates preservation of the prior complete 32 KiB file and a later
fresh-process recovery on the tested macOS arm64 build; it does not extend the
API's durability guarantees.

The fixture was reproduced with the WLA-DX v10.7 source tarball from
[`https://github.com/vhelin/wla-dx/archive/refs/tags/v10.7.tar.gz`](https://github.com/vhelin/wla-dx/archive/refs/tags/v10.7.tar.gz),
whose SHA-256 is
`38296a96bc20be873d17e0e88be0c5b20a15ef2ec4da5279600e56af30ad925a`.
WLA-DX is only a fixture build tool; its source and executables remain in
disposable storage and are not SDK or routine CI dependencies. From the pinned
Cogmaster tree's `tests/roms/src` directory, the SMS image was assembled with
`wla-z80 -q -o battery.o battery.asm` and linked with
`wlalink -r battery.link battery.sms`.

The resulting image is exactly 65,536 bytes, SHA-256
`bebe7dd486c9e0f4c903d0f2b83ddba312b5bf8c1ef1d199d372e50f4845c7fb`, and
SHA-1 `d9f9fbc463a136cdd5349da772abd0b4347787cb`. The direct-core test checks
those hashes, Sega board classification, known supported 32,768-byte SRAM,
mailbox test 1's `0 -> 1` fresh and `1 -> 2` imported results, and exact
`A5 5A counter` SRAM bytes with an all-`FF` tail. Its control ROM reuses the
local SMS emitter but adds original Sega mapper evidence without database
identity; the pinned core reports a Sega board and unknown persistence with
zero persistent extent. The public consumer separately verifies the exposed
copy/import contract and fresh-process durable replacement behavior.

On the local macOS arm64 build, the five focused Cogmaster checks passed:
direct battery reference, public media contract, five-process save journey,
and the existing SMS and Game Gear source regressions. The process journey
used five unique PIDs. The producer and no-import control both ended at the
fresh `A5 5A 01` SHA-256
`186d4e3613e945c5f5deee3527453b0e3e353c3d8e3feac6f951df6995c87d55`; the
importer, failed writer, and recovery ended at `A5 5A 02` SHA-256
`ca98386287220b46a6a070a12e823a2a2619825f301758d4aea17f87e980f095`.
The injected writer wrote and checked a 97-byte staged prefix, failed before
rename, removed its staging file, and left the previous full 32,768-byte
record byte-identical for the recovery process. Combined child runtime was
about 22.1 ms; the final five-case focused CTest run took 0.17 seconds. The
runner removes and verifies removal of its unique scratch directory.

## Qualified Game Gear EEPROM media

For Game Gear, the adapter exposes persistent media only when the pinned
Cogmaster classifier confirms a Sega EEPROM with supported battery geometry
and an exact 128-byte live extent. The stable public identity is
`gg-sega-eeprom-v1`. Unclassified cartridges, other boards,
unsupported geometry, and unexpected extents return `LF_UNSUPPORTED` for
media copy or import. The profile-level media capability query remains
available before load. `lf_profile.media_extent_bytes` is always zero for this
profile; a successful loaded-cartridge `lf_copy_media` reports the classified
128-byte extent in `lf_media_info.extent_bytes`. This route does not change the
SMS identity or its 32,768-byte SRAM extent.

The original fixture is checked in at
`tests/installed-consumer/fixtures/cogmaster-v0.22.0-eeprom.gg`. It is the
65,536-byte generated ROM from the Cogmaster v0.22.0 tag, built from
[`eeprom.asm`](https://github.com/szTheory/cogmaster/blob/v0.22.0/tests/roms/src/eeprom.asm),
[`eeprom.link`](https://github.com/szTheory/cogmaster/blob/v0.22.0/tests/roms/src/eeprom.link),
`header.inc`, and `mailbox.inc`. The upstream
[`ASSET_POLICY.md`](https://github.com/szTheory/cogmaster/blob/v0.22.0/ASSET_POLICY.md)
allows generated fixtures from its MIT sources. The existing verbatim MIT
grant and attribution are in
[`notices/cogmaster/LICENSE`](../notices/cogmaster/LICENSE). The fixture's
SHA-256 is
`1f7ed7d1dd4fada1ebf461d3b21a73088036d0a35305f7d20f701c8c7ca85b9a` and its
SHA-1 is `0170c40f75d8ed3f3bbc9547fa2d9e89192fc3f0`.

It was reproduced with the WLA-DX v10.7 source tarball from
[`https://github.com/vhelin/wla-dx/archive/refs/tags/v10.7.tar.gz`](https://github.com/vhelin/wla-dx/archive/refs/tags/v10.7.tar.gz),
SHA-256
`38296a96bc20be873d17e0e88be0c5b20a15ef2ec4da5279600e56af30ad925a`.
The temporary assembler is only a fixture build tool and is not a routine
test or SDK dependency. From the pinned Cogmaster tree's `tests/roms/src`
directory, the original EEPROM image was assembled with
`wla-z80 -q -o eeprom.o eeprom.asm` and linked with
`wlalink -r eeprom.link eeprom.gg`. The checked-in output size and both
digests above pin the resulting bytes.

The public consumer checks exact 128-byte media copy and import, wrong
identity, short and long spans, untouched output buffers, unchanged generation
on refusal, and refusal of imports after guest work. Over three fields the
guest produces fresh EEPROM bytes beginning `34 12 01 00`; importing those
exact bytes before guest work continues at `34 12 02 00`. The remaining 124
bytes stay `FF`. Its built-in EWDS control attempts a later write and confirms
the saved word remains unchanged. The windowless host test imports the same
record into a fresh session and observes the next guest value.

## Qualification boundary

The local Cogmaster proofs use generated fixtures and synthetic test inputs.
SMS II verifies deterministic video and PCM observations, pad and Pause
input, rising-edge Reset behavior, output bounds, and selected refusal paths.
Game Gear verifies its crop, interleaved stereo PCM, six P1 controls, Start,
and classified native EEPROM. The classified SMS battery fixture verifies the
media-copy/import contract and a separate-process failed-replacement recovery
case. Each public consumer path
runs from the relocated installed package while the checkout and source build
are denied. Package mutation controls reject missing and altered installed
artifacts and foreign targets.

This is a windowless macOS arm64 profile qualification. It is not a claim of
general SMS or Game Gear compatibility, commercial game coverage, ROM or BIOS
distribution, performance, crash containment, or native-player acceptance.
Phase 23's hosted run covered its then-current source. Phase 24 and 25 local
checks are registered in the canonical `./scripts/check.sh` route; hosted and
native acceptance remain pending the existing Phase 28 milestone gate.

## Local verification record

The source qualification measured rollback capture over 64 frames: 293,576
bytes of native scratch storage and about 0.632 ms added per frame, or 3.79% of
the 16.69 ms frame interval. This plan's focused run configured a disposable
macOS arm64 build with Muhtari, GabbaBoy, and Cogmaster enabled. The relocated
install and consumer completed in 4 seconds; its final CTest run reported 4.39
seconds. It ran both installed public tests and 22 package mutation and denial
controls.

The Phase 24 targeted run passed its nine SMS and workflow cases (17.04 seconds
total). Phase 25 configured the disposable macOS arm64 build with Muhtari,
GabbaBoy, and Cogmaster enabled. Its nine source-side SMS, Game Gear, and
battery checks passed. The moved-package run passed all five installed
consumer cases from the relocated SDK, verified both new journey markers, and
completed all 22 package denial and mutation controls. The enabled build's
required test, target, and route-result manifests were compared with the
canonical inventories in `scripts/check.sh`. The final focused results,
workflow-contract checks, syntax/hash checks, and cleanup are recorded with
this plan's execution evidence. The canonical `./scripts/check.sh` route was
not run locally because it launches native windows; no hosted or native
acceptance run was started in this plan.
