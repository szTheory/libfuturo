# libfuturo rolling product roadmap

**Status: candidate sequence for project discussion.** It preserves an ambitious destination while identifying the smallest useful proofs. It is not an accepted set of fixed phases, milestones, or implementation requirements. The project should choose each milestone through its own planning process and update this roadmap as evidence changes.

## Product direction

Deliver an open specification and SDK that independent emulator cores and host applications can implement with predictable semantics. Maintain a conformance suite and reference integrations that make the contract practical to adopt, test, and evolve. The end result should let multiple console cores serve native and browser hosts, optional tools, and the high-level library/progress/delivery consumer described in the ecosystem context.

The first proof should be deliberately small but real: take one useful emulator core through one host path, from initialization through input, timed execution, output, and a meaningful shutdown or persistence outcome. Add a synthetic adversarial seam to exercise malformed calls, error handling, ownership, capability reporting, and boundary cases that the real core may not trigger. Then integrate a contrasting core before freezing compatibility semantics. The contrast is evidence about whether the contract describes a reusable class of implementations or merely fits its first example.

## Candidate horizons

| Horizon | Candidate outcome | Evidence to carry forward |
|---|---|---|
| **Immediate: establish and test the contract shape** | Write the smallest coherent draft specification and SDK surface needed for one real core/host vertical slice. Keep conformance cases alongside each rule. Add synthetic adversarial cases for invalid input, limits, interrupted work, and explicit capability/error results. | A consumer can build and run the real slice; tests show what the synthetic seam accepts and rejects; ownership, timing, and error rules are understandable without reading implementation internals. |
| **Near: challenge semantics before they harden** | Integrate a materially different core and exercise the same host/conformance path. Adjust the specification where the second implementation reveals ambiguity. Demonstrate at least one native path; begin a browser path when its concrete platform obligations are in scope. | The same contract expresses both cores without core-specific escape hatches for basic behavior. Remaining differences are named capabilities or target limits. Browser claims are backed by an actual browser runtime, input, audio/video, and storage path, not a compile result alone. |
| **Mid: make adoption repeatable** | Publish contributor-facing specification, SDK usage, reference examples, conformance instructions, and a clear way to describe supported profiles. Have an installed consumer build against released project artifacts. Define compatibility and migration thresholds from the tested consumer and integration costs. | A clean downstream build can use the published artifacts; conformance can run independently of a developer's working tree; upgrades reveal whether behavior changed and what a consumer must do. Native and browser qualifications are reported separately. |
| **Longer term: grow only where users and implementations prove need** | Extend the contract, examples, hosts, or optional tools when real integrations show a repeated gap. Add later console generations and constrained-device profiles as capabilities permit. Support optional compatibility adapters where their limits are clear. | Each added capability has a named consumer, conformance or integration evidence, maintenance owner, and truthful support boundary. Performance and resource claims use representative core/host/target measurements. |

These horizons describe ordering, not calendar promises. Do not freeze an ABI or promise a plugin/loading model from a header or single proof. First learn which ownership, timing, lifecycle, error, media, and state semantics survive the real and contrasting integrations. Keep the written specification authoritative over quirks of a reference implementation. Delay dependency and transport choices until a consumer requires them and an integration can compare the practical options.

## Qualification rules

Native, browser, and constrained targets have different evidence requirements. A native build should exercise real host services and session lifecycle on the named operating-system profile. A browser build should exercise browser-owned input, scheduling, audio/video, storage limits, interruption, and recovery. Steam Deck qualifies as a console-play host class through actual handheld input, lifecycle, and resource behavior. A constrained device needs a named device, core, workload, memory/latency expectations, and measured result; a generic portability claim is insufficient.

Treat each support statement as a core × host × target profile. An integration on one profile does not establish broad compatibility. Record unsupported capabilities and failure modes. A compatibility adapter may reduce migration friction, but conformance must test the native contract independently so legacy limitations do not become normative requirements.

## Milestone rhythm and project authority

At the start of each new milestone, refresh this rolling `PRODUCT-ROADMAP` using the current contract, integration results, and changed priorities. Keep only the chosen milestone's detailed `ROADMAP` active in the project workflow. At milestone completion—and after a phase result that materially changes product scope, semantics, support, or priority—update this roadmap with what evidence changed and re-rank the next outcome. Remove stale current recommendations while retaining useful decisions and evidence in the appropriate project records.

The libfuturo project owns its scope, milestone order, release and compatibility decisions, and definition of done. Other consumers can provide integration feedback and requests, but this roadmap should not duplicate their task trackers or claim authority over their delivery. Keep the process proportional: no fixed multi-phase plan before the first proofs, no repeated broad research when a real integration can answer the question, and no parallel reference implementations without a specific comparison question.

## Not decided by this roadmap

The public ABI and versioning policy, implementation language, dynamic loading or plugin model, process isolation, exact first target, graphics/audio ownership details, dependency choices, and distribution packaging remain open. Resolve them through the first real vertical slice and contrasting integration. A proposed milestone may select one of these decisions when the evidence and consumer need are concrete; this document alone does not mandate any particular implementation.
