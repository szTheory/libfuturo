# Cogmaster SMS II profile

LibFuturo exposes one narrowly qualified Cogmaster configuration:

- Profile: `cogmaster-sms-ntsc-v1`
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

The enabled macOS arm64 build verifies the Cogmaster v0.22.0 release archive
and the extracted `lib/libcogmaster.a` derivative. The enabled install places
the archive under `CMAKE_INSTALL_LIBDIR`, the LibFuturo receipt under
`CMAKE_INSTALL_DATADIR/libfuturo/cogmaster/`, and the verbatim license and
third-party notices plus the provenance note under
`CMAKE_INSTALL_DATADIR/licenses/cogmaster/`. With the default GNU install
directories these are `lib/libcogmaster.a`,
`share/libfuturo/cogmaster/v0.22.0.json`, and `share/licenses/cogmaster/`.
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
65,536-byte test ROM generated from Cogmaster v0.22.0 at commit
`7a5bb696a76ed99ac884d094f76f92f6e4f2cd96`. The upstream
[`battery.asm`](https://github.com/szTheory/cogmaster/blob/7a5bb696a76ed99ac884d094f76f92f6e4f2cd96/tests/roms/src/battery.asm)
uses the shared
[`battery.link`](https://github.com/szTheory/cogmaster/blob/7a5bb696a76ed99ac884d094f76f92f6e4f2cd96/tests/roms/src/battery.link),
[`header.inc`](https://github.com/szTheory/cogmaster/blob/7a5bb696a76ed99ac884d094f76f92f6e4f2cd96/tests/roms/src/header.inc),
and
[`mailbox.inc`](https://github.com/szTheory/cogmaster/blob/7a5bb696a76ed99ac884d094f76f92f6e4f2cd96/tests/roms/src/mailbox.inc).
Cogmaster's [`ASSET_POLICY.md`](https://github.com/szTheory/cogmaster/blob/7a5bb696a76ed99ac884d094f76f92f6e4f2cd96/ASSET_POLICY.md)
allows generated fixtures from its MIT sources. The existing verbatim MIT
grant and copyright attribution are retained at
[`notices/cogmaster/LICENSE`](../notices/cogmaster/LICENSE).
The direct and public tests link Cogmaster's `cogmaster-library-macos-arm64.zip`
release asset (146,692 bytes, SHA-256
`4ece1fe0075836b71c959ab405a2037282e7d086c47df2630db0ffbfca876b0c`), whose
static library SHA-256 is
`85923f8659e761db8bc2d42d96ead5a3373eddd00c566cab005c3a27ef96c16d`; the
runtime tuple is library 0.22.0, API 16, ABI 1, behavior 22, and state 19.
The pinned inputs are recorded in
[`CorePins.cmake`](../cmake/CorePins.cmake) and the
[`v0.22.0 identity receipt`](receipts/cogmaster-v0.22.0.json).

The fixture was reproduced with the WLA-DX v10.7 source tarball from
[`https://api.github.com/repos/vhelin/wla-dx/tarball/v10.7`](https://api.github.com/repos/vhelin/wla-dx/tarball/v10.7),
whose SHA-256 is
`38296a96bc20be873d17e0e88be0c5b20a15ef2ec4da5279600e56af30ad925a`.
WLA-DX is only a fixture build tool; its source and executables remain in
disposable storage and are not SDK or routine CI dependencies. Reproduction
uses the Cogmaster tree at the commit above and these commands:

```sh
SCRATCH=$(mktemp -d)
trap 'rm -rf "$SCRATCH"' EXIT
git clone https://github.com/szTheory/cogmaster.git "$SCRATCH/cogmaster"
git -C "$SCRATCH/cogmaster" checkout --detach \
  7a5bb696a76ed99ac884d094f76f92f6e4f2cd96
curl -L --fail \
  https://api.github.com/repos/vhelin/wla-dx/tarball/v10.7 \
  -o "$SCRATCH/wla-v10.7.tar.gz"
printf '%s  %s\n' \
  38296a96bc20be873d17e0e88be0c5b20a15ef2ec4da5279600e56af30ad925a \
  "$SCRATCH/wla-v10.7.tar.gz" | shasum -a 256 -c -
mkdir -p "$SCRATCH/wla-src"
tar -xzf "$SCRATCH/wla-v10.7.tar.gz" --strip-components=1 \
  -C "$SCRATCH/wla-src"
cmake -S "$SCRATCH/wla-src" -B "$SCRATCH/wla-build" \
  -DCMAKE_BUILD_TYPE=Release -DGEN_DOC=OFF
cmake --build "$SCRATCH/wla-build" --target wla-z80 wlalink
cd "$SCRATCH/cogmaster/tests/roms/src"
"$SCRATCH/wla-build/binaries/wla-z80" -q -o battery.o battery.asm
"$SCRATCH/wla-build/wlalink/wlalink" -r battery.link "$SCRATCH/battery.sms"
wc -c "$SCRATCH/battery.sms"
shasum -a 256 "$SCRATCH/battery.sms"
shasum -a 1 "$SCRATCH/battery.sms"
```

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

## Qualification boundary

The local SMS proof uses only a generated 16 KiB fixture and synthetic test
inputs. It verifies deterministic video and PCM observations, pad and Pause
input, rising-edge Reset behavior, output bounds, and selected refusal paths
against checked-in observation hashes and independent upstream observations.
The same public consumer runs from the relocated installed package while the
checkout and source build are denied. Package mutation controls reject missing
and altered installed artifacts and foreign targets.

This is a windowless macOS arm64 profile qualification. It is not a claim of
general SMS compatibility, commercial game coverage, ROM or BIOS distribution,
performance, or native-player acceptance. Phase 23's hosted run covered its
then-current source. Phase 24's local checks are registered in the canonical
`./scripts/check.sh` route; hosted and native acceptance remain pending the
existing final milestone gate.

## Local verification record

The source qualification measured rollback capture over 64 frames: 293,576
bytes of native scratch storage and about 0.632 ms added per frame, or 3.79% of
the 16.69 ms frame interval. This plan's focused run configured a disposable
macOS arm64 build with Muhtari, GabbaBoy, and Cogmaster enabled. The relocated
install and consumer completed in 4 seconds; its final CTest run reported 4.39
seconds. It ran both installed public tests and 22 package mutation and denial
controls.

The final targeted CTest run passed all nine cases: the four SMS tests,
`instrumentation_scope`, `core_pins`, `core_pins_controls`, `core_notices`, and
`required_result_controls` (17.04 seconds total). The enabled build produced
the required test, target, and route-result manifests, which matched the
expected lists in `scripts/check.sh`. Shell syntax checks, the native workflow
contract check, and all 14 tests in
`node --test tests/browser/workflow-contract.test.mjs` passed. The canonical
`./scripts/check.sh` route was not run locally because it launches native
windows; no hosted or native acceptance run was started in this plan.
