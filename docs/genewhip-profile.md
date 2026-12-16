# Genewhip Genesis profile

The native adapter exposes one configuration: profile `genewhip-ntsc-v1` with
effective configuration `genewhip-va3-ntsc-u-linear`. It uses the pinned
Genewhip v0.4.0 API 6 SDK on macOS arm64. This is a local headless proof against
generated project-owned fixtures; it does not qualify commercial ROMs, other
hosts or other core releases.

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
restores normal output.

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

This profile has no battery SRAM API in this qualification. SRAM, app admission
and hosted/native release gates remain separate work.
