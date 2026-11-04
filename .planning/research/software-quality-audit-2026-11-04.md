# Software quality and developer experience audit

Date: 2026-11-04  
Scope: candidate-independent quality work in the current LibFuturo checkout. Phase 9 remains blocked on the Nesturbator release receipt and provider evidence.

## Recommendation

The repository already has a careful, evidence-led build and test path. The audit found no reason to add Docker, a new test framework, a broad dependency, generic caching, or CI parallelism. One small host feedback comparison did pass `nil` to a nonnull Objective-C string parameter; that is fixed below. A first Apple Clang static-analysis pilot found that issue and otherwise produced no actionable diagnostics in the scanned C/Objective-C files.

If we do another independent quality task before Phase 9 resumes, the best next experiment is an opt-in, dependency-free Clang analyzer run that consumes the real CMake compile commands. Keep it advisory until a representative run shows repeatable, useful findings and acceptable runtime. Do not add a hosted run or change the spent CI allowance.

## Changes made

In `tests/installed-macos-host/main.m`, content feedback now compares optional basenames with explicit `nil` cases before calling `isEqualToString:`. Previously, a transition from a named failed-open attempt to “No content” could call `isEqualToString:nil`. The same file analyzes without a warning after the change.

This is a narrow API-contract cleanup; it does not change feedback state behavior. No application tests, CTest suite, package build, hosted CI, or external repository command was run. The existing full canonical route was deliberately not repeated.

## Audit findings and triage

| Area | Evidence and assessment | Recommendation |
| --- | --- | --- |
| Build and onboarding | `README.md` and `docs/development.md` identify `./scripts/check.sh`, the selected Darwin/arm64 toolchain, dependencies, generated evidence, and limits. The script records compiler/SDK/OS identity, bounds configure/build/CTest work, and captures timings. | No README rewrite or Docker setup. Docker would not provide the macOS AppKit/AVFAudio runtime this selected host route exercises. Consider another platform only with an explicit supported-platform goal and its own consumer evidence. |
| CI/CD and reproducibility | `.github/workflows/native.yml` is manually dispatched, activation-gated, read-only, and checks out an action by full SHA with credential persistence disabled. CMake pins public core source commits and validates origin, revision, and clean state. The hosted `macos-15` image can evolve; local/run identity records expose actual toolchain and image information. The docs explicitly say artifact digests do not establish bit-for-bit reproducibility. | Keep the current security and release gates. Do not pin a hosted image, cache, shard, or remove checks without measured cost and a stated reproducibility requirement. If bit-for-bit reproducibility becomes a requirement, compare independent builds of the same source/toolchain and report exact artifact differences. |
| Test design | The existing suite combines strict C17 warnings, ASan/UBSan, public installed consumers, literal oracles and negative controls, named errors/boundaries, a 307-case Nesturbator load corpus, 21 allocation layouts, relocation checks, and process timeouts. The accepted claims remain finite and macOS/arm64-specific. | No generic property-testing, mutation-testing, or fuzzing dependency now. Add focused property or mutation checks only when tied to a named invariant or a demonstrated untested input space. Keep broader parser-safety claims out of scope. |
| Runtime shutdown | A source review noticed that audio shutdown waits for scheduled-buffer completion callbacks. Apple documents that the callback is invoked after the player schedules the buffer or the player stops, and that `stop()` unschedules scheduled buffers. No local evidence contradicts that contract. | Do not treat this as a confirmed hang or add an unsafe timeout. Reopen only if a reproducible missing-callback case appears; any bounded wait must preserve callback-owned state until callbacks are impossible. |
| Static analysis | Apple Clang 21.0.1 analyzed 8 first-party C files and 7 first-party Objective-C files with the project’s warning profile. The C pass was clean. The initial Objective-C pass found the nil argument fixed above; rerunning the touched file was clean. A remaining Cocoa heuristic warns that the private `setError:code:message:` helper returns `void` while accepting `NSError **`; the helper only writes an optional error and the warning does not identify a behavior defect. | Preserve this as a low-cost candidate. Before making it part of the canonical script or CI, run it against generated `compile_commands.json`, record runtime and warning usefulness, and decide whether the result justifies maintenance. |
| Performance | The canonical command records per-route and aggregate durations, but the audit had no current comparable local timing series and ran no workload. | Do not optimize or add caches/parallelism by intuition. Compare repeated runs of the same profile first, separating configure/fetch, build, tests, and relocation costs. |

### Static-analysis scope

The C files scanned were:

- `src/synthetic.c`
- `tests/conformance.c`
- `tests/synthetic_session.c`
- `tests/synthetic_boundaries.c`
- `examples/synthetic/main.c`
- `tests/installed-macos-host/native-smoke-protocol.c`
- `tests/installed-macos-host/test-native-smoke-protocol.c`
- `tests/installed-macos-host/LFAudioBufferPool.c`

The Objective-C files scanned were `main.m`, `LFHostSession.m`, `LFContentReader.m`, `LFInputState.m`, `LFDisplayAdapter.m`, `LFAudioOutput.m`, and `native-smoke-supervisor.m` under `tests/installed-macos-host/`. Module files were directed to `/private/tmp/libfuturo-clang-module-cache`; the first attempt using Clang’s default cache location was blocked by the workspace sandbox and was discarded. No generated files were added to the repository.

Command templates used (one translation unit per invocation):

```sh
xcrun clang --analyze -std=c17 -Wall -Wextra -Wpedantic -Wconversion -Wshadow \
  -Iinclude -Isrc -Itests/installed-macos-host \
  -Xanalyzer -analyzer-output=text <source.c>

xcrun clang --analyze -x objective-c -std=c17 -fobjc-arc -fblocks -fmodules \
  -fmodules-cache-path=/private/tmp/libfuturo-clang-module-cache \
  -isysroot "$(xcrun --show-sdk-path)" \
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow \
  -Iinclude -Isrc -Itests/installed-macos-host \
  -Xanalyzer -analyzer-output=text <source.m>
```

These direct invocations are a bounded pilot, not a complete build-configuration analysis: they do not cover dependency-backed adapter translation units or every conditional target configuration. A future automated check should use actual CMake compile commands rather than maintain a second hand-written flag list.

## Provenance

- Three read-only parallel passes used GPT-6 Luna at xhigh reasoning: build/DX/CI, test architecture, and runtime/source review. They made no source changes and ran no tests or CI.
- Root review checked the affected host path and Apple’s primary documentation for [`AVAudioPlayerNode.scheduleBuffer`](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Acompletionhandler%3A%29) and [`AVAudioPlayerNode`](https://developer.apple.com/documentation/avfaudio/avaudioplayernode).
- Local project evidence: `docs/development.md`, `scripts/check.sh`, `.github/workflows/native.yml`, `cmake/NesturbatorProbe.cmake`, `cmake/MuhtariProbe.cmake`, the v1.2 milestone audit, and `.planning/STATE.md`.
- The external MemPalace/second-brain connector is not configured in this checkout. This report and its state pointer are the durable project-local record; no external wiki filing is claimed.
