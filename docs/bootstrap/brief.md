# libfuturo: purpose and governing intent

Status: upstream maintainer direction plus explicitly labeled recommendations, 2026-10-31. This is input to project initialization, not a normative specification or accepted milestone plan.

## Purpose and proposed core value

Give core authors and host integrators a clear, efficient and independently usable contract for running console machines, exchanging input/output, preserving progress and explaining failures. Make the obligations executable through conformance and real consumers rather than leaving implementers to infer them from one host's behavior.

Proposed core value: **A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.** Confirm that formulation during GSD initialization.

Long-term quality includes correctness and fidelity, deterministic behavior within declared profiles, low latency, stable pacing, resource efficiency, portability, accessibility-enabling integration, clear diagnostics, recovery and contributor usability. A new interface, language or small dependency count does not prove those outcomes by itself.

## Maintainer direction already available

- **Name:** libfuturo. Independent open source with a confident future-facing position. It is not a libretro fork or affiliated successor release. Formal trademark clearance and namespace reservation are separate from selecting the project name.
- **Scope:** console gaming, older systems first, with later console generations as an ambition. Windows, macOS, Linux and Steam Deck are host considerations; native and browser execution both matter. This is not a promise that every core/profile runs on every device.
- **Ambition:** improve owned core and host contracts where necessary. Existing interfaces are changeable. Preserve broad capability goals while selecting small proofs; do not silently turn initial sequencing into permanent exclusions.
- **Integration:** one canonical machine implementation per core can expose libretro and libfuturo adapters. An optional host-side legacy loader is a different project choice. Neither path may weaken the native libfuturo contract.
- **Product quality:** support premium, turnkey experiences through clear input, output, lifecycle, progress and recovery semantics. End-user UI is a host/player responsibility, but the core contract must make good UX possible.
- **Developer quality:** conventional terms, readable code, explicit ownership, small flat dependencies, automation, reproducible evidence and clear errors. Keep the hot path free of mandatory service, exporter or UI dependencies.
- **Licensing direction:** Apache-2.0 is provisionally planned for new original code. Review per-component rights before adding license files or third-party code. Required legal notices and desired visible product credits are different concerns; no custom license is requested.

## Users and concrete jobs

| User | Job libfuturo should support | Evidence of useful integration |
|---|---|---|
| Core author | Expose one machine implementation without inheriting a frontend's files, devices or global configuration | Small adapter, conformance results, explicit unsupported profiles |
| Host integrator | Load/configure/run a core, own A/V and logical input, preserve progress and close safely | Installed consumer and complete supported play/recovery journey |
| Tool author | Reproduce behavior, compare runs, inspect safe machine facts and find first divergence | Defined guest time, bounded observations and reproducible fixtures |
| Maintainer/contributor | Understand behavior, reproduce failures, make a change and know what it affects | Public docs/examples, one reproducible validation route and actionable failures |
| Player indirectly | Start, control and continue a supported game without unclear or destructive state handling | Qualified host/core configuration, correct errors and recoverable progress |

Exact prioritization of these users and the first acceptance scenario remains for initialization. Speedrunning/TAS, accessibility, achievements, homebrew and research are important possible consumers; none should silently become a mandatory universal feature.

## Recommended deliverable boundaries

| Deliverable | Proposed responsibility | Scope caveat |
|---|---|---|
| Specification | Normative behavior, ownership, limits, versions, timing, side effects and error results | Function list, profiles and stability policy are undecided |
| Small SDK | Declarations, focused helpers, examples and build/consumer guidance | C-compatible boundary is a candidate, not a language mandate |
| Conformance | Core and host obligations, including invalid and unsupported operations | A suite proves only its covered contract and target |
| Focused reference host | Show correct integration and exercise the specification | Production-quality code; no full frontend/library UI prerequisite |
| Real-core integrations | Stress the contract with genuine machine differences | First implementations and repository ownership require selection |

Keep these together initially while semantics co-evolve unless a concrete release/ownership need justifies a split. Avoid a shared abstraction package for every noun. Full players, server library/sync policy, physical-device mapping, media conversion, game-specific interpretation and expert tools have separate responsibilities; see [ecosystem](ecosystem.md).

## Proposed success examples, not present claims

1. An independent consumer can use the installed SDK/artifact, create a selected core instance, load an authorized generated fixture, supply logical inputs, execute bounded work, consume correctly described output and tear down without hidden setup.
2. A malformed snapshot or short output buffer follows the documented error contract and preserves the required prior state; a negative control demonstrates that the test notices the relevant violation.
3. Two independent instances can be interleaved without accidental global state. Concurrency is tested only within the contract actually selected.
4. A supported core produces the defined equivalent observations through its direct and adapter paths for the same starting state/input timeline. This establishes adapter consistency, not independent hardware accuracy.
5. A separately qualified browser integration exercises actual JavaScript bindings, scheduling, input, A/V and persistence constraints. A Wasm build or WASI CLI result alone is insufficient.
6. A prospective integrator can reproduce a failure using public fixtures and diagnostics without proprietary content, privileged local context or account services.

## Exclusions and commitments still open

Do not turn this project into a PC-game runtime, Windows-game/Proton compatibility layer, storefront, universal media database, game-authoring engine or monolithic player application. Reuse established platform libraries and external authoring tools where appropriate. Local console play should not require accounts or optional online features.

The first core, consumer, host targets, mandatory baseline, stable ABI, loading/isolation model, state guarantees and exact release artifact set are not decided. No core migration, libretro retirement, hardware execution, console SDK qualification or store approval is promised. Select observable outcomes before structures and package names; see [decisions](decisions.md) and [roadmap](roadmap.md).
