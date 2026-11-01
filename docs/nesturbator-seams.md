# nesturbator source and adapter seams

## Exact source and rights

The adapter links the public `szTheory/nesturbator` source commit
`2338608ab184f040620a30d17756f5e06a42d4e3` from
`https://github.com/szTheory/nesturbator.git`. CMake fetches it under the local
build tree, rejects `FETCHCONTENT_SOURCE_DIR_NESTURBATOR`, and checks the
acquired Git origin, full `HEAD`, and clean source state before configuration.
The embedded project provides the static target `nesturbator::nesturbator`;
its runner, libretro core, tools, tests, and release packaging are not added.

The pinned source is MIT licensed, copyright 2026 nesturbator contributors.
No upstream implementation or fixture is copied into libfuturo. Keep the
upstream license and copyright notice with any later source or binary
redistribution that includes this statically linked library.

## Compatibility is not one promise

| Surface | Current evidence and limit |
|---|---|
| libfuturo source API | Experimental. Names, declarations, and behavior may change; this plan makes no stability promise. |
| Binary ABI | No stable plugin ABI or cross-build binary compatibility is promised. This integration links a source-built static library into the host process. |
| nesturbator behavior | The public header reports behavior revision 9, separately from ABI version 1 and library version 0.1.12. The full source pin identifies the tested code, not interchangeable behavior across revisions. |
| Persistent media | The source core exposes a mutable battery-backed memory span, but libfuturo reports media-copy unsupported in this profile. This phase does not prove save compatibility or host persistence. |
| Snapshots | The public adapter reports snapshot support as unavailable. The source header's state format version 3 is not an interchangeability promise. Restore remains optional future work. |

The complete selected profile, public ownership rules, limits, and status
postconditions are in [nesturbator-profile.md](nesturbator-profile.md).

## Source facts and adapter mapping

The left column records source/header contracts for the exact pin. The right
column describes the libfuturo boundary; measured behavior is listed separately
below.

| Seam | Pinned source fact | Adapter boundary |
|---|---|---|
| Load | The core accepts a bounded set of iNES v1/NES 2 profiles, rejects malformed or unsupported cartridges with `NESTURBATOR_ERR_CARTRIDGE`, and leaves the active cartridge unchanged on every refusal. Its 64 MiB maximum is checked before cartridge allocation. | The adapter checks request/configuration and content-size limits before the core call. It maps core-refused content to `LF_INVALID_ARGUMENT`, unavailable configuration to `LF_UNSUPPORTED`, oversize content to `LF_LIMIT_EXCEEDED`, and allocator refusal to `LF_RESOURCE_EXHAUSTED`. Metadata and pending input reset only after a successful load. |
| Allocator | The public allocator is used at instance creation and cartridge load, not during frame execution. Load allocates/copies a candidate before replacing the existing cartridge. | The host's paired allocator hooks see adapter scratch plus forwarded core allocations. The consumer injects failure at the observed successful-load allocation position and compares later frame output against a same-history control. |
| Input | Two NES button masks are sampled when `nesturbator_run_frame` starts. | The adapter stores pending 16-bit port masks and applies them before the next positive frame call. No sub-frame input update is promised. |
| Guest time | Work is frame-oriented. Reported half-master-clock ticks and frame number are cumulative; instruction completion can overshoot the nominal frame target. | `actual_units` and `cumulative_units` count completed frames. `cumulative_core_ticks` remains a separate cumulative source measurement, never per-call work or a wall-time deadline. |
| Video | The caller supplies `uint16_t` pixels for 256×240 output and a pitch in pixels. The core API has no allocation-capacity argument. | The adapter owns bounded native scratch, converts through the pinned public palette into RGB24 R/G/B bytes, checks host stride/extent, and publishes only a complete frame. |
| Audio | Caller-owned mono signed-16 PCM at 48,000/1 Hz; completed frames produce 798 or 799 samples. | The adapter reserves 799 native samples, requires that conservative capacity before positive work, and copies only the produced sample count. |
| JAM | `NESTURBATOR_STOP_JAM` is latched. Frame output fields are not written; the core may have advanced internally before stopping. | The adapter returns `LF_OK` with `LF_STOP_CORE_HALTED`, no newly completed frame, invalid current A/V and tick validity, and untouched host buffers. It retains only the last valid cumulative tick value as history. Successful load clears the latch; failed load does not. |
| Battery memory | `nesturbator_get_memory` returns a mutable pointer whose lifetime ends at unload, later successful load, or destroy. The core does no file I/O. | libfuturo reports in-memory media copy unsupported for this profile in Phase 2; no save import/export or durable acknowledgment is claimed. |

## Generated fixture provenance and identity

`tests/nesturbator_session.c` contains an original project-authored generator
and a fixed 6502 program. It creates a zero-filled iNES v1 header with one
16 KiB PRG bank and one 8 KiB CHR bank, copies the fixed program into PRG ROM,
and writes the reset/interrupt vectors as `$8000`. The generated NROM is
24,592 bytes. The C generator is original test content under this repository's
Apache-2.0 license. No upstream helper, commercial ROM, BIOS, or protected
content is copied or tracked.

The frame-failure mode derives a second in-memory image from that generator.
It inserts a port-0 B serial-bit check and a `$02` JAM opcode. The normal frame
path remains available with B released; pressing B reaches JAM after an
already completed frame. Both variants are generated in memory during normal
tests, so no raw cartridge bytes are tracked.

The consumer implements an explicit file-emission mode for the reproducible
SHA-256 recipe:

```sh
build/check/nesturbator_session --emit-fixture build/check/nesturbator-nrom.bin
shasum -a 256 build/check/nesturbator-nrom.bin
```

The observed SHA-256 is
`e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235` for the
24,592-byte output. Two emitted files compared byte-for-byte and produced the
same hash. This explicit command requests a build-output file; it is not the
default consumer path. It checks open, write, and close failures, and normal
CTest runs generate bytes in memory without writing ROM files.

## Measured local consumer evidence

`./scripts/check.sh` is the canonical local command and the command reached by
the existing project workflow. It builds only the pinned static library and
libfuturo-owned targets; it does not run Nesturbator's upstream tests or
campaigns. The required CTests include the generated happy-path session,
`nesturbator_load_failures`, `nesturbator_frame_failures`, and
`nesturbator_oracle_negative_control`, alongside the existing synthetic and
source-identity checks. The calibration runs the ordinary literal comparison
successfully, then changes one expected red byte and requires the exact
row/pixel/channel mismatch with exit status 1.

The regular real consumer loaded the generated NROM, supplied input, advanced
eight frames, compared literal RGB24 and silent PCM, and reported 5,718,168
source-reported half-master-clock ticks with 799 samples in its last frame.
The load-failure mode checks malformed/truncated and unsupported-board content,
invalid records and pointers, empty and extent-boundary content, unsupported
configuration, caller storage, active metadata, and one injected forwarded
load allocation failure against matched histories. The valid generated NROM
load uses one caller-allocator allocation in the observed pin.

The frame-failure mode checks no-load and zero-work effects, record/input
rejections, one-frame work limits, short/exact/over video capacities, minimum
and padded stride, both `SIZE_MAX` extent-overflow paths, audio capacities
0/798/799/800, untouched padding/tails, and same-history continuation. Its
generated JAM case verifies withheld partial outputs/ticks, repeated halted
calls, preservation across refused load, and recovery after successful load.

The measured environment is local macOS 26.6.2 arm64, Apple Clang 21.0.1.101,
CMake/CTest 4.4.3, and macOS SDK 26.5. These results do not qualify another
target, installed consumer, hardware accuracy, or hosted CI.

## Historical bounded lifecycle probe

Plan 02-01's original bounded probe remains a useful history record: it checks
the compiled source revision, creates an instance with the zeroed public
configuration, destroys it, and prints the lifecycle marker. By itself, that
probe does not load content or exercise a frame. The later public session and
failure modes above extend its scope; the historical create/destroy result is
not presented as the current acceptance boundary.

The existing single approved hosted macOS run allowance is spent. No hosted
dispatch or retry, hardware run, sibling-repository edit, or upstream
operational run is authorized by these local checks.
