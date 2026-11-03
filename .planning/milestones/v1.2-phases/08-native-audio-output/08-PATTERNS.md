# Phase 08: Native Audio Output - Pattern Map

**Mapped:** 2026-11-03
**Files analyzed:** 10 proposed host, test, evidence and documentation paths
**Analogs found:** 9 / 10 (no current AVAudioPlayerNode output or scheduled-buffer pool exists)

Phase 08 extends the existing relocated macOS host. Keep libfuturo's SDK C-only and unchanged. The session's serial owner copies each validated PCM result into a free, preallocated player buffer and schedules it in guest order. AVAudioPlayerNode owns playback sequencing; the host owns a bounded pool and generation-tagged completion accounting. No app-owned render callback is needed.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `tests/installed-macos-host/LFAudioBufferPool.h` / `.c` | utility / model | streaming | `LFHostSession.m` latest-frame mailbox and `LFHostTimingTests.m` lifecycle counters; no buffer pool exists | partial |
| `tests/installed-macos-host/LFAudioOutput.h` / `.m` | service | event-driven / streaming | `LFHostSession.m` timer and ordered stop ownership | partial |
| `tests/installed-macos-host/LFHostSession.m` | service | streaming / request-response | existing `LFHostSession.m` | exact |
| `tests/installed-macos-host/LFHostAudioTests.m` | test | streaming / batch | `LFHostTimingTests.m` and `LFHostTests.m` | role-match |
| `tests/installed-macos-host/main.m` | controller | event-driven | existing AppKit controller/session callbacks in `main.m` | exact |
| `tests/installed-macos-host/CMakeLists.txt` | config | batch | existing standalone installed-consumer project | exact |
| `tests/installed-macos-host/run-native-smoke.sh` | test harness | process/event-driven | existing native-window smoke wrapper | exact |
| `tests/installed-consumer/relocate-consumer.sh` | integration harness | batch / file I/O | existing macOS-host relocation section | exact |
| `cmake/CheckMacOSHostEvidence.cmake` | evidence validator | batch / file I/O | existing required-marker and digest-bound CTest validation | exact |
| `scripts/check.sh`, `docs/native-macos-host.md` | utility / documentation | batch / reference | current canonical host route and host guide | exact |

## Pattern Assignments

### `LFAudioBufferPool.h` / `.c` (utility/model, streaming)

**Analog:** `tests/installed-macos-host/LFHostSession.m` (tracked) for owner-queue boundaries and `LFHostTimingTests.m` for bounded state/order assertions. No scheduled PCM pool exists.

The pool is C-only bookkeeping: fixed slot state, claim tokens, generation identity, outstanding count, and counted drop-newest decisions. Preallocated `AVAudioPCMBuffer` objects belong to the Objective-C `LFAudioOutput` layer; do not put AVFAudio objects or device concepts in the C module.

`LFHostSession.m:138-139` establishes one serial guest owner:

```objc
_queue = dispatch_queue_create("org.libfuturo.host.guest", DISPATCH_QUEUE_SERIAL);
_callbackQueue = callbackQueue != nil ? callbackQueue
                                     : dispatch_get_main_queue();
```

`LFHostSession.m:224-232` shows the reusable scratch spans passed to the profile:

```objc
lf_run_request request = {
    .struct_size = sizeof(request),
    .work_units = 1U,
    .video_data = _video,
    .video_capacity_bytes = _videoBytes,
    .video_stride_bytes = 320U,
    .audio_data = _audio,
    .audio_capacity_samples = _audioCapacity,
};
```

The owner must copy only the validated `audio_produced_samples` from `_audio` before a later `lf_advance` reuses it. Set each scheduled `AVAudioPCMBuffer.frameLength` to the actual packet size: the first interval is 54 frames and steady intervals are 800 or 801 frames. Never pad startup to 801 or synthesize missing packets.

Use a small fixed number of slots, unique generation/claim tokens, checked slot transitions, and lock-free atomics for completion retirement and outstanding/drop counts. When no slot is free, drop and count the newest whole packet without blocking the guest owner or allocating more buffers. Research's initial sizing hypothesis is five slots of 801 frames each and a three-buffer prime using actual 54/800/801-frame packets; keep those values adjustable and measure startup delay and drops because no latency target is set. Completion handlers may not be serialized, so tests should exercise reordered and concurrent retirement without assuming callback order.

**Important non-analog:** `LFHostSession.m:288-292` makes an `NSData` copy only for the optional test observer. That is not the production audio path.

---

### `LFAudioOutput.h` / `.m` (service, event-driven / streaming)

**Analog:** `tests/installed-macos-host/LFHostSession.m` for session ownership and asynchronous stop; no AVFAudio output module exists.

Use `AVAudioEngine`, `AVAudioPlayerNode`, `AVAudioFormat`, and preallocated `AVAudioPCMBuffer` objects. Configure the source buffers as native-endian signed Int16, mono, interleaved, 48 kHz; connect PlayerNode through the engine mixer to the output node and check live output hardware format separately. Schedule each filled buffer at `nil` time on the session's serial owner so AVAudioPlayerNode preserves scheduling order.

Use `.dataConsumed` for ordinary slot reuse: the player no longer needs the scheduled buffer's data. The live relocated smoke should separately request `.dataPlayedBack` and require that completion for generated nonzero diagnostic PCM. This establishes framework playback progress on a live system output route; it does not establish physical speaker playback.

Apple does not document the completion handler's queue or serialization. Treat it as callback-sensitive: perform only bounded C atomic slot retirement for its unique token. It must not call libfuturo, touch AppKit/UI or the graph, stop the player, log, allocate, dispatch, block, or perform I/O. Retain the pool and callback context until PlayerNode and engine stop have completed and every outstanding completion has retired.

Use existing ordered lifecycle ownership as the control-path analog (`LFHostSession.m:696-745`). Disarm this generation and reject new schedules, let an in-flight owner call finish, stop PlayerNode, stop AVAudioEngine separately, then wait asynchronously for outstanding completion handlers before releasing the pool or session scratch and destroying the instance. PlayerNode stop clears scheduled events but does not stop the engine/hardware; do not call stop from a completion handler.

---

### `LFHostSession.m` (service, streaming / request-response)

**Analog:** the same file; Phase 08 adds scheduling immediately after its current result validation.

The existing advance path reserves one guest call, supplies 801 PCM samples of scratch, validates result status/count, and publishes immutable output (`LFHostSession.m:220-295`). Add the pool claim/copy/schedule only after validation and before `_audio` can be reused. Keep every libfuturo call, scheduler decision, and buffer scheduling command on the existing serial owner. Do not move `lf_advance` to a PlayerNode completion handler.

Use a fresh pool per session generation. A delayed completion may retire only the exact slot/token it owns; it must not free a slot claimed by a later session. Preserve the current public session contract and observer seam; the audio behavior remains private to the installed host.

---

### `LFHostAudioTests.m` (test, streaming / batch)

**Analogs:** `tests/installed-macos-host/LFHostTimingTests.m` and `LFHostTests.m` (tracked).

`LFHostTimingTests.m:565-620` uses barriers, a main-queue sentinel, duplicate-stop requests, and explicit event-order comparisons to prove an in-flight call drains before destruction and buffer release. Reuse that lifecycle style with PlayerNode scheduled buffers and completion accounting.

Use the existing generated Muhtari diagnostic and independent session oracle (`LFHostTests.m`) for real produced PCM. Add pool tests for exact 54/800/801 frame lengths, ownership/exhaustion/drop counts, duplicate or stale token rejection, generation isolation, and completion order independence. Add AVAudioEngine manual-rendering coverage using AVAudioPlayerNode to verify configured format, sample order, completion retirement, and clean stop without querying an audio device. Offline rendering is deterministic but does not qualify live output.

The existing registered `native_lifecycle` test is the lifecycle analog. Extend its close-during-playback case to require scheduling disarm, PlayerNode stop, engine stop, outstanding completion retirement, then destroy/release once.

---

### `main.m` (controller, event-driven)

**Analog:** `tests/installed-macos-host/main.m` (tracked).

AppKit owns window/open/close events on its main thread and delegates session work through completion blocks. Start PlayerNode playback only after successful session open and the selected real-buffer prime. Route engine/player setup failures through the existing controlled error/close path. On close, request the ordered session/audio stop asynchronously; never wait synchronously on AppKit for guest work or buffer completions. Extend the private smoke route; ordinary content handling remains profile-driven and content-agnostic.

---

### `CMakeLists.txt` (config, batch)

**Analog:** `tests/installed-macos-host/CMakeLists.txt` (tracked), plus the moved-prefix package assertions in `tests/installed-consumer/CMakeLists.txt`.

The standalone host already keeps Objective-C and C17 out of the root SDK (`CMakeLists.txt:1-7`):

```cmake
project(libfuturo_installed_macos_host LANGUAGES C OBJC)
include(CTest)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
```

Link AVFAudio only to host/output/test targets. Preserve `find_package(libfuturo ... NO_DEFAULT_PATH)`, moved-prefix assertions and compiler warnings. Register pool/manual-render tests and require them in the fresh host CTest inventory. Add every new executable to `relocate-consumer.sh`'s explicit build target list.

---

### `run-native-smoke.sh` and `relocate-consumer.sh` (test/integration harnesses, process and file evidence)

**Analogs:** the existing tracked host process runner and relocated consumer route.

`run-native-smoke.sh` launches through the exact-instance supervisor, validates private result markers, and confirms app termination before returning (`run-native-smoke.sh:147-205`). Extend this route with generated diagnostic playback. Its result must include source format, nonzero output-node hardware format, at least one `.dataPlayedBack` completion, pool-drop count, and clean PlayerNode/engine stop. `.dataPlayedBack` proves the framework reported playback progress; it does not prove sound reached physical speakers.

`relocate-consumer.sh:727-745, 810-890` runs a fresh CTest inventory with `--no-tests=error`, checks exact result markers, records structured report fields, sanitizes evidence, and hashes the report artifacts. Add the new CTest names and exact audio marker to this same route, including missing-marker controls. Keep output limited to format, counts and statuses; never log PCM, caller content or local paths.

---

### `CheckMacOSHostEvidence.cmake` / `scripts/check.sh` / `docs/native-macos-host.md` (validator, required command, documentation)

**Analogs:** current required-marker validator, canonical installed-host result row, and native host guide.

`CheckMacOSHostEvidence.cmake:246-275` declares exact required markers; its synthetic valid report/log controls are around lines 717-745. Add the live audio marker to both the real evidence contract and positive control, then add controls proving absent or changed audio evidence is rejected. Preserve identity-bound report/log digests and the exact CTest inventory.

Keep `./scripts/check.sh` as the single canonical verification command (`scripts/check.sh:243,451-478`), extending its required result/marker inventory without another top-level SDK build or duplicate native launch. Update `docs/native-macos-host.md` to describe scheduled PCM blocks and the measured system-output boundary, while stating that speaker playback, loopback and listening quality were not tested.

## Shared Patterns

### PCM ownership and lifecycle

**Source:** `tests/installed-macos-host/LFHostSession.m:138-139, 220-295, 696-745`; `LFHostTimingTests.m:565-620`.

- The serial session owner is the only producer and scheduler. It copies the exact produced count from reusable scratch into a free preallocated player buffer.
- AVAudioPlayerNode preserves packet order. The C pool bounds queued blocks and accounts for each generation/slot token.
- Completion handlers are treated as unsynchronized callback-sensitive work: bounded atomic retirement only; no guest calls, UI, stop, blocking, or buffer free.
- Shutdown disarms the generation, drains a reserved guest call, stops PlayerNode and engine separately, waits for completion retirement, then destroys/releases once. A hung trusted core can still delay shutdown without a time bound.

### Installed consumer and evidence

**Source:** `tests/installed-macos-host/CMakeLists.txt:30-40, 115-147, 338-347`; `tests/installed-consumer/relocate-consumer.sh:699-735, 821-845`; `cmake/CheckMacOSHostEvidence.cmake:246-275`.

- Exercise the actual relocated `libfuturo::libfuturo` package through the existing host consumer. Keep AVFAudio host-only; do not alter the SDK target or public C API.
- Use generated diagnostic PCM at the installed-consumer boundary. Manual PlayerNode rendering checks deterministic sample delivery; a live relocated smoke separately requires `.dataPlayedBack` and a valid active output-node hardware format.
- A live smoke failure/unavailable route leaves HOST-05 unqualified. Offline rendering is not live output evidence, and `.dataPlayedBack` does not prove physical speaker audibility.
- Preserve exact required markers, fresh CTest inventory, digest-bound reports/logs and calibrated missing-marker controls.

## No Analog Found

| File/concern | Role | Data Flow | Reason |
|---|---|---|---|
| `LFAudioBufferPool.h/.c` | utility/model | streaming | No fixed AVAudioPCMBuffer slot-state, token, or outstanding-count pool exists. Keep C state separate from Objective-C AVFAudio buffer objects. |
| `LFAudioOutput.h/.m` | service | event-driven/streaming | No PlayerNode scheduling or AVAudioEngine output lifecycle exists. The session teardown is only a sequencing analog. |

**Analog search scope:** tracked `tests/installed-macos-host`, `tests/installed-consumer`, `cmake`, and `scripts`; candidate analog paths checked with `git ls-files`.
**Pattern extraction date:** 2026-11-03
