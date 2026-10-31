# Adversarial review of upstream recommendations

Prepared 2026-10-31. This review challenges the combined recommendations in reports 00–06, rather than accepting them as scope or a specification. No code, runtime, performance, legal, or user research was performed here. The primary sources below clarify specific counterexamples; all proposed changes remain subject to the maintainer's scope choices.

## Ranked findings

### 1. Headless-first is useful evidence, but may postpone the value the project exists to deliver

**Severity: High if the first milestone is meant to demonstrate player value; otherwise low.** Reports 01/03 recommend a headless native consumer first; report 04 defers the playable host. This tests ownership and reproducible output, but can quietly displace the North Star of native/browser play with the easier-to-automate proof.

**Counterexample.** A scripted PPM/WAV fixture says nothing about input latency, audio starvation, focus-loss behavior, or save recovery. The reports acknowledge these limits; the risk is sequencing bias, not a false claim.

**Minimal correction.** Keep “contract proof” and “visible play proof” as live first-milestone alternatives until the user chooses which outcome matters. If headless wins, state that it proves the integration seam and explicitly leaves native play value for the next milestone; if native play is required, include a thin host journey rather than implying the harness is close enough. A headless consumer still belongs in CI in either case.

**Cheapest evidence / decision.** A short SDL3 spike can price a window, input, audio, focus/pause, and close path; the maintainer must choose which outcome counts as success. ([01, first-proof choices](01-product-and-milestone.md#first-proof-choices), [04, native playable host](04-presentation-and-browser.md#native-playable-host-ui-path-and-scope-boundary))

### 2. SameBoy→mGBA is a useful machine contrast, not broad evidence for console generality

**Severity: High before generalizing or freezing the contract.** GBA changes CPU, video, timing, and cartridge/save behavior, but remains a handheld cartridge system. SameBoy plus mGBA does not challenge optical media, console peripherals, variable output, GPU ownership, or later-generation host needs.

**Counterexample.** A contract could fit both and still need escape hatches for disc launch or GPU rendering. Passing a second handheld does not validate the North Star abstraction.

**Minimal correction.** Treat mGBA as a check against GB/GBA timing and save assumptions only. Before any cross-core compatibility claim, choose the next contrast by the unresolved contract risk—e.g. media topology, variable video, or accelerated rendering—and record exactly which dimensions have evidence. Do not require every such core in milestone one.

**Cheapest evidence / decision.** Map milestone promises to a core stressing the riskiest untested dimension. If broad generality is needed early, choose a non-handheld contrast; otherwise leave claims provisional. ([03, mGBA contrast](03-core-and-host-candidates.md#mgba-as-a-second-core-candidate))

### 3. “Atomicity absent” should not turn native restore into a weaker optional behavior

**Severity: High for progress and recovery.** Report 05 proposes per-core `restore_rejection_atomic`; report 02 says failed replacement preserves the prior instance “where feasible.” This can present restore as supported even when rejection may damage the live session.

**Counterexample.** An opaque legacy `unserialize()` may mutate state then return false. The libretro API returns a Boolean but promises no rejection atomicity ([serialization guidance](https://docs.libretro.com/development/cores/developing-cores/)); a wrapper cannot prove hidden state was restored.

**Minimal correction.** If the native API offers restore, make rejection atomic a normative native postcondition; implement it by preflight plus a transactional restore or a safe candidate/swap. If a core or legacy adapter cannot meet that rule, it does not offer restore through that surface: return unsupported before mutation. Keep capture as a separate possible capability. Define “unchanged” in terms of public observations/effects and document that tests sample those observables rather than inspect hidden state.

**Cheapest evidence.** A mutate-then-reject fixture checking public time, media, outputs, and effects catches false claims; run it against the candidate before exposing restore.

### 4. Guest-work bounds do not guarantee wall-clock responsiveness or cancellation

**Severity: High for browser responsiveness and latency claims.** Reports 01/02 treat bounded advancement as useful for cancellation/latency control. A guest-unit budget is deterministic, but that unit can take arbitrary wall time because of slow/blocking work or a stuck core; a synchronous call cannot preempt it. Browser work also requires returning control to the event loop ([Emscripten runtime environment](https://emscripten.org/docs/porting/emscripten-runtime-environment.html)).

**Minimal correction.** Specify a guest-work ceiling and truthful partial progress only. Do not promise a wall-clock ceiling, deadline, or hard cancellation from that value. Let hosts schedule bounded calls and measure responsiveness on named cores; if hard preemption or crash containment is a requirement, it needs an isolated worker/runtime and an explicit termination/recovery contract.

**Cheapest evidence / decision.** Time candidate advances and test browser responsiveness with the chosen chunk; this qualifies only that row. Ask whether hostile cores or hard responsiveness are in scope.

### 5. Buffer limits cannot make arbitrary C pointers or stale pointer handles safe

**Severity: High if claims imply arbitrary-pointer validation; otherwise an API-documentation issue.** Reports 00/02/06 call for length and lifetime checks, but “short/null buffer tests” do not show that native code can reject any invalid address. Dereferenced raw pointers must already be valid for the access; validity depends on access size, and dangling pointers are unsafe ([Rust `std::ptr`](https://doc.rust-lang.org/std/ptr/index.html), [Rustonomicon FFI](https://doc.rust-lang.org/nomicon/ffi.html)).

**Minimal correction.** Separate hostile *bytes with a valid caller-owned buffer* from invalid addresses and use-after-free. Bound lengths and validate content, but document valid-pointer/lifetime/alignment preconditions for native callers. Use a registry-backed index/generation token if stale-handle detection matters; it avoids dereferencing stale memory, but is neither authorization nor a sandbox. If a caller itself is untrusted, move the boundary to IPC or a qualified sandbox rather than promising memory safety from a C ABI.

**Cheapest evidence.** Document each pointer precondition and test valid null/zero/short/oversized cases. Prototype IPC only if hostile callers/modules are in scope.

### 6. A software video path can be a first profile, but not a universal core admission rule

**Severity: Medium-high if “baseline” becomes project-wide.** Reports 04/01 favor CPU-readable frames as a portable reference route. This suits a handheld proof, but libretro's accelerated-core path instead requests a GL context and renders to a framebuffer; cores may require that path or fall back only under restrictions ([libretro OpenGL accelerated cores](https://docs.libretro.com/development/cores/opengl-cores/)).

**Minimal correction.** Name the first tested software-output profile and make it the simplest reference/conformance route, not a universal requirement for every future profile. Define accelerated output as a separately negotiated capability with explicit resource/device/lifetime rules; a GPU core with no acceptable software fallback may be unsupported on the software profile without being declared an invalid core. Do not promise universal CPU readback or fallback.

**Cheapest evidence / decision.** If 3D/GPU cores are near-term, inspect one candidate render API before freezing the software profile; priority is a product decision.

### 7. Exact input sampling and timestamped output can overstate what an adapter can observe

**Severity: Medium.** Reports 04/05 ask to preserve sampled input and associate output with guest boundaries. A core may poll through callbacks, sample repeatedly, or consume inputs at times invisible to an adapter. Libretro permits callbacks during `retro_run()` and requires at least one input poll, but defines no universal per-sample guest timestamp ([core development](https://docs.libretro.com/development/cores/developing-cores/)). Mandatory detailed traces could add overhead or fabricate precision.

**Minimal correction.** Specify the logical input state/event delivered at each public boundary and the core's declared sampling semantics. Make sampled-input tracing optional when a core can report it exactly; otherwise mark it unavailable or coarsely observed. Associate output with ordered advances or an exact produced interval only when the core exposes that precision; never invent timestamps.

**Cheapest evidence.** Instrument the selected adapter to learn what it can observe without changing execution; make traces opt-in and bounded.

### 8. The identity, version, and observation taxonomy can become its own product

**Severity: Medium for delivery risk; low if deferred.** Reports 00/02/05 distinguish many version/identity axes and observation layers. These are useful when the operation exists; defining all fields, registries, and negotiation before snapshots, recordings, binary distribution, or a tool can consume the first integration's budget.

**Counterexample.** The project could build a version inventory and observation taxonomy without a caller, while visible play remains unproven.

**Minimal correction.** For each milestone, retain only identity fields that drive a concrete compatibility or diagnostic decision: e.g. content/profile/state-format for restore, build/options/input sequence for a replay that is actually supported, package version for a published artifact. Defer generic schema negotiation, profile registries, AI provenance machinery, and per-axis release policy until a consumer needs them. Apply a “field → caller branch or check” test before adding identity metadata.

**Cheapest evidence.** For each field, identify the caller branch or check it drives; defer the rest in research.

### 9. Attribution and dependency policy need operational ownership, not only a license label

**Severity: Medium before distribution.** Reports 00/03/06 warn that Apache-2.0 intent does not relicense upstream code. A generated fixture/boot image still needs exact source, output, tool, and dependency provenance; Apache's redistribution conditions require applicable notices ([Apache-2.0 §4](https://www.apache.org/licenses/LICENSE-2.0#redistribution)). A copied helper is also a private fork: provenance without an upstream-update owner may be less safe than a maintained dependency. SameBoy's pinned root license and mGBA's pinned MPL text are evidence for those candidates only, not for every generated file or linked dependency ([SameBoy](https://github.com/LIJI32/SameBoy/blob/98da08c/LICENSE), [mGBA](https://github.com/mgba-emu/mgba/blob/0.10.5/LICENSE)).

**Minimal correction.** Before shipping (not before a source-level feasibility spike), record per included/test component its exact revision, license/notice, patches, generated artifacts, and responsible update owner. Keep upstream firmware outside the package unless inclusion rights are checked. Copy only tiny non-specialist helpers when one person accepts update ownership; use maintained parsers/crypto/media libraries instead of hand-maintaining complex algorithms. This is not legal clearance.

**Cheapest evidence.** Inspect exact build outputs and license trees, including fixture tools and generated boot images, then do distribution-specific review before release. This is not legal clearance.

## Deliberate non-issues and limits

- **Core-internal callback capture is compatible with “no host re-entry.”** Report 02's prohibition should be phrased as no callback into the public application/host API during advancement. A libretro adapter necessarily receives callbacks inside `retro_run()`; it can bind private synchronous sinks that copy bounded audio/video and capture polled input without calling application code. Libretro's documented callback model makes a blanket ban on every callback impossible for that adapter ([libretro core development](https://docs.libretro.com/development/cores/developing-cores/)).
- **Atomic restore and an omitted legacy operation are compatible.** A legacy core may lack the native guarantee; that is a reason to omit restore on the bridge, not to weaken the native operation. Capture may still be exposed separately.
- **Native core trust is a real boundary, not a missing validation trick.** Report 06 is right that malformed content and a malicious native module are different threats. In-process code has the host process's authority; a length check does not contain it. If arbitrary downloadable native cores are launch scope, the answer is a sandbox/worker prototype or a runtime with controlled imports and resources.
- **No source review proves timing, performance, accuracy, or audience value.** The report set is research for GSD discussion, not a product decision, an executed prototype, or legal advice. Avoid spending another broad research round on these same architectural analogies; resolve the high-value user choice, then test the smallest selected vertical slice.

## Priority changes before initialization decisions

First resolve the headless-versus-playable outcome. Then label SameBoy→mGBA as a handheld contrast only, make native restore atomic or absent, and distinguish guest-work budgets from responsiveness guarantees. Scope software output, traces, and identity fields to the selected profile and implemented operations.

The maintainer still needs to choose the first user outcome, whether GPU-oriented or non-handheld coverage is an early requirement, whether untrusted native cores are in scope, and what license combinations are acceptable for distribution. The cheapest prototypes are a thin playable host when player value is the goal, a candidate-core render probe when GPU is near-term, and a bounded guest-step/browser-turn probe when responsiveness matters. No other evidence is needed before the first real integration exposes its concrete contract gaps.
