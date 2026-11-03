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
- Keep main-thread AppKit work separate from guest ownership. The Phase 07 pattern says “route instance work to `LFHostSession`'s serial owner.” Audio integration copies validated output into a private bounded AVAudioPCMBuffer pool; PlayerNode completion handlers only retire slots atomically. [VERIFIED: `.planning/phases/07-silent-interactive-host/07-PATTERNS.md:47`]

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HOST-05 | Returned Muhtari signed-16 mono PCM at 48 kHz is delivered through the macOS audio path, and the audio callback makes no libfuturo calls. | AVAudioPlayerNode schedules copied, preallocated AVAudioPCMBuffer blocks in order; a bounded pool accounts for scheduled and reusable buffers; offline PlayerNode tests plus a local live system-output smoke. |
</phase_requirements>

## Summary

Use `AVAudioEngine` with an `AVAudioPlayerNode` connected to the engine mixer and output node. Apple documents scheduled `AVAudioPCMBuffer` playback, specifies that a `nil` start time follows the previous command, and uses an `AVAudioPlayerNode` in its manual-rendering example. [CITED: [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode), [scheduleBuffer](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje), [offline processing](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing)]

**Primary recommendation:** preallocate a small fixed pool of profile-format `AVAudioPCMBuffer` objects. On the existing session serial queue, claim a free slot, copy exactly the returned S16 sample count from `_audio`, set the buffer’s frame length to that count, and schedule it at `nil` time. Retire a slot only from its completion handler, using bounded atomic bookkeeping; the handler must never call libfuturo, stop the player, or do UI or blocking work. No app-owned render callback is installed, so libfuturo is absent from the audio callback path. This avoids an app-owned source callback and its undocumented callback-serialization assumption. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:138-139`, `:224-232`, `:253-255`; CITED: [scheduleBuffer](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje), [completion types](https://developer.apple.com/documentation/avfaudio/avaudioplayernodecompletioncallbacktype)]

On close, disarm the generation and stop new scheduling, drain the owner queue, stop the player and then the engine, and wait for all scheduled-buffer completions to retire before releasing the pool or session buffers. Apple documents that `AVAudioPlayerNode.stop()` clears scheduled events but does not stop the engine or hardware; also, stopping the player inside its completion handler may deadlock. [CITED: [AVAudioPlayerNode stop](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/stop%28%29), [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode), [AVAudioEngine stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29)]

The most important unresolved environment fact is whether a live macOS output route is available when the canonical check runs. Manual rendering can deterministically prove configured source format, scheduled-buffer sample delivery/order, pool completion accounting, and clean stop without an audio device. It does not prove a live output node is enabled or that samples reached physical speakers. Keep one local system-output smoke that checks nonzero hardware rate/channel count, starts the engine and PlayerNode, observes a `.dataPlayedBack` completion for scheduled diagnostic PCM, and stops both cleanly. This is framework-level playback evidence, not physical speaker evidence. If no system output is available, report HOST-05 as unqualified; do not mark the live route passed based on offline rendering. Physical speaker playback, loopback capture, and subjective listening are outside the approved scope. [CITED: [AVAudioEngine outputNode](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode), [manual rendering](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing), [scheduleBuffer](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje)]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Guest advance and PCM staging | Native host session owner queue | libfuturo core | The serial owner calls the installed API, copies the actual produced count from reusable scratch into a free PlayerNode buffer, and schedules that block. |
| Ordered playback | `AVAudioPlayerNode` schedule queue | Fixed AVAudioPCMBuffer pool | PlayerNode owns the scheduled playback sequence; the host bounds queued work with a fixed number of retained buffers. |
| Buffer reuse bookkeeping | PlayerNode completion handler | C atomic slot state | The handler retires only its own scheduled slot; it does not call libfuturo, stop the player, or manipulate the graph. |
| Format negotiation and system output | macOS AVFAudio / output device | Native host | The host preserves the profile’s S16 mono source format and checks the live output node’s hardware format. |
| Window close and teardown | AppKit host control path | Session owner queue and audio-control queue | UI requests shutdown; guest work drains, PlayerNode and engine stop, outstanding buffers retire, then owned buffers are released. |

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| AVFAudio (`AVAudioEngine`, `AVAudioPlayerNode`, `AVAudioPCMBuffer`, `AVAudioFormat`) | macOS system framework; current Apple docs checked 2026-11-03 | Schedule profile-format PCM blocks, connect to system output, and render offline | Native Apple API; PlayerNode directly supports ordered scheduled buffers and is used by Apple’s manual-rendering example. |
| C17 atomics in a private host module | Existing host is C17 | Bounded pool-slot ownership and outstanding-buffer accounting | Completion handlers may arrive on an unspecified execution context; atomic slot retirement avoids callback locks and serialization assumptions. |
| Existing installed libfuturo target | Existing relocated target | Supplies Muhtari PCM through the existing public C contract | The host links `libfuturo::libfuturo`; no SDK or public API change is needed. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:152-155`; exact link item: `"  libfuturo::libfuturo"`] |
| AppKit and Foundation | Existing host frameworks | Window lifecycle, session coordination, and non-realtime errors | Already linked by the separate host at `tests/installed-macos-host/CMakeLists.txt:115-144`. |

The existing host CMake project declares `project(libfuturo_installed_macos_host LANGUAGES C OBJC)`, `set(CMAKE_C_STANDARD 17)`, and `set(CMAKE_C_EXTENSIONS OFF)`. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:1-7`]

The profile fixes the audio shape: “Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz; maximum 801 samples per positive call.” It also says “Every positive call requires room for 801 samples, including startup. Only produced samples are copied; the caller tail stays unchanged.” [VERIFIED: `docs/muhtari-profile.md:105-106`]

Apple’s `AVAudioCommonFormat.pcmFormatInt16` is signed 16-bit native-endian PCM; `AVAudioFormat` accepts common format, sample rate, channel count, and interleaving as inputs. Configure scheduled source buffers as interleaved mono 48 kHz Int16; connect PlayerNode through the engine mixer and verify the actual output-node hardware format separately. [CITED: [AVAudioCommonFormat](https://developer.apple.com/documentation/avfaudio/avaudiocommonformat), [AVAudioFormat initializer](https://developer.apple.com/documentation/avfaudio/avaudioformat/init%28commonformat%3Asamplerate%3Achannels%3Ainterleaved%3A%29), [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode)]

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| C17 `<stdatomic.h>` | Existing C17 toolchain | Pool-slot state, generation token, and outstanding/drop counters | Use for bounded completion bookkeeping; verify the chosen atomics are lock-free on the target before playback. |
| CTest route already used by the host | Existing CTest project | Offline PlayerNode manual-render, pool, and relocated host checks | Add tests to the existing consumer boundary and canonical check. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| AVAudioPlayerNode scheduled buffers | AVAudioSourceNode with an app-owned SPSC render ring | A source node could provide a lower-level app render callback, but Apple says the block may run on realtime or non-realtime threads and should not block. No serialization guarantee appears in the public contract checked, so SPSC would rely on an undocumented single-consumer assumption. PlayerNode’s scheduled-buffer ownership and completion notification fit packetized guest output without an app render callback. [CITED: [AVAudioSourceNode](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode); INFERENCE: do not assume callback serialization where the cited API contract does not state it.] |
| AVFAudio graph | Core Audio Audio Unit HAL Output (AUHAL) | AUHAL offers direct lower-level output callbacks and device/client format setup. It adds device, unit, and converter setup that this host does not need; revisit only if the AVFAudio engine cannot meet the required output route. Apple’s TN2091 is archived and input-focused, so treat it as lower-level reference rather than current API guidance. [CITED: [Apple TN2091](https://developer.apple.com/library/archive/technotes/tn2091/)] |

### Package Legitimacy Audit

No external packages are recommended or installed. AVFAudio is a macOS system framework, and the roadmap keeps host framework dependencies outside the SDK’s mandatory runtime surface. [VERIFIED: `.planning/ROADMAP.md:98`; CITED: [AVFAudio](https://developer.apple.com/documentation/avfaudio)]

## Architecture Patterns

### Data Flow

```text
Muhtari `lf_advance` on the session serial owner queue
  -> claim a free preallocated pool slot (or drop newest packet if full)
  -> copy exactly the returned S16 samples and set AVAudioPCMBuffer.frameLength
  -> AVAudioPlayerNode.scheduleBuffer(buffer, at: nil)
  -> AVAudioEngine mixer / output node (system output format)
  -> macOS audio path

PlayerNode completion handler
  -> atomically retire only its slot and decrement outstanding count
  -> never call libfuturo, stop PlayerNode, allocate, block, or touch UI/graph

Close request
  -> disarm this generation and prohibit future scheduling
  -> drain any in-flight serialized guest call
  -> stop PlayerNode, then stop AVAudioEngine
  -> wait asynchronously until scheduled-buffer handlers retire
  -> destroy the instance and release session/pool buffers
```

The profile states “Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz” and steady-state guest cadence “Steady state is `39375000/656711` frames per second.” The producer therefore emits at guest cadence about 800.56 audio samples per positive interval on average; observed packet sizes are 800 or 801, with a 54-sample startup interval. PlayerNode consumes scheduled frames at the source buffer’s 48 kHz rate. Preserve each actual count as the scheduled buffer frame length: buffers follow guest packet sizes, so no source render callback must reconcile arbitrary hardware frame requests with guest intervals. [VERIFIED: `docs/muhtari-profile.md:100,105,108-110`; verbatim: “Steady state is `39375000/656711` frames per second.” / “Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz” / “produce 800 or 801 samples.” / “54 samples.”; INFERENCE: 48,000 samples/sec divided by the cited guest cadence is approximately 800.56 samples per interval.] Apple documents `nil` schedule time as following the prior command; output hardware format is queried separately from the configured source format. [CITED: [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode), [output node](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode)]

### Recommended Project Structure

```text
tests/installed-macos-host/
├── LFAudioBufferPool.h / LFAudioBufferPool.c # Fixed bounded slot states and counters
├── LFAudioOutput.h / LFAudioOutput.m         # AVAudioEngine + AVAudioPlayerNode lifecycle
├── LFHostSession.m                           # Copy produced PCM into free scheduled buffers
├── LFHostAudioTests.m                        # Pool and offline scheduled-buffer tests
├── main.m                              # Connect app open/close lifecycle to audio output
└── CMakeLists.txt                      # Link AVFAudio and register test targets
```

These are proposed files and responsibilities, not files that exist yet. Preserve the existing private host boundary; do not add an audio API to the public SDK.

### Pattern 1: Bounded Scheduled-Buffer Pool

**What:** Preallocate a fixed number of `AVAudioPCMBuffer` objects in the profile format, each with capacity for 801 mono frames. The session serial owner claims a free slot, copies exactly the returned sample count from reusable `_audio`, sets `frameLength` to that count, and calls `scheduleBuffer(_:at:options:completionCallbackType:completionHandler:)` with `when: nil` so buffers follow prior scheduling commands. The completion handler only marks its unique slot free and decrements a lock-free outstanding count. Use a slot state plus generation/claim token so a delayed old completion cannot free a slot claimed by a newer session. Check that the selected C atomics are lock-free at setup; never replace them with a callback-side mutex. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:138-139`, `:224-232`; CITED: [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode), [scheduleBuffer](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje)]

Treat the completion handler as realtime-sensitive because Apple does not document an execution queue or serialization contract in the sources reviewed. Its body should perform only bounded C atomic bookkeeping; do not call libfuturo, stop PlayerNode, manipulate the graph, log, allocate, block, dispatch, or touch UI. Select `.dataConsumed` for slot reuse because Apple defines it as the point after the player consumes buffer data; retain the pool and callback context until all outstanding handlers have retired. [CITED: [completion callback types](https://developer.apple.com/documentation/avfaudio/avaudioplayernodecompletioncallbacktype), [scheduleBuffer](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje); INFERENCE: conservative completion-handler discipline avoids relying on an undocumented execution context.]

**When to use:** Guest PCM arrives as complete short intervals from one serialized owner queue; PlayerNode supplies ordered packet playback without an app-owned render callback.

### Pattern 2: Preserve Produced Counts and Bound Queueing

The fixture/profile evidence says the “first successful interval after load is a partial startup interval of 8,190 guest ticks and 54 samples” and later steady calls “produce 800 or 801 samples.” [VERIFIED: `docs/muhtari-profile.md:108-110`]

Schedule only the actual produced sample count. Do not pad every block to 801, synthesize missing guest intervals, repeat old samples, or call `lf_advance` from any audio framework callback. Keep the source buffer at native-endian S16 mono 48 kHz; let the engine graph route it to the active hardware format. Prime several real Muhtari buffers before starting playback to reduce the chance that the PlayerNode queue empties between producer calls. If the bounded pool is full, drop the newest whole packet and increment a counter rather than blocking the guest owner or allocating another buffer. A live run should report zero pool drops. PlayerNode has no app-owned render callback here, so do not claim callback zero-fill semantics; treat an empty scheduled queue as a possible playback gap and verify measured behavior rather than assuming a particular silence/underrun contract. Offline tests should force pool exhaustion and empty scheduling to check accounting and sample order without asserting physical output.

**Buffering starting point (assumption, not a product latency target):** use five reusable slots, each holding at most 801 frames (4,005 samples, about 83.4 ms at 48 kHz); prime with three actual buffers (the 54-sample startup block plus two 800/801 blocks, about 34.5 ms). This leaves two slots free while establishing playback and absorbs a short producer delay. Measure startup delay and pool drops on the local smoke; change these values only with evidence because no A/V latency budget is specified. These values and drop-newest policy remain [ASSUMED].

Keep the engine/player stopped while scheduling the initial real Muhtari blocks; then start output with that prime already queued. Do not fill the prime with synthetic silence or pad the 54-sample startup interval. The framework may have its own startup behavior, so treat this as a host queue bound and measure local startup delay rather than claiming an exact audible-start time.

### Pattern 3: Per-Generation Audio State and Ordered Stop

Give every opened session a fresh pool/generation. On close, disarm scheduling first, then let an in-flight owner call finish. On a non-completion control path, call `player.stop()` to clear its scheduled buffers, then `engine.stop()` to stop the engine/hardware. Do not assume those methods are interchangeable: PlayerNode stop does not stop engine/hardware. Wait asynchronously for all completion handlers triggered by consumed or unscheduled buffers to retire before freeing the pool; do not stop the player from a completion handler because Apple warns it may deadlock. Only after producer work and outstanding completion callbacks have drained may the host destroy the core and release `_audio`, `_video`, and pool memory. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:696-755`; CITED: [AVAudioPlayerNode stop](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/stop%28%29), [AVAudioEngine stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29), [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode)]

## Don't Hand-Roll

| Problem | Don’t Build | Use Instead | Why |
|---------|------------|-------------|-----|
| Device graph and system output | A custom device discovery / Audio Unit graph for this host | AVAudioEngine with AVAudioPlayerNode | It provides scheduled PCM playback, a mixer/output path, and offline rendering under one system framework. |
| Hardware format conversion | A custom resampler or channel mapper in the callback | AVFAudio connection/mixer/output conversion | Preserve 48 kHz mono source buffers and query the actual hardware format separately; use engine conversion rather than custom sample-rate/channel math. [CITED: [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode)] |
| General-purpose audio engine | A project-wide audio abstraction | A small host-private output wrapper | The SDK remains independent of device APIs; this phase needs one macOS consumer only. |
| Scheduled-buffer ownership | An unbounded queue of newly allocated buffers | A fixed pool of `AVAudioPCMBuffer` objects with outstanding-count admission | Bounds memory and latency and ties slot reuse to PlayerNode’s documented completion notification. |

**Key insight:** keep guest ownership and audio playback separated by a copy into preallocated buffers. AVAudioEngine owns the device graph; PlayerNode owns playback ordering; the host owns bounded buffer capacity, completion accounting, and phase-specific start/stop policy.

## Common Pitfalls

### Pitfall 1: Sharing the Session Scratch Pointer

**What goes wrong:** a scheduled buffer observes samples being overwritten by a later `lf_advance` or freed during close.
**Why:** `_audio` is reusable session output storage. The session request points the core at it; observer-only `NSData` copies are not a production audio queue. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:224-232`, `:288-292`]
**How to avoid:** copy only `audio_produced_samples` into a claimed preallocated PlayerNode buffer on the owner queue before returning to the next guest advance.
**Warning signs:** PCM hashes differ from the existing session oracle, audio changes after the next frame, or a delayed scheduled buffer reflects later scratch contents.

### Pitfall 2: Doing Guest or Allocating Work in the Callback

**What goes wrong:** an audio framework completion handler stalls, deadlocks, or calls `lf_advance`.
**Why:** Apple says an AVAudioSourceNode render block may run on realtime or non-realtime threads and should not block. The checked public contract does not state callback serialization, so an SPSC consumer assumption is not justified. PlayerNode completion-handler thread/serialization is likewise unspecified, and Apple warns that stopping PlayerNode from its completion handler may deadlock. [CITED: [AVAudioSourceNode](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29), [AVAudioPlayerNode stop](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/stop%28%29); INFERENCE: do not rely on serialization that the cited contract does not state.]
**How to avoid:** there is no app-owned render callback. The PlayerNode completion handler performs only bounded atomic slot retirement; it contains no libfuturo call, player/engine stop, graph operation, lock, allocation, logging, I/O, dispatch, or UI work.
**Warning signs:** completion path calls guest code, stops PlayerNode, or schedules expensive work inline.

### Pitfall 3: Treating the Startup Partial Interval as a Full Frame

**What goes wrong:** padding changes playback rate or the short initial block is treated as a full packet.
**Why:** the initial Muhtari interval is intentionally partial and short. [VERIFIED: `docs/muhtari-profile.md:108-110`]
**How to avoid:** set `AVAudioPCMBuffer.frameLength` to exactly the produced count and prime with actual scheduled blocks before calling `play()`.
**Warning signs:** every scheduled block is set to capacity or playback begins with only the startup interval queued.

### Pitfall 4: Assuming PlayerNode Queue Starvation Has Source-Node Silence Semantics

**What goes wrong:** tests claim the host zero-fills missing requested frames or report an exact underrun count even though there is no application render callback.
**Why:** PlayerNode consumes scheduled buffers; the source-node callback’s requested-frame contract does not apply to this design. Apple’s public scheduling docs do not establish a host-side zero-fill callback or a deterministic gap-count API for an empty schedule.
**How to avoid:** prime the queue, keep bounded scheduled-buffer occupancy/drop counters, and verify actual output behavior through offline and live smoke evidence. Describe an empty queue as a possible playback gap unless implementation measurements support a more precise claim.
**Warning signs:** ring zero-fill claims or render-frame counters remain in tests/docs after removing AVAudioSourceNode.

### Pitfall 5: Assuming the Hardware Is Enabled or Has the Source Format

**What goes wrong:** offline tests pass but real output fails to start, or the host claims 48 kHz hardware without evidence.
**Why:** Apple says output availability depends on the hardware route; check the output node’s hardware format for nonzero sample rate and channel count. Its format may differ from the input/source format. [CITED: [AVAudioEngine outputNode](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode), [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode)]
**How to avoid:** keep the source at the profile format, verify the live output-node format, check engine start errors, and record the chosen route format in smoke evidence.
**Warning signs:** zero output sample rate/channel count, engine/player `start()` failure, no scheduled-buffer completion, or a manual-render pass represented as live device output.

### Pitfall 6: Releasing Audio State Before the Output Path Stops

**What goes wrong:** use-after-free in a pending completion handler, a final scheduled buffer after close, or stale PCM when content is reopened.
**Why:** Phase 07 currently cancels its timer and queues teardown behind the current owner work; audio now adds another reader with its own lifetime. Its teardown executes `if (self->_instance != NULL) { (void)lf_destroy(&self->_instance); ... }` and then `free(self->_audio);`. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:724-735`]
**How to avoid:** disarm the generation, stop accepting schedules, drain the owner call, stop PlayerNode and engine from a control path, then asynchronously wait for all completion handlers before releasing core and pool buffers. A new open gets a fresh generation and pool.
**Warning signs:** outstanding count changes after stop completion, destroy occurs while a completion can still reference the pool, or newly opened content emits prior-generation samples.

### Pitfall 7: Treating PlayerNode Stop as Engine Stop or Stopping from Completion

**What goes wrong:** engine/hardware continues running after scheduled buffers are cleared, or stop deadlocks when called from a buffer completion handler.
**Why:** Apple documents that `AVAudioPlayerNode.stop()` clears scheduled events but does not stop the engine/hardware, and warns against stopping the player in its completion handler.
**How to avoid:** stop PlayerNode and AVAudioEngine explicitly from a non-completion control path; completion handlers only retire slots. Wait for outstanding handlers before freeing state. [CITED: [AVAudioPlayerNode stop](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/stop%28%29), [AVAudioEngine stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29)]
**Warning signs:** host reports shutdown after `player.stop()` alone or completion closure invokes `stop()`.

## Code Examples

The host does not provide a render block. A scheduled buffer is filled on the serial owner queue; the completion handler should only retire the slot by a unique token. This illustrative sketch is pseudocode, not a compile-ready AVFAudio closure:

```objective-c
AVAudioPCMBuffer *buffer = pool_claim(pool, &token); // fixed preallocated slot
if (buffer != nil) {
  copy_profile_samples(buffer, _audio, produced_samples);
  buffer.frameLength = produced_samples;
  [player scheduleBuffer:buffer
                    atTime:nil
                   options:0
     completionCallbackType:AVAudioPlayerNodeCompletionCallbackTypeDataConsumed
            completionHandler:^(AVAudioPlayerNodeCompletionCallbackType type) {
    pool_retire_atomic(pool, token); // bounded atomics only
  }];
}
```

Use the actual SDK spelling/constants during implementation and verify callback type behavior in tests. Do not call `player.stop()` or libfuturo from the completion handler. Apple documents scheduled buffers and completion callback types; the sources reviewed do not promise handler serialization or that arbitrary Objective-C work is safe in the completion context, so keep it to bounded C atomics. [CITED: [scheduleBuffer](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje), [completion types](https://developer.apple.com/documentation/avfaudio/avaudioplayernodecompletioncallbacktype); INFERENCE: conservative completion-handler discipline avoids relying on an undocumented execution context.]

## State of the Art

| Older / lower-level approach | Recommended current approach | When Changed | Impact |
|------------------------------|-----------------------------|--------------|--------|
| AUHAL Audio Unit callback and explicit device/client setup | AVAudioEngine + AVAudioPlayerNode scheduled buffers | No deprecation claim; both APIs remain documented | AVFAudio gives this host a simpler scheduling, graph, and offline-rendering route; retain AUHAL only if exact direct-device controls become necessary. |
| Validate audio only through a real output device | Add AVAudioEngine manual offline rendering using PlayerNode scheduled buffers | AVAudioEngine supports manual offline rendering | Deterministically test scheduled PCM/order and clean engine stop without hardware, while a separate live smoke still proves the system output route is enabled. [CITED: [manual rendering](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing)] |

**Deprecated/outdated:** none identified for the recommended APIs in the current Apple documentation checked. TN2091 is archived and input-focused; it is used only to compare the lower-level AUHAL route.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Five 801-frame pool slots and a three-buffer startup prime are an acceptable initial bound. | Pattern 2 | They set roughly 83 ms maximum queued PCM and 34.5 ms startup prime; no A/V latency target is specified. |
| A2 | Dropping and counting the newest whole packet when the fixed pool is full is acceptable. | Pattern 2 | Another policy could change latency or which source samples are lost; unbounded allocation is excluded. |
| A3 | A live macOS system output endpoint will be available to the local canonical run. | Environment Availability | Without it, actual HOST-05 system output remains unqualified even if offline PlayerNode tests pass. |
| A4 | Each scheduled buffer’s completion handler will retire exactly one slot on both normal playback and stop-cleared paths. | Pattern 3 | Duplicate or missing retirement corrupts outstanding accounting; lifecycle tests must cover playback completion and close with pending buffers. |

## Open Questions

1. **Can the current local audio route start AVAudioEngine and PlayerNode?** **RESOLVED FOR PLANNING, OPEN FOR EXECUTION:** the route was not probed. The live smoke is a fail-closed acceptance gate: if the output format is unavailable or playback completion does not arrive, the run fails and HOST-05 remains unqualified. Offline/manual rendering cannot substitute.
2. **Does pool accounting retire each buffer exactly once when close clears pending schedules?** **RESOLVED FOR PLANNING, IMPLEMENTATION MUST PROVE:** the pool and callback context stay alive until every completion reference is quiescent. The implementation and lifecycle tests must prove exact retirement or an explicitly safe stop-time reconciliation; if AVFAudio cannot provide that proof, audio state must not be released. This is a technical acceptance gate, not a user-facing design choice.
3. **What startup latency is acceptable?** **RESOLVED FOR PLANNING, MEASUREMENT OPEN:** no phase requirement sets an A/V sync tolerance. Begin with a provisional three-buffer prime using actual 54/800/801-frame blocks, record measured startup delay and drops, and keep pool/prime values adjustable; do not present them as an approved latency target.
4. **Phase 07 review state:** **UNRESOLVED AND OUT OF SCOPE:** the Phase 07 verifier file says `"status: passed"` and `"score: 27/27 must-haves verified"`, while the active roadmap says “Open pending Phase 7 verifier review. Plan execution does not close the phase gate.” Preserve both artifacts and do not change Phase 07 status in this phase. [VERIFIED: `.planning/phases/07-silent-interactive-host/07-VERIFICATION.md:3-5`; `.planning/ROADMAP.md:70`]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS / Apple SDK | AVFAudio build and local consumer run | ✓ | macOS 26.6.2; SDK 26.5 | No non-macOS fallback is in scope. |
| AVFAudio.framework | Host PlayerNode and engine graph | ✓ | Present in the current macOS 26.5 SDK | None on the qualified macOS route. |
| Apple Clang | C17 and Objective-C host build | ✓ | Apple clang 21.0.0 | None for the qualified macOS route. |
| Xcode / CMake | Canonical check and installed-host build | ✓ | Xcode 26.6; CMake 4.4.3 | None. |
| macOS audio output device | Live output smoke and HOST-05 system-path evidence | Not probed | — | Manual PlayerNode rendering proves scheduled sample delivery, but not live system output. |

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
| HOST-05 | Fixed pool enforces slot capacity, exact frame lengths, slot retirement/reuse, drop-newest overflow accounting, and generation isolation | Unit | `./scripts/check.sh` | ❌ Add private pool test target |
| HOST-05 | Configured mono S16 48 kHz PlayerNode scheduled buffers preserve known sample order/count in AVAudioEngine manual rendering; completion accounting retires each slot | Integration (offline) | `./scripts/check.sh` | ❌ Add AVFAudio manual-render target |
| HOST-05 | Generated Muhtari PCM is scheduled and completes through a live AVAudioEngine output route; nonzero hardware format, engine/player start errors, unavailable route, and clean stop are evidenced | Local live smoke | `./scripts/check.sh` | ❌ Extend native smoke mode and identity-bound evidence |
| HOST-05 / HOST-07 regression | Closing during a guest call/playback prevents new scheduling, stops PlayerNode and engine separately, waits for queued completion handlers, then destroys/releases once | Lifecycle | `./scripts/check.sh` | ❌ Extend the existing lifecycle test (`add_test(NAME native_lifecycle`) |

### Concrete Consumer-Boundary Work

- Add the private bounded pool/output module and test target under `tests/installed-macos-host`; add AVFAudio to the host’s system-framework links without adding it to the SDK target.
- Extend `LFHostSession` so validated `audio_produced_samples` are copied from `_audio` into a claimed fixed-pool buffer and scheduled on its existing serial queue. The current request points `.audio_data = _audio` and `.audio_capacity_samples = _audioCapacity`; current observer copying into `NSData` is diagnostic-only, not the production transfer. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:224-232`, `:288-292`]
- Extend the native app/smoke path with one live output marker containing source format, output-node hardware format, at least one `.dataPlayedBack` completion, pool-drop count, and clean PlayerNode/engine stop. The relocated consumer runs CTest with `"--no-tests=error"`; add the marker to `tests/installed-consumer/relocate-consumer.sh`, the expected-result inventory in `scripts/check.sh`, and the marker validator in `cmake/CheckMacOSHostEvidence.cmake`. Keep missing-marker controls mandatory. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:727-735`; `scripts/check.sh:451-458`; `cmake/CheckMacOSHostEvidence.cmake:242-260`]
- Add CTest negative controls for exact 54/800/801-frame packet lengths, pool exhaustion/drop accounting, PlayerNode manual-render sample delivery and completion retirement, engine start failure/unavailable output, pending completions during stop, stale-generation callbacks, and absent live-audio evidence. Offline tests should be deterministic and not query a physical device. The live smoke should not silently skip when the engine cannot start.
- Exercise completion handlers in reordered or concurrent order; slot-token accounting must not assume Apple serializes them. Handlers must not call libfuturo or stop PlayerNode. Do not claim that completion proves physical speaker output.
- Update `docs/native-macos-host.md` to describe the actual system path, its host-only scope, and the distinction between system output-node evidence and untested physical/loopback output.

The existing CMake lifecycle test is registered as `add_test(NAME native_lifecycle`; extend its close-during-playback case to require PlayerNode stop, engine stop, and completion retirement before destroy. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:338-345`]

### Sampling Rate and Wave 0 Gaps

- Per task and phase gate: run the canonical `./scripts/check.sh`; preserve the relocated installed-consumer acceptance route and existing PCM oracle.
- Wave 0 gaps: bounded-buffer-pool module and tests; AVFAudio-linked manual-render test; live output/lifecycle smoke; relocated evidence marker and missing-marker controls; host docs update.
- Do not claim success from test inventory, skipped/unavailable device smoke, or offline rendering alone. A failed engine/player start, zero hardware sample rate/channel count, missing playback completion, or missing marker leaves live HOST-05 evidence incomplete. Playback completion establishes framework playback progress; it does not establish audible physical speaker output.

## Security Domain

`.planning/config.json` contains `"security_enforcement": true` and `"security_asvs_level": 1`. The host remains a trusted in-process consumer; AGENTS.md says “The accepted initial deployment uses selected trusted core libraries linked into the host process” and “An in-process native API is not a sandbox.” [VERIFIED: `.planning/config.json:50-51`; `AGENTS.md:29-31`]

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | No account or authentication path exists. |
| V3 Session Management | No | The host session is an in-process lifecycle object, not an authenticated user session. |
| V4 Access Control | No | No multi-user or authorization boundary is added. |
| V5 Input Validation | Yes | Preserve the existing `result.audio_produced_samples > _audioCapacity` rejection; validate pool slot, frame length, and checked sample/byte bounds before scheduling. [VERIFIED: `tests/installed-macos-host/LFHostSession.m:256-263`] |
| V6 Cryptography | No | No cryptographic operation is added. |
| V7 Error Handling and Logging | Yes | Surface engine-start/format errors without logging content, PCM, local paths, or credentials. |
| V8 Data Protection | Yes | PCM is transient runtime data; do not persist or include it in evidence/logs. |
| V12 Files and Resources | Yes | Fixed capacity, checked sample/byte arithmetic, generation-tagged slot ownership, and drain-before-free shutdown prevent pool overrun and use-after-free. |

### Known Threat Patterns for This Native Host

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Pool exhaustion, duplicate completion, or stale-generation slot retirement | Tampering / DoS | Fixed maximum pool, unique slot/generation token, atomic state transition, counted drop-newest policy, and tests for reordered/concurrent handlers. |
| Completion callback vs close/reopen race | Tampering / Elevation of privilege | Disarm scheduling; stop PlayerNode and engine on control path; retain pool until all outstanding handlers retire; use a fresh pool per generation. |
| Logging PCM or caller content while diagnosing a drop or playback gap | Information disclosure | Record only bounded counters, formats, and statuses; never dump PCM or content bytes. |

## Sources

### Primary: Apple Documentation (official, provider confidence MEDIUM)

- [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode) — scheduled buffers, `nil` time behavior, stop semantics, and the completion-handler warning.
- [AVAudioPlayerNode `stop()`](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/stop%28%29) — unschedules buffers without stopping the engine or hardware.
- [AVAudioPlayerNode `scheduleBuffer`](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Aat%3Aoptions%3Acompletioncallbacktype%3Acompletionhandler%3A%29-81qje) — completion callback types and scheduled-buffer playback.
- [AVAudioPlayerNode completion callback types](https://developer.apple.com/documentation/avfaudio/avaudioplayernodecompletioncallbacktype) — data-consumed, data-rendered, and data-played-back milestones.
- [AVAudioSourceNode initializer and render-block constraints](https://developer.apple.com/documentation/avfaudio/avaudiosourcenode/init%28renderblock%3A%29) — compared alternative: realtime/non-realtime thread guidance without callback serialization promise.
- [AVAudioEngine](https://developer.apple.com/documentation/avfaudio/avaudioengine) — graph, output, start/stop, and manual-rendering APIs.
- [Performing offline audio processing](https://developer.apple.com/documentation/avfaudio/performing-offline-audio-processing) — deterministic engine rendering disconnected from hardware.
- [AVAudioEngine outputNode](https://developer.apple.com/documentation/avfaudio/avaudioengine/outputnode) and [AVAudioOutputNode](https://developer.apple.com/documentation/avfaudio/avaudiooutputnode) — hardware output format and availability.
- [AVAudioFormat](https://developer.apple.com/documentation/avfaudio/avaudioformat/init%28commonformat%3Asamplerate%3Achannels%3Ainterleaved%3A%29) and [AVAudioCommonFormat](https://developer.apple.com/documentation/avfaudio/avaudiocommonformat) — format initializer and native-endian Int16 representation.
- [AVAudioEngine start](https://developer.apple.com/documentation/avfaudio/avaudioengine/start%28%29) and [stop](https://developer.apple.com/documentation/avfaudio/avaudioengine/stop%28%29) — hardware start errors and stop behavior.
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
