# Genewhip Genesis profile

The native adapter exposes profile `genewhip-ntsc-v1` with the default
effective configuration `genewhip-va3-ntsc-u-linear`. Callers can opt into
`genewhip-va3-ntsc-u-sram8k` when loading content to enable the pinned core's
8 KiB SRAM. `lf_create` and a NULL load configuration keep the linear
configuration. The adapter uses the pinned Genewhip v0.6.0 API 7 SDK on macOS
arm64. This is a local headless proof against generated project-owned fixtures;
it does not qualify commercial ROMs, other hosts or other core releases.

The public video frame is RGB24, 320 by 224 pixels, with a 960-byte minimum row
stride. Audio is interleaved native-endian signed 16-bit stereo at 48 kHz. The
adapter accepts at most four fields per call and bounds audio capacity to the
core's queue limit for that many fields. Inputs are two 16-bit Genesis pad
words: bits 0 through 7 are Up, Down, Left, Right, B, C, A and Start for port
0; bits 8 through 15 encode the same order for port 1. The tests read both
controller ports and check native input-byte ordering.

The declared steady field cadence is exactly 53,693,175 / 896,040 fields per
second. The first successful field is a shorter startup interval; subsequent
work reports completed fields, not elapsed host time. This profile does not
publish a separate native tick counter.

At startup, a completed field may represent a shorter interval. The API reports
completed fields and produced audio, and leaves unused video row padding and
audio tail bytes unchanged. A CPU STOP or unsupported instruction reports
`LF_STOP_CORE_HALTED` and publishes only fields completed before the halt.
An output-loss failure rejects the entire batch without publishing its media.
A rejected load leaves the active session usable, and a successful reload
restores normal output. A cartridge whose header region names neither Japan nor
the Americas (a Europe-only declaration, for example) is refused with
`LF_UNSUPPORTED`; a blank region field loads.

The generated 2 KiB ROM exercises reset/startup, pad reads, normal and delayed
CPU STOP, unsupported instructions and output-boundary behavior. Independent
direct-core reference checks bind video hashes, audio samples and pad
observations for both ports. Source-only fault injection verifies dropped or
missing output; its private fault target is not installed or linked into the
ordinary package.

The installed consumer links through `libfuturo::libfuturo` and the colocated
`Genewhip::core` archive from a moved SDK. The package config checks archive,
publisher qualification and notice digests before exposing the public target.
The generated sustained-H32 qualification keeps VDP register 12 in H32 mode
and draws a small nonuniform sprite pattern after display setup. The direct
native reference pins the ROM, two consecutive 256 by 224 active-region RGB24
digests, and samples near both horizontal edges. The public source and moved
SDK consumers require each active region at columns 32 through 287, black
columns 0 through 31 and 288 through 319 on every row, and intact output
canaries. A shifted inset and a painted side-band pixel are negative controls.

Player admission and hosted/native release gates remain separate work.

## Optional SRAM configuration

Only the explicit `genewhip-va3-ntsc-u-sram8k` load configuration enables
`LF_CAP_IN_MEMORY_MEDIA_COPY` and reports `media_extent_bytes = 8192`. The
linear default keeps the existing zero extent and returns `LF_UNSUPPORTED` for
media calls. The supported media identity is the stable slot name
`genewhip-sram8k-v1`; it identifies the slot type, not the loaded ROM. Host
records must also bind the profile, explicit configuration, exact ROM
SHA-256, slot identity and full 8192-byte payload. The adapter reuses the
validated native save identity, including the loaded ROM size and digest, when
it imports bytes into Genewhip.

After a successful SRAM load, copy returns exactly 8192 bytes and leaves any
caller tail untouched. Import is allowed until the first positive guest
advance. Zero-work calls and valid preflight refusals keep that window open;
accepted imports do not change the generation. Each fully validated completed
field compares the native 8 KiB save with the last accepted copy and increments
the guest generation once when bytes changed. Unchanged fields keep the same
generation. A partial halt retains the last accepted bytes, while a poisoned
session refuses further media calls. Short copy capacity returns
`LF_BUFFER_TOO_SMALL`; malformed arguments, incorrect extents and late imports
return `LF_INVALID_ARGUMENT`. Wrong slots, unloaded or linear sessions, and
poisoned sessions return `LF_UNSUPPORTED`.

The generated 2 KiB SRAM ROM enables the documented window at `0xA130F1`,
increments its first big-endian word once at `0x200000`, records the old and new
values in work RAM, and renders distinct color markers. Native reference checks
pin the ROM digest, save identity fields, full payload and old/new output for
`0000→0001`, `0001→0002` and `0002→0003`. Public consumers repeat that
continuation through three fresh processes; a host-owned record binds each
complete payload to the exact fixture and configuration. A changed-ROM record
is rejected before import, and the following guest result remains `0001`.
These source and moved-SDK checks establish a bounded local qualification, not
general SRAM behavior across other content, builds or hosts.
