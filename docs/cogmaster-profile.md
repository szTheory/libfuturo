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
