# libfuturo: upstream recommendations for project initialization

Prepared 2026-10-31; updated after the maintainer accepted the headless milestone outcome, the owned-core sequence and selected trusted source/static integration. **Initial direction accepted; detailed requirements, configuration and roadmap still follow GSD's gates.** This document informs the paused `$gsd-new-project @START-HERE.md` conversation. It is not PROJECT.md, finalized requirements, an active milestone roadmap, an ABI specification or a qualification result. Nothing here authorizes implementation, publication, hardware runs, changes to other projects or a stable support promise.

## Recommended direction

Build an **experimental native core/host integration milestone**: a short normative specification, small C-compatible SDK surface, executable conformance, one real direct core adapter, and an installed headless consumer. After the maintainer's follow-up, prefer **nesturbator as the first real-core candidate**, with **muhtari as the leading second owned-core comparison** and SameBoy as a fallback/independently authored comparison. Start development/CI with a **synthetic conformance core**, then prove the real adapter through the same public consumer boundary. The accepted outcome includes one ordinary persistent-game-save journey across host restart. Keep snapshots optional until rejection behavior is demonstrated. Develop these deliverables together in one repository. See the [updated owned-core sequence](11-owned-core-sequence.md) for source evidence, limitations and coordination boundaries.

The deliverable should let a developer build a consumer using public installed files, load an owned generated cartridge, supply logical input, advance bounded guest work, consume described video/audio, handle an invalid/unsupported request, preserve progress through the scoped save route, and close. A consumer written in a separate build directory is evidence of packaging and usability; an independently authored consumer provides stronger adoption evidence when available. Do not make an unavailable outside participant a hidden completion dependency.

This direction follows the project's immediate job: a core and host integrate correctly from explicit, testable rules. It preserves excellent native and browser play as the destination. **Headless execution does not establish a playable experience.** If visible local play is the first acceptance outcome, choose a thin native device host as part of that milestone and keep the automated headless path underneath it. If browser use is the first acceptance outcome, browser loading, scheduling, real A/V, storage and lifecycle become current scope rather than a future promise.

## What the research actually established

Source inspection supports a plausible direct-core route. SameBoy documents a library target, a C instance API and open-source boot ROM sources; the current release source and wiki disagree about one frame helper's return units. The candidate report identifies the pinned declarations and the build/fixture dependencies rather than trusting the wiki. These findings justify a small feasibility experiment, not an implementation or quality claim. [SameBoy API reference](https://github.com/LIJI32/SameBoy/wiki/), [candidate source and build analysis](03-core-and-host-candidates.md).

The follow-on source audit found two material core details. SameBoy's normal build can perform host pacing; the proof should explicitly build with `DISABLE_TIMEKEEPING=1`. Its state decoder can modify live memory before failure, so native restore also needs staging or must remain unsupported. mGBA's library-only build retains bundled inih and LGPL-licensed blip-buf; MPL-2.0 is not its whole component inventory. These are source observations, not executed failures or legal conclusions. [Source/feasibility audit and pinned references](08-source-and-feasibility-audit.md).

The strongest ecosystem lesson is to make lifecycle, ownership, time, thread and extension obligations explicit. CLAP is a useful adjacent example: its declarations document state/thread preconditions, processing-pointer lifetime and extension ownership. It is an analogy for precise contracts, not a model for running emulation in the audio callback. [CLAP interface](https://github.com/free-audio/clap/blob/main/include/clap/plugin.h), [contract research](02-contract-and-runtime.md).

Browser and native lifetimes differ in ways that a C header cannot settle. For the usual non-shared Wasm memory buffer, growth detaches the previous buffer and invalidates its views. That requires a binding policy and an actual browser check before a shared stability promise. [Memory growth behavior](https://developer.mozilla.org/en-US/docs/WebAssembly/Reference/JavaScript_interface/Memory/grow), [presentation/browser research](04-presentation-and-browser.md).

Opaque snapshot APIs do not automatically supply failure atomicity. Libretro documents Boolean serialization/restore outcomes without a general guarantee that failed restoration leaves the live machine unchanged. A stronger native contract must earn that guarantee or omit the operation for an implementation that cannot honor it. [Libretro serialization contract](https://docs.libretro.com/development/cores/developing-cores/), [progress research](05-progress-replay-and-tools.md).

## Decision register

Each row gives a proposed default, its meaningful alternative/cost and the point at which to settle it. “Proof” means evidence to obtain in GSD planning/execution after scope selection; it does not add a new research approval gate. Avoid deciding every function signature, package or future platform during initialization.

### Product, adoption and delivery

| Decision | Proposed default and reason | Alternative / change trigger | Settle |
|---|---|---|---|
| Primary first user | Core/host integrator completing a real SDK session | Player-first demonstration makes physical input and A/V part of acceptance | Now |
| First outcome | Installed native headless integration with observable outputs/errors and one save journey | Thin playable native host costs device/pacing/lifecycle work; browser adds a separate runtime | Now |
| Deliverables | Spec + small SDK + conformance + direct adapter + focused consumer together | Split only for actual independent ownership/release cadence | Now |
| First real core | Nesturbator candidate via its existing public C library; synthetic conformance core enables earlier development | Muhtari or SameBoy if the selected public pin/build/fixture cannot support the proof; synthetic-only cannot close the milestone | Recommended after owner follow-up, conditional on proof |
| First platform | Local macOS arm64 headless consumer; add Linux headless CI only as a separately scoped executed row | Windows, devices and browser each need named execution evidence | Now |
| Useful completion | Public installed files and declared dependencies suffice; complete supported session; errors and cleanup tested | Outside adopter feedback is stronger but should be an explicit availability dependency | Now |
| First progress promise | One guest-save round-trip across process restart, with prior bytes preserved on a failed host write | Execution-only would narrow the accepted result and requires a scope change | Accepted outcome |
| Stability | Experimental contract with migration notes; no stable binary plugin ABI | Independent replaceable core binaries may make ABI/loading current scope | Now |
| First contrasting core | Muhtari/Atari 7800 is the leading later owned-core candidate, selected for save/device/rate variation | Independently authored cores or other systems may better test ownership, discs, variable output or GPU needs | Before broad commitments |
| Intended consumers | Independent use first; Playstead is an intended adopter | A selected integration milestone may use a named consumer with explicit cross-repository authority | Now |
| Legacy integration | Native route first; dual adapters and loading unmodified libretro cores are separate future choices | Immediate legacy access makes a host-side loader a real deliverable | Now |
| Publication | Prepare reproducible local/source artifacts; no external publication implied | Public source/binary releases require actual workflow authority and exact artifact/rights review | Later |

The strongest argument against headless-first is that it can avoid exactly the clocks, focus, latency and recovery problems players experience. The remedy is to describe its evidence narrowly and promote a thin playable host promptly when the contract seam is useful. Building a complete frontend, library manager or account system does not follow from needing one playable window.

### Core contract and runtime

| Decision | Proposed default and reason | Alternative / change trigger | Settle |
|---|---|---|---|
| Public binding | Small C-compatible surface; keep machine semantics independent of binding | Language-native wrappers may improve ergonomics without becoming the normative contract | Now |
| Implementation language | Use C for thin glue around the selected owned C core; preserve its machine implementation | Rust/C++/Zig justified by a concrete safety/build/ownership benefit; no rewrite for novelty | Proof |
| Build route | Native SDK install/export tooling; preserve the upstream core's supported build | A small orchestration script may bridge Make/CMake; avoid a custom package manager | Proof |
| Initial loading | Selected trusted core linked in-process, initially static on the named native row | Independent core deployment requires loader/ABI work; hostile-core containment requires isolation | Accepted |
| Instance model | Explicit owned instance; one active public call per instance | Interleaving and actual concurrency are separate guarantees; test each before advertising | Now + proof |
| Callbacks | No public host reentry during advancement in the baseline | Private synchronous adapter callbacks may capture bounded A/V/events without exposing reentry or external effects | Now + proof |
| Guest time | Declared profile-native units, actual progress and stop reason | Frame helpers are conveniences; universal cycle precision would burden or misrepresent cores | Now + proof |
| Execution bound | Finite request with explicit atomic-core-quantum/overshoot rule | Exact stop points need core support; guest-work bounds do not guarantee wall time or preemption | Proof |
| Cancellation | Stop between bounded calls/declared safe points | Asynchronous interruption, worker termination and crash recovery need a stronger architecture | Proof |
| Input | Logical controls with defined ordering and sample semantics | Timestamped events/finer sampling only where supported; no mandatory trace of every poll | Now + proof |
| Buffer model | Explicit lengths/capacities/format/ownership/invalidation; bounded host-owned storage where practical | Borrowed output may reduce copies; retain only within its declared lifetime | Proof |
| Errors | Distinguish invalid, unsupported, over-limit, exhausted, cancelled and internal failure with operation postconditions | Do not demand transactionality for every operation; advance can report partial work | Now + proof |
| Capabilities | Typed facts and numeric limits; distinguish core/build, loaded profile and host availability | Extension growth follows repeated real needs, not arbitrary key/value escape hatches | Now + proof |
| Configuration/media | Host supplies validated machine settings and authorized media/firmware; explicit identities | Hot settings/media replacement needs its own live/reset/reopen and failure rules | Now + proof |
| Versioning | Distinguish package/API/ABI/behavior/state/media/recording compatibility dimensions | This need not create separate version counters or packages before those formats exist | Now; encoding later |

A native C interface must state caller memory preconditions. Null/length checks cannot certify arbitrary non-null, freed or concurrently mutated memory. Invalid semantic requests with valid memory and handles can have defined errors; arbitrary memory corruption remains outside an in-process API guarantee. FFI wrappers must also contain exceptions/panics as their chosen ABI requires. [Rust FFI safety discussion](https://doc.rust-lang.org/nomicon/ffi.html), [assurance research](06-assurance-and-dependencies.md).

### Video, audio, devices and browser

| Decision | Proposed default and reason | Alternative / change trigger | Settle |
|---|---|---|---|
| Initial graphics | CPU-readable software frames for the first profile | Future GPU-native profiles need explicit backend resource/sync/device-loss contracts; no universal readback mandate | Now + proof |
| Video descriptors | Format, extent, stride, lifetime and relevant display geometry/color/field meaning | Do not invent a universal format set or force unknown metadata into false precision | Proof |
| Audio | Bounded produced blocks, explicit rate/channels/encoding/count/ordering | Don't require a constant sample count per frame or finer guest timestamps than the core supports | Now + proof |
| Device callback | Drain/convert queued audio, silence on underflow; keep advancement, storage and blocking work outside | A direct pull design needs measured platform-specific proof | Now + proof |
| Pacing | Host reconciles guest progress, display refresh and audio consumption | Queue watermarks/resampling choices need latency/jitter measurements; no invented universal FPS threshold | Proof |
| Physical input | Host mapping, focus/hotplug, neutralization, device assignment | Core receives logical input; higher-fidelity peripherals become explicit profiles | Now + proof |
| First playable host | SDL3 is a candidate host-only dependency | Bespoke OS backends require a named SDL gap; no UI framework selection yet | When play is scoped |
| Host accessibility | Accessible controls/status/focus and keyboard operation for a playable UI | Pixel/audio output alone does not make game content accessible | When play is scoped |
| Browser sequencing | Small actual binding smoke before shared stability; full browser consumer before support claims | First-milestone browser priority moves this work into current acceptance | Now; scope controls timing |
| Browser topology | Bounded non-threaded/worker experiment first; no mandatory shared-memory deployment | Use shared memory/threading when a measured need justifies isolation headers and embedding constraints | Browser proof |
| Browser lifecycle | Explicit audio unlock, hide/resume, held-input release, quota/write errors and recovery | Background continuity or broad controller/browser support requires separate qualification | Browser proof |
| UI and transports | Keep UI/device APIs out of core; native-with-web-UI is a separate embedding | Do not build Electron/React/Node/IPC layers without a named consuming workflow | Later |

Browser smoke is a **future evidence recommendation**, not silently added first-milestone scope. It should happen before native assumptions harden into a promise shared with browsers. Headless Wasm, actual browser execution and a browser player are different evidence levels. See the [presentation report](04-presentation-and-browser.md) for primary platform references and failure cases.

### Progress, snapshots and optional tools

| Decision | Proposed default and reason | Alternative / change trigger | Settle |
|---|---|---|---|
| Save vocabulary | Separate persistent game media, snapshots, host durable revisions/checkpoints and input recordings | One “save” operation hides custody and recovery differences | Now |
| First persistent path | Stable copied game-save bytes; host owns storage, completion and write failure | Do not put a generic database, cloud revision graph or sync service in the core SDK | Now + proof if scoped |
| Durable acknowledgment | A receipt/dirty-clear action corresponds to the exact bytes/generation written | Stale acknowledgments must not clear newer changes; implement the simplest mechanism required | Proof |
| Snapshot support | Optional operation with identity/bounds and rejection-preserves-live-state semantics | If native transaction or genuinely isolated candidate restore is unavailable, omit supported restore | Before offering restore |
| Legacy snapshot limit | Report native restore unsupported rather than weakening the native operation's rules | An unsafe restore experiment is not conformance to the safe native profile | Before bridge claims |
| Checkpoint policy | Preserve newer durable game saves; restoring older machine media creates a session branch/new explicit save | Silently overwriting committed progress needs an explicit product decision and recovery policy | Before user checkpoints |
| Replay/determinism | Name build/content/firmware/options/time/input/external-event scope | Button frames alone may omit RTC, seeds, peers, media changes and other nondeterminism | Before replay promise |
| Speculative features | Defer rewind/run-ahead/rollback until measured snapshot/replay/effect-control prerequisites exist | Replayed branches must not publish duplicate saves, rumble, achievements or network effects | Later |
| Observations | Optional bounded read-only machine facts at named consistency points | Game profiles interpret facts; AI hypotheses remain separate; no universal debugger/AI schema now | Named tool proof |
| State migration | Preserve original, explicitly version and validate migrated copies | No universal cross-core/build state-portability claim | Later |

**Reconciliation of the specialist reports:** some notes explored an optional “atomic restore” capability. The coherent native recommendation is stronger: if the standard native restore operation is offered, rejection must preserve the active machine and committed progress. An adapter unable to prove that behavior declines the operation; its limitation must not redefine the native contract. Preflight envelope checks alone do not establish what happens after a deep decoder failure. Candidate restore/swap also needs real instance/effect isolation; it is not a free wrapper trick. This remains an implementation feasibility gate, not an established core capability.

Keep storage proportional. The first native proof needs an honest tested write/reopen path and preservation on a controlled failed write; it does not need SQLite, distributed revisions, checkpoint retention or power-loss claims by default. A browser backend and native backend have different durability and eviction boundaries. See [progress and tools](05-progress-replay-and-tools.md).

### Trust, dependencies and sustainable assurance

| Decision | Proposed default and reason | Alternative / change trigger | Settle |
|---|---|---|---|
| Native trust | Selected core is trusted code; malformed content/state remain adversarial inputs | Arbitrary malicious modules/crash containment requires a sandboxed worker/runtime and narrower authority | Now |
| Limits | Bytes, dimensions, capacities, queues and work bounds are explicit for each profile | A cooperative bound is not a watchdog; hung cores require external containment to recover | Proof |
| Conformance | Tests the stated core and host obligations, including invalid/error/boundary paths | Conformance and native/adapter parity do not establish hardware accuracy | Now + proof |
| Real boundary | Installed, relocated, independently built consumer with actual selected-core outputs | Source-tree tests alone miss packaging and hidden include/dependency assumptions | Proof |
| Negative controls | Small intentional faults calibrate consequential assertions and required-check aggregation | No generic evidence platform or exhaustive mutation framework needed | Proof |
| Checks | One canonical local/CI route; distinct unsupported, unrun, skip, cancel and fail results | Wider matrices/fuzz campaigns follow distinct defects and actual support commitments | Proof |
| Sanitizers/fuzz | Targeted parsers/FFI/lifecycle instrumentation and bounded corpus runs | Passing instrumented paths is not general memory safety or accuracy | Proof |
| Diagnostics | Bounded operation/context/status, privacy-aware by default | Raw ROM/save bytes, arbitrary core logs, user paths and credentials stay out of tracked diagnostics | Proof |
| Tiny helpers | Copy only understandable small code with provenance, rights, tests and update owner | Crypto, complex parsers, OS/media stacks often merit maintained dependencies | When adding code |
| Dependency graph | Flat SDK; host libraries optional; build/test tools separated from shipped runtime | Zero dependencies is not the objective if it creates a poorly maintained private subsystem | Now + proof |
| Rights/notices | Planned Apache-2.0 for original work; upstream retains component-specific terms | Pin exact source/output inclusion before any license/distribution conclusion | Before adding/distributing code |
| Release | Exact validated artifacts, identities and notices; publication is separately authorized | Wider governance/provenance machinery follows actual release/adopter needs | Later |

## Challenges that change the practical recommendation

1. **SameBoy's clock API is not settled by its wiki.** Use release-pinned headers/source and confirm the linked artifact. A wrapper's budget must describe instruction-quantum overshoot and disable unwanted host pacing; it cannot promise an exact arbitrary guest tick or wall-time deadline from a frame helper.
2. **Private capture callbacks are compatible with a no-reentry baseline.** An adapter may use the core's internal output callbacks while exposing pull/batched output at the libfuturo boundary. Banning every callback would needlessly force a core rewrite.
3. **Safe snapshot restore is a real feasibility question.** Do not let optional legacy support dilute native recovery semantics. Decline restore if its defined guarantee cannot be met.
4. **Two handheld cores provide limited generalization.** mGBA/GBA can stress architecture, timing, DMA/audio and saves; it does not validate disc media, changing display modes, GPU synchronization or later-generation console needs. Reopen the relevant rules when those profiles enter scope.
5. **Precision and traceability have cost.** Defined input sampling does not require tracing every hardware poll. Separate compatibility dimensions do not require a giant versioning framework. Save ownership does not require distributed storage semantics. Add machinery only when a real consumer needs it.

The separate [adversarial review](07-adversarial-review.md) and [source/feasibility audit](08-source-and-feasibility-audit.md) retain the counterexamples, qualifications and remaining evidence gaps. Neither is runtime validation.

## Small experiments that can actually change direction

These are candidates for downstream GSD plans, not implementation started during research.

1. **Core feasibility:** build/stage an exact publicly reproducible nesturbator library pin without invoking stopped upstream CI/campaigns; use an owned generated battery-backed cartridge and a clean installed consumer. Document frame units/overshoot, input sampling, native output conversion and save-span ownership. Muhtari is a source-reviewed alternative. If SameBoy becomes the fallback, retain its audited `DISABLE_TIMEKEEPING=1` and separate boot-fixture build requirements. A failed or costly build may change the first core choice.
2. **Boundary and progress:** exercise valid/invalid lifecycle, short buffers and bounded-output pressure; interleave two instances serially; save/reopen generated game media; inject a host write failure. This tests the proposed first useful result without physical-device claims.
3. **Snapshot feasibility, if offered:** corrupt/mismatch a state and induce a deep failure after mutation in an adversarial test implementation. Prove the live machine and committed media remain unchanged through the real adapter strategy; otherwise keep restore unsupported.
4. **Contrast and presentation:** use a selected second machine for an explicit semantic question and a thin native host for actual device clocks/input/focus. Order them according to which uncertainty is blocking adoption, rather than insisting on a fixed phase count.
5. **Browser before shared stability:** actual JS/Wasm loading, bounded turns and output/view lifetime first; then selected input, audio unlock, A/V pacing, storage failure and page lifecycle for any browser support claim.

The local environment observation supports macOS arm64 as a practical first candidate: macOS and architecture were queried, Xcode clang was located, and CMake/Ninja version commands succeeded. These are tool-availability observations only. No emulator, fixture, SDK, native player, browser or package was built or run.

## Rolling direction without preempting GSD

- **Immediate candidate:** experimental real native integration with automated installed-consumer proof and scoped progress/error behavior.
- **Near candidates:** contrasting core and thin native play, chosen by the first proof's constraints; browser binding/lifecycle risk addressed before any shared stability promise.
- **Mid candidates:** independently adopted native/browser profiles, compatibility policy, packaging and repeatable conformance/qualification.
- **Long candidates:** later console generations, hardware graphics, specialized tools, safe speculative play and optional compatibility routes with named consumers and maintenance owners.

These are horizons, not accepted phases or calendar promises. After decisions, GSD should create PROJECT.md, requirements, active milestone roadmap and state; initialization should also establish the requested rolling PRODUCT-ROADMAP.md convention. Bring research back only where it resolves a material unknown. Do not copy this full decision register into every plan or make it a second task tracker.

## Interview order and stopping rule

The next conversation should decide the root outcome first, then only questions made relevant by that answer:

1. **Resolved:** integrator contract proof with one native progress journey; the maintainer accepted this outcome. Develop with a synthetic conformance core, while keeping real-core integration as a completion gate.
2. **Resolved:** selected trusted source/static integration for the first milestone. Independently installed native plugins and crash isolation are deferred; the shared-process consequence was explained before acceptance.
3. Prefer nesturbator's public C API for the first real proof and muhtari as a contrasting integration; use public pins and qualify broader rows only when executed. Follow actual feasibility evidence rather than choosing a permanent roster now.
4. Which progress operation is essential now: persistent game saves, machine snapshots, or both? Recommended: persistent saves first; snapshots only with the full rejection guarantee.
5. What concrete result would justify moving next to contrasting cores, native play or browser? Select from the first proof's gaps and intended adopter needs.

Routine implementation choices belong downstream. Ask the maintainer for preferences and authority, not source facts an agent can inspect. Use the installed grill-with-docs approach to resolve material decisions and record durable terms/tradeoffs when they crystallize, while preserving GSD's own gates and project authority.

Research stops when further sources repeat the same alternatives and remaining uncertainties require a maintainer priority or executable experiment. This package has reached that threshold for choosing a first direction; it has not established that any proposed design works. Exact APIs, budget thresholds, fixture behavior, adapter correctness, performance, licensing of built distributions and supported platform rows remain unproven.

## Reading guide and evidence scope

- [Specification/adoption/delivery](00-governance-and-delivery.md)
- [Product and milestone alternatives](01-product-and-milestone.md)
- [Contract, language and runtime](02-contract-and-runtime.md)
- [Core/host shortlist and source caveats](03-core-and-host-candidates.md)
- [Presentation, input and browser](04-presentation-and-browser.md)
- [Progress, snapshots, replay and tools](05-progress-replay-and-tools.md)
- [Security, verification and dependencies](06-assurance-and-dependencies.md)
- [Adversarial challenge](07-adversarial-review.md)
- [Primary-source feasibility audit](08-source-and-feasibility-audit.md)
- [Owned NES core feasibility](09-nesturbator-integration.md)
- [Owned Atari core feasibility](10-muhtari-integration.md)
- [Updated synthetic/real-core sequence and coordination](11-owned-core-sequence.md)

The work used distinct fresh-context GPT-6 Luna agents at extra-high reasoning effort, followed by challenge and source-audit passes. Relevant product, integrator, systems/FFI, rendering/audio, input/accessibility, browser, storage/replay/tooling, security, build/release, licensing and maintenance perspectives were considered. Primary public docs/specifications/source support the original factual claims. After the maintainer named owned cores, fresh read-only reviewers inspected only nesturbator and muhtari under their clean-room and workflow rules; their evidence is repo-relative in the linked reports. Those checkouts were not modified or executed. Conclusions about libfuturo remain recommendations except for explicitly recorded maintainer decisions. Source branches/latest documentation are mutable; selected implementation inputs must be pinned and rechecked when adopted. No implementation/runtime/conformance/accuracy/support claim follows from these notes.
