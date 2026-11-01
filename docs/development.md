# Local development

## Required local profile

The current required native profile is macOS on Apple Silicon (`Darwin/arm64`).
The canonical script rejects other OS/architecture combinations. This records
the selected profile; it does not claim that other targets are incompatible or
qualified.

Install or provide:

- A C17 compiler. The selected local profile uses Apple Clang from the macOS
  Command Line Tools or Xcode.
- The macOS SDK and `xcrun`/`sw_vers` utilities supplied by Apple's developer
  tools.
- CMake 3.25 or newer. CTest is included with CMake.
- Git, for the pinned source checkout and source identity.
- Network access to the public `szTheory/nesturbator` Git repository on the
  first configure when its FetchContent source is not already in the build
  tree.

## Build and run required checks

Run this command from the checkout root:

```sh
./scripts/check.sh
```

It configures a Debug build for arm64 using the Clang and SDK selected by
`xcrun`, builds the project's required targets, and runs every required CTest.
The public C consumers include only the SDK header; they do not depend on
implementation-private headers or UI/device libraries. Build products, the
CTest log, and the JUnit report are written under `build/check/`.

The script checks that every required test is registered, discoverable, and
reported as passed. It fails on missing or disabled tests, non-passing test
results (including skips), sanitizer diagnostics, absent reports, or missing
consumer success markers. It checks markers only after CTest has written its
actual log. The build tree records the full source pin
`2338608ab184f040620a30d17756f5e06a42d4e3`; no upstream test suite or campaign
is run.

The nine required modes are:

| Required CTest | Mode and evidence |
| --- | --- |
| `synthetic_tracer` | Runs the public C example through `synthetic-v1`. |
| `synthetic_session` | Compares the prescribed synthetic session against independent literal input, progress, A/V, and in-memory media values. |
| `synthetic_boundaries` | Covers invalid and unsupported requests, limits, exact/short/over output extents, pressure, allocation failures, and unchanged continuation. |
| `oracle_negative_control` | Confirms the synthetic literal oracle rejects its deliberately wrong expected byte. |
| `nesturbator_probe` | Builds the exact pin and creates/destroys an instance through its public C API; this historical probe does not load a cartridge. |
| `nesturbator_session` | Loads the generated NROM, samples input, checks complete-frame RGB24 and silent PCM against literals, then verifies ownership cleanup. Its pass marker is emitted only after the required assertions. |
| `nesturbator_load_failures` | Runs `--load-failures` and compares refused loads and the controlled allocation refusal against same-history session state. |
| `nesturbator_frame_failures` | Runs `--frame-failures` and checks bounded output, terminal JAM reporting, and successful reload recovery. |
| `nesturbator_oracle_negative_control` | Runs the normal real session successfully, then `--wrong-expected-video`; only the ordinary exit 1 and exact literal RGB mismatch diagnostic pass. Each child is bounded to 10 seconds. |

The normal real-session and calibration CTests have 30-second limits. The
canonical route runs all required cases on the selected profile and checks the
real happy-path, failure-mode, and calibration markers after the CTest log
exists. The oracle calibration is separate evidence from the positive real
session.

## Generated real-core fixture identity

The session consumer contains the original project-authored C generator and a
fixed 6502 program. It emits a zero-filled iNES v1 header with one 16 KiB PRG
bank and one 8 KiB CHR bank, copies the program into PRG ROM, and writes the
reset/interrupt vectors as `$8000`. The resulting file is 24,592 bytes. The
generator is original repository content; no upstream helper, ROM/BIOS bytes,
or copied fixture is used.

The default session builds the fixture in memory. To reproduce a file identity,
first build the consumer with the canonical command, then request an explicit
build-tree destination:

```sh
build/check/nesturbator_session --emit-fixture build/check/nesturbator-nrom.bin
shasum -a 256 build/check/nesturbator-nrom.bin
```

Observed SHA-256: `e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235`.
Two independently emitted files compared byte-for-byte and produced this same
hash. The emitter writes only when this explicit mode and destination are
provided; it checks open, write, and close results. Generated payloads belong
under `build/` and are not tracked.

## Current result and evidence limits

The observed local environment is macOS 26.6.2 arm64, Apple Clang 21.0.1.101,
CMake 4.4.3, CTest 4.4.3, and macOS SDK 26.5. These results apply to this local
source build and the exact Nesturbator pin. No current-profile hosted run has
been dispatched; the manual-only workflow remains activation-gated, and the
previously approved hosted run covered the Phase 1 source candidate.

The real consumer proves one generated NROM session and the named in-process
load/frame failures. It does not prove general title or board compatibility,
durable saves, host-write preservation, fresh-process restart, installed or
relocated consumption, browser behavior, another target, or hardware accuracy.
Save and restart evidence remains Phase 3 work; installed consumption remains
Phase 4 work. A native in-process API is not fault containment.
