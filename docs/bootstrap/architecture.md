# libfuturo architecture context

**Purpose:** context for future project definition, not a specification, approved API, implementation plan, or evidence that capabilities already work. Owner choices, recommended defaults, and open decisions are labeled separately.

## Product direction and boundaries

**Owner choices:** `libfuturo` is an independent successor aspiration in the libretro category, not a fork. It is open source; Apache-2.0 is planned for new original code, not granted here or applied to third-party code. The destination is ambitious native and browser console play. Existing core designs can change; a small first integration is a learning step, not a scope ceiling.

An optional libretro bridge can help preserve reach and migrate cores incrementally. It must remain an adapter around the native contract: its narrower capabilities cannot dictate or weaken that contract. Supporting both adapters for one canonical emulator implementation is acceptable. Retirement of libretro compatibility is not decided.

**Recommended project shape:** develop a normative specification alongside a small SDK, executable conformance suite, and focused reference integrations. The spec owns rules; helpers reduce boilerplate; tests make rules observable; references demonstrate them against real implementations. Synthetic cores/hosts help test faults but cannot be the only proof. Contents and repository boundaries remain open.

The likely conceptual boundary is a native core/host contract. A C-compatible surface is a strong candidate for broad FFI reach, not a selected language mandate or proof of a stable plugin ABI. Keep a conceptual API usable by multiple languages and transports. Decide later whether separately built binary plugins are needed and what compatibility lifetime they would create.

```text
 Native host/player -----------+
                               +---- libfuturo core contract ---- emulator core
 Browser host/player -- WASM --+              |
                                              +---- observations / bounded outputs

 New host -- optional libretro loader -------------------- legacy core
 Existing libretro host -- libretro adapter -------------- canonical core
```

Plain text: native and browser hosts implement the same declared core semantics through platform-specific bindings; an optional libretro adapter is a separate compatibility route. The diagram does not select a host product, process model, language, or ABI.

Dual core exports and host-side loading of legacy cores are different routes. The former adapts one canonical machine implementation to two interfaces; the latter must advertise the guarantees that the existing legacy core can actually supply.

## Candidate semantic foundation

The first design pass should name the operations and guarantees before choosing function signatures or record layouts. A useful vocabulary to test with real cores includes:

- Identify a core, behavior revision, build, and its intrinsic versus profile-specific capabilities and limits.
- Create and destroy owned machine instances; define valid lifecycle transitions, initialization, teardown, and behavior after invalid calls.
- Admit media and firmware with declared identity, ownership, validation, resource bounds, and failure behavior. Distinguish cartridge-like content, firmware, named media slots, and multi-part media where relevant.
- Supply logical input at a declared guest-time boundary. Device discovery and physical-controller mapping belong in the host. Record what the core actually sampled, including phase or finer timing when supported.
- Advance bounded guest work and report actual progress, stop reason, and outputs available. Do not assume every core's natural unit is one frame or expose host wall time as guest time. Preserve finer timing for cores and tools that need it; don't fabricate precision for coarse cores.
- Exchange video and audio with explicit format, dimensions/channels, stride, produced quantity, ownership, and lifetime. Specify buffer limits and what happens on underflow, overflow, resize, or unsupported format.
- Expose persistent machine media separately from snapshots, user checkpoints, and input recordings. Report changed regions/generations; let the host own staged writes, durable commit, sync, conflict, and acknowledgment.
- Offer snapshots only with explicit compatibility identity, validation-before-apply behavior, and rejection semantics. Capture/restore is not automatically portable, deterministic, rewind-ready, or safe for rollback.
- Provide optional, bounded read-only observations with units, consistency point, support declaration, and loss/truncation reporting.

These are candidate domains, not a universal function list. Profiles should retain real system differences and report machine-readable capabilities and limits. A core claim does not prove a host/backend can use it.

## Semantics that deserve early precision

**Time and input.** Keep guest time, host elapsed time, and presentation/device time distinct. Describe whether input is sampled once per frame, at a tick, at an event, or at a core-defined point; specify ordering for reset/config/media events. For each advance request define a work bound, an output/deadline expectation where appropriate, and how a core reports stopping early or reaching the bound. Frame-only abstractions risk losing polling and lag information needed by replay, tools, and low-latency hosts; a universal cycle-level requirement would overburden simpler cores. The proof should include cores with contrasting timing models.

**Ownership, instances, and callbacks.** Opaque handles do not establish independent state or thread safety. A reasonable starting default is serialized calls per instance. Permit concurrent independent instances only when declared and tested. State who allocates, frees, retains, or borrows every buffer and for how long; avoid allocator ownership crossing runtimes. Avoid reentrant callbacks during machine advancement in the baseline. If callbacks or core-owned threads exist, specify thread affinity, cancellation/teardown, and whether callbacks may block. A module must not be unloaded while its work or borrowed data remains live.

**Audio and graphics.** Separate guest audio production from real-time device consumption. Recommended default: stepping emits into preallocated host-owned blocks or a bounded queue; the device callback drains samples and fills silence on underflow without advancing the emulator, allocating, blocking, or doing disk/network/UI work. Measure before making callback overhead claims. Preserve a software video route for reference and qualification; negotiate hardware paths as explicit extensions with resource ownership, thread affinity, synchronization, device-loss behavior, and a defined fallback. A generic GPU pointer is not a portable graphics contract.

**Progress, snapshots, and speculative work.** Durable game saves (battery RAM, cards, RTC, and similar media), continuation snapshots, named checkpoints, and input movies are different objects with different recovery promises. A dirty flag or successful serialization is not a durable host write or a synchronized revision. A commit should be staged, bounded, recoverable, and acknowledged by the layer that owns durability. Validate a snapshot fully before modifying a live session; on corruption or mismatch, leave the previous machine and committed progress unchanged. Explicitly identify core/build, content, firmware, machine options, state format, and guest-time boundary where they affect compatibility. RTC advancement, link/device peers, host time, randomness, and other nondeterministic inputs need an explicit policy or recorded events. Speculation, rewind, or AI experiments must not commit duplicate saves, RTC changes, achievements, rumble, analytics, or network effects.

**Errors, limits, and versions.** Specify maximum sizes/work/queues, integer overflow checks, cancellation points, and precise failure results. For each mutating operation say whether failure is atomic or can be partial, and how partial completion is surfaced. Keep interface/API version, binary ABI version, core behavior/build identity, media identity, snapshot format, input-recording format, and package version as separate axes. A fixed-width integer does not by itself fix ABI layout, calling convention, alignment, pointer width, or structure evolution. If a C ABI is selected, sized records/function tables and explicit ownership/error rules are candidates; do not publish invented signatures or promise compatibility before consumer evidence. [Microsoft's ABI guidance](https://learn.microsoft.com/en-us/cpp/build/x64-software-conventions?view=msvc-160) illustrates why width alone is insufficient.

**Observation and interpretation.** Keep machine facts (for example, a value observed in a named memory domain at a defined point) separate from versioned game-profile assertions (for example, “this field is the score in this game revision”) and AI hypotheses. Observations need scope, timebase, bounds, and dropped-event markers. A profile or hypothesis does not become machine truth merely because it is plausible. Keep capture/export optional and user-controlled; avoid mandatory tracing, allocation, or logging in hot loops and real-time callbacks.

## Native and browser qualification

Share contracts, core logic where practical, fixtures, and conformance cases between native and browser targets. Use platform-specific bindings where scheduling, graphics, storage, controllers, or lifecycle differ. WebAssembly gets services through embedder imports; it is not itself a browser API or a guarantee that imports are safe. Keep imports narrow. Shared-memory workers are not separate trust zones. [Browser storage can be evicted](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria), so serialization is not a durable commit.

The [WebAssembly Core Specification](https://www.w3.org/TR/wasm-core/) describes the module/embedder boundary. For any later threaded browser profile, pin the compiler/toolchain and test deployment requirements such as [Emscripten pthread isolation](https://emscripten.org/docs/porting/pthreads.html) on the actual target. Native and browser support matrices should be per core/profile/build and name the tested host/runtime; source portability, ABI compatibility, browser loadability, state portability, and bitwise determinism are separate claims.

Treat loaded media, snapshots and modules as separate trust surfaces. Before choosing in-process loading, document what malformed content, a faulty core and a malicious native module can do, which resources need limits, and where isolation is actually required. Process separation or a narrow Wasm import set may help, but neither follows automatically from the API's size. Keep secrets and user-data exports outside core diagnostics by default.

## Evidence expected before freezing a contract

Before broad cross-core commitments, use two real cores with contrasting needs and a headless consumer. Require an actual browser consumer before claiming browser support; if a frozen boundary is intended to serve both embeddings, validate that boundary in both before making the shared stability promise. This does not force browser qualification into the first milestone. Test invalid lifecycle calls, oversized/truncated inputs, overflow, mismatched identities, cancellation, partial host failures, instance interleaving, and restore rejection without mutation. Compare outputs only under pinned conditions. Measure equal work and target-specific callback latency, copies, state costs, and resource use before claiming performance or efficiency.

Useful public primary references include the [WebAssembly Core Specification](https://www.w3.org/TR/wasm-core/), [Emscripten pthread documentation](https://emscripten.org/docs/porting/pthreads.html), [Vulkan synchronization/threading rules](https://registry.khronos.org/vulkan/specs/latest/html/vkspec.html#fundamentals-threadingbehavior), and the [libretro core development serialization guidance](https://docs.libretro.com/development/cores/developing-cores/). They inform specific runtime/platform behavior; none selects libfuturo's contract or proves a proposed implementation.
