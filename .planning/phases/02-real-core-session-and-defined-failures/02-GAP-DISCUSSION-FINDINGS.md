# Phase 02 CORE-03 gap discussion findings

Date: 2026-11-01. Read-only investigation; no builds, product tests, fuzz campaigns or hosted actions ran. Three fresh-context advisor researchers examined separate decisions, followed by a fourth adversarial review. All used the installed role resolver's GPT-6 Luna/extra-high configuration. The main agent synthesized their findings. Recommendations are interpretation of the sources below, not executed acceptance evidence.

## Alternatives and recommendation

| Decision | Recommended approach | Alternative and tradeoff |
|---|---|---|
| Broad parser-input coverage | Finite exact-pin behavioral partitions, deterministic generated boundaries/mutations, explicit expected statuses | Coverage-guided fuzzing can discover unexpected combinations but needs instrumented parser code and resource bounds; a clean finite run cannot establish expected statuses or completeness |
| Rejected-load preservation | Public same-history subject/control with metadata, pending input, bounded multi-frame A/V/ticks, battery-media bytes/generation and caller-span checks | Replay from a fresh instance can calibrate selected histories but duplicates setup; private snapshots couple acceptance to internals and still cannot establish complete opaque core state |
| Allocation failures | Every observed relevant candidate-load failure position; unchanged live allocation ownership/balance | Requiring zero allocator calls for every parser rejection would reject legitimate temporary allocate/free behavior; keep zero-call assertions only for actual preflight guarantees |
| Oracle calibration | Wrong expected status and deliberately divergent real subject/control state must trigger the intended comparisons | Existing wrong-video and synthetic conformance controls catch other faults and cannot independently establish this load-preservation oracle's sensitivity |
| Tooling | Existing C/CMake/CTest required route, bounded corpus, retained installed regression proof, explicit instrumentation scope | A new fuzz/framework dependency adds harness/toolchain/corpus upkeep without replacing the required semantic assertions |

## Concrete source observations

- `.planning/phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md` records one partial CORE-03 gap: existing named refusals pass, but broader parser-input coverage is absent. It does not report a confirmed implementation defect or manual UAT need.
- `src/nesturbator_adapter.c`, `lf_nesturbator_load`, checks records/spans/configuration/64 MiB admission, forwards to `nesturbator_load_cartridge`, and resets pending input/frame/tick/halt state only after success. `map_core_status` maps cartridge refusal to `LF_INVALID_ARGUMENT`.
- `docs/nesturbator-profile.md`, Load semantics, distinguishes unknown configuration (`LF_UNSUPPORTED`), above-limit extent (`LF_LIMIT_EXCEEDED`) and core-refused content (`LF_INVALID_ARGUMENT`). Exact-limit admission is not successful cartridge validation.
- `tests/nesturbator_session.c`, `reject_load_and_compare`, checks caller content hash, old load metadata, allocator-call count and next-frame continuation. Expanding it requires accounting for legitimate temporary allocations and observing meaningful battery media. Its existing NROM prior session has no persistent-media bytes to protect.
- `CMakeLists.txt`, `_owned_c_targets`, applies sanitizer compilation flags to project-owned targets. Linking the sanitizer runtime into a consumer does not prove that the separately built pinned parser was instrumented. The installed archive must remain free of test-only sanitizer requirements.
- Existing required-result inventories, timeout checks and installed save/restart consumers should be extended or retained according to the fault class they establish, rather than duplicated mechanically.

## Primary sources consulted

- [Pinned Nesturbator cartridge parser](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/cartridge.c) — format/size/RAM/board/payload validation branches at the exact selected revision. This is source evidence, not an executed corpus or general compatibility qualification.
- [NESdev iNES format](https://www.nesdev.org/wiki/INES) and [NES 2.0 format](https://www.nesdev.org/wiki/NES_2.0) — format field/offset/size distinctions used to reason about corpus classes. Format documentation does not require this pinned profile to accept every representable shape.
- [LLVM libFuzzer](https://llvm.org/docs/LibFuzzer.html) — coverage-guided corpus mutation, varied seeds, replay and finite run/input/resource controls. Fuzzing is discovery; its clean result cannot replace a semantic status/preservation oracle.
- [Clang AddressSanitizer](https://clang.llvm.org/docs/AddressSanitizer.html) and [UndefinedBehaviorSanitizer](https://clang.llvm.org/docs/UndefinedBehaviorSanitizer.html) — compiler instrumentation and linking requirements. Runtime linkage alone is not evidence of parser-internal instrumentation.
- [CTest TIMEOUT](https://cmake.org/cmake/help/latest/prop_test/TIMEOUT.html) and [SKIP_RETURN_CODE](https://cmake.org/cmake/help/latest/prop_test/SKIP_RETURN_CODE.html) — finite test execution and distinct skipped-result behavior. Existing project aggregation must continue refusing missing/skipped/cancelled required proof.

## Adversarial corrections applied

1. Replace an unbounded phrase such as “all equivalence classes” with an enumerated exact-pin partition matrix, while keeping unidentified/unclassified relevant partitions visibly open.
2. Include accepted shapes without claiming new gameplay/board/platform support; avoid advancing arbitrary mutated payloads.
3. Keep unsupported-board and malformed-cartridge status mapping identical where the public contract already does so.
4. Use a battery-backed prior session and observe copied media before continuing guest execution; an empty NROM save span is a vacuous preservation check.
5. Calibrate real load-state sensitivity directly; an unrelated synthetic control is insufficient.
6. Do not add instrumentation flags to the shared dependency target if doing so contaminates installed artifacts. Prefer isolated test-only compilation; otherwise name the instrumentation limit and preserve functional versus memory-safety claims.

## Stopping rule and remaining uncertainty

The fourth pass identified concrete repairs to the proposal but no new product capability needed for this closure. Additional general fan-out would repeat the same alternatives; the next decisive evidence is implementation of the enumerated matrix and its public-consumer assertions. Concrete case counts, boundary interaction samples, runtime and isolated-instrumentation feasibility remain planning/execution questions. Nothing here verifies CORE-03, proves exhaustive parser safety, establishes all hidden-state equivalence, or renews a hosted/upstream/hardware budget.
