# libfuturo ecosystem context

**Purpose.** libfuturo is an open-source, independent interface between emulator cores and the applications that host them. The intended project shape is a written specification, a small SDK, a conformance suite, and useful reference integrations. The public contract should make core behavior understandable and reusable across hosts while leaving platform work and end-user policy with the layers that own them. This is initial project context; it does not select an ABI, implementation language, dependency set, or stable compatibility promise.

## System boundary

```text
Playstead / standalone menus / CLI
            | player control: open, pause, configure, save, close
            v
Native or browser player / host runtime <--- OS or browser device services
            | libfuturo core contract
            v
Canonical emulator machine implementation
            ^
            | libfuturo core contract
Comparison / replay / analysis tool with its own host harness

libfuturo project: specification + SDK + conformance + reference integrations
Optional libretro adapters/loaders: separate compatibility routes
```

The map is about ownership and information flow, not mandatory processes, repositories, transports, or installed dependencies. A textual version is included so the essential relationships remain clear without diagram rendering.

The **player control API** is separate from the **core execution API**. A player's menus and external integrations should invoke the same session actions and observe explicit completion/failure outcomes. Embedding, local IPC and browser messaging may use different transports while keeping those action meanings coherent. libfuturo does not require a network protocol for ordinary in-process calls.

| Boundary | Primary responsibility | libfuturo integration point |
|---|---|---|
| libfuturo | Precise rules for lifecycle, guest-time input, outputs, media access, persistence and snapshots, capabilities, errors, and optional observations; SDK and conformance | Define semantics that both core and host implementations can satisfy and test |
| Emulator core | Emulated machine behavior, including its own correctness, performance profile, media/device model, saves, and declared capabilities | Export the libfuturo core side; keep machine facts separate from host policy |
| Host runtime | Scheduling, physical devices, windows or browser presentation, audio, storage, permissions, and application lifecycle | Implement the host side and report platform capabilities and failures honestly |
| Playstead | High-level library, progress, delivery, and a premium, turnkey client experience | Consume supported cores and hosts through explicit launch, readiness, and progress outcomes |
| Optional standalone player | A focused way to open local console games, understand readiness, play, control a session, and recover | Reuse the host runtime and core contract without requiring a Playstead account or network service |
| Optional tools | Media inspection/conversion, multi-core comparison, replay/TAS, and ROM or game analysis | Use explicit media lineage, reproducible inputs, and bounded observations; remain useful outside the everyday play path |
| External platform or compatibility adapter | Translate a platform API or an existing core interface at a boundary | Keep platform and legacy details out of the native libfuturo contract; expose limitations rather than inventing guarantees |

## Why the boundary creates value

A coherent contract lets an implementation be tested by more than its author and gives hosts a stable place to integrate. A real core/host path checks that the concepts work in a useful vertical slice. A synthetic test core or host can then deliberately send invalid calls, unusual capabilities, interrupted operations, and boundary-sized data to exercise error handling and ownership rules. A second, contrasting core tests whether the semantics generalize beyond the first integration. These proofs should improve the contract and its conformance cases; one reference implementation must not silently define the rules.

Conformance and examples also give downstream consumers a practical starting point. A host can determine what a core supports, an integrator can reproduce a failure at a named boundary, and future optional tools can build on machine facts without putting game-specific policy into every core. This is the integration dividend: one carefully maintained contract can support independent cores, multiple host targets, and a better player experience while keeping each layer responsible for its own quality.

## Product and platform boundaries

The domain is console games, older systems first, with later console generations as an aspiration. Windows, macOS, Linux, and Steam Deck are intended host classes for console gameplay. Browser play is also an intended target. These are goals for qualification, not a claim that every core works on every target. Native operating-system behavior and browser behavior have different APIs, lifecycle, storage, permissions, audio/video scheduling, and resource limits. Shared portable code does not remove the need to validate each host path. Constrained devices remain unqualified until a named core, workload, and device profile prove useful behavior.

The project is not a PC game storefront, a Windows PC-game runtime, or Proton-style compatibility infrastructure. A console game may run on a desktop-class host without turning the project into a PC gaming platform. A compatibility bridge may help migrate or integrate existing emulator components, but it must not weaken the native libfuturo contract or claim capabilities the bridged implementation lacks.

Media utilities and comparison/replay tools can become independent consumers when a real workflow justifies them. Any observation surface should distinguish machine facts from interpreted game profiles and AI-generated hypotheses. An optional single-game homebrew packaging path may consume a qualified runtime and emit a package for an existing host. It does not imply an adjacent storefront or guarantee platform approval. Physical save-file import may later use an external, format-specific adapter; it is separate from core execution and does not imply universal save or snapshot portability.

Media preparation should preserve originals and identify exact derivatives, disc sets, patches and conversion lineage. Title metadata, a path and a content digest are not interchangeable identities. Comparing two cores is a reproducible experiment, not an accuracy vote or a promise of live state transfer. Game-specific interpretation belongs in versioned profiles above machine facts; model-generated hypotheses remain explicitly uncertain.

Recommended configuration flow: shared user/game preferences where a consuming application offers them, explicit device-local overrides, host-resolved effective settings, then validated machine settings passed to the core. Origins, refusal and live/reset/reopen behavior must be visible. Machine instances remain stateful, but cores need not own application configuration files, device paths or credentials. Offline/standalone play remains useful without synchronization.

For host products, native-compiled emulation and a platform-native UI are separate choices. Electron, Qt or platform toolkits are candidates rather than selected dependencies. Evaluate UI maintenance alongside actual input, focus, suspend/resume, native API access, presentation, memory, latency and power costs. Browser execution and a native core controlled by a web-based UI are different performance/embedding paths. Native macOS quality, accessible input and polished recovery remain product goals without placing a UI framework in the core contract.

## Dependencies and claims

Treat a conceptual architecture map separately from the dependency graph of an actual build. Shared platform libraries, operating-system frameworks, browser APIs, media parsers, and graphics backends are candidates to evaluate when a concrete integration needs them; none is selected by this context. Prefer narrow adapters and optional capabilities over making every core depend on host libraries or services.

Compatibility claims should name the core, host, target, build, and relevant capability profile. Code that compiles for WebAssembly is not by itself browser qualification; a portable state format is not automatically compatible across cores or versions; an in-process interface does not provide process isolation. Public documentation should explain tested behavior, known limits, and recovery paths in terms contributors and consumers can verify.
