# Phase 08: Native Audio Output — Research

**Researched:** 2026-11-03
**Domain:** Native macOS audio output with AVFAudio
**Confidence:** MEDIUM

## User Constraints

- No Phase 08 `CONTEXT.md` was found. The user chose to continue without a separate discussion and research the macOS audio path.
- The locked phase requirement is: “Returned Muhtari signed-16 mono PCM at 48 kHz is delivered through the macOS audio path, and the audio callback makes no libfuturo calls.” [VERIFIED: `.planning/REQUIREMENTS.md:20`]
- Keep the work on the relocated installed macOS arm64 host and the existing profile. The host source checks `strcmp(_profile.profile_id, "muhtari-ntsc-v1") != 0`; the host document calls it “a local macOS arm64 consumer.” The roadmap says “Apple system frameworks and a thin Objective-C host shell” and “No new API requirement is created.” [VERIFIED: `tests/installed-macos-host/LFHostSession.m:194-205`; `docs/native-macos-host.md:3-5`; `.planning/ROADMAP.md:98`]
- The qualification boundary remains local macOS arm64. The roadmap says “no hardware checks, sibling work, publication, or release is authorized.” [VERIFIED: `.planning/ROADMAP.md:99`]
- Phase 07’s context says “This phase is silent. A positive lf_advance still needs its bounded host-owned PCM output buffer, but Phase 7 discards those samples and opens no audio device. Phase 8 owns native audio output.” [VERIFIED: `.planning/phases/07-silent-interactive-host/07-CONTEXT.md:11`]
- Do not alter Phase 07 verification state. The active roadmap says “Open pending Phase 7 verifier review. Plan execution does not close the phase gate.” [VERIFIED: `.planning/ROADMAP.md:70`]
- The active state file says `"current_phase: 8"` and `"status: planning"`, and records `"Plan: Not started"`. [VERIFIED: `.planning/STATE.md:5-7,32-34`]

## Project Constraints (from AGENTS.md)

- Keep the core in-process and trusted; AGENTS.md says “The accepted initial deployment uses selected trusted core libraries linked into the host process” and “An in-process native API is not a sandbox.” Do not describe error handling as crash containment. [VERIFIED: `AGENTS.md:29-31`]
- Keep AVFAudio inside the native host. AGENTS.md says “Keep core semantics independent of device APIs, UI frameworks, account services and application configuration files.” The roadmap also says “host framework dependencies remain outside the SDK's mandatory runtime surface.” [VERIFIED: `AGENTS.md:31`; `.planning/ROADMAP.md:98`]
- Specify ownership, guest time, lifetimes, errors, limits, and side effects. The current phase boundary says close “waits for an in-flight call to return” and “cannot promise bounded shutdown if that call hangs.” [VERIFIED: `AGENTS.md:30`; `.planning/ROADMAP.md:101`]
- Keep the dependency surface small. AGENTS.md says “Prefer a small flat dependency surface and explicit domain boundaries.” No third-party audio package is justified for this host-private transfer. [VERIFIED: `AGENTS.md:32`]
- Use only the generated/licensed fixture for automated PCM evidence and keep caller content, PCM, and private paths out of tracked files and logs. AGENTS.md says “Keep PII, credentials, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures. Use generated/licensed test content.” [VERIFIED: `AGENTS.md:41`]
- Add the audio proof to the canonical installed consumer route and retain critical negative controls. AGENTS.md says “Use the same canonical commands locally and in CI” and “Verify behavior at the shipped consumer boundary, happy/error/boundary cases and critical negative controls.” [VERIFIED: `AGENTS.md:37`]
- Keep main-thread AppKit work separate from guest ownership. The Phase 07 pattern says “route instance work to `LFHostSession`'s serial owner.” Audio integration may share only the dedicated transfer ring with its callback. [VERIFIED: `.planning/phases/07-silent-interactive-host/07-PATTERNS.md:47`]

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HOST-05 | Returned Muhtari signed-16 mono PCM at 48 kHz is delivered through the macOS audio path, and the audio callback makes no libfuturo calls. | AVAudioSourceNode connected to AVAudioEngine’s output graph; a bounded preallocated SPSC handoff from the existing serial session owner; offline callback tests plus a local live system-output smoke. |
</phase_requirements>

## Summary

The smallest suitable system path is `AVAudioEngine` with an `AVAudioSourceNode` feeding the engine mixer and output node. Apple documents the source-node render block as the callback that supplies samples; it receives a requested frame count and output buffers, and device rendering may invoke it on a real-time thread. The source node’s format is set by its connection format. Apple also documents manual offline rendering, which uses the same engine graph without connecting to audio hardware. [CITED: [AVAudioSourceNode](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [render block](https://developer.apple.com/documentation/avfaudio/avaudiosourcenoderenderblock), [offline processing](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing)]

**Primary recommendation:** add a host-private, fixed-capacity, single-producer/single-consumer sample ring. On the session’s serial owner queue, copy exactly the produced S16 samples from `_audio` into that ring before the next `lf_advance` can reuse `_audio`. The source-node callback only reads available samples, zero-fills any shortfall, and updates bounded atomic counters. Keep all libfuturo calls and Objective-C work on the existing non-audio queues. On close, disarm the audio generation, stop scheduling, let the owner queue drain, stop the audio engine, and only then destroy the instance and release its buffers. This is an inference from the current host ownership model and Apple’s callback constraints. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:138-139`, `:224-232`, `:253-255`; CITED: [AVAudioSourceNode callback guidance](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [AVAudioEngine stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29)]

The most important unresolved environment fact is whether a live macOS output route is available when the canonical check runs. Manual rendering can deterministically prove source format, callback sample order, underflow handling, and stop-gate behavior without an audio device. It cannot prove the live output node is enabled or that a realtime callback has quiesced. Keep one local real-time smoke that checks the output node’s hardware format, starts the engine, observes real callback consumption, and stops cleanly. If no system output is available, report HOST-05 as unqualified; do not mark the device route as passed based on offline rendering. Physical speaker playback, loopback capture, and subjective listening are outside the approved scope. [CITED: [AVAudioEngine outputNode](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode), [manual rendering](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing)]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Guest advance and PCM staging | Native host session owner queue | libfuturo core | The serial owner calls the installed API and copies the result out of its reusable scratch buffer. |
| Continuous PCM rendering | Native audio callback | Host-private SPSC ring | The callback only consumes already prepared PCM and must not perform guest work or wait for the producer. |
| Format negotiation and system output | macOS AVFAudio / output device | Native host | The host selects the profile’s source format and AVFAudio connects it to the active system output format. |
| Window close and teardown | AppKit host control path | Session owner queue and audio engine | UI requests shutdown; the owner queue drains guest work and the engine stops before owned buffers are released. |

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| AVFAudio (`AVAudioEngine`, `AVAudioSourceNode`, `AVAudioFormat`) | macOS system framework; current Apple docs checked 2026-11-03 | Source callback, graph, format negotiation, offline rendering, and hardware output | Native Apple API, supports both realtime output and deterministic offline rendering. |
| C17 atomics in a private host module | Existing host is C17 | Fixed-capacity handoff between the serialized producer and render consumer | Keeps callback transfer logic small and independent of libfuturo and Objective-C object operations. |
| Existing installed libfuturo target | Existing relocated target | Supplies Muhtari PCM through the existing public C contract | The host links `libfuturo::libfuturo`; no SDK or public API change is needed. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:152-155`; exact link item: `"  libfuturo::libfuturo"`] |
| AppKit and Foundation | Existing host frameworks | Window lifecycle, session coordination, and non-realtime errors | Already linked by the separate host at `tests/installed-macos-host/CMakeLists.txt:115-144`. |

The existing host CMake project declares `project(libfuturo_installed_macos_host LANGUAGES C OBJC)`, `set(CMAKE_C_STANDARD 17)`, and `set(CMAKE_C_EXTENSIONS OFF)`. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:1-7`]

The profile fixes the audio shape: “Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz; maximum 801 samples per positive call.” It also says “Every positive call requires room for 801 samples, including startup. Only produced samples are copied; the caller tail stays unchanged.” [VERIFIED: `docs/muhtari-profile.md:105-106`]

Apple’s `AVAudioCommonFormat.pcmFormatInt16` is signed 16-bit native-endian PCM; `AVAudioFormat` accepts common format, sample rate, channel count, and interleaving as inputs. This directly represents the profile at the source-node boundary. [CITED: [AVAudioCommonFormat](https://developer.apple.com/documentation/avfaudio/avaudiocommonformat), [AVAudioFormat initializer](https://developer.apple.com/documentation/avfaudio/avaudioformat/init%28commonformat%3Asamplerate%3Achannels%3Ainterleaved%3A%29)]

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| C17 `<stdatomic.h>` | Existing C17 toolchain | Ring indices, generation gate, and underflow/overflow counters | Use only for bounded transfer state; verify the chosen atomic width is lock-free on the target before engine start. |
| CTest route already used by the host | Existing CTest project | Offline source-node, ring, and relocated host checks | Add tests to the existing consumer boundary and canonical check. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `AVAudioSourceNode` plus a private ring | `AVAudioPlayerNode` with scheduled `AVAudioPCMBuffer` objects | Player-node scheduling is supported and `stop()` clears scheduled events, but it moves buffering/underrun behavior into scheduled object ownership. The custom source callback and its exact bounded handoff are more directly testable for this requirement. [CITED: [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode), [stop](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/stop%28%29)] |
| AVFAudio graph | Core Audio Audio Unit HAL Output (AUHAL) | AUHAL offers a direct lower-level output callback and device/client format setup. It adds device, unit, and converter setup that this one host does not need; revisit only if AVFAudio cannot negotiate the source format. Apple’s TN2091 is an archived input-focused note that also describes output-unit callback and client format behavior, so treat it as lower-level reference rather than current API guidance. [CITED: [Apple TN2091](https://developer.apple.com/library/archive/technotes/tn2091/)] |

### Package Legitimacy Audit

No external packages are recommended or installed. AVFAudio is a macOS system framework, and the roadmap keeps host framework dependencies outside the SDK’s mandatory runtime surface. [VERIFIED: `.planning/ROADMAP.md:98`; CITED: [AVFAudio](https://developer.apple.com/documentation/avfaudio)]

## Architecture Patterns

### Data Flow

```text
Muhtari `lf_advance` on the session serial owner queue
  -> copy exactly the returned S16 sample count from reusable `_audio`
  -> fixed-capacity SPSC ring (bounded, nonblocking producer)
  -> AVAudioSourceNode render callback (read requested frames; zero-fill shortfall)
  -> AVAudioEngine mixer / output node (system output format)
  -> macOS audio path

Close request
  -> disarm this generation and cancel future scheduling
  -> finish any in-flight serialized guest call
  -> stop AVAudioEngine and its audio hardware
  -> confirm callback-side state is no longer in use
  -> destroy the instance and release session/ring buffers
```

The profile states “Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz” and steady-state cadence “Steady state is `39375000/656711` frames per second.” From those source rates, the producer averages `48,000 × 656,711 / 39,375,000` samples per positive guest interval, while individual calls produce 800 or 801 samples; the initial call produces 54. The source callback consumes at the configured 48 kHz source rate and receives arbitrary requested frame counts, not guest-frame-sized blocks. [VERIFIED: `docs/muhtari-profile.md:100,105,108-110`; verbatim: “Steady state is `39375000/656711` frames per second.” / “Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz” / “produce 800 or 801 samples.” / “54 samples.”] Apple’s callback signature includes a requested `frameCount` and `AudioBufferList`; the output node’s hardware format reports the connected device’s sample rate and channel count. [CITED: [source render block](https://developer.apple.com/documentation/avfaudio/avaudiosourcenoderenderblock), [output node](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode)]

### Recommended Project Structure

```text
tests/installed-macos-host/
├── LFAudioRing.h / LFAudioRing.c       # Fixed-size SPSC copy/read and counters
├── LFAudioOutput.h / LFAudioOutput.m   # AVAudioEngine + AVAudioSourceNode lifecycle
├── LFHostSession.m                     # Copy produced PCM into the audio transport
├── LFHostAudioTests.m                  # Ring and offline rendering tests
├── main.m                              # Connect app open/close lifecycle to audio output
└── CMakeLists.txt                      # Link AVFAudio and register test targets
```

These are proposed files and responsibilities, not files that exist yet. Preserve the existing private host boundary; do not add an audio API to the public SDK.

### Pattern 1: Single-Producer/Single-Consumer Transfer

**What:** The `LFHostSession` serial owner is the producer; its implementation creates `dispatch_queue_create("org.libfuturo.host.guest", DISPATCH_QUEUE_SERIAL);`. The single `AVAudioSourceNode` output path is intended to be the consumer. Allocate the ring before starting the engine. Copy sample values into it; never publish `_audio`’s address to the callback. Use fixed storage and lock-free atomics for indices and diagnostic counters. If the selected atomics are not lock-free on the target, fail setup instead of silently using a lock in the callback. Verify the single-consumer assumption by detecting concurrent/reentrant callback entry in tests and the live smoke; if observed, fail and re-evaluate the transport rather than adding a callback lock. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:138-139`, `:224-232`; CITED: [Apple callback guidance](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [Apple real-time render guidance](https://developer.apple.com/library/archive/qa/qa1715/_index.html)]

**When to use:** This host has one serialized PCM producer and one native output path. Keep the ring private to the installed host.

**Callback sketch (illustrative, not compile-ready):**

```c
copied = ring_read(queue, output_samples, requested_frames);
if (copied < requested_frames) {
  zero_fill(output_samples + copied, requested_frames - copied);
  record_underrun(requested_frames - copied);
}
```

This implements the required bounded behavior: copy available samples, silence the missing tail, and return without waiting. The source-node block returns an `OSStatus`; keep the actual callback body to this kind of bounded memory work and atomic accounting. Apple warns to avoid blocking calls in device-rendered source blocks. [CITED: [AVAudioSourceNode](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [render block signature](https://developer.apple.com/documentation/avfaudio/avaudiosourcenoderenderblock), [QA1715](https://developer.apple.com/library/archive/qa/qa1715/_index.html)]

### Pattern 2: Respect Produced Intervals and Buffering

The fixture/profile evidence says the “first successful interval after load is a partial startup interval of 8,190 guest ticks and 54 samples” and that later steady calls “produce 800 or 801 samples.” [VERIFIED: `docs/muhtari-profile.md:108-110`]

Treat each call’s actual produced count as authoritative. Do not pad the producer side to 801, synthesize missing guest intervals, repeat old samples, or let audio callback timing call `lf_advance`. The output side requests frames continuously at the configured source rate. If fewer frames are available, write silence for the remainder and increment an underrun counter. If a complete new guest packet cannot fit, drop that newest packet as a unit and increment an overflow counter; never block the owner queue or let producer code advance the consumer index. The all-or-nothing overflow policy is a design recommendation to preserve packet order; validate its observable discontinuity in the ring tests.

**Buffering starting point (not a locked product latency):** use a fixed 4,096-sample ring and start device output only after at least 1,600 samples have accumulated (roughly two steady intervals). This leaves a small scheduling cushion while keeping queue memory and latency bounded; test the policy under a delayed producer and make the measured delay/capacity visible in smoke evidence. These capacity and priming values are [ASSUMED] because the phase has no A/V latency budget. Adjust them if a measured local run shows sustained underruns or unacceptable presentation delay.

### Pattern 3: Per-Generation Audio State and Ordered Stop

Create a fresh transfer state for each session generation. Atomically disarm it on close so an already-running callback emits silence, cancel scheduling, and let the owner queue finish any current guest call. Stop the AVAudioEngine before releasing state its source block can reference. Do not reset or reuse a live ring across generations; discard its queued tail and create a new ring after stop. Keep callback state alive until the engine is stopped and callback use has ended. Only then destroy the core and free `_audio`, `_video`, and ring memory. This extends the existing owner-queue cleanup rather than changing libfuturo ownership rules. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:696-755`; CITED: [AVAudioEngine stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29)]

Apple documents `stop()` as stopping the engine and audio hardware and releasing prepared resources. Keep the transfer object alive for the engine/source-node lifetime and prove callback quiescence in the local lifecycle test before freeing it. [CITED: [AVAudioEngine stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29)]

## Don't Hand-Roll

| Problem | Don’t Build | Use Instead | Why |
|---------|------------|-------------|-----|
| Device graph and system output | A custom device discovery / Audio Unit graph for this host | AVAudioEngine with AVAudioSourceNode | It provides a source callback, mixer/output path, and offline rendering under one system framework. |
| Hardware format conversion | A custom resampler or channel mapper in the callback | AVFAudio connection/mixer/output conversion | Apple documents the output node’s input as configurable to a format different from hardware and says the node converts. Preserve 48 kHz mono at the source boundary. [CITED: [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode)] |
| General-purpose audio engine | A project-wide audio abstraction | A small host-private output wrapper | The SDK remains independent of device APIs; this phase needs one macOS consumer only. |
| Multi-thread queue library | A third-party lock-free package | One fixed-size private SPSC ring | Two endpoints and one sample type do not justify a package or general queue framework. |

**Key insight:** keep guest ownership and audio consumption separated by a copy. AVAudioEngine owns the device graph; the host owns only a small bounded sample queue and the phase-specific start/stop policy.

## Common Pitfalls

### Pitfall 1: Sharing the Session Scratch Pointer

**What goes wrong:** the render callback observes samples being overwritten by a later `lf_advance` or freed during close.
**Why:** `_audio` is reusable session output storage. The session request points the core at it; observer-only `NSData` copies are not a production audio queue. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:224-232`, `:288-292`]
**How to avoid:** copy only `audio_produced_samples` into a preallocated ring on the owner queue before returning to the next guest advance.
**Warning signs:** PCM hashes differ from the existing session oracle, audio changes after the next frame, or callback data changes across a delayed read.

### Pitfall 2: Doing Guest or Allocating Work in the Callback

**What goes wrong:** late callback, dropout, priority inversion, or a callback that calls `lf_advance`.
**Why:** device callbacks have realtime timing; AVAudioSourceNode explicitly warns against blocking in device-rendered mode. Apple’s archived QA1715 also lists allocation, I/O, Objective-C messaging, and blocking APIs as unsuitable for realtime render logic; that note covers Remote I/O, so apply it as conservative guidance, not a macOS API contract.
**How to avoid:** callback contains no libfuturo, locks, heap allocation, logging, I/O, dispatch, or format-query API calls. [CITED: [AVAudioSourceNode](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [QA1715](https://developer.apple.com/library/archive/qa/qa1715/_index.html)]
**Warning signs:** locks or `NSData` creation reachable from the source callback; audio state reports any callback guest call.

### Pitfall 3: Treating the Startup Partial Interval as a Full Frame

**What goes wrong:** padding, playback rate errors, or an avoidable first callback underrun.
**Why:** the initial Muhtari interval is intentionally partial and short. [VERIFIED: `docs/muhtari-profile.md:108-110`]
**How to avoid:** enqueue exactly the produced count and defer engine output until the chosen priming watermark is reached. Zero-fill any later underflow.
**Warning signs:** producer always pushes the profile capacity or callback starts with only startup samples available.

### Pitfall 4: Assuming the Hardware Is Enabled or Has the Source Format

**What goes wrong:** offline tests pass but real output fails to start, or the host claims 48 kHz hardware without evidence.
**Why:** Apple says output availability depends on the hardware route; check the output node’s hardware format for nonzero sample rate and channel count. Its format may differ from the input/source format. [CITED: [AVAudioEngine outputNode](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode), [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode)]
**How to avoid:** keep the source at the profile format, verify the live output-node format, check engine start errors, and record the chosen route format in smoke evidence.
**Warning signs:** zero output sample rate/channel count, `start()` failure, no callback consumption, or a manual-render pass represented as live device output.

### Pitfall 5: Releasing Audio State Before the Output Path Stops

**What goes wrong:** use-after-free in the source block, a final buffer after close, or stale PCM when content is reopened.
**Why:** Phase 07 currently cancels its timer and queues teardown behind the current owner work; audio now adds another reader with its own lifetime. Its teardown executes `if (self->_instance != NULL) { (void)lf_destroy(&self->_instance); ... }` and then `free(self->_audio);`. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:724-735`]
**How to avoid:** close must disarm the generation, stop scheduling, drain the owner call, stop the engine, establish callback quiescence, then release core and transfer buffers. Use a new transfer generation on the next open.
**Warning signs:** callback count changes after stop completion; close reports destroy before output stopped; newly opened content emits prior-generation samples.

## Code Examples

The render block follows Apple’s documented callback inputs: silence flag, audio timestamp, requested frame count, output buffer list, and `OSStatus` result. Keep the framework callback as a thin adapter into a pure bounded C helper:

```c
static OSStatus render_source(/* callback parameters */, void *context) {
  AudioTransport *transport = context;
  AudioBufferList *buffers = /* callback output */;
  const uint32_t requested = /* callback frameCount */;
  uint32_t copied = transport_read(transport, buffers, requested);
  transport_zero_tail(buffers, copied, requested);
  transport_count_underrun(transport, copied, requested);
  return success_status;
}
```

This is pseudocode, not an AVFAudio signature. Apple’s actual block type uses `AudioTimeStamp`, `frameCount`, `AudioBufferList`, and an `OSStatus` return. Keep Objective-C and AVAudioEngine setup outside the helper. [CITED: [AVAudioSourceNodeRenderBlock](https://developer.apple.com/documentation/avfaudio/avaudiosourcenoderenderblock)]

## State of the Art

| Older / lower-level approach | Recommended current approach | When Changed | Impact |
|------------------------------|-----------------------------|--------------|--------|
| AUHAL Audio Unit callback and explicit device/client setup | AVAudioEngine + AVAudioSourceNode with a connected output node | No deprecation claim; both APIs remain documented | AVFAudio gives this host a simpler graph and offline rendering route; retain AUHAL only if exact direct-device controls become necessary. |
| Validate audio only through a real output device | Add AVAudioEngine manual offline rendering for deterministic source/callback tests | AVAudioEngine supports manual offline rendering | The same source graph can be tested without hardware, while a separate live smoke still proves output-node availability. [CITED: [manual rendering](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing)] |

**Deprecated/outdated:** none identified for the recommended APIs in the current Apple documentation checked. TN2091 is archived and input-focused; it is used only to compare the lower-level AUHAL route.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | A 4,096-sample ring with a 1,600-sample priming watermark is an acceptable starting point. | Pattern 2 | This determines startup delay, maximum queued audio, and how often scheduling jitter is audible; the phase sets no A/V latency target. |
| A2 | Dropping a whole newest packet on ring overflow is acceptable if counted and surfaced as an audio discontinuity. | Pattern 2 | A different overflow policy could change latency or which source samples are lost. |
| A3 | A live macOS system output endpoint will be available to the local canonical run. | Environment Availability | Without it, actual HOST-05 system output remains unqualified even if offline callback tests pass. |
| A4 | A single AVAudioSourceNode connected to one mixer/output path will invoke a non-concurrent consumer callback on the qualified route. | Pattern 1 | SPSC ring correctness depends on exactly one consumer; the current public source-node docs do not specify callback concurrency. |

## Open Questions

1. **Can the current local audio route start AVAudioEngine?** The current environment has macOS and the Apple toolchain, but the output hardware format was not probed. The offline/manual route is deterministic; the live output smoke is required to establish the macOS path. If unavailable, record the system-path test as unavailable and keep HOST-05 open.
2. **What startup latency is acceptable?** No phase requirement specifies an A/V sync tolerance. Start with the recommended priming watermark, record the resulting startup delay, and keep the value adjustable until a local run confirms the tradeoff. No extra user decision is needed to begin planning; the planner should keep this assumption visible.
3. **Phase 07 review state:** the Phase 07 verifier file says `"status: passed"` and `"score: 27/27 must-haves verified"`, while the active roadmap says “Open pending Phase 7 verifier review. Plan execution does not close the phase gate.” Preserve both artifacts and do not change Phase 07 status in this phase; this research does not resolve that discrepancy. [VERIFIED: `.planning/phases/07-silent-interactive-host/07-VERIFICATION.md:3-5`; `.planning/ROADMAP.md:70`]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS / Apple SDK | AVFAudio build and local consumer run | ✓ | macOS 26.6.2; SDK 26.5 | No non-macOS fallback is in scope. |
| AVFAudio.framework | Host source node and engine graph | ✓ | Present in the current macOS 26.5 SDK | None on the qualified macOS route. |
| Apple Clang | C17 and Objective-C host build | ✓ | Apple clang 21.0.0 | None for the qualified macOS route. |
| Xcode / CMake | Canonical check and installed-host build | ✓ | Xcode 26.6; CMake 4.4.3 | None. |
| macOS audio output device | Live output smoke and HOST-05 path evidence | Not probed | — | Manual offline rendering proves format and callback behavior, but not live system output. |

The environment versions above were read from the current local shell on 2026-11-03; `AVFAudio.framework` availability was checked in the active SDK. No audio device, speaker, headphone, or loopback check was run. [VERIFIED: local shell]

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CMake / CTest; existing host targets use C17 and Objective-C |
| Config file | `tests/installed-macos-host/CMakeLists.txt` |
| Quick run command | `./scripts/check.sh` |
| Full suite command | `./scripts/check.sh` |

The project says “`./scripts/check.sh` is the canonical build and verification command” and its installed-host route builds and runs from a moved prefix while original source/build/staging paths are unavailable. [VERIFIED: `docs/native-macos-host.md:93-99`]

### Phase Requirement → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| HOST-05 | FIFO handles sample order, wrap, exact packet counts, zero-fill underflow, all-or-nothing overflow, and generation reset | Unit | `./scripts/check.sh` | ❌ Add private ring test target |
| HOST-05 | Configured mono S16 48 kHz source-node callback returns exact injected frames in manual/offline rendering, including partial render and silence | Integration (offline) | `./scripts/check.sh` | ❌ Add AVFAudio manual-render target |
| HOST-05 | Generated Muhtari diagnostic PCM reaches the live AVAudioEngine source callback and system output node; start errors and unavailable route fail visibly | Local live smoke | `./scripts/check.sh` | ❌ Extend native smoke mode and identity-bound evidence |
| HOST-05 / HOST-07 regression | Closing during a guest call disarms output, stops the engine, waits for queue/callback quiescence, then destroys and releases buffers once | Lifecycle | `./scripts/check.sh` | ❌ Extend the existing lifecycle test (`add_test(NAME native_lifecycle`) |

### Concrete Consumer-Boundary Work

- Add the output module and test target under `tests/installed-macos-host`; add AVFAudio to the host’s system-framework links without adding it to the SDK target.
- Extend `LFHostSession` so validated `audio_produced_samples` are copied to the ring on its existing serial queue. The current request points `.audio_data = _audio` and `.audio_capacity_samples = _audioCapacity`; current observer copying into `NSData` is diagnostic-only, not the production transfer. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:224-232`, `:288-292`]
- Extend the native app/smoke path with one live output marker containing the source format, output-node hardware format, nonzero callback consumption, and clean stop. The relocated consumer runs CTest with `"--no-tests=error"`; add the marker to `tests/installed-consumer/relocate-consumer.sh`, the expected-result inventory in `scripts/check.sh`, and the marker validator in `cmake/CheckMacOSHostEvidence.cmake`. Keep missing-marker controls mandatory. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:727-735`; `scripts/check.sh:451-458`; `cmake/CheckMacOSHostEvidence.cmake:242-260`]
- Add CTest negative controls for empty and partial reads, full-ring producer overflow, engine start failure/unavailable output, callbacks after stop, stale generation PCM, and absent live-audio evidence. Offline tests should be deterministic and not query a physical device. The live smoke should not silently skip when the engine cannot start.
- Update `docs/native-macos-host.md` to describe the actual system path, its host-only scope, and the distinction between system output-node evidence and untested physical/loopback output.

The existing CMake lifecycle test is registered as `add_test(NAME native_lifecycle`; extend its close-during-render case to require output stop before destroy. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:338-345`]

### Sampling Rate and Wave 0 Gaps

- Per task and phase gate: run the canonical `./scripts/check.sh`; preserve the relocated installed-consumer acceptance route and existing PCM oracle.
- Wave 0 gaps: ring module and tests; AVFAudio-linked offline test; live output/lifecycle smoke; relocated evidence marker and missing-marker controls; host docs update.
- Do not claim success from test inventory, skipped/unavailable device smoke, or offline rendering alone. A failed engine start, zero hardware sample rate/channel count, missing callback consumption, or missing marker leaves live HOST-05 evidence incomplete.

## Security Domain

`.planning/config.json` contains `"security_enforcement": true` and `"security_asvs_level": 1`. The host remains a trusted in-process consumer; AGENTS.md says “The accepted initial deployment uses selected trusted core libraries linked into the host process” and “An in-process native API is not a sandbox.” [VERIFIED: `.planning/config.json:50-51`; `AGENTS.md:29-31`]

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | No account or authentication path exists. |
| V3 Session Management | No | The host session is an in-process lifecycle object, not an authenticated user session. |
| V4 Access Control | No | No multi-user or authorization boundary is added. |
| V5 Input Validation | Yes | Preserve the existing `result.audio_produced_samples > _audioCapacity` rejection and bound ring writes/callback copies. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:256-263`] |
| V6 Cryptography | No | No cryptographic operation is added. |
| V7 Error Handling and Logging | Yes | Surface engine-start/format errors without logging content, PCM, local paths, or credentials. |
| V8 Data Protection | Yes | PCM is transient runtime data; do not persist or include it in evidence/logs. |
| V12 Files and Resources | Yes | Fixed capacity, checked sample/byte arithmetic, and single-owner cleanup prevent queue overrun and use-after-free. |

### Known Threat Patterns for This Native Host

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Oversized callback frame count or bad byte multiplication | Tampering / DoS | Validate output buffer shape and checked byte arithmetic; copy at most requested frames and bounded ring availability. |
| Producer/consumer race during close or reuse | Tampering / Elevation of privilege | Per-generation state, atomically disarm on close, stop/quiesce callback before releasing memory, do not reuse a live ring. |
| Logging PCM or caller content while diagnosing an underrun | Information disclosure | Record only bounded counters, formats, and statuses; never dump PCM or content bytes. |

## Sources

### Primary: Apple Documentation (official, provider confidence MEDIUM)

- [AVAudioSourceNode initializer and render-block constraints](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29) — source data contract and real-time/non-real-time mode distinction.
- [AVAudioSourceNode format initializer](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28format%3Arenderblock%3A%29) — supplied PCM format and supported linear-PCM format conversions.
- [AVAudioSourceNodeRenderBlock](https://developer.apple.com/documentation/avfaudio/avaudiosourcenoderenderblock) — callback frame count, output buffer, and status result.
- [AVAudioEngine](https://developer.apple.com/documentation/avfaudio/avaudioengine) — real-time graph and manual rendering APIs.
- [Performing offline audio processing](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing) — deterministic engine rendering disconnected from hardware.
- [AVAudioEngine outputNode](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode) and [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode) — hardware output format and availability.
- [AVAudioFormat](https://developer.apple.com/documentation/avfaudio/avaudioformat/init%28commonformat%3Asamplerate%3Achannels%3Ainterleaved%3A%29) and [AVAudioCommonFormat](https://developer.apple.com/documentation/avfaudio/avaudiocommonformat) — format initializer and native-endian Int16 representation.
- [AVAudioEngine start](https://developer.apple.com/documentation/avfaudio/avaudioengine/start%28%29) and [stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29) — hardware start errors and stop behavior.
- [Apple QA1715](https://developer.apple.com/library/archive/qa/qa1715/_index.html) — conservative realtime callback practices; its specific example is Remote I/O.
- [Apple TN2091](https://developer.apple.com/library/archive/technotes/tn2091/) — archived lower-level AUHAL alternative.

### Primary: Repository Sources (verified by opening this session)

- `.planning/REQUIREMENTS.md:20-22` — HOST-05 output requirement and HOST-07 teardown contract.
- `.planning/ROADMAP.md:73-84, 95-101` — phase goal, success criteria, host/runtime qualification limits.
- `docs/muhtari-profile.md:100-110` — exact cadence and PCM shape/counts.
- `docs/muhtari-session-fixture.md:138-175` — independent PCM oracle and actual produced-call count table.
- `tests/installed-macos-host/LFHostSession.m:138-139, 224-232, 253-255, 288-292, 696-755` — serial queue, reusable scratch, current validation, diagnostic observer copy, and ordered cleanup.
- `tests/installed-macos-host/CMakeLists.txt:1-7, 115-144, 244-280` — C17 Objective-C host, framework linking, and CTest patterns.
- `tests/installed-consumer/relocate-consumer.sh:345-362, 671-735` — relocated host source and installed-prefix consumer execution.
- `docs/native-macos-host.md:83-105` — Phase 7 discarded-audio boundary and canonical route.
- `.planning/STATE.md:5-8, 32-35`, `.planning/phases/07-silent-interactive-host/07-CONTEXT.md:7-12`, `.planning/phases/07-silent-interactive-host/07-PATTERNS.md:41-47` — active planning position, Phase 8 audio boundary, and main/owner queue split.
- `AGENTS.md:27-41`, `.planning/WORKFLOW.md:15-23, 53-59` — in-process trust boundary, generated fixture/data handling, canonical verification, and evidence-led workflow.

## Metadata

**Confidence breakdown:**
- Standard stack: MEDIUM — host architecture is verified locally; Apple documentation is primary but came through websearch because Context7 was unavailable, and live format negotiation remains unprobed.
- Architecture: MEDIUM — host source and phase contract are read directly; callback and offline-render behavior is cited from Apple.
- Pitfalls: MEDIUM — ownership/lifecycle risks follow the current source; callback constraints use current AVFAudio docs plus archived Apple realtime guidance.

**Research date:** 2026-11-03
**Valid until:** 2026-12-03 for the general AVFAudio route; recheck current Apple API docs if implementation begins after that date.
