# v1.5 Player Repro and Diagnostics — Due Diligence

**Reviewed:** 2026-12-07  
**Status:** Recommendation accepted; milestone execution intentionally deferred to a fresh GSD context.  
**Decision:** Build a local replay-and-evidence path around LibFuturo's core-output and app-render boundaries. Start permission-free. Consider operating-system window capture only if a reproduced issue remains ambiguous and that capture would answer the remaining question.

## Recommendation

Use one reusable per-profile workflow with two evidence layers:

1. **Core-output replay:** feed a short deterministic input script to an exact released core/profile using a generated or rights-cleared fixture. Save selected output frames and timing/event data. This is the fast, repeatable CI oracle and is not a claim of broad game compatibility.
2. **Player-render evidence:** when diagnosing the player path, capture selected frames or a short timestamped clip from LibFuturo's own rendering/output surface, alongside input sampling, frame sequence, audio submission, and host scheduling events. Keep this local and user-triggered for manual play. Export a small redacted report for inspection and optional sharing.

Do not treat screenshots/video as the emulator correctness oracle. Keep independent expected-result checks for the public consumer/profile and the installed host. Use visual artifacts to localize and explain mismatches. Begin with the current Experimental NES route; make the fixture/input/report contract reusable so the next core can add its own oracle without a new framework.

## Existing LibFuturo seams

- `tests/installed-macos-host/run-native-smoke.sh` already launches the installed host in generated NES playback and interaction modes. It checks startup/render progress, audio scheduling, key interaction, cancellation, errors, and retry behavior.
- `LFHostView.captureProductionViewForFrame` in `src/macos-host/LFHostApplication.m` draws the app-owned layer into an in-memory RGBA image. It is test-only, used for a first-frame verification, and does not currently persist screenshots or capture a sequence.
- `LFHostSessionObserver` behind `LF_HOST_SESSION_TESTING` exposes advance start/finish, input sampling, completed frame/audio, and invalidation events. The view callback can coalesce pending frame invalidations, so sequence IDs and timestamps are useful to distinguish generated frames from scheduled rendering callbacks.
- These are good starting points for an agent-runnable command and evidence writer. The current player has no production session report, no video-file path, and no live attach/control IPC. Keep a new interface as small as the specific smoke/report workflow allows.

## Capture boundary and tradeoffs

| Capture point | What it proves | Cost / limit | Recommendation |
|---|---|---|---|
| Core-owned output frame | Exact frame bytes returned by the selected profile at a known advance/frame sequence | Does not show host scaling, layer composition, or display scheduling | Always use as the deterministic integration oracle |
| LibFuturo app-rendered frame | What the app's own rendering surface generated, including host presentation geometry | Does not establish WindowServer composition, refresh, or physical display output | Add for player diagnosis; no screen-recording permission required |
| ScreenCaptureKit exact-window stream | What macOS captured from the selected window after app rendering | Requires a user-visible system capture flow/consent and may not suit headless CI | Defer. Reconsider only if the first two layers cannot resolve a specific reproduced issue |

Timestamp frames against a monotonic host clock and associate them with core frame sequence/guest advance. Record timestamps for input receipt/sampling, advance start/end, output completion, invalidation/render callbacks, and audio submission. This makes input quantization, core work, host scheduling, and callback gaps separable. It does **not** measure photons or establish end-to-end input-to-display latency.

Use built-in platform facilities (existing AppKit/CoreGraphics/AVFAudio surfaces, plus Apple media APIs only if a real clip writer requires them). Do not add a third-party codec or logging package by default. First prove that frame sequences plus JSON/JSONL events provide decisive signal; a short encoded clip can be a convenience layer.

## Cross-core acceptance and CI

- Every newly integrated profile keeps the exact package/release identity, license/notice facts, public installed-consumer gate, and a generated or individually rights-cleared fixture.
- Script bounded input and check independent frame dimensions/format plus useful stable pixel/output expectations. Check audio format/count and signal where the profile supports audio; use exact PCM equality only when it is deterministic.
- Keep profile-specific system test ROMs separated into automation-friendly acceptance, emulator-only, and manual/hardware groups. Do not infer rights to redistribute a ROM from its presence in an aggregator or from another project's test suite.
- Reuse one canonical command locally and in CI. Run cheap identity/schema/fixture checks first. Preserve compact structured reports, logs, and selected frames on failure; add an encoded video artifact only when it improves diagnosis. Put longer profile test sets in the change-triggered or scheduled route that earns their recurring cost.
- UI/media evidence supports triage but does not replace the public-consumer oracle. Require human smoke only for a signal the software environment cannot establish, such as physical-audio audibility, hardware behavior, or an explicit window-compositor question.

## Privacy and operations

- Capture only when a local diagnostic/replay workflow is explicitly started; cap duration, frame count, and bundle size.
- Exclude ROM/save bytes, raw filenames/paths, and content-derived identifiers by default. Identify generated fixtures by a stable project test ID; user-content reports should say only that user-selected content was used unless the user opts into more.
- Keep output local and inspectable before sharing. Do not automatically upload, listen on a network port, or install a persistent background recorder.
- Write sidecar data incrementally so an abnormal process exit can leave useful bounded session evidence. This is best-effort local correlation, not a crash-handler service or crash-containment boundary.
- Give disposable runs task-specific temporary directories and clean up task-owned files/processes after verification, preserving any requested evidence bundle.

## Portfolio rationale

macos-player v1.4 is complete with the experimental Nesturbator v0.1.20 route. Other immediate candidates include adding a playable core (Genewhip first, Cogmaster second), but a reusable diagnostics/replay path addresses a concrete reported NES dogfooding problem and improves the integration feedback loop for those future profiles. The new milestone should not add another core at the same time. Revisit the core portfolio after this tooling outcome and promote one playable, rights-reviewed core at a time.

## Primary and local references

- [Apple ScreenCaptureKit overview](https://developer.apple.com/documentation/ScreenCaptureKit?language=objc) explains the system capture flow and the requirement to request the person's permission before capture.
- [Apple macOS screen-content capture sample](https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-in-macos) demonstrates selecting a specific window. This supports deferring system capture unless app-owned output leaves a concrete diagnostic gap.
- [Apple AVAssetWriter pixel-buffer timing](https://developer.apple.com/documentation/avfoundation/avassetwriterinput/pixelbufferreceiver/append%28_%3Awith%3A%29?changes=l_5) shows that media buffers are appended with explicit presentation timestamps.
- [Mooneye Test Suite](https://github.com/Gekkio/mooneye-test-suite) separates acceptance, emulator-only, and manual-only tests, documents model-specific expectations, and defines pass/fail behavior. Treat it as a test organization model; audit license and redistribution terms for each external fixture used.
- [GitHub Actions workflow artifacts](https://docs.github.com/en/actions/concepts/workflows-and-actions/workflow-artifacts) support retaining test output, logs, and screenshots after a run.
- Local implementation references: `tests/installed-macos-host/run-native-smoke.sh`, `tests/installed-macos-host/LFHostSessionTesting.h`, `src/macos-host/LFHostSession.m`, and `src/macos-host/LFHostApplication.m`.
