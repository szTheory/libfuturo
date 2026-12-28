# GabbaBoy DMG profile

This guide is specific to the DMG-CPU-B profile. The separately selected
`gb-cgb-v1` CGB-CPU-E profile and its evidence limits are recorded in the
[CGB support record](support/gabbaboy-cgb-v1.md).

## Identifier names

Profile, configuration and save-format identifiers start with `gb-`: they name
the machine, so a later change of core does not strand stored saves. `core_id`
still reports `gabbaboy`, the core that runs them. Development builds before the
first player release used `gabbaboy-*` identifiers, and nothing reads those any
more:

- A browser or desktop battery save in a `gabbaboy-*` format is refused and left
  unchanged, and saving stays off for that game until the player deletes it.
- Browser and desktop save states made under the old identifiers are still
  listed for their game, marked as incompatible, and cannot be restored. They
  keep their slots until the player replaces or deletes them.
- The native macOS player names a battery file from the profile and
  configuration, so it starts such a game without the earlier file and leaves
  that file on disk.

## In the player

The browser player's release build and the desktop app built on it carry Game
Boy and Game Boy Color as one module, built by
[`scripts/build-web-gabbaboy.sh`](../scripts/build-web-gabbaboy.sh) from GabbaBoy
v0.7.1 (`8125c53e39102f98e68c29974dbc8e8fb6bebae6`). The native and hosted
packages keep their own v0.5.0 pin, and the limits in the rest of this guide
describe those, not the player.

The player opens `.gb` and `.gbc`. A cartridge whose header byte `$143` is `$C0`
runs as Game Boy Color under either name. Cartridge types, from header byte
`$147`:

| Types | In the player |
|---|---|
| `$00`, `$01`, `$02`, `$05`, `$11`, `$12`, `$19`, `$1A` | Play; nothing to save |
| `$03`, `$06`, `$0F`, `$10`, `$13`, `$1B` | Play, with a battery save of up to 32 KiB of RAM, plus the clock where there is one |
| Anything else, or 64 or 128 KiB of battery RAM | Refused. MBC6, MBC7 and rumble cartridges are among them |

Save states and rewind are offered only for cartridges without a battery.

[`scripts/check-gb-module.mjs`](../scripts/check-gb-module.mjs) and
[`tests/web-module/gb.test.mjs`](../tests/web-module/gb.test.mjs) check the built
module with project-authored cartridges.
[`scripts/check-gb-electron.mjs`](../scripts/check-gb-electron.mjs) does the same
in Electron; it opens windows and is run by hand.

## Separate CGB-CPU-E profile

`gb-cgb-v1` selects the pinned GabbaBoy v0.5.0 CGB-CPU-E software model
at source commit
[`c2a32389046334deaa2b3004b0bf1e2268777510`](https://github.com/szTheory/gabbaboy/tree/c2a32389046334deaa2b3004b0bf1e2268777510).
Its sole configuration is `gb-cgb-default`. The profile remains
optional and default-off; the ROM header selects native CGB or DMG-compatibility
mode without a host mode switch.

The selected checks use project-authored generated native-CGB and
DMG-compatibility fixtures. Video is 160×144 `LF_VIDEO_RGB24`, with
red/green/blue byte order. Each RGB555 channel expands independently as
`(c << 3) | (c >> 2)`. Evidence is limited to public source-built and relocated
installed consumers on local macOS arm64; see the
[CGB support record](support/gabbaboy-cgb-v1.md) for the exact qualification.

The profile reports API revision 1 and behavior revision 3. Its battery-backed
behavior covers two exact tuples: native CGB MBC5 `$80/$1B/$00/$02` and native CGB MBC1 `$80/$03/$00/$02`, each with a 32 KiB ROM and exactly 8 KiB of RAM. Their media
identities are `gb-cgb-mbc5-battery-v1` and
`gb-cgb-mbc1-battery-v1`; the profile-level media extent remains zero
because the loaded cartridge selects the span. The Phase 7 CGB MBC1 qualification record contains the result and exact tested identities:
[CGB MBC1 qualification record](support/gabbaboy-cgb-qualification.md#phase-7-cgb-mbc1-persistence).
See the [CGB support record](support/gabbaboy-cgb-v1.md) for host ownership,
restore ordering, recovery limits, and the full compatibility boundary.

This profile does not claim other mapper or bank geometries, compatibility-mode
battery, RTC or rumble behavior, machine snapshots, crash/power-loss durability,
cross-process locking, game-level compatibility, physical hardware or
perceptual accuracy, browser support, another platform, hosted qualification,
or release qualification. It adds no public API, ABI, or enum change and does
not change the pinned dependency.

`gb-dmg-v1` is an optional, default-off native profile built from
GabbaBoy v0.5.0 source commit
`c2a32389046334deaa2b3004b0bf1e2268777510`. It selects only the upstream
DMG-CPU-B software model. `gb-dmg-default` is its sole configuration.
The public source consumer and relocated installed-consumer route both use the
same generated ROM and literal output oracle. Current qualification is local
macOS arm64 only.

## Build and install the opt-in profile

The base package leaves GabbaBoy off. For a local installed package, configure
with the explicit option below. CMake acquires only the pinned public source
commit shown above and rejects a local source override. The optional upstream
player and its SDL dependency are disabled. The install prefix keeps the
package self-contained under this checkout:

```sh
cmake -S . -B build-gabbaboy \\
  -DBUILD_TESTING=OFF \\
  -DLIBFUTURO_ENABLE_GABBABOY=ON \\
  -DCMAKE_INSTALL_PREFIX="$PWD/install-gabbaboy"
cmake --build build-gabbaboy --parallel 2
cmake --install build-gabbaboy
```

An external CMake consumer can use the resulting prefix with:

```cmake
find_package(libfuturo CONFIG REQUIRED)
target_link_libraries(my_host PRIVATE libfuturo::libfuturo)
```

Pass `-DCMAKE_PREFIX_PATH="$PWD/install-gabbaboy"` when configuring that
consumer. Query `gb-dmg-v1` with `gb-dmg-default`; the installed
package reports the selected version and full source commit. The install
contains the static core, public header, CMake package files, upstream `LICENSE`
and `THIRD_PARTY_NOTICES.md` under `share/licenses/gabbaboy/`. It excludes the
upstream runner and demo fixtures. This is an SDK package, not a user-facing
macOS app bundle.

The enabled CMake package places the pinned static core, its public header,
version/source metadata, and the upstream MIT and third-party notices beside
LibFuturo's package. It omits GabbaBoy's runner and demo fixtures. The normal
default-off package does not acquire or install GabbaBoy.

The profile's `api_revision` and `behavior_revision` are LibFuturo adapter
declaration revisions, not GabbaBoy ABI or revision values. The MBC5 media
addition advances the DMG behavior revision from 2 to 3; the optional DMG MBC1
snapshot route below advances it from 3 to 4. API revision 1, public struct
layouts, enums, and function signatures remain unchanged. The separately
selected CGB profile remains at behavior revision 3.
GabbaBoy has no stable binary ABI or runtime version-query API. The LibFuturo
build identity therefore binds the full upstream commit and version, source,
public headers, target configuration, selected profile, LibFuturo sources, and
toolchain inputs. A build ID is exact build identity, not a compatibility
promise.

## Profile values

| Property | Value |
|---|---|
| Input mask | Bits 0–7: A, B, Select, Start, Up, Down, Left, Right |
| Work | Up to one `LF_TIME_FRAME` per positive call; a call may return zero work while STOP waits without a new VBlank; cumulative frame count is bounded by `UINT32_MAX` |
| Frame cadence | 262,144 / 4,389 frames per second in steady state |
| Video | 160×144 `LF_VIDEO_INDEX8`; one raw DMG shade byte per pixel |
| Audio | Native signed 16-bit, interleaved stereo, 48,000/1 Hz |
| Maximum audio | 1,608 scalar channel values (804 complete stereo frames) |
| Maximum content | 32,768 bytes |
| API / behavior revision | 1 / 4 |
| Persistent media | Profile advertises caller-owned media copy; a selected loaded DMG MBC1 or MBC5 battery cartridge below exposes an 8,192-byte span |
| Snapshots | Optional for the exact loaded DMG MBC1 type `$03` battery cartridge below when GabbaBoy is enabled; other routes are unsupported |
| Hardware video, concurrent use | Unsupported |

The host applies any palette to the four DMG shade values. The adapter copies
only visible pixels in each row, keeps row padding untouched, and publishes
only initialized caller-owned PCM and pixels. Audio capacity, maximum, and
produced counts are scalar `int16_t` values in interleaved channel order; they
are not sample-frame counts. Stereo counts are even, and the host derives
frames as `audio_produced_samples / audio_channels`.

The conservative audio bound includes up to 47 carried half-dots:
`ceil((140448 + 47) × 48000 / 8388608) = 804` stereo frames. A positive
advance requires capacity for the full 1,608 scalar-value profile maximum,
even when the current audio phase produces fewer values. The video capacity
must cover `(height - 1) * stride + width`; the minimum stride is 160 bytes.

The profile-level `media_extent_bytes` is zero because the loaded cartridge
selects whether a media span exists. The DMG profile advertises
`LF_CAP_IN_MEMORY_MEDIA_COPY`; loading either exact battery cartridge below
exposes an 8,192-byte caller-owned span through `lf_copy_media` and
`lf_import_media`. A ROM-only cartridge has no span, so both operations return
`LF_UNSUPPORTED`.

## Optional DMG MBC1 snapshots

Snapshot support is opt-in and remains disabled by default with
`LIBFUTURO_ENABLE_GABBABOY`. It is declared by API revision 1 and DMG behavior
revision 4 for `gb-dmg-v1` / `gb-dmg-default`; instance operations
accept only a loaded DMG MBC1 type `$03` cartridge with a 32 KiB ROM, exactly
8 KiB of battery RAM, no RTC, and no rumble. ROM-only, MBC5, CGB, and other
loaded topologies remain unsupported. Capture uses caller-owned storage and
does not advance guest execution. Restore requires the exact LibFuturo build,
pinned GabbaBoy source/build, profile/configuration, native state format, ROM
identity, and envelope bounds; the bytes are not a portable cross-build state
format. On the v0.5.0 pin the native state format and behaviour are 2 and 2, and
snapshots taken on v0.3.0 are refused without changing the machine. Capture,
play and battery results on v0.5.0 are local windowless results. The
qualification records cited in this guide were measured on v0.3.0 and have not
been re-run as qualifications. A CPU lockup reports `LF_STOP_CORE_HALTED` with
no new output, and the instance stays usable.

The selected snapshot route passed its exact-source source consumer and
relocated installed consumer on local macOS arm64. The installed report binds
DMG API/behavior revisions 1/4 and all 33 cases, including the six snapshot
cases. The exact tuple, caller ownership, fresh-process save ordering,
reproduction commands, and claim limits are recorded in the [DMG MBC1 snapshot support record](support/gabbaboy-dmg-mbc1-snapshot.md).

## Frame work and output

The public work unit is a cumulative nominal interval of 140,448 half-dots.
GabbaBoy preflights whole instructions and may stop before the next
instruction, leaving an instruction tail. For normal `GBB_STOP_BUDGET`, the
adapter adds the prior private tail to the next native request and updates that
tail as requested minus consumed. The tail must remain below 48 half-dots. STOP
results follow the separate handling below. The adapter never rounds up
consumed time or publishes half-dots as LibFuturo ticks; `core_ticks_valid`
remains false.

Each successful frame-producing call must observe a fresh frame generation.
After the first published frame, its completion timestamp must advance by
exactly 140,448 half-dots, adjusted only for time spent waiting in an explicit
STOP state. If a native run returns `GBB_STOP_STOPPED` without a new VBlank, it
reports zero completed work and leaves caller output spans unchanged. On the
exact eligible DMG MBC1 snapshot route, if VBlank completed before STOP in that
run, the adapter publishes that frame and reports one completed work unit.
Other loaded routes retain their prior STOP result: zero completed work,
invalid output flags, and unchanged caller output spans. An unsupported native
result or failed fresh-frame validation does not increment public work and
leaves caller output spans unchanged. Native machine progress may already have
occurred; no rollback of the core's internal state is promised.

For the generated base fixture, the bootless core reaches its first VBlank
131,328 half-dots after LCD enable. The fixture enables the LCD 1,296 half-dots
after load, so its first completed frame is observed at 132,624; subsequent
frame completions are exactly 140,448 half-dots apart. The source consumer
checks the independent striped-pixel oracle, 803 then 804 stereo frames,
asymmetric left/right output, scalar sample counts, frame progress, and buffer
canaries.

## Input and STOP

`lf_set_input` stores the selected logical mask. At the start of a positive
advance the adapter queries GabbaBoy's input clock and queues changed button
edges at that guest timestamp. LibFuturo bits map explicitly to the GabbaBoy
button enum. If the core is waiting in STOP, newly pressed button events are
queued before one `STOP_WAKE` event; releases alone do not wake it.

`GBB_STOP_STOPPED` returns `LF_OK` with `LF_STOP_CORE_HALTED`. On the exact
eligible DMG MBC1 snapshot route, if the native run completed a new VBlank
before executing STOP, the adapter publishes that frame as one completed work
unit, updates its frame metadata, and returns valid audio/video output with the
halted reason. Other routes preserve the prior zero-work, invalid-output STOP
result and leave caller buffers unchanged. STOP is resumable and is not latched
as a permanent adapter halt. While waiting, the native clock may advance
without producing a frame; only explicit no-wake STOP calls contribute to the
saved wait. The snapshot route resumes publication after a fresh frame meets
the cumulative interval check. `GBB_STOP_OUTPUT_FULL` maps to
`LF_BUFFER_TOO_SMALL`. `GBB_STOP_HALTED_IDLE` and an illegal-opcode
`GBB_STOP_LOCKUP` return `LF_OK` with `LF_STOP_CORE_HALTED` and zero completed
work; a button press does not make a locked-up CPU resumable. Other unsupported
native execution outcomes map to `LF_UNSUPPORTED`. These outcomes never
publish partial caller output.

## Content, ownership, and errors

The DMG profile accepts its 32 KiB ROM-only cartridge and two battery-backed
exceptions:

- MBC1 type `0x03`, ROM-size code `0x00`, RAM-size code `0x02` (8,192 bytes),
  with identity `gb-dmg-mbc1-battery-v1`.
- MBC5 type `0x1B`, ROM-size code `0x00`, RAM-size code `0x02` (8,192 bytes),
  with identity `gb-dmg-mbc5-battery-v1`.

Other mapper, RAM, battery, RTC, rumble, or CGB topologies are outside this
DMG profile and return `LF_UNSUPPORTED`; the separately selected CGB profile
has its own exact native MBC1 and MBC5 support boundaries above. Malformed or truncated
input returns `LF_INVALID_ARGUMENT`; content above the 32 KiB bound returns
`LF_LIMIT_EXCEEDED`. Refusal occurs before replacing the active content, so a
rejected load preserves a loaded continuation.

`lf_copy_media` copies the complete loaded span into caller-owned storage. The
returned bytes do not alias the core and remain unchanged if guest execution
later changes its media. The media identity is mapper-specific and the extent
is exactly 8,192 bytes for either selected MBC1 or MBC5 cartridge. For each
successful load, the adapter captures the native battery-generation baseline;
`guest_generation` starts at zero and reports the native generation delta.
Guest writes and byte-changing imports advance the native generation; importing
identical bytes leaves it unchanged.
This token describes guest media changes only, not a host save revision or a
durable acknowledgment. `lf_import_media` requires the matching identity and
exact 8,192-byte extent after load and before the first positive advance.

The host owns save identity, serialization, writes, and acknowledgment. The
consumer validates content digest, selected profile and configuration, media
identity, extent, and payload integrity before importing. It stages a
replacement before rename, reopens and verifies the selected record before
acknowledging it, and preserves the prior bytes and acknowledgment when the
tested partial-stage failure occurs before rename. This is test-only envelope
behavior, not a public LibFuturo save format or a promise of crash/power-loss
recovery. The generated fixture proves an orderly fresh-process restart on
the pinned source and relocated package on local macOS arm64; it does not
qualify other targets or a user-facing application.

The caller's ROM bytes are borrowed only during `lf_load`; GabbaBoy copies
them on success. For the eligible DMG MBC1 snapshot route, the adapter also
retains an additional 32 KiB ROM copy through the configured LibFuturo
allocator while that cartridge is loaded; it uses the copy to validate a
candidate snapshot in an isolated scratch core. Successful replacement swaps
in a new eligible-route copy or frees the old one; `lf_destroy` also frees it.
Other adapter state and staging buffers use the same configured allocator.
GabbaBoy owns its own internal allocations, which the LibFuturo allocator does not
intercept. Calls on an instance must be serialized. The core remains trusted
in-process native code; failure containment is not provided.

Snapshots outside the exact selected MBC1 route above, RTC host-time catch-up,
other MBC mappers or RAM topologies, CGB persistence, sub-frame input,
browser/other-platform use, hardware accuracy, and broad retail-game
compatibility are not claimed by this DMG profile. CGB execution has a separate
profile and evidence boundary described in the
[CGB support record](support/gabbaboy-cgb-v1.md). The DMG route is limited to
the named pinned source, relocated package, generated ROM fixtures, and local
macOS arm64. See the [MBC5 support record](support/gabbaboy-dmg-mbc5-battery.md)
for its evidence and limits, and the [fixture record](../tests/fixtures/gabbaboy/README.md)
for source derivation, license/provenance, hashes, and literal oracle details.

## Errors and evidence boundary

Preflight rejections happen before a native run and preserve the active guest
continuation and caller output spans. If a run completes a VBlank before
entering STOP, the exact eligible DMG MBC1 snapshot route publishes that frame
with the halted result. Other routes preserve their prior zero-work STOP result.
Unexpected early stops, unsupported results, and failed frame validation leave
caller outputs unpublished, but the native core may have advanced internally;
the adapter cannot roll that work back.

| Case | Result |
|---|---|
| Unknown profile ID | `LF_INVALID_ARGUMENT` |
| Known profile with unknown configuration | `LF_UNSUPPORTED` |
| Well-formed but unselected cartridge/profile/capability | `LF_UNSUPPORTED` |
| Malformed content or invalid request | `LF_INVALID_ARGUMENT` |
| Content, work, or native-time bound exceeded | `LF_LIMIT_EXCEEDED` |
| Insufficient caller output capacity | `LF_BUFFER_TOO_SMALL` |
| Adapter allocation failure | `LF_RESOURCE_EXHAUSTED` |
| Zero work units | `LF_OK`, zero actual work, no guest advance or output publication |
| Positive call waiting in STOP without a completed frame | `LF_OK`, zero actual work, `LF_STOP_CORE_HALTED`; buffers unchanged and STOP remains resumable |
| Positive call completes a frame before STOP | Exact eligible DMG MBC1 snapshot route: `LF_OK`, one completed work unit with valid audio/video and `LF_STOP_CORE_HALTED`; other routes: `LF_OK`, zero work, invalid output flags and unchanged buffers |
| Native lockup or halted idle | `LF_OK`, zero actual work, `LF_STOP_CORE_HALTED`; button input does not resume a lockup |

The shared obligations are [LC-INPUT-01](contract.md#lc-input-01),
[LC-TIME-01](contract.md#lc-time-01),
[LC-LIMIT-01](contract.md#lc-limit-01), and
[LC-ERROR-01](contract.md#lc-error-01). The current local macOS arm64
qualification evidence is retained in the Phase 4 qualification record; it
binds the exact source, fixture, package, consumers, and reports. Other
targets, hosted CI, hardware, broad game compatibility, and software release
remain unqualified.
