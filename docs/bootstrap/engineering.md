# Engineering principles for the project bootstrap

Proposed defaults for later review; real consumers and evidence must settle concrete architecture, contracts, platform support, and release commitments.

## Start with the shipped job

Keep the user or integrator outcome visible while planning implementation. Describe what a consumer can do, what failure they can recover from, and what observable behavior proves the path works. Preserve ambitious product goals while marking each as intended, implemented, tested, and supported separately. A public function, successful build, demo screen, or one known-good fixture does not establish broad compatibility.

Build the narrowest real path that can answer an important design question. Prefer a vertical slice through the actual boundary over a large internal abstraction validated only by mocks. When a contract spans a machine implementation, adapter, package, host, and user journey, assign each piece to its owner and verify each seam at the least expensive useful layer.

**Practice to carry forward:** a small public facade, one executable adopter example, and a consumer check make the integration path concrete while leaving product policy with the host. A stability inventory and deprecation notes make it clear which exported surfaces an adopter can rely on. **Failure to prevent:** splitting packages or services before there is another real consumer, or generating elaborate integration machinery before the seam is known, adds release and maintenance work without proving the boundary. Extract or automate when a second consumer, independent deployment need, or recurring error justifies it.

## Keep boundaries explicit and small

For any cross-language or host-facing interface, make lifetime, ownership, error behavior, concurrency, versioning, and capability limits visible in the contract. Avoid ambient clocks, filesystem access, global mutable state, hidden callbacks, and unbounded work where they undermine repeatability or host control. Prefer bounded operations with an explicit stop/result reason. Preserve system-specific timing and devices when normalizing them would erase useful behavior.

Use opaque instance ownership where it fits. If multiple instances, workers, or parallel consumers are a goal, first find and remove mutable process-wide state in the implementation and its dependencies. An opaque handle does not prove isolation. State thread and reentrancy rules plainly; do not promise concurrent safety without exercising it.

Keep optional capabilities discoverable and truthful. A capability report should describe the selected profile and relevant limits, including partial, unavailable, or untested behavior. A common baseline may simplify hosts, but uncommon devices, timing models, media types, and output modes should not be misrepresented as universal behavior. Add extensions when actual consumers need them and define their versioning and fallback.

Avoid freezing a broad universal ABI from header review alone. Prototype with materially different consumers when the chosen scope calls for it. A cartridge-style, fixed-output consumer and a media-heavy, variable-output consumer expose different assumptions; select representatives based on project scope, then record what the comparison can and cannot establish. A portable C ABI, a compatibility adapter, native integration, and browser bindings are possible choices whose value depends on real consumers. No language, build system, UI framework, or process architecture is prescribed here.

## Treat native, WebAssembly, and browser as separate boundaries

A successful WebAssembly build establishes that the configured source compiled for that target. Running under a command-line WebAssembly runtime adds evidence for that runtime. Neither establishes browser behavior. Browser qualification needs the promised browser environment and its actual loading, worker, memory, audio, storage, security, and lifecycle paths. Keep those claims separate in docs and release metadata.

When both native and WebAssembly paths are in scope, use the same lawful generated fixtures and canonical inputs where possible. Compare machine-relevant results at equivalent boundaries, with only documented presentation normalization. This can reveal route drift; it cannot independently prove the machine implementation is accurate. Use an independently maintained oracle, licensed reference vectors, or appropriately qualified hardware comparisons for accuracy claims.

Treat compatibility adapters as consumers of the core contract. They may preserve existing integrations while a new interface is developed, but adapter parity should not weaken the native semantics or silently turn one host’s limitations into universal rules.

## Make failure and cleanup part of the design

For each operation, specify which layer owns the failure, the information returned, whether observable state changes, and what recovery remains possible. Failed load, reset, state replacement, output-buffer preparation, or durable-write requests should have deliberate postconditions. Where practical, failed replacement preserves the prior usable state. Use distinct error classes or typed status sufficient for a host to choose a next action; avoid collapsing unsupported, invalid input, resource exhaustion, cancellation, and internal failure into an ambiguous success/failure bit.

Define teardown and resource ownership at the boundary. Close resources in a documented order, handle partial initialization, and make repeated cleanup behavior deliberate. Cleanup failures must remain diagnosable without hiding the original operation error. Structured diagnostics should identify the owning layer and operation, with bounded payloads and privacy-aware defaults. Optional tracing needs a clear off switch and a measurable overhead budget; instrumentation should not become a hidden hot-path cost.

Persistence has more than one meaning. Durable game data, host-managed files, rewind data, and machine continuation snapshots may have different owners and guarantees. Keep those contracts separate. If snapshots are supported, bind compatibility to the relevant core/state format and content/profile identity; validate before replacing a live instance. If speculative execution or comparison runs are introduced, isolate their state and suppress external effects so they cannot publish duplicate writes or user-visible actions.

## Keep dependencies proportionate

Prefer a small, understandable dependency surface for portable low-level code. A short, stable routine can be copied when its provenance, license, attribution, and maintenance owner are recorded and the copy is genuinely simpler over its expected lifetime. A dependency is justified when it provides meaningful correctness, security, portability, or maintenance value that outweighs transitive size, licensing, update, and platform costs. “No dependencies” is not an absolute goal; additions should be deliberate and reviewable.

Track shipped dependencies separately from candidate architecture. Maintain license and provenance information for code that is built or distributed, including required notices and the origin of copied material. Keep test-only tools and fixtures distinct from production artifacts. Do not include restricted content in ordinary tests or releases; generated fixtures should have clear source, purpose, and terms.

## Change public contracts deliberately

Keep API, behavior, state-format, package, and release identities distinct. A version number in one area does not automatically describe compatibility in another. For every public contract change, update the authoritative header/schema, generated or handwritten bindings, examples, compatibility notes, and focused contract tests together. Review the installed consumer path when packaging, exports, names, calling conventions, or ABI layout changes.

Keep docs near the real contract: define terms once, explain ownership and lifetime, document capability limits and failure behavior, and provide an example that compiles or runs through a consumer boundary. Avoid maintaining manually duplicated inventories when they can be generated from the authoritative contract. Review generated summaries for stale or overclaimed status. Documentation checks catch drift only when they inspect the source they claim to describe.

## Improve the engineering system from evidence

Expose one clear local command for the required fast checks and make CI invoke the same commands. Keep additional checks only when each catches a distinct failure class. Measure critical-path CI time, queue/setup time, cache state, retry and failure causes before changing tiers or caches. Optimize duplicate work without removing the assurance it provided.

**Practice to carry forward:** a required aggregate that is tested with representative pass, fail, skip, and cancel outcomes gives contributors one reproducible verdict; tiering checks by distinct fault class keeps routine feedback useful. **Failure to prevent:** stale build/database/cache state can make green checks test yesterday’s artifact or environment. Start boundary tests clean and key caches by the toolchain, lock data, build options, and other inputs that change their contents. Avoid broad automation that duplicates source records or makes a human acknowledge facts a command can establish.

Pin toolchains and workflow actions to reviewed immutable versions where the platform supports it. Scope CI permissions to the job’s need; untrusted contributions should not receive publishing authority or release secrets. Build and verify a specific artifact, then publish that exact artifact with source revision, inputs, checksums, dependency/license inventory, and provenance attached. Avoid rebuilding during publication in a way that disconnects the released bytes from the tested bytes.

Automation should remove repetitive human checking and make outcomes reproducible. It should not create an evidence ledger that is larger than the product problem, make ordinary work wait for manual acknowledgments, or assert that an unrun device/runtime was verified. Reserve human review for judgments automation cannot make, such as usability, feel, support scope, and intentional compatibility changes.
