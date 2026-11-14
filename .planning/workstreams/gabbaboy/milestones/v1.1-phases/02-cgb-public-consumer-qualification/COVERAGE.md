# API Coverage — GabbaBoy v0.3.0 C API

The phase adds one LibFuturo profile over the pinned CGB-CPU-E API. Full core capability coverage is the default; opt-outs below preserve the accepted no-save, no-debug and no-public-ABI boundary.

| capability | decision | reason |
|---|---|---|
| Create and destroy a selected CGB-CPU-E instance | INTEGRATE | The public LibFuturo profile must select the exact CGB software model. |
| Probe ROM and query cartridge execution-mode information | INTEGRATE | Admission and `$143` mode reporting must be checked before replacement load. |
| Load an admitted 32 KiB ROM-only image | INTEGRATE | Generated native-CGB and compatibility fixtures exercise public load behavior. |
| Reset the core while retaining loaded media | OPT-OUT | LibFuturo exposes no reset operation in the selected contract; session creation and close remain the lifecycle boundary. |
| Queue logical input and query its admission clock | INTEGRATE | Frame-level advance-start input uses the core's timestamped event queue. |
| Advance using `gbb_run_audio` and return bounded stereo PCM | INTEGRATE | This is the selected 48 kHz interleaved S16 output path. |
| Advance with `gbb_run` or diagnostics/traces with `gbb_run_ex` | OPT-OUT | The selected host contract needs audio-aware advance only; trace and diagnostic records are not public LibFuturo capabilities. |
| Copy completed CGB color frames with `gbb_copy_frame_rgb555` | INTEGRATE | RGB555 frames are the source for the selected caller-owned RGB24 output. |
| Copy one-byte `gbb_copy_frame` shade frames on CGB | OPT-OUT | One shade byte cannot represent CGB background/object palettes; CGB calls must use RGB555 and the existing DMG route remains unchanged. |
| Set or query the CGB DMG-compatibility palette | OPT-OUT | This phase preserves the pinned default palette and adds no palette configuration surface. |
| Save, size, or restore native machine state | OPT-OUT | Machine snapshots and state formats are outside this phase. |
| Query, copy, import, or generation-track battery RAM | OPT-OUT | Battery persistence and save semantics are outside this phase; the admitted fixture has no external RAM. |
| Catch up an RTC or expose rumble state | OPT-OUT | RTC policy and rumble output are outside the selected profile contract and fixture matrix. |
| Peek native core RAM | OPT-OUT | Acceptance uses the public LibFuturo consumer and independent visible-output oracle, not private-memory observations. |
| Bind core release, build, package and fixture identity | INTEGRATE | Existing CMake metadata and the required-result validator bind the exact source/build and relocated artifact evidence. |

This coverage decision does not broaden the phase's 32 KiB ROM-only matrix, public API/ABI, claims or release scope. The authoritative C API is the checked GabbaBoy v0.3.0 header at `build/check/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h`.
