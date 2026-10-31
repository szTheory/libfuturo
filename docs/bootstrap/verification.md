# Verification principles for the project bootstrap

Proposed checks should make specific claims falsifiable. Name each gate’s failure class, boundary, and limits; these documents do not claim checks have run or define a support matrix.

## Test the behavior consumers receive

Keep source-level tests for fast localization, then add higher-boundary checks only for distinct risks:

- **Core/domain contract:** successful operations, invalid and unsupported requests, boundary lengths and values, lifecycle order, state invariants, cancellation, and defined resource-exhaustion behavior.
- **Adapter/host contract:** call the real adapter and host path for the features claimed. Exercise ownership, buffer lifetime, timing, error translation, and shutdown across the seam.
- **Installed consumer:** stage or install the package into a clean consumer context, then compile/link/load and use it without source-tree include paths or build outputs. This catches exports, packaging, ABI, and missing runtime files that unit tests cannot see.
- **End-to-end journey:** exercise the user-visible flow when a change affects a real journey, such as input through progress and output, close through durable save, or validated restore into a compatible instance.

Do not mirror every implementation branch with a test that repeats the same logic. Select representative equivalence classes and observable invariants. A test should catch a realistic regression at its named boundary, not merely confirm agreement with an implementation helper.

**Practice to carry forward:** retain cheap checks near the defect, then add a real installed consumer or host journey for a distinct packaging or integration risk. Reuse one qualification pattern across similar formats/operations when it stays understandable. **Failure to prevent:** tests that duplicate the implementation can repeat its mistake; source greps can pass while runtime behavior is broken; layered tests with no named failure class increase time without adding signal. Keep one representative check per meaningful boundary and promote a regression case when it is found.

Use clean instances and fresh environments for tests involving global state, generated files, caches, package consumers, or persistence. Test multiple instances by interleaving operations and, if concurrency is promised, running them concurrently. Fault one instance and verify the other remains unchanged. A reused process, stale database, prior binary, or warm cache can make a test pass against the wrong state; record and reset relevant inputs explicitly.

For save/state work, distinguish durable writes from in-memory state and snapshots. Exercise interrupted or rejected restore, incompatible identity, storage failure, and restart/crash recovery at the promised boundary. When a write is speculative, duplicated, or retried, prove that only the intended owner commits it and that receipts/generations cannot acknowledge a different payload. Keep live mutable user data out of comparison runs.

## Use generated, reproducible test inputs

Prefer small, deterministic fixtures generated from committed source over opaque binaries. Record fixture purpose, generator revision, hash, and license/provenance. Keep test inputs offline and legal. Pin any optional external vector set and do not make ordinary CI depend on a changing download.

Cover happy, error, and boundary cases that alter a consumer’s result: null or short buffers, unsupported profile, malformed input, allocation failure, repeated create/destroy, cancellation during work, and state replacement rejection are examples when those operations are in scope. After a defect, add the smallest regression input that reliably reproduces it. Keep long random/property runs and expensive fuzzing outside the fast lane when their failure class does not justify the PR cost; retain minimized regressions in the fast lane.

Use property-based testing for invariants across useful input ranges, such as deterministic replay, round-trip serialization, bounded output, or preservation after rejected operations. Set time/size budgets and retain failing seeds. Use mutation testing selectively to check whether important assertions notice an intentional fault. One clear mutation for a contract family is usually more useful than a large mutation framework.

## Calibrate the harness and negative controls

A green gate can be vacuous if its runner, parser, oracle, cache key, or summary logic is wrong. Add small controls for consequential checks:

1. **Error-path control:** inject a known allocation, short-buffer, or storage failure. Confirm the operation reports the expected failure, does not claim success, and preserves the specified prior state. The control must fail if the code silently ignores the fault.
2. **Gate control:** feed the CI aggregator one required failure, one required skip/cancel, and one optional advisory failure. Required failure/skip/cancel must not become green; advisory failure must be reported without silently changing required status.
3. **Harness-identity control:** where a test depends on a built or installed artifact, verify its recorded revision/digest matches the artifact actually loaded. Deliberately supply a stale or mismatched identity in a hermetic harness test and require rejection.
4. **Oracle control:** where feasible, use a small known input/output pair or an independent implementation that can disagree. A control that shares the same potentially faulty routine only checks self-consistency.

Keep controls bounded and deterministic. A negative control calibrates the test or gate; it is not another product feature. Do not invent a generic testing framework for a simple, directly observable behavior.

**Practice to carry forward:** explicit expected-failure controls reveal whether the test would catch the fault it claims to guard against. **Failure to prevent:** uncalibrated measurement harnesses can report success for the wrong process, stale evidence, inherited memory, or a shared faulty oracle. Test the harness’s identity and failure behavior with an intentionally wrong but controlled input before trusting a consequential result.

## Keep claims matched to evidence

| Evidence | Supports this claim | Does not establish |
|---|---|---|
| Source unit tests pass | The exercised source behavior met assertions in that test process. | Package correctness, host integration, accuracy, or hardware support. |
| Native build succeeds | The configured native target compiled and linked on that toolchain. | Correct runtime behavior or other operating systems/architectures. |
| WebAssembly build succeeds | The configured WebAssembly target compiled. | Runtime operation, browser behavior, JavaScript bindings, audio, storage, or browser security behavior. |
| WASI/command-line runtime check passes | The exercised module ran in that named runtime and configuration. | Browser qualification. |
| Native and adapter results match | Those routes produced matching observed results for the tested fixture, options, and revision. | Independent machine accuracy if they share implementation or oracle. |
| Installed consumer compiles, links, loads, and runs | The tested package works for that consumer, ABI, target, and artifact. | All consumers or a wider support matrix. |
| State round-trip passes | The exercised state restored under the tested identity and conditions. | Cross-version, cross-core, cross-platform, crash-safe, or byte-portable compatibility unless those were tested and promised. |
| Fuzz/property/mutation results | The chosen input distribution, invariants, budget, and mutants were exercised. | Exhaustive correctness or real hardware fidelity. |
| Benchmark result | The named workload produced the measured value on the named runner, with stated cache/build conditions. | User-perceived performance or a stable threshold without repeatable measurement. |
| Physical device run | The named device, profile, software, and scenario behaved as observed. | Other devices, controllers, games, runtimes, or general support. |

For emulator-like behavior, direct-versus-adapter parity is a route consistency check. Accuracy requires an independent reference appropriate to the claimed profile: trusted public vectors, an independently maintained implementation, or qualified hardware observations. Record the scope and limitations of that reference. Never generalize a test card, one title, one output hash, or one boot into system-wide compatibility.

## Separate targets and quality classes

If native and WebAssembly targets are in scope, run shared canonical fixtures through both and compare at equivalent machine boundaries. Keep actual-browser checks separate and run them when browser behavior is promised or changed. Exercise the real browser loader and lifecycle, not just a mock JavaScript call. Keep operating-system and architecture claims tied to the exact rows that were built and run.

Define which checks are required for each selected profile and change class. An explicitly inapplicable job may skip; a missing, unexpectedly skipped or cancelled required proof is not a pass. Organize CI by distinct failure classes, not by a fixed number of tiers:

- **Fast local/PR:** required compile, focused contracts, deterministic fixtures, relevant adapter/consumer smoke, docs/API consistency, and the negative controls that guard those gates. Keep this small enough to run before push.
- **Broader integration/release:** promised platform rows, packaged artifacts, browser/runtime integration, full conformance, sanitizers, and bounded fuzz corpus where useful.
- **Scheduled or opt-in:** long fuzz/property runs, soak tests, wide compatibility comparisons, and performance distributions that are too expensive or noisy for every change. Promote a check to the fast lane when evidence shows a recurring regression it catches.

The actual commands behind local and CI checks should be the same. A single required summary should distinguish pass, fail, skip, cancel, unsupported, and environment-blocked states; a missing required job is not success. Test the summary logic with representative outcomes. Measure CI on the critical path, separating queue/setup, cache state, retries, and job execution. Do not optimize based on one run or add a performance threshold before runner variation and a meaningful regression size are understood.

## Release evidence and limits

Release verification should bind together source revision, toolchain and build inputs, dependency/license inventory, artifact digest, consumer result, and publication record. Verify and publish the exact artifact that passed the release checks. Pin actions and toolchains; use least-privilege job permissions and keep release credentials out of untrusted contribution jobs. Keep release provenance machine-readable and concise enough to audit.

A skipped hardware, browser, or platform test remains unverified. Mark it as unavailable or unsupported in the report rather than converting absence into success. Automation can prove the checks it ran and reduce repetitive review; it cannot establish unrun runtime/device coverage, hardware accuracy outside the reference scope, or subjective usability and quality. Those require separately scoped qualification and, where appropriate, human judgment.
