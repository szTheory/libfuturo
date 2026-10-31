# libfuturo decisions to carry into project definition

Future project-definition aid: owner choices, defaults, open questions, and deciding evidence. It does not initialize GSD or lock signatures, language, ABI, support matrix, or scope.

## Owner choices already made

- The project is named **libfuturo** and is an independent successor aspiration, not a fork.
- It is an open-source project. Apache-2.0 is planned for new original code; no legal grant is made here, and incoming code/contributions need their own rights and notice treatment.
- The destination is ambitious full-stack console play on native and browser hosts. A small initial slice is sequencing, not the scope ceiling.
- Existing core APIs and designs may change. Supporting both libretro and libfuturo adapters for one canonical core is acceptable.
- Any optional libretro bridge must not weaken or dictate the native libfuturo contract. No compatibility retirement or cutover has been selected.

Other defaults below are recommendations to test, not accepted requirements.

## Recommended defaults

1. Evolve a normative specification, small SDK, conformance suite, and focused reference integrations together. Keep full native/browser player products as separable host concerns unless actual consumers show the boundary is wrong.
2. Define the conceptual contract before choosing source language or binary plugin ABI. Treat a small C-compatible boundary as the leading candidate because it is practical across systems languages and browser toolchains; retain other-language implementations through bindings.
3. Prefer explicit instance ownership, bounded guest-work operations, declared timing/input sample points, and host-owned output buffers. Start with serialized calls per instance; grant stronger concurrency only as a tested capability.
4. Make error behavior, resource limits, buffer lifetime, and failure atomicity normative. Reject invalid machine-changing configuration rather than silently coercing it.
5. Keep persistent saves, snapshots, checkpoints, input recordings, and synchronized revisions separate. Commit through a staged host-owned flow; snapshots validate before application and reject without changing live progress.
6. Treat software output as a reference/qualification route and hardware graphics as negotiated extensions. Keep emulation out of the strict real-time audio callback unless a platform prototype proves a direct pull path safe.
7. Define a small observation vocabulary for machine facts and host events, with optional bounded tracing. Keep game interpretation in versioned profiles and model-generated interpretations explicitly labeled as hypotheses.
8. Share semantic rules and fixtures across native and browser targets; qualify each core/profile/build/host row independently. Treat ABI, source portability, browser support, snapshot compatibility, and determinism as separate evidence claims.

## Open questions: default, alternative, and deciding proof

| Question | Recommended default | Alternative and cost | Evidence that settles it |
|---|---|---|---|
| What does the first public project contain? | Spec, compact SDK, conformance harness, and a headless reference host; include one real core adapter. | Split code into separate repositories immediately, which risks drifting semantics and tests before the contract is exercised. | Two independent consumers can implement from the spec; release needs show whether separate cadence or ownership is worth the split. |
| Is the public contract a source API, a binary plugin ABI, or both? | Design semantics first and postpone a stable plugin ABI until a host needs separately built/loadable cores. | Freeze a C plugin ABI early for third-party loading, accepting long-lived compatibility, packaging, calling-convention, and layout commitments. | Compile and run independently built consumers across the intended compilers/OS/architectures; demonstrate core install/update needs; exercise version mismatch and unload lifecycle. |
| How fine-grained are guest time and input semantics? | Preserve each core's native units and report actual progress; define common conversion only where real consumers need it. | Frame-only simplifies hosts but loses sub-frame input/timing; universal cycle ticks increase burden and may invent false precision. | Conformance cases on two contrasting cores; demonstrate a replay/debug operation that needs each precision and test input immediately around sample points. |
| What are the instance and threading guarantees? | One active call per instance; independent instances only when explicitly declared and proven. No reentrant host callbacks during stepping in the baseline. | Promise concurrency by default for throughput, paying for synchronization, hidden-global audits, teardown, and race testing. | Interleave and concurrently run real instances; test shared dependencies, close/cancel behavior, race detectors, and browser worker lifecycle. |
| What are the mandatory output paths? | Explicit software video and bounded audio exchange with declared layout, count, lifetime, and limits; host consumes audio outside the core step. | Require generic accelerated graphics or device-callback-driven execution, which can overfit one API/runtime and complicate deadlines. | Correctness fixtures plus native and browser prototypes; measure copies, latency, callback deadline behavior, device loss, and fallback on named workloads. |
| What does “save/state” promise? | Separate durable media, machine snapshot, input movie, and host revision. Validate before restore; never infer disk durability from bytes produced. | One unified save abstraction is easier to present but blurs rollback, compatibility, and custody guarantees. | Interrupted commit, stale/conflicting revisions, corrupt/wrong-content state, RTC/link behavior, and speculative runs all preserve the prior committed revision and report accurate outcomes. |
| Which determinism and portability claims are in scope? | Name the exact build, content, firmware, effective machine settings, input timing, external events, and comparison boundary for every claim. | Promise generic cross-platform replay or portable snapshots, creating unprovable expectations across cores and versions. | Repeated pinned runs, cross-target CI, first-divergence reporting, and explicit negative controls that change an uncaptured RTC/random/peer event. |
| How should capabilities and observations evolve? | Report intrinsic core facts separately from build/profile and host-negotiated support; use explicit unsupported results, stable read-only facts, units, bounded counters/events, and opt-in traces. | Flatten variation into mandatory features or arbitrary key/value plugins, or embed a universal debugger/AI interface, obscuring support and adding hot-path/privacy costs. | Two contrasting cores and hosts describe their limits accurately; a real tool uses common facts; unknown extensions fail predictably and tracing stays bounded with measured disabled/enabled overhead. |
| What browser/native support is promised first? | Make a named per-core/profile/host matrix after prototypes; treat native and browser embeddings as separate qualification targets sharing semantics. | Announce a broad OS/browser matrix up front, risking source-build success being mistaken for runtime qualification. | Build, load, input, A/V, persistence, lifecycle recovery, and limits pass in the actual pinned deployment on each claimed row. |
| What is the libretro migration rule? | Keep an optional bridge outside the native contract; migrate only named routes after quality, capability, recovery, and performance criteria pass. | Big-bang retirement is simpler long term but risks users and unsupported behaviors; permanent dual support has ongoing maintenance cost. | Paired fixtures and real host workflows, explicit compatibility matrix, rollback/recovery path, and measured maintenance cost show whether each route qualifies. |

## Scope guardrails for the next conversation

Do not reduce the North Star to the first proof or invent signatures, compatibility guarantees, support rows, or accuracy/performance claims. Keep API semantics distinct from binary loading, process isolation, and WASM deployment. An in-process ABI is not a sandbox; limit WASM imports.

Keep host settings/control separate: resolve intent, pass validated machine configuration at a defined lifecycle point, and report requested versus effective values. UI, controller discovery, credentials, and durable storage stay above the core by default.

Agree the proof and acceptance evidence first, then decide API versus ABI, timing/ownership, persistence, and native/browser qualification against those consumers. Cite public sources and implementation evidence. Resolve choices needed for a coherent initial project; later measurements may update recommendations.

## Public primary references

- [WebAssembly Core Specification](https://www.w3.org/TR/wasm-core/) — module and embedder boundary; does not by itself specify browser services or make imports safe.
- [Microsoft x64 software conventions](https://learn.microsoft.com/en-us/cpp/build/x64-software-conventions?view=msvc-160) — calling convention, aggregate layout, and alignment considerations for native binary boundaries.
- [Emscripten pthreads](https://emscripten.org/docs/porting/pthreads.html) — shared-memory threading and deployment conditions for that toolchain.
- [Apple Audio Unit render block](https://developer.apple.com/documentation/audiotoolbox/auaudiounit/renderblock?language=objc) and [SDL audio postmix callback](https://wiki.libsdl.org/SDL3/SDL_SetAudioPostmixCallback) — examples of time-sensitive audio callback constraints; host-specific guidance, not a universal contract.
- [Vulkan threading behavior](https://registry.khronos.org/vulkan/specs/latest/html/vkspec.html#fundamentals-threadingbehavior) — explicit external synchronization rules for graphics resources.
- [libretro core development guidance](https://docs.libretro.com/development/cores/developing-cores/) — serialization and existing core-host conventions useful for migration comparison.
- [TASVideos BizHawk rerecording](https://tasvideos.org/Bizhawk/Rerecording) — example of replay timeline/state identity concerns, not a universal recording format.
