# Domain Pitfalls: Linux Profile-Aware A78 + DMG Host

**Project:** `macos-player` v1.3 candidate  
**Researched:** 2026-11-21  
**Scope:** One native Linux profile-aware player on Ubuntu 24.04 x86_64, using the exact Muhtari API 7 A78 and GabbaBoy DMG pins from the proposal. The accepted one-profile-aware-player-per-platform boundary is held fixed throughout this review.  
**Confidence:** Medium overall. The macOS contract and source boundaries are well evidenced; SDL, portal, Linux device, and Ubuntu desktop behavior have not been run for these routes.

## Evidence Baseline

The v1.2 audit passed its requirements and integration checks on local macOS arm64 with generated content; it makes no Linux claim. Its selected cores are Muhtari v0.10.0/API 7 at `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` and GabbaBoy v0.3.0 at `a3f3390451f9a893aa47475f15a722ada86daaa6`, for `muhtari-ntsc-v1` and `gabbaboy-dmg-v1` respectively. The existing `ubuntu-24.04` workflow is the Muhtari API 8 machine-state qualification route; it is not evidence for this API 7 + GabbaBoy player. The existing product build is also explicitly macOS-specific: `src/macos-host/CMakeLists.txt` uses Objective-C/AppKit and Apple frameworks, and `scripts/check-macos-player.sh` refuses a non-Darwin/non-arm64 player build.

These facts make a new Linux qualification route necessary. They do not justify reopening the app boundary or carrying macOS/browser evidence over to Linux. The current Linux-vs-browser memo, next-milestone recommendation, v1.2 audit, and feature landscape are linked in [Sources](#sources).

## Critical Pitfalls

### 1. Calling an SDK build or a headless Linux test a native player qualification

**What goes wrong:** A successful Linux compile, API 8 consumer, Docker job, Xvfb window, or browser test is reported as proof that the selected A78 and DMG routes work in a Linux desktop player. That skips the exact profiles, public consumer boundary, or desktop services under test. GitHub documents its standard `ubuntu-24.04` public runner as a fresh x64 virtual machine; it does not provide a physical speaker or a user's desktop session.

**Prevention:** Gate in two layers. First build and install the current LibFuturo tree with the exact selected cores, move the install prefix, and run a consumer that cannot read the checkout, build directory, or original staging directory. Exercise both profiles only through public `lf_*` APIs with generated fixtures and independent expected results. Then qualify the visible player on a real Ubuntu 24.04 x86_64 desktop, including a real picker and window/input/audio route. Use Docker/Xvfb only for the narrower Linux build, code-path, and rendering checks they actually perform. Do not transfer browser or macOS evidence, and do not infer speaker output from a virtual sink.

**Evidence and gate:** Promote from consumer work to player integration only when the relocated consumer passes for both exact profile tuples. Claim the native player route only after the Ubuntu desktop journey passes. Keep physical audibility explicitly unqualified unless a physical output run is separately authorized and recorded. If only API 8, source-tree, container, Xvfb, or browser evidence exists, the Linux player remains unqualified.

### 2. Treating SDL's asynchronous file dialog as a synchronous UI call

**What goes wrong:** The app blocks its event loop while a picker is open, starts or destroys a session on the dialog callback thread, or captures a window/session pointer that becomes invalid before the result arrives. SDL 3 requires `SDL_ShowOpenFileDialog` to be called from the main thread, but its callback can run on another thread. The callback's file-list memory is freed when the callback returns, and dialog filter storage must remain valid until that callback. On Linux, SDL says a dialog may require XDG Portal, DBus, and a serviced event loop. (`SDL_ShowOpenFileDialog`, `SDL_DialogFileCallback`, and `SDL_PollEvent`.)

**Prevention:** Keep SDL video initialization, event polling, and dialog launch on one main-thread loop. Represent each outstanding picker with an owned request record and a generation/token; copy any selected path into owned memory before returning from SDL's callback, then hand it to the session owner through a main-thread dispatch path. Do not call `lf_*`, manipulate the window, or destroy SDL resources inside the callback. Keep filters alive if used. Treat cancel as an abort: an initial cancel leaves the app idle; canceling a replacement picker preserves the currently running session and its progress. On quit, invalidate or drain the request safely so a late callback cannot touch freed state.

**Evidence and gate:** Unit-test callback success, cancellation, error, repeated opens, stale generations, and callback-after-close with a controlled callback seam. Separately prove open, cancel, retry, and quit-while-picker-open through the real Ubuntu desktop picker. A fake callback does not qualify Portal/DBus integration. If the target Ubuntu desktop cannot service the picker through SDL's event loop, that is a blocker for the required native-open flow until the integration path is repaired.

### 3. Trusting the filename, dialog filter, or extension to select a profile

**What goes wrong:** A file named `.gb` or `.a78` is routed to a core without validating its bytes and the selected public profile. XDG Portal and SDL describe filters as user guidance; the chooser may still return content that does not match. Invalid or CGB-only content can then reach the wrong route, be accepted as “ready,” or leave the app in a half-open state.

**Prevention:** Route only from the selected bytes and the exact profile/configuration pair. Bound and read the file before profile inspection; query the installed profile and required capabilities; validate `lf_load` status and loaded extent; allocate checked profile-sized outputs; complete the first bounded guest interval; and report ready only after a valid frame is available to present. Keep the A78 and DMG keys, video interpretation, audio format, and controls independent. Reject unsupported CGB-only content with a bounded, path-free error and a usable retry route. Treat filters as convenience only.

**Evidence and gate:** Use the generated A78 and DMG fixtures plus wrong-extension, truncated, empty, malformed, unsupported-CGB, and profile-mismatch cases. Assert the exact selected profile/configuration, load result, first expected frame, input masks, audio metadata, and cleanup. Exercise initial open failure and replacement failure. If a replacement picker is canceled, preserve the existing session; after a selected replacement fails, show a recoverable error and never leave stale content labeled ready. Do not promote if failures leak a core instance, stale frame, input, or save state.

### 4. Assuming macOS audio lifecycle or “audio callback” semantics carry over

**What goes wrong:** The Linux port reuses a callback design that calls the emulator core from an audio thread, assumes device format equals the profile format, loses the DMG left/right distinction, or declares audio ready when no playback device/stream was opened. SDL 3's normal path binds `SDL_AudioStream` objects to logical devices; the requested device format can differ from the actual format, and the default device can migrate. SDL stream callbacks may run on any thread. Device added, removed, and format-changed events are part of the public event model.

**Prevention:** Feed profile-format PCM into a bounded SDL audio stream, let SDL convert to the selected output device format, and keep all core calls on the session owner. Preserve each profile's sample format, rate, channel count, ordering, and maximum samples per call; DMG's stereo sides must remain distinct. Choose an explicit policy for device-open, stream-write, and hot-unplug failures (retryable error or clearly degraded silent playback); do not silently report audio-ready. Pause, resume, replacement, and shutdown must define whether already queued samples are retained or cleared. Bound queued audio so a stalled device cannot accumulate unbounded memory or latency.

**Evidence and gate:** Test exact generated sample sequences and separate left/right channels, stream rejection, mute/pause/resume, queue bounds, device loss/recovery, and orderly close with a virtual sink. A virtual sink proves only the submitted stream/device path. It does not prove physical speaker output or audibility; state that limitation in evidence and user documentation.

### 5. Reading selected content or producing host buffers without hard limits

**What goes wrong:** User-selected files are treated as trusted because they came from a picker. A FIFO can hang a blocking open; a file can change between stat and read; a too-large image can cause an oversized allocation; and unchecked width × height or sample-count multiplication can overflow. A paused or suspended host may also attempt unbounded catch-up work and flood the audio queue.

**Prevention:** Mirror the defensive shape of `LFContentReader`: open nonblocking, require a regular file, check positive size against the exact selected profile's `max_content_bytes` before allocation, read exactly that extent, and reject truncation or growth during the read. Do not treat macOS's temporary 1,048,704-byte profile-inspection read limit as the selected DMG profile's content limit. Check all profile-derived dimension/sample multiplications before allocation; use profile maxima and a bounded audio queue. Pace using a monotonic clock and cap or discard stale missed intervals after pause/suspend rather than catching up indefinitely. Keep guest work inside the public profile's bounded execution contract; the in-process trusted-core model is not crash containment.

**Evidence and gate:** Test exact-limit and one-byte-over files, FIFOs/special files, read errors, shrink/grow races, invalid dimensions, allocation failure, oversized audio results, and long pause/resume. Each refusal must be bounded, clean up opened descriptors/buffers, and leave a retryable player. Missing a content/output/queue ceiling is a blocker for accepting user-selected content.

### 6. Keying DMG battery saves by path or replacing a valid save on failure

**What goes wrong:** Two cartridges with the same filename collide; moving the same cartridge loses its progress; a stale session overwrites a newer checkpoint; or malformed and partially written data is restored as game memory. Writing to the current directory, logs, or a shared temp folder also makes save placement unpredictable and can expose user data. Battery-backed cartridge RAM is not a machine snapshot.

**Prevention:** Preserve the v1.2 save identity and versioned record semantics: key the record to the exact `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` profile/configuration and exact cartridge bytes, and validate media identity, extent, record version, and payload digest. Keep the on-disk format compatible with the existing contract; do not use filename or absolute path as identity. Store user save data under an application-specific absolute `$XDG_DATA_HOME` directory, defaulting to `$HOME/.local/share` when unset/empty; ignore relative XDG paths as required by the spec. Use private user permissions and path-free logs. Stage, validate, atomically replace, read back, and retain the previous valid record on failure or stale-write conflict. Save only after guest work stops and before core destruction. Keep machine snapshots and save history out of this milestone.

**Evidence and gate:** Generate the documented DMG MBC1 fixture, check literal guest progress through a fresh process, and test same bytes under a renamed/moved path, different bytes under the same basename, wrong profile/config/media identity, corrupt/truncated/trailing records, write/readback failure, and stale writer conflict. Require a failed save not to change the last valid record. If saves are deferred, label Linux behavior narrower than v1.2 and do not claim parity; if parity is claimed, fresh-process save/reopen is a blocker.

### 7. Letting consumer tests prove the player UI or using a circular oracle

**What goes wrong:** A source test or relocated C consumer is treated as proof of window presentation, key dispatch, SDL picker, or native audio-device behavior. Conversely, a UI test that derives its expected pixels/audio/progress from the core's output can pass while the route is wrong. Reusing the browser harness or macOS screenshots does not test this native Linux route.

**Prevention:** Keep a relocated installed public-consumer gate before the UI gate, but give each a clear boundary. The consumer must resolve only the moved installed package and exercise both exact profile tuples. Its independent oracle should define literal fixture bytes, expected pixels/geometry, input response, audio samples/channels, timing/progress, save bytes, and refusal cases without deriving expectations from core output. Keep generated artifacts in build output, with digests and license/provenance; never place commercial ROM/BIOS bytes in tests, reports, or fixtures. The UI gate must separately drive the production window/input/audio/dialog route with those generated fixtures.

**Evidence and gate:** Retain negative controls that deliberately corrupt an expected input, pixel/channel, progress checkpoint, save identity, or cleanup result and require ordinary test failure. Bind reports to fixture, oracle, source, package, and executable hashes. A positive test without these controls and identity records is useful debugging evidence but not qualification.

### 8. Losing source/ref/workflow identity or treating the Ubuntu runner label as immutable

**What goes wrong:** A hosted job checks an unrelated PR or stale commit, uses a workflow absent from the tested source, or gets reported as evidence for a different core/profile. The stable `ubuntu-24.04` label can receive image updates, so a passing job without environment identity is hard to reproduce. The current API 8 Linux workflow cannot be relabeled as the API 7 + DMG host workflow.

**Prevention:** Before any authorized hosted run, require an exact tested LibFuturo commit on an authorized remote ref that contains the selected workflow. Capture source SHA, ref, workflow ref, Ubuntu image/version, kernel, compiler, CMake, SDL version/build configuration, both core revisions, package identity, fixture/oracle identities, and executed consumer/player binary hashes. Prefer the explicit `ubuntu-24.04` major-version label over `ubuntu-latest`, but still record its moving image identity. Keep hosted build/consumer checks distinct from real desktop acceptance; a runner VM or Xvfb cannot prove a portal workflow in a user's session or physical audio.

**Evidence and gate:** Do not dispatch or report hosted qualification while exact source/ref/workflow binding is missing. If the tested source is not reachable through the authorized matching ref, record that as a pending CI blocker and continue only with independent local work. This research performed no hosted run.

### 9. Destroying a session while guest, audio, save, or picker work is still live

**What goes wrong:** Quit, replacement, or failed startup destroys a core/window while a worker or SDL callback still uses it; held input stays pressed; an in-flight save wins after a newer session starts; or the player displays a prior frame as if a new route succeeded. The existing macOS host has explicit drain, replacement, audio-quiescence, and save-conflict tests; a Linux event loop is a new host implementation and does not inherit those proofs.

**Prevention:** Use one explicit session state machine and one owner for core operations. On stop, reject new work, release held keys, quiesce guest and audio work, perform eligible DMG export, then destroy the core and renderer. Tag queued frames, dialog results, audio buffers, and save requests with session generations; drop stale results. Do not abandon a worker and free its core merely because a timeout expired. A timeout can detect a stuck operation, not isolate an in-process core.

**Evidence and gate:** Inject delays/failures around create, load, first advance, presentation, audio start/stop, save read/write, replacement, close, and quit. Assert one destruction, no post-destroy callbacks, no guest progress after pause/stop, released inputs, and no stale-save overwrite. Do not promote if any route can claim ready before its matching generation has a valid first frame and required outputs.

## Phase-Specific Warnings

| Phase topic | Likely pitfall | Mitigation / promotion trigger |
|---|---|---|
| Exact-core Linux consumer | API 8 workflow or source-tree tests are mistaken for API 7 A78 + DMG evidence | Relocate the public install; deny checkout/build/staging reads; require independent generated oracles for both exact pins before UI integration. |
| SDL feasibility | Portal/DBus service or event pumping is absent from a headless job | Prove compile and callback contracts in CI, then use a real Ubuntu desktop for open/cancel/retry/quit before accepting the picker path. |
| Audio and save integration | Device conversion, unbounded queue, or stale save semantics regress | Prove channel-specific generated samples, bounded queue/device failure handling, and fresh-process DMG save recovery. Keep physical audibility unclaimed without device evidence. |
| Hosted qualification | The workflow does not exist on the exact tested remote ref | Hold the hosted claim pending until commit/ref/workflow match; then record mutable runner image and toolchain identities. |

## Sources

### Project evidence

- [Linux next-milestone recommendation](../next-milestone-recommendation-2026-11-20.md) — proposed target, exact pins, existing API 8 Linux boundary, and native evidence gaps.
- [Linux vs browser recommendation](../linux-vs-browser-recommendation-2026-11-20.md) — limits of Docker, Xvfb, QEMU, and cross-platform evidence.
- [v1.2 milestone audit](../../milestones/v1.2-MILESTONE-AUDIT.md) and [v1.2 milestone context](../../milestones/v1.2-MILESTONE-CONTEXT.md) — accepted player contract, save semantics, and macOS-only evidence.
- [Linux feature landscape](FEATURES.md) — proposed Ubuntu row, consumer/player boundaries, feature scope, and route dependencies.
- [macOS host build](../../../../../src/macos-host/CMakeLists.txt) and [canonical player check](../../../../../scripts/check-macos-player.sh) — current Objective-C/AppKit and Darwin/arm64-specific build.
- [session lifecycle and profile routing](../../../../../src/macos-host/LFHostSession.m), [bounded content reader](../../../../../src/macos-host/LFContentReader.m), [battery-save implementation](../../../../../src/macos-host/LFHostBatterySave.m), and [audio output implementation](../../../../../src/macos-host/LFAudioOutput.m) — current host-owned behavior and safety patterns.
- [generated DMG fixture record](../../../../../tests/fixtures/gabbaboy/README.md) — fixture provenance, digest, independent battery oracle, and literal checkpoint expectations.
- [current API 8 Linux workflow](../../../../../.github/workflows/muhtari-api8-linux.yml) — a distinct API 8 consumer route, not A78+DMG player evidence.
- [project workflow](../../../../WORKFLOW.md) — exact source/ref/workflow binding rule for hosted checks.

### Official platform documentation checked 2026-11-21

- [SDL 3 `SDL_ShowOpenFileDialog`](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog) and [callback contract](https://wiki.libsdl.org/SDL3/SDL_DialogFileCallback) — async result, callback thread, borrowed dialog arguments, and callback-owned memory lifetime.
- [SDL 3 `SDL_PollEvent`](https://wiki.libsdl.org/SDL3/SDL_PollEvent) and [development FAQ](https://wiki.libsdl.org/SDL3/FAQDevelopment) — event/video thread requirements and main-thread dispatch.
- [SDL 3 audio API](https://wiki.libsdl.org/SDL3/CategoryAudio), [`SDL_OpenAudioDevice`](https://wiki.libsdl.org/SDL3/SDL_OpenAudioDevice), [audio stream callback](https://wiki.libsdl.org/SDL3/SDL_AudioStreamCallback), and [Linux build guide](https://wiki.libsdl.org/SDL3/README-linux) — stream/device behavior, thread notes, and dynamically available Linux backend features.
- [XDG Desktop Portal FileChooser](https://flatpak.github.io/xdg-desktop-portal/docs/doc-org.freedesktop.portal.FileChooser.html) and [Request interface](https://flatpak.github.io/xdg-desktop-portal/docs/doc-org.freedesktop.portal.Request.html) — asynchronous chooser result, cancellation/close behavior, file URIs, and advisory filters.
- [XDG Base Directory Specification v0.8](https://specifications.freedesktop.org/basedir/latest/) — user data/state locations, default paths, and absolute-path requirement.
- [GitHub-hosted runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) and [Ubuntu 24.04 runner image inventory](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md) — VM architecture/resources and the image's rolling inventory.
