# Product and first-milestone research

**Prepared:** 2026-10-31  
**Status:** Research input for project initialization, not an accepted milestone, API decision, implementation claim, or support promise. This workspace is a greenfield starter with no core, host, ABI, or qualification results. Facts below describe cited projects; recommendations and inferences are labeled as such.

## Finding

The most defensible first proof is **one real emulator core, a small native headless host/consumer, and an executable contract**, all exercising a lawful generated fixture through create/load, logical input, bounded execution, A/V output, and teardown. Keep the specification, compact SDK, conformance harness, adapter, and reference consumer together while their semantics change together. The consumer should be built and exercised as an installed/out-of-tree user would use it, not only through project-internal calls.

This makes the core/host interface useful enough to challenge with a real implementation without making the first milestone also a player application, browser deployment, console support matrix, or compatibility migration. It is a sequencing recommendation, not a smaller North Star: native player quality, browser play, contrasting cores, tools, and incremental compatibility remain candidate horizons. Do not call the interface stable or browser-ready from this proof.

## Users and value to prove

| User | Job to be done | First evidence that matters |
|---|---|---|
| Core author | Expose one canonical machine implementation to more than one host without depending on a particular frontend's UI, device APIs, files, or global configuration. | An adapter that follows a readable contract, reports what it cannot do, and passes executable core-side checks. |
| Independent host integrator | Load and configure a core, provide guest input, advance it, use output, handle errors, and close it without reverse-engineering implementation details. | A clean consumer builds against the SDK/artifact and completes the whole supported session path. |
| Tool builder | Inspect or reproduce machine behavior without writing a separate emulator-specific integration for every tool. | A small, stable set of bounded observations and reproducible inputs, added when a real tool workflow justifies them. |
| Maintainer/adopter | Know whether a core/profile/target is supported, reproduce a failure, and upgrade without guessing about behavior or compatibility. | Public examples, conformance results, named limits, and actionable failure/upgrade information. |
| Player, indirectly | Start, control, and continue a game with reliable controls, presentation, and recoverable progress. | A qualified player journey. A headless first proof does not establish this; a later native and browser host must. |

The near-term value proposition should be **a core and host can integrate from explicit, testable rules for ownership, time, capabilities, and failure behavior**. A new function table, language, C ABI, or low dependency count is not itself a user outcome. The direct users are core and host developers; a player product is a consumer of the contract rather than a required first deliverable. This tracks the upstream brief and keeps Playstead an intended consumer rather than a gate on independent adoption.

## Lessons from existing emulator/interface projects

### A shared interface can reduce porting work while still constraining semantics

Libretro describes a lightweight C API for generic audio, video, and input callbacks, with frontend-owned platform details. Its documented contract also makes concrete tradeoffs: cores are designed as single-instance; wrong call order is undefined; `retro_run()` advances one video frame; frontend-controlled fixed-rate A/V pacing is assumed. (See [Libretro core development](https://github.com/libretro/docs/blob/master/docs/development/cores/developing-cores.md) and the [RetroArch project README](https://github.com/libretro/RetroArch/blob/master/README.md).)

**Lesson:** portability comes from a coherent shared seam and ecosystem of consumers, not from a claim that every machine fits a universal frame loop. Reuse the adoption benefit while deciding deliberately whether libfuturo needs explicit instances, invalid-call results, actual progress, or finer timing. Frame-shaped stepping can be a convenience profile, but should not erase cores and tools that need sub-frame events. libretro's success is evidence that a common interface can have value; it is not evidence that every libretro limitation is a defect or that libfuturo is automatically superior.

### One machine implementation can serve different frontends when the boundary is owned

mGBA lists Qt and SDL frontends and cores available for RetroArch/Libretro and OpenEmu in its [project README](https://github.com/mgba-emu/mgba/blob/master/README.md). Its [`mCore` header](https://github.com/mgba-emu/mgba/blob/master/include/mgba/core/core.h) exposes a machine-facing abstraction for lifecycle, media loading, input, frame/loop/step execution, video, audio, state, saves, peripherals, and debugger/memory operations. That is a useful example of one emulator project supporting standalone hosts and adapters. The header also has compile-time conditional members, so matching declarations alone do not guarantee a stable binary layout; this is an inference from the public header, not a claim about a particular released ABI.

**Lesson:** keep the canonical machine separate from host policy and adapters, but do not confuse a source-level API with a durable plugin ABI. Prove one consumer contract first. Freeze binary loading rules only when independent deployment and update needs show that a host must load cores built separately.

### Tooling can be a first-class adopter, but feature parity needs a matrix

BizHawk describes EmuHawk as a multi-system frontend with unified rerecording, debugging, scripting, input mapping, and media tools; its [README](https://github.com/TASEmulators/BizHawk/blob/master/README.md) lists common host functions and many distinct in-house and ported cores. Its [TASVideos project page](https://tasvideos.org/BizHawk) explains the tool-assisted speedrun focus, while the [BizHawk FAQ](https://tasvideos.org/Bizhawk/FAQ) notes that core capabilities differ and that single-threaded operation can cost performance for rerecording. The README and platform documentation also qualify OS/core availability rather than implying every listed core has identical behavior.

**Lesson:** replay, stepping, inspection, and scripting can differentiate an integration contract for developers as well as players. But capabilities such as memory callbacks, register editing, link support, determinism, and performance are not universal just because a frontend exposes a common menu or API. Keep baseline obligations small and let profiles declare tested optional support.

### Broad system coverage and deep support are separate commitments

MAME calls itself a multi-purpose emulation framework whose primary purpose is preserving and documenting hardware; it explicitly says supported systems may not emulate perfectly and publishes health warnings/status. Its [introduction](https://docs.mamedev.org/initialsetup/mameintro.html) reports a very broad system set, while its [technical specifications](https://docs.mamedev.org/techspecs/) document internal device and bus models. MAME's user is not only a player; evidence and preservation documentation matter to its mission.

**Lesson:** breadth has value when each row has truthful qualification and a maintainer. A count of machines, imported cores, or successful boots is not a quality measure. libfuturo's first milestone should prove one complete, understandable profile deeply, then use a second materially different core to test whether the semantics generalize before broad promises.

### Standalone emulators are product references, not neutral contracts

mGBA offers different desktop frontends. Dolphin is a stand-alone GameCube/Wii emulator with a GUI and command-line/batch route; its [README](https://github.com/dolphin-emu/dolphin/blob/master/Readme.md) documents load, config, state, debugger, backend selection, and headless batch options. Such projects show the value of a coherent end-user host and automation surface, but they own both sides of their internal boundary.

**Lesson:** a focused player can prove a complete user journey, but it may hide interface problems behind shared implementation knowledge. Keep a consumer example outside the core's internals and test the installed artifact independently. A playable host is the next useful proof, not a reason to make the first contract milestone carry all UI, device, packaging, and library-management work.

## First-proof choices

| Option | What it proves | Cost and blind spots | Assessment |
|---|---|---|---|
| **Headless native consumer** | Core lifecycle and data ownership; input at a declared guest-time boundary; bounded work; software video/audio exchange; failure/limit handling; packaging and consumer usability. | Does not prove physical input mapping, window/display behavior, audio device pacing, player onboarding, or recovery UX. | **Recommended first proof.** Lowest-cost signal on the product's main seam, consistent with the upstream brief's real consumer requirement and its exclusion of a full player GUI. Make the headless harness consume real output; don't let it call private emulator internals. |
| **Thin native playable host** | Adds actual native input, presentation, audio, close/reopen and a visible session journey. | Mixes contract questions with toolkit/device behavior and expands the supported product surface before the API is known. It can become the proof if a genuine host user is available and the host layer stays very small. | Strong next proof. Choose it first only if end-user play is the milestone's principal acceptance outcome and host complexity is bounded. |
| **Native and browser together** | Challenges whether shared semantics work in both deployment models from the beginning. | Browser requires a cooperative event loop rather than a blocking native loop, separate browser bindings and lifecycle, and real browser storage/audio/presentation behavior. Emscripten documents the event-loop constraint ([runtime environment](https://emscripten.org/docs/porting/emscripten-runtime-environment.html)); browser storage is best-effort by default and can be quota-limited or evicted ([MDN storage guidance](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria)). A Wasm build alone does not test those obligations. | Defer. Start browser engineering when the shared contract has a real consumer and an owner can qualify the actual browser journey. If promising one frozen boundary for both, test the relevant browser boundary before calling it stable. |

### Recommended first milestone shape

1. Draft the smallest normative slice for a real core and native host: identity/capabilities, create/destroy, authorized media and configuration, logical input, bounded execution, software A/V, error/limit results, and teardown. State ownership, lifetimes, time units, and postconditions; don't speculate on every future function.
2. Adapt one existing, legally usable emulator core. Select it by accessible build/source and license, a tractable adapter boundary, a generated or otherwise licensed fixture, meaningful input/output, and a maintainer willing to support the profile. Do not choose solely for ease and then generalize its quirks.
3. Build a small headless host as a genuine SDK consumer. It should load the installed/project artifact as a downstream client would, supply an explicit input timeline, consume video/audio output, record relevant observations, and close normally. Include synthetic adversarial cases for invalid order, unsupported capabilities, limits, and rejected state-changing operations as the contract requires.
4. Name one tested native OS/toolchain/architecture row. Call every other row, including browser, unqualified. Avoid using raw commercial ROM/BIOS content; use a generated homebrew or synthetic lawful fixture and document any firmware prerequisite.
5. Before making cross-core rules stable, add a second core with materially different timing, media, output, device, or state needs. Record what it demonstrates and where it still cannot represent broader console systems.

The project can make the first host playable if an unusually low-cost, well-bounded host already exists, but should protect the contract proof: the host is evidence of the API, not the only place where its rules can be inspected or tested.

## Project and adoption boundaries

**Repository:** keep the specification, SDK, conformance suite, adapters, and focused reference consumers together initially. Their semantics will change together and a single PR can keep them aligned. Do not vendor a large emulator or copy source into the repository as a shortcut; use a declared dependency or a documented adapter integration after license and maintenance review. Split repositories when independent release cadence, ownership, permissions, or consumers create a concrete cost that outweighs cross-repository versioning and drift.

**Useful adoption:** the first milestone can establish usability when a clean consumer can build/link/load the delivered SDK or package, run a real core's complete supported session without private calls, get precise unsupported/error behavior, and pass an independently callable conformance route. Broader adoption requires an independent host or core author using the public contract and feeding back integration cost; one project-owned reference does not prove a market or ecosystem.

**Breadth and support:** state support as a named core × profile × host × target row. A milestone can reasonably support one real core on one native host path. Add platforms and core families only when a named user needs them and the project can build, test, document, and maintain each. “Builds on WebAssembly,” “supports 20 systems,” and “plays the fixture” are not interchangeable with browser qualification or reliable gameplay.

**Compatibility and differentiation:** present libfuturo as an independent project with a future-facing goal in the libretro category, not a libretro fork or a claim of superiority. Differentiate through owned, precise semantics and executable conformance, real installed-consumer proof, accurate capabilities, and strong recovery/tooling support. Do not make libretro migration a first-milestone gate. Keep an optional libretro bridge or dual export outside the native contract; migrate named integrations only after capability, quality, recovery, and maintenance criteria pass. The strongest case for compatibility work is lower adoption friction and preserving established cores/hosts; its costs are translation gaps, legacy constraints leaking into the new contract, and ongoing dual maintenance.

**Time and support cost:** no staffing or delivery budget is established in the starter pack, so avoid calendar estimates and support promises. Bound the first commitment by evidence: one selected core, one consumer, one native profile, one generated fixture, and only the contract slice needed for the journey. Reserve the next commitment for a contrasting core and a playable native host. Browser qualification adds a separate platform owner and test path. If that owner, runtime, or support budget is absent, defer browser qualification without describing browser play as rejected.

## Decision matrix: settle now versus learn later

| Decision | Decide for initialization / first milestone | Experiment or defer |
|---|---|---|
| First useful outcome | Choose headless native contract proof or a thin playable native proof; set observable acceptance. Recommend headless for an interface-first milestone. | Browser play, full desktop UI, multi-system breadth. |
| Core and host | Select an accessible real core, generated fixture, and one native consumer after checking license/build/practical integration. | Exact long-term core roster and a universal host architecture. |
| Artifact/repository | Keep spec, SDK, conformance, and first integration co-located; specify source versus artifact used by the consumer. | Multi-repository publishing and independently loadable third-party plugin model. |
| Public contract | Decide the semantic baseline needed for the proof and its error/capability reporting. | Stable ABI, version lifetime, dynamic plugin loading, cross-core state portability, universal determinism, and broad concurrency claims. |
| Support promise | Name exactly one tested row and explicitly leave the others unqualified. | Broad OS/device/browser matrix and performance claims. |
| Position/migration | State independence and differentiation in terms of contract outcomes; no automatic legacy retirement. | Compatibility conversion/bridge policy for each named core or host. |

**Cheapest decisive evidence:** time-box a small vertical spike around the candidate core and host. Build the public SDK as an installed consumer; feed one generated fixture and a known logical input sequence; assert bounded execution and output availability; force a documented invalid/unsupported/error case; verify clean teardown. The spike tests feasibility and reveals which contract concepts are missing, but it does not prove fidelity, performance, broad adoption, a playable experience, a stable ABI, or browser support.

**Strongest counterargument to headless-first:** the desired value is excellent play, and a headless loop may validate a software boundary while missing device pacing, controller usability, audio unlock, window lifecycle, and the recovery behaviors users actually notice. If the first milestone is expected to demonstrate player value to stakeholders, a thin native playable host may be the better proof. Resolve that by asking which first acceptance outcome matters more: an independently usable core/host contract or a user completing a visible local play journey. Do not quietly imply both from one headless demo.

## High-leverage initialization questions

1. For the first milestone, should the accepted outcome be an independently consumed **headless native core/host contract**, or a thin **native playable session**? Which observable result would make you say the milestone paid off?
2. Which candidate core and lawful generated/redistributable fixture can we realistically build and maintain from this checkout, and who can review its integration? Is an existing core more valuable than a deliberately simple first one?
3. Which native host OS/toolchain should the first support row name? Is the host a CLI harness, a minimal window/audio app, or an existing consumer integration?
4. What should qualify as “useful adoption” before calling the slice complete: an out-of-tree installed consumer and conformance run, a second project-authored adapter, or an independent adopter? The answer changes whether the milestone can be self-contained or needs an external participant.
5. Which commitment is specifically out of scope for milestone one: browser runtime qualification, stable binary plugin ABI, player UI, libretro bridging, or a second core? Keeping one explicit boundary prevents silent expansion.

## Source and uncertainty notes

Sources are primary project documentation/code or platform documentation and support only the descriptions attached above. The comparison is qualitative, not a ranking or empirical adoption study. Project README feature statements are not independent performance or accuracy measurements. No direct core build, host prototype, user interview, ABI experiment, browser run, legal review, market sizing, or maintainer-capacity estimate was performed. Exact core/host choice, staff time, commercial adoption, product naming clearance, and acceptance authority remain unknown and belong in initialization discussion.
