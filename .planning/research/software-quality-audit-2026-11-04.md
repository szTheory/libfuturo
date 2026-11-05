# Software quality and developer experience audit

Date: 2026-11-04  
Scope: candidate-independent quality work in the current LibFuturo checkout. Phase 9 remains blocked on the Nesturbator release receipt and provider evidence.

## Recommendation

The repository already has a careful, evidence-led build and test path. The audit found no reason to add Docker, a new test framework, a broad dependency, generic caching, or CI parallelism. One small host feedback comparison did pass `nil` to a nonnull Objective-C string parameter; that is fixed below. The first Apple Clang static-analysis pilot found that defect. A follow-up driver now replays first-party CMake compile commands; it took 40.92 seconds across 31 source files and 54 unique build configurations. It reported two redundant stores in test code and two existing Objective-C diagnostics that do not indicate behavior defects.

Keep the analyzer as an opt-in local command. This result does not justify adding it to the canonical check or hosted CI, and it does not change the spent CI allowance.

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
| Static analysis | The first direct Apple Clang pilot analyzed 8 C and 7 Objective-C source files. It found the nil argument fixed above and retained a Cocoa `NSError **` convention warning. The compile-database experiment analyzed 31 first-party files across 54 unique commands in 40.92 seconds. It reported two redundant stores in tests, the intentional ARC-release assignment in `LFHostTests.m`, and the same `NSError **` convention warning repeated across compile configurations. | Keep `scripts/analyze_compile_commands.py` as an opt-in local check. The initial real nil-argument finding shows value, while the follow-up's remaining signal is too low to add it to the canonical check or hosted CI. Revisit only if a later run produces repeatable correctness findings or a material coverage need. |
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

These direct invocations were a bounded initial pilot, not a complete build-configuration analysis: they did not cover dependency-backed adapter translation units or every conditional target configuration. The follow-up below uses the actual CMake compile commands rather than maintaining a second hand-written flag list.

### Compile-database experiment

The opt-in driver is `scripts/analyze_compile_commands.py`; its invocation and advisory policy are documented in [local development guidance](../../docs/development.md#optional-apple-clang-static-analysis). CMake documents `compile_commands.json` as the generated list of compiler calls, and Clang documents the driver's `--analyze` mode and text diagnostics ([CMake](https://cmake.org/cmake/help/latest/variable/CMAKE_EXPORT_COMPILE_COMMANDS.html), [Clang](https://clang.llvm.org/docs/ClangStaticAnalyzer.html), [Clang command-line reference](https://clang.llvm.org/docs/ClangCommandLineReference.html)). The driver analyzed the existing CMake databases for the SDK and macOS host builds with Apple Clang 21.0.0. It selected 66 first-party compile records, skipped 53 dependency/build-tree records, collapsed 12 duplicate invocations, and analyzed 54 distinct command configurations spanning 31 source files. Total elapsed wall time was 40.92 seconds. No analyzer invocation failed, and warnings did not change the command's successful exit status.

The seven warning headers represented four distinct diagnostic sites:

- `tests/nesturbator_session.c:2420`: a redundant `fd = -1` after a successful close immediately before returning.
- `tests/nesturbator_load_corpus.c:2554`: a generation value overwritten with zero before the later loop that uses it.
- `tests/installed-macos-host/LFHostTests.m:814`: assigning `nil` releases a copied Objective-C block before the lifetime assertion; the assignment has ARC lifetime side effects despite no later value read.
- `tests/installed-macos-host/LFContentReader.m:70`: the analyzer recommends a non-void `NSError **` helper convention; this private helper intentionally writes an optional error and does not indicate a behavior defect.

The two C dead stores are low-priority test-code cleanup candidates; neither is a runtime correctness finding. The previous nil-argument defect in `main.m` was not reported by the compile-database run after its fix. The scan is scoped to the existing local macOS arm64 configurations, skips sources outside the checkout and inside each build tree, and does not replace tests or qualify another target. The full application suite and hosted CI were not run.

## Provenance

- Three read-only parallel passes used GPT-6 Luna at xhigh reasoning: build/DX/CI, test architecture, and runtime/source review. They made no source changes and ran no tests or CI.
- Root review checked the affected host path and Apple’s primary documentation for [`AVAudioPlayerNode.scheduleBuffer`](https://developer.apple.com/documentation/avfaudio/avaudioplayernode/schedulebuffer%28_%3Acompletionhandler%3A%29) and [`AVAudioPlayerNode`](https://developer.apple.com/documentation/avfaudio/avaudioplayernode).
- Local project evidence: `docs/development.md`, `scripts/check.sh`, `.github/workflows/native.yml`, `cmake/NesturbatorProbe.cmake`, `cmake/MuhtariProbe.cmake`, the v1.2 milestone audit, and `.planning/STATE.md`.
- The external MemPalace/second-brain connector is not configured in this checkout. This report and its state pointer are the durable project-local record; no external wiki filing is claimed.
