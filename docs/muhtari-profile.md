# Real Muhtari profiles: API 7 NTSC and API 8 NTSC/PAL

The API 7 section describes libfuturo's experimental adapter around Muhtari
source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`; the API 8 sections
document its separate exact-pin NTSC snapshot and explicitly selected PAL
profile. Muhtari is linked into the host process. A native core failure can
affect its host; these profiles make no crash-containment claim.

Shared lifecycle, ownership, load, input, time, limits and error obligations
are defined by the [native contract](contract.md):
[LC-LIFE-01](contract.md#lc-life-01), [LC-OWN-01](contract.md#lc-own-01),
[LC-LOAD-01](contract.md#lc-load-01), [LC-INPUT-01](contract.md#lc-input-01),
[LC-TIME-01](contract.md#lc-time-01), [LC-LIMIT-01](contract.md#lc-limit-01),
and [LC-ERROR-01](contract.md#lc-error-01). This file is authoritative for
Muhtari-specific values and behavior.

## Identity and effective configuration

| Field | Value |
|---|---|
| Profile / core | `muhtari-ntsc-v1` / `muhtari` |
| Source origin / commit | `https://github.com/szTheory/muhtari.git` / `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` |
| API / behavior revision | `7` / `6` |
| Effective configurations | Default: `muhtari-ntsc-joystick-default`; diagnostic: `muhtari-ntsc-battery-diagnostic` |
| Default region, firmware, devices | NTSC, no BIOS, two-button ProLine on each port |
| Maximum content extent | 1,048,704 bytes |

The adapter requires the exact Muhtari API and a nonzero reported behavior
revision, and checks the fixed NTSC dimensions, cadence and sound format at
creation and before load. It does not add mutable emulator options. A NULL
configuration ID selects `muhtari-ntsc-joystick-default`; that identifier is
also accepted explicitly for compatibility with existing callers. Despite its
historical name, this API 7 configuration selects a two-button ProLine on both
ports. Button 1 is physical right fire and Button 2 is physical left fire. The
battery-diagnostic selector is also accepted; other well-formed IDs return
`LF_UNSUPPORTED`. Profile and capability queries use the same selector as load
so their metadata describes the effective configuration.

| Selector | Input mask | Device topology | In-memory media copy/import |
|---|---:|---|---|
| `NULL` or `muhtari-ntsc-joystick-default` | `0x3F3F3` | NTSC, no BIOS, two-button ProLine on both ports, HSC off, expansion off | Unsupported; `media_extent_bytes=0` |
| `muhtari-ntsc-battery-diagnostic` | `0xF1` | NTSC, no BIOS, joystick on Muhtari port 1 (libfuturo input port 0), HSC plus SaveKey on Muhtari port 2 | Supported; exact loaded extent is 34,816 bytes |

The battery diagnostic is additive: it retains its own `0xF1` mask and
joystick/SaveKey topology. The API 7 default selector keeps its historical
configuration ID while using the two-button ProLine topology.

Console Reset, Select, Pause and the left and right difficulty switches are
logical input bits `0x00010000`, `0x00020000`, `0x00040000`, `0x00080000` and
`0x00100000`. The normal API 7 `muhtari-ntsc-v1` configuration accepts Reset
and Select. The API 8 play configurations accept all five. The API 8
`muhtari-ntsc-proline` configuration still accepts Reset and Select but not
Pause or the difficulty switches. The battery diagnostic and the API 8 PAL
joystick default accept none of them. Submit a switch through `lf_set_input`;
the core samples it at the start of the next positive guest advance.

Muhtari is an optional SDK dependency. The base configuration leaves it off.
An enabled installation includes a colocated `muhtari::muhtari` static target,
public header, MIT license and third-party notices. Its package identity is
validated from the declared source origin, exact revision and clean fetched
tree before configuration.

## Content loading and replacement

The caller supplies a nonempty in-memory A78 image. The adapter enforces the
1,048,704-byte limit before parsing. The default selector uses NTSC,
two-button ProLine devices on both ports, HSC off and expansion off; the
battery-diagnostic selector
uses the diagnostic topology in the table above. Muhtari validates the image
and copies accepted content during the load call; the caller may then release
or change its bytes.

| Result | Active session and result postcondition |
|---|---|
| `LF_OK` | `loaded=1`; content extent and effective configuration identify the new session. Pending input, completed-frame count and halt state reset after native success. |
| `LF_INVALID_ARGUMENT` | Invalid records, pointers, empty or refused images are reported. The result describes the prior active session when available. |
| `LF_UNSUPPORTED` | An unavailable configuration or unsupported board/region/device is refused without replacing the active session. |
| `LF_LIMIT_EXCEEDED` | Content above 1,048,704 bytes is rejected before the parser reads it. |
| `LF_RESOURCE_EXHAUSTED` | A native allocation refusal is reported without leaving a partial adapter instance. |

The adapter checks the native profile information before the load call. A
successful load is committed only after Muhtari returns success; no later
metadata check can report refusal after the native core has replaced its
session. The installed public consumer checks eight refused-load cases across
loaded and unloaded histories, then compares three continuation intervals
against independent expectations. These cases include invalid request records,
missing or empty content, an unavailable configuration, content above the
profile limit, a truncated image, and a well-formed unsupported cartridge.
Allocation-refusal ordinals are measured and checked separately. Failed loads
preserve the prior session and caller bytes; successful default or explicit
replacement resets pending input and frame progress.

## Ownership and call preconditions

The host owns and serializes each `lf_instance`, including destruction.
Content and input records are borrowed for their calls. Muhtari copies a
successful image. The adapter owns fixed native video/audio scratch buffers
and copies output to host buffers only after a successful frame. It retains no
host output pointer. The host must supply valid, suitably aligned spans whose
declared extents remain readable or writable for the call.

The allocator and its context remain usable until destruction. Callback
reentry, cancellation and concurrent use are not provided. An in-process
native API is not a sandbox.

## Input, frames, video and audio

| Field | Selected profile behavior |
|---|---|
| Input mask (default configuration) | `0x3F3F3`: port 0 bit 0 Button 1 (physical right fire), bit 1 Button 2 (physical left fire), bits 4–7 Up/Down/Left/Right; port 1 uses Button 1/2 at bits 8/9 and directions at bits 12–15; bit 16 is the global console Reset switch and bit 17 is console Select. |
| Input mask (battery diagnostic configuration) | `0xF1`: port 0 bit 0 Button 1 and bits 4–7 Up/Down/Left/Right; no port 1 or console-switch bits are supported. |
| Input sample point | The first packet is applied before fast boot's first opcode. Later packets are sampled at the start of the next positive advance, at VBLANK. `lf_set_input` alone does no guest work. |
| Work unit | One completed profile frame-advance interval; maximum one unit per call, one-unit atomic quantum, zero reported overshoot. |
| Cadence | Steady state is `39375000/656711` frames per second. This rational cadence does not make the first partial interval a full-length frame. |
| Session limit | At most `UINT32_MAX` completed intervals per loaded session. |
| Core ticks | Muhtari exposes no source tick getter through this adapter. `core_ticks_valid=0` and the tick count and tick unit remain zero. No tick count is synthesized from frame timing. |
| Video | `320 × 242`, one byte per pixel, `LF_VIDEO_INDEX8`. Raw MARIA color-number bytes are copied unchanged; no palette or RGB conversion is applied. |
| Video extent | Required checked extent is `(height - 1) * stride + width`. Only active pixels are written; row padding and trailing bytes remain unchanged. |
| Audio | Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz; maximum 801 samples per positive call. |
| Audio capacity | Every positive call requires room for 801 samples, including startup. Only produced samples are copied; the caller tail stays unchanged. |

The separate API 8 NTSC battery diagnostic uses input mask `0xF1`; its PAL
profile retains the two-port joystick input mask `0xF1F1`. Neither API 8 path
advertises or accepts Reset, Select, or Button 2.

The first successful interval after load is a partial startup interval of
8,190 guest ticks and 54 samples. Later steady intervals cover 119,402 ticks
and produce 800 or 801 samples. These source timing figures explain expected
observations; they are not exposed as source tick measurements. The first
image is partial: rows not scanned since load are zero-filled. The independent
fixture and oracle are described in the
[Muhtari diagnostic record](muhtari-session-fixture.md).

The same consumer checks rejected input bits, malformed requests, zero work,
work above the one-frame limit, minimum stride and checked-extent boundaries,
stride overflow, and audio capacities immediately below, at, and above the
801-sample bound. Rejected calls preserve pending input, progress, and output
canaries; valid boundary calls retain the exact raw indexed image and PCM
expectations.

For audio sample counts, Muhtari's fixed accumulator advances by 88 for every
master tick and wraps at 13,125. From a zero startup remainder, the first
8,190-tick interval yields `floor(8190 × 88 / 13125) = 54`. Later counts are
successive differences of `floor((8190+n×119402)×88/13125)`, giving the
independently calculated 15-call vector
`54, 801, 801, 800, 801, 800, 801, 800, 801, 800, 801, 801, 800, 801, 800`.
The installed consumer checks all ten supported controls, released and mixed
inputs, repeated held input, a later change, every raw index image, and the
complete PCM digest for each interval. Expected pixels and PCM values are
derived from the owned diagnostic and published timing/audio arithmetic
before comparing the runtime output; the detailed sequence and hashes are in
the [fixture record](muhtari-session-fixture.md).

## Persistent media and save identity

The `muhtari-ntsc-battery-diagnostic` configuration and the API 8 play
configurations advertise `LF_CAP_IN_MEMORY_MEDIA_COPY`. Once the battery
diagnostic has loaded the pinned HSC-plus-SaveKey diagnostic, the media
identity is `muhtari-battery-v1` and the exact aggregate extent is 34,816
bytes: 2,048 HSC bytes followed by 32,768 SaveKey EEPROM bytes. A SaveKey-only
play game reports the same identity at 32,768 bytes, and an HSC plus SaveKey
play game reports 34,816 bytes. The extent is load-dependent; consumers MUST
check the returned `lf_media_info.identity` and `extent_bytes` rather than
infer them from the profile alone.

`lf_copy_media` copies into stable caller-owned bytes. The adapter never
exposes or retains the native Muhtari media pointer. The host save envelope
keeps loaded-content digest, effective configuration, media identity, exact
extent, and guest generation as distinct fields. Consumers MUST validate the
bounded envelope and all identities before import. `lf_import_media` is valid
only after successful load and before the first positive guest advance; a
rejected envelope leaves active media unchanged. Guest generation is a core
change token, not a host revision or durable acknowledgment. File staging,
rename, readback, recovery, and durable acknowledgment remain host-owned.

## Capabilities, errors and evidence boundary

| Capability | Result |
|---|---|
| Logical input, bounded execution, software video and audio | Supported. |
| In-memory media copy/import with the default selector | `LF_UNSUPPORTED`. |
| In-memory media copy/import with the battery-diagnostic selector | Supported for the exact loaded span described above. |
| In-memory media copy/import with the API 8 play configurations | Supported at 32,768 bytes (SaveKey only) or 34,816 bytes (HSC plus SaveKey). |
| API 7 `muhtari-ntsc-v1` snapshots, hardware video and concurrent use | `LF_UNSUPPORTED`. API 8 snapshot support is scoped to the separate profile below. |

Malformed inputs return `LF_INVALID_ARGUMENT`; a known unavailable
configuration or capability returns `LF_UNSUPPORTED`; content/work/extents
over the selected bounds return `LF_LIMIT_EXCEEDED`; insufficient output
capacity returns `LF_BUFFER_TOO_SMALL`; allocation refusal returns
`LF_RESOURCE_EXHAUSTED`. Preflight rejects do not submit pending input or
advance the guest. The accepted in-process core remains trusted and can affect
its host if it fails.

## API 8 `muhtari-ntsc-proline` play configuration

`muhtari-ntsc-proline` is an additional configuration of the API 8
`muhtari-ntsc-v2` profile, used by the browser player. It selects two-button
ProLine pads on both ports with no BIOS, HSC off and expansion off. Its input
mask is `0x0003F3F3`: the joystick and both buttons for each port, console
Reset at bit 16 and console Select at bit 17. In-memory media and snapshots
are `LF_UNSUPPORTED`. The other configurations and their masks are unchanged,
and it is not the NULL selector.

Before loading, the adapter reads the cartridge's region with `muhtari_probe`
and returns `LF_UNSUPPORTED` for PAL, because this profile would otherwise run
a PAL cartridge with NTSC timing. `muhtari_load` still validates the content.

Only the browser player, built with `LIBFUTURO_WEB_PLAYER_CORE=ON`, is on
Muhtari 0.18.2 (commit `9a16023de2c5445653d877c4af3ca4ed051c451b`, behavior
revision 9). Native builds, the macOS player and the other web routes keep the
pins described in this file.

### Pixel aspect

The profile reports the core's figure: 6:7 (width to height) for NTSC.
`muhtari-pal-v1` reports the core's 1843750:1773447, which has not been checked
against a primary source.

NTSC 6:7 is VERIFIED. MARIA runs at 7.16 MHz, half the 14.318180 MHz crystal
on Atari's
[7800 schematic](https://archive.org/details/7800_NTSC_Schematic_Diagram_1984_U),
and one 320-mode pixel lasts one such cycle (Atari's
[7800 Software Guide](https://archive.org/details/7800_Software_Guide_1987_U),
Appendix 4: 160 double-width pixels in 320 cycles). NTSC square pixels are
sampled at 12.2727 MHz on 525 interlaced lines
([TI TVP5146 data manual](https://www.ti.com/lit/ds/symlink/tvp5146.pdf),
Table 2-2), so at half that, 135/22 MHz, on the console's progressive field.
The ratio is (135/22) / (315/44) = 6/7.

## API 8 `muhtari-pal-v1` qualification

The PAL profile uses released Muhtari v0.18.1 at source commit
`a051a3b3e3da1464c92d1e8084465411cb1f228d`, with API revision 8, ABI revision
1, behavior revision 8, and native state format 1. Its profile ID is
`muhtari-pal-v1` and its effective configuration is
`muhtari-pal-joystick-default`. API 8 NTSC remains the default selection;
select PAL explicitly by profile and configuration.

The public consumer observes 320x292 INDEX8 video at 3,546,894/71,051 frames
per second and mono S16 audio at 48,000/1 Hz. Its audio capacity is 962
samples per call.
The first observed interval produces 960 samples, followed
by 962/961/962/961/962 samples. These are public-consumer observations for the
exact selected fixture and build, not a general timing guarantee.

The consumer builds the project-generated A78 diagnostic described in the
[Muhtari session fixture record](muhtari-session-fixture.md). The shared PAL
consumer and literal output oracle are
[`muhtari_pal.c`](../tests/installed-consumer/muhtari_pal.c) and
[`muhtari_pal_oracle.h`](../tests/installed-consumer/muhtari_pal_oracle.h).
The same public consumer/oracle runs through source-build and relocated
installed consumers. No PAL output hashes are borrowed from the NTSC snapshot
oracle.

PAL is verified on macOS arm64 through source-build and relocated installed
consumers. Native Linux/x86_64 and hosted API 8 qualification remain pending
the exact-source/ref/workflow gate. PAL snapshots are unsupported; the PAL play
configurations expose SaveKey media as described above.
Physical PAL hardware calibration/accuracy and retail-game or
broader platform compatibility are unqualified. No public pixel-aspect-ratio
claim is made. The existing snapshot qualification below remains specific to
`muhtari-ntsc-v2` and `muhtari-ntsc-battery-diagnostic`; it does not qualify
PAL snapshots.

## API 8 `muhtari-ntsc-v2` snapshot qualification

The selected API 8 qualification uses released Muhtari v0.18.1 at source
commit `a051a3b3e3da1464c92d1e8084465411cb1f228d`. It reports API revision 8,
ABI revision 1, behavior revision 8, and native state format 1. The sole
selected effective configuration is `muhtari-ntsc-battery-diagnostic`, with
effective options `none`. Content is limited to the existing project-generated
HSC/SaveKey fixture in the [snapshot fixture record](muhtari-snapshot-fixture.md):
16,512 A78 bytes with SHA-256
`136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`, and a
load-reported `muhtari-battery-v1` extent of 34,816 bytes (2,048 HSC bytes
followed by 32,768 SaveKey bytes). Snapshot capability, size, capture, and
restore are unsupported for the API 7 profile, the API 8 default selector,
and other content/configurations outside this exact selection.

The selected native environments are Ubuntu 24.04 Linux/x86_64 and a separate
macOS arm64 API 8 route. The source-build consumer and relocated installed
consumer are separate results; each must identify the exact core libraries,
consumer executable, fixture, profile, configuration, checkpoint, and target
it exercised. The API 7/default-off macOS regression remains separate and is
run with `./scripts/check.sh`.

The canonical complete API 8 command is `./scripts/check-muhtari-api8.sh`
without arguments. A `--focus` run samples only a subset and cannot qualify
the route. The complete v0.12.0 source-build and relocated-installed API 8
routes passed on macOS arm64 at LibFuturo commit
`079499f3a506f26fcb3a38e16e08ff252e174b19`; the API 7/default-off macOS
regression also passed at that commit. The hosted Ubuntu 24.04 Linux/x86_64 API
8 route remains pending. A local Docker run used linux/amd64 emulation on an
ARM host and is not native Linux qualification.

API 7 remains the existing/default API selection when Muhtari is enabled; the
base package still has Muhtari disabled by default. API 8 is explicitly
selected with the CMake option `LIBFUTURO_MUHTARI_API_REVISION=8` and is built
in a separate build tree and install prefix. It retains the conventional
logical targets `libfuturo::libfuturo` and `muhtari::muhtari`. The exported
package reports the selected API revision and source pin through
`libfuturo_MUHTARI_API_REVISION`, `libfuturo_MUHTARI_SOURCE_REVISION`,
`muhtari_API_REVISION`, and `muhtari_SOURCE_REVISION`; a consumer must check
those values and resolved archive/config paths instead of treating the target
names as package identity. A package smoke test against the original prefix
does not replace the separate qualification that moves the installed prefix
and builds/runs the downstream consumer with source and build fallback
unavailable.

The snapshot capability query uses profile `muhtari-ntsc-v2` and the explicit
diagnostic configuration. It reports profile/configuration availability and
does not inspect loaded content. Size discovery, capture, and restore also
require the exact generated fixture and do not advance guest work. Capture
returns
caller-owned opaque bytes. Restore preflights the exact LibFuturo and Muhtari
builds, API/ABI/behavior/state-format tuple, profile, configuration, options,
content digest, and declared extents before native loading. The native state
format and envelope are experimental and exact-build scoped; they do not
promise stable API/ABI or cross-build portability. Version 2 includes a
SHA-256 digest over the metadata header with its digest field zeroed, covering
instance identity and successful-load epoch. SHA-256 and native CRC validate
byte identity/corruption, not authenticity.

Each source-build and relocated-installed consumer must capture R2 after frame
2 while the SaveKey write to EEPROM address `0x0003` (aggregate offset 2051) is
pending. Process A then commits host-selected save R3 and closes the checkpoint
before orderly exit. Fresh Process B imports R3 before positive guest work,
restores R2, then replays frame 3 where the pending write publishes `0x5A`. B
compares media generation only with its own pre-restore value; restoring
different bytes advances that value once, while an identical-byte restore
leaves it unchanged. The producer's generation is not transplanted. Each
consumer result must verify the exact R2/R3 video, audio, and full-span battery
oracles listed in the fixture record.

The host owns checkpoint and save file paths, writes, staging, commit
decisions, reopen/readback, and durable acknowledgments. Restore and the
controlled pre-rename failure preserve selected R3 and its acknowledgment;
only an explicit host commit followed by exact readback may acknowledge the
restored payload. Qualification covers successful checkpoint close, orderly
process exit, and fresh-process reopen only. It does not cover crash,
abrupt-exit, `fsync`, power-loss, or uncertain post-rename recovery. The
selected core is trusted in-process code without sandboxing or crash
isolation. Qualification is limited to this released core, profile,
configuration, generated fixture, and the selected Ubuntu 24.04 Linux/x86_64
and macOS arm64 consumer routes. It does not qualify other Linux architectures,
operating systems, profiles, cores, cross-build snapshot portability, physical
hardware, browser runtimes, or releases. It does not cover crash or abrupt-exit
recovery, `fsync` or power-loss durability, uncertain post-rename recovery, or
checkpoint authentication.

## API 8 play configurations

The API 8 `muhtari-ntsc-v2` and `muhtari-pal-v1` profiles each expose two play
configurations. They pass both ports as automatic, so the cartridge header and
any loaded battery device decide the devices, and they use `MUHTARI_HSC_AUTO`
so a header that declares the high-score cartridge attaches it. The input mask
is `0x001F00F3`: port 0 Button 1 at bit 0, Button 2 at bit 1, directions at
bits 4-7, and console Reset, Select, Pause and the left and right difficulty
switches at bits 16-20. Port 1 carries no player buttons, so a SaveKey port is
never rejected.

| Selector | Input mask | Device topology | In-memory media copy/import |
|---|---:|---|---|
| `muhtari-ntsc-play` | `0x001F00F3` | NTSC, automatic ports, HSC automatic, SaveKey from the header | Supported; 32,768 or 34,816 bytes |
| `muhtari-pal-play` | `0x001F00F3` | PAL, automatic ports, HSC automatic, SaveKey from the header | Supported; 32,768 or 34,816 bytes |
| `muhtari-ntsc-play-savekey` | `0x001F00F3` | NTSC, automatic port 1, SaveKey forced on port 2, HSC automatic | Supported; 32,768 or 34,816 bytes |
| `muhtari-pal-play-savekey` | `0x001F00F3` | PAL, automatic port 1, SaveKey forced on port 2, HSC automatic | Supported; 32,768 or 34,816 bytes |

A play configuration that loads a SaveKey-only game reports the
`muhtari-battery-v1` identity at 32,768 bytes; one that loads an HSC plus
SaveKey game reports 34,816 bytes. A game with neither device returns
`LF_UNSUPPORTED` from media copy and import. The SaveKey payload is the
trailing 32,768 bytes, so its bytes are the same with or without the leading
2,048 HSC bytes. Import follows the same loaded-content digest,
effective-configuration, identity, and exact-extent validation as the battery
diagnostic.

## Browser execution qualification

The separate [browser-host guide](browser-host.md) qualifies Muhtari v0.11.1 at
source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8 / ABI 1 / behavior 6,
profile `muhtari-ntsc-v2`, and the explicit
`muhtari-ntsc-battery-diagnostic` configuration through the relocated
`libfuturo::web` consumer and one pinned Chrome for Testing Headless Shell
route. Existing input/audio scenarios use the project-generated 16,512-byte
fixture recorded above. The `host-saves` scenario separately uses the exact
MIT `tests/diag/battery.a78` diagnostic from the pinned Muhtari source and its
manifest. The route has an eight-scenario browser-host inventory.

The `host-saves` scenario saves and reads back the full-span 1/1 battery oracle,
reloads the same origin into a new page realm, reselects the diagnostic, and
proves its 1/1 media was restored before guest advancement. It then checks the
independent 2/2 continuation oracle and its committed readback. This route does
not qualify arbitrary game media, browser snapshots, or machine-state recovery.
Its audio checks observe the Web Audio graph rather than physical speaker output, and BFCache restoration
is not qualified. The browser row does not expand the native snapshot contract
above or promise other browsers, mobile or hardware support, broad Wasm support,
a stable ABI, or a software release.

## Building and consuming the optional package

The Muhtari profile is excluded from a normal default-off build. To build and
run the opted-in public example from this checkout:

```sh
cmake -S . -B build/muhtari -DCMAKE_BUILD_TYPE=Debug \
  -DLIBFUTURO_ENABLE_MUHTARI=ON
cmake --build build/muhtari --target libfuturo muhtari_host muhtari_session
ctest --test-dir build/muhtari --output-on-failure \
  -R '^muhtari_example$' --no-tests=error
```

`muhtari_host` accepts a host-owned A78 file path. The checked smoke test uses
the project-authored `muhtari_session --emit-fixture` mode, verifies its exact
byte count, SHA-256 and license provenance, and then runs the public example.
No commercial image or upstream runner is needed for that route.

An ordinary installed consumer can use the SDK without Muhtari:

```sh
cmake -S . -B build/base -DCMAKE_BUILD_TYPE=Debug
cmake --build build/base --target libfuturo
cmake --install build/base --prefix build/base-prefix
cmake -S tests/installed-consumer -B build/base-consumer \
  -DEXPECTED_INSTALL_PREFIX="$PWD/build/base-prefix" \
  -DEXPECTED_MUHTARI_ENABLED=OFF \
  -DLIBFUTURO_CONSUMER_PACKAGE_ONLY=ON
cmake --build build/base-consumer --target muhtari_disabled_consumer
ctest --test-dir build/base-consumer --output-on-failure \
  -R '^muhtari_disabled_consumer$' --no-tests=error
```

The installed consumer asserts that Muhtari has no imported target, header,
archive, package configuration or link requirement and that the base profile
still works. Canonical local evidence is recorded by `./scripts/check.sh` and
its relocation report; those results qualify the exact pinned Muhtari source,
owned fixture, installed artifacts and recorded local macOS arm64 toolchain.
They do not qualify another source revision, compiler, platform, hosted CI,
hardware, or browser execution. The four-process battery save/recovery journey
from the Phase 6 fixture passed on this local profile. This does not qualify
other joystick behavior, platform coverage, or the other environments listed
above. The core remains linked in-process. Software release `v0.1.0` was
published as a source release on 2026-12-11, with no binary assets.

The native qualification above is limited to the exact local build and moved
installation exercised by its recorded public consumer. It does not qualify
other source revisions, compilers, platforms, hosted CI or hardware behavior.
Browser evidence has the separate exact scope stated in the [browser-host
guide](browser-host.md).
