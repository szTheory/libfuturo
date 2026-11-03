# Phase 7: Silent Interactive Host - Pattern Map

**Mapped:** 2026-11-02
**Files analyzed:** 7 (proposed paths; CONTEXT.md and RESEARCH.md specify responsibilities, not filenames)
**Analogs found:** 5 / 7

The proposed `tests/installed-macos-host/` layout keeps Objective-C and Apple frameworks inside a separate installed consumer. Treat these paths as planning names, not locked decisions. No AppKit host, scheduler, display adapter, or input responder exists in this checkout.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `tests/installed-macos-host/CMakeLists.txt` | config | batch (configure/build/test) | `tests/installed-consumer/CMakeLists.txt` | role-match |
| `tests/installed-macos-host/main.m` | controller | event-driven, request-response, file-I/O | `examples/muhtari/main.c` | partial (public session flow only) |
| `tests/installed-macos-host/LFHostSession.m` | service | streaming, event-driven | `examples/muhtari/main.c` | role-match for C API ownership; no scheduler analog |
| `tests/installed-macos-host/LFInputState.m` | utility | event-driven | — | none |
| `tests/installed-macos-host/LFDisplayAdapter.m` | utility | transform | — | none |
| `tests/installed-macos-host/LFHostTests.m` | test | batch, streaming, file-I/O | `tests/installed-consumer/muhtari_session.c` | role-match for installed API/session assertions; no AppKit test analog |
| `scripts/check.sh` (modify) | utility | batch | `scripts/check.sh` (existing required-result inventory and route) | exact |

## Pattern Assignments

### `tests/installed-macos-host/CMakeLists.txt` (config, batch)

**Analog:** `tests/installed-consumer/CMakeLists.txt` (tracked).

Use the existing installed-package lookup and imported target. The Phase 7 project must be a separate CMake project so Objective-C and Apple frameworks remain local to the host. Do not add AppKit or Objective-C to the root SDK project.

**Package resolution and linking pattern** (`tests/installed-consumer/CMakeLists.txt`, lines 80-86 and 224-226; excerpt also recorded verbatim in `07-RESEARCH.md`):

```cmake
find_package(libfuturo CONFIG REQUIRED
  PATHS "${_expected_prefix}/lib/cmake/libfuturo"
  NO_DEFAULT_PATH
)

target_link_libraries(muhtari_disabled_consumer PRIVATE
  libfuturo::libfuturo)
```

Keep the relocated-prefix checks and blocked checkout/build paths from the existing consumer setup. Add the selected Apple frameworks only to the host executable. The root project declaration in `CMakeLists.txt:1-2` is `project(libfuturo VERSION 0.1.0 LANGUAGES C)` and is a boundary to preserve.

### `tests/installed-macos-host/main.m` (controller, event-driven / file-I/O)

**Analog:** `examples/muhtari/main.c` (tracked; CLI consumer, not AppKit).

Use this only for the public API session flow and bounded content ownership. Keep panel callbacks, keyboard responders, window lifecycle, and UI presentation on the main thread; route instance work to `LFHostSession`'s serial owner.

**Imports** (lines 1-8):

```c
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <libfuturo/libfuturo.h>
```

**Bound-before-allocation and exact-read pattern** (`read_content`, lines 43-84):

```c
input = fopen(path, "rb");
if (input == NULL) {
  (void)fprintf(stderr, "muhtari_host: could not open content file\n");
  return 0;
}
if (fseek(input, 0L, SEEK_END) != 0 || (file_size = ftell(input)) <= 0L ||
    (uintmax_t)file_size > (uintmax_t)maximum_bytes ||
    (uintmax_t)file_size > (uintmax_t)SIZE_MAX ||
    fseek(input, 0L, SEEK_SET) != 0) {
  (void)fprintf(stderr, "muhtari_host: content size is invalid or exceeds profile bound\n");
  (void)fclose(input);
  return 0;
}
```

The current helper is a size/read example, not a complete Phase 7 reader: add regular-file validation, use one opened descriptor for validation and reading, and retain the phase's empty, short-read, and over-limit cases. Keep diagnostics generic; never log the selected path or content.

**Profile selection and successful-load ownership** (`main`, lines 255-281):

```c
if (!read_content(argv[1], profile.max_content_bytes, &content,
                  &content_size)) {
  goto cleanup;
}

const lf_status status = lf_create("muhtari-ntsc-v1", NULL, &instance);
/* Check status and instance before continuing. */
load_request.content_data = content;
load_request.content_size_bytes = content_size;
/* Call lf_load and check load_result before releasing caller-owned bytes. */
free(content);
content = NULL;
```

Both `--content` and the Open panel should converge on the shared bounded reader and this default-profile load path. Keep cleanup safe when loading fails before an instance exists.

### `tests/installed-macos-host/LFHostSession.m` (service, streaming)

**Analog:** `examples/muhtari/main.c` (tracked).

The example establishes profile query, one instance, host-provided output spans, input-before-advance, and destruction. Its `main` is synchronous; do not copy its threading model into AppKit.

**Input and bounded advance** (lines 87-120):

```c
lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
lf_run_request request = {
    .struct_size = sizeof(request),
    .work_units = 1U,
    .video_data = video,
    .video_capacity_bytes = video_capacity,
    .video_stride_bytes = video_stride,
    .audio_data = audio,
    .audio_capacity_samples = audio_capacity,
};

if (lf_set_input(instance, &input) != LF_OK) {
  (void)fprintf(stderr, "muhtari_host: logical input update failed\n");
  return 0;
}
const lf_status status = lf_advance(instance, &request, &result);
```

For Phase 7, serialize every `lf_*` call and buffer lifetime on one private queue, snapshot the latest logical input immediately before `lf_advance`, submit at most one frame, and pass the profile's 801-sample audio scratch span even though samples are discarded. Keep output storage separate from immutable display snapshots.

**Cleanup ordering** (`main`, lines 323-333):

```c
cleanup:
  free(content);
  free(video);
  free(audio);
  {
    const lf_status status = lf_destroy(&instance);
    if (status != LF_OK || instance != NULL) {
      (void)fail("instance destruction", status);
      exit_code = 1;
    }
  }
```

Adapt the ownership principle, not the synchronous order: mark stopping before timer work can reserve another call, then destroy and release session buffers on the serial owner after in-flight guest work returns. Complete window close/termination asynchronously on the main thread.

### `tests/installed-macos-host/LFInputState.m` (utility, event-driven)

**No analog found.** No tracked AppKit responder or keyboard-state implementation exists.

Implement the fixed two-port mask from `07-CONTEXT.md` in the game view's responder chain. Apply and clear state on key-down/up and clear all held keys on first-responder, window-key, and app-active resignation. Do not add a global monitor or configurable mapping. The closest behavioral contract is `docs/muhtari-profile.md`'s `LF_INPUT_AT_ADVANCE_START` rule; the session service should sample this state immediately before each advance.

### `tests/installed-macos-host/LFDisplayAdapter.m` (utility, transform)

**No analog found.** The repository has raw INDEX8 output/oracle code, but no palette conversion, AppKit view, bitmap packing, or scaling implementation.

Keep raw bytes untouched and produce a separate immutable display surface. Source the warm NTSC table only from the exact Muhtari pin recorded in `07-CONTEXT.md` / `07-RESEARCH.md`; carry its MIT and BSD-3-Clause notices. Verify channel byte order, row stride/orientation, literal RGB values, 320:242 aspect, letterboxing, and nearest scaling. Describe colors as an emulator approximation. `tests/installed-consumer/muhtari_oracle.h` is a raw-index oracle, not an RGB presentation implementation.

### `tests/installed-macos-host/LFHostTests.m` (test, batch / streaming)

**Analog:** `tests/installed-consumer/muhtari_session.c` (tracked).

Use its public installed-consumer setup and profile assertions to structure the end-to-end host checks. Its `profile_matches` function checks the selected profile contract before running fixture cases.

**Profile guard** (lines 33-62):

```c
return profile->profile_id != NULL &&
       strcmp(profile->profile_id, "muhtari-ntsc-v1") == 0 &&
       profile->core_id != NULL && strcmp(profile->core_id, "muhtari") == 0 &&
       profile->max_work_units == 1U &&
       profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
       profile->video_format == LF_VIDEO_INDEX8 &&
       profile->video_width == VIDEO_WIDTH &&
       profile->video_height == VIDEO_HEIGHT &&
       profile->frame_rate_numerator == 39375000U &&
       profile->frame_rate_denominator == 656711U &&
       profile->max_audio_samples_per_call == 801U &&
       profile->max_content_bytes == 1048704U;
```

Extend coverage for the host-specific seams: reader boundaries, key mapping and focus clearing, injected-clock deadline skipping, blocked-call close ordering, actual display-surface RGB/geometry, and retry to idle after a bad load. Existing `muhtari_session.c` and `muhtari_oracle.h` prove the public C session and raw INDEX8 path only; they do not prove AppKit behavior or RGB presentation.

### `scripts/check.sh` (utility, batch)

**Analog:** `scripts/check.sh` itself (tracked; extend the required inventory and route in place).

The script has explicit expected CTest names, target names, and required consumer route rows (`scripts/check.sh:227-315`). Add the host consumer and its required results at each matching gate. Keep the actual host run on the relocated package and make missing/unsupported host evidence fail the canonical check as specified by research.

## Shared Patterns

### Installed public-consumer boundary

**Source:** `tests/installed-consumer/CMakeLists.txt:80-86,224-226` and `examples/muhtari/main.c:207-280`.
**Apply to:** Host CMake project and session service.

Resolve only `libfuturo::libfuturo` from the moved prefix. Query and select only `muhtari-ntsc-v1`; use its profile-provided limits and output geometry. The generated diagnostic is test input only; the UI must not branch on diagnostic identity.

### Content bounds and ownership

**Source:** `examples/muhtari/main.c:35-84,255-281,323-333`.
**Apply to:** Shared path/panel content reader and session load/cleanup.

Reject before allocating, read exactly the checked size, pass caller bytes to `lf_load`, and release them after successful load because the profile copies accepted content. Add regular-file and one-descriptor checks beyond the current example. On load error, follow the same stop-and-destroy lifecycle as close and return to idle.

### Guest call order and output ownership

**Source:** `examples/muhtari/main.c:87-120,283-321`; ownership contract in `docs/contract.md`.
**Apply to:** Session service and scheduler.

One serialized owner performs `lf_set_input`, `lf_advance`, and destroy. Supply bounded INDEX8 and PCM spans on every positive advance; the silent host discards PCM but still allocates capacity for 801 samples. Publish a copy/snapshot before the next advance can overwrite source memory.

### No UI, scheduler, or renderer analog

**Source:** None in tracked code. `examples/muhtari/main.c` is a synchronous CLI and must not be presented as a threading or UI pattern.
**Apply to:** Responder, timer, window lifecycle, and display implementation.

Use the accepted design in `07-CONTEXT.md` and the API references and verification plan in `07-RESEARCH.md`: main-thread AppKit handling, private serial guest queue, monotonic absolute rational deadlines with expired-deadline skipping, asynchronous teardown, and nearest-filter aspect-preserving presentation.

## No Analog Found

| File/Concern | Role | Data Flow | Reason |
|--------------|------|-----------|--------|
| `LFInputState.m` | utility | event-driven | No AppKit responder, key-state, or focus-loss implementation exists. |
| `LFDisplayAdapter.m` | utility | transform | Raw INDEX8 oracle exists, but no palette conversion or native presentation path exists. |
| Native timer and close coordinator (inside `LFHostSession.m` or a separate file) | service | event-driven / streaming | Existing C consumers are synchronous; there is no serial guest queue, rational host timer, or asynchronous close barrier. |

## Metadata

**Analog search scope:** `examples/`, `tests/`, `scripts/`, root `CMakeLists.txt`, and phase 7 context/research.
**Tracked-source gate:** All named analogs were verified with `git ls-files`; no generated/runtime mirror paths are referenced.
**Pattern extraction date:** 2026-11-02
