# libfuturo product direction

Updated 2026-10-31 after Phase 2 planning. [PROJECT.md](PROJECT.md) owns accepted product direction, [REQUIREMENTS.md](REQUIREMENTS.md) contains the approved v1 requirements and [ROADMAP.md](ROADMAP.md) owns the approved four-phase vertical-slice commitments. Phase 1 is complete: the synthetic source-tree session and bounded pinned-core lifecycle probe passed, and the approved single public macOS arm64 run succeeded. Phase 2 now has three reviewed execution waves; its real session, generated fixture, and failure behavior have not yet run. This rolling view is not a second task tracker or a support claim.

## Immediate — approved initial milestone

**Outcome:** a developer uses public installed artifacts to run one real core through a native headless consumer, exchange logical input and described A/V, handle defined failures, preserve game-written saves across process restart and close correctly.

**Sequence:** develop the contract/SDK/host/conformance against a small synthetic core; start a thin nesturbator adapter early; retain the actual real-core consumer proof as the completion gate. Use selected trusted core libraries linked into the host process. Synthetic-only success cannot close the milestone.

**Prerequisites:** a lawful generated save-capable fixture, explicit ownership/time/error rules, a real-core session and a tested installed-consumer route. The exact public nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3` built as a static library and passed create/destroy on macOS 26.6.2 arm64 and in the one approved public hosted run; this does not prove adapter gameplay, saves or installed-consumer behavior.

**Decisive unknowns:** the first real adapter session and its provisional RGB24 literal oracle, generated save identity/import/write behavior, installed-consumer portability, and the cost of the selected verification path. The source pin and lifecycle prerequisite are resolved for the named local profile only; broader runtime qualification remains open. Phase 2's generated fixture and allocator/JAM failure cases still need agent-run local evidence; the hosted-run allowance remains spent.

**Promotion/defer trigger:** approved REQUIREMENTS.md and ROADMAP.md define scope and phase commitments. Phase 1 is closed with boundary/failure coverage, the public source-only package, and one successful manual CI run; the next decisive evidence is a real-core session in Phase 2. A material core blocker may promote muhtari or the researched SameBoy fallback through an explicit revision preserving the real-core/progress outcome. Preserve existing upstream stops and the spent one-run authorization.

## Near — proposed comparisons and actual play

| Candidate outcome | Prerequisite / decisive unknown | Promotion trigger |
|---|---|---|
| Muhtari exercises the same native host/conformance route | First path useful; public pin and owned battery fixture; no fabricated snapshot support | Atari save/device/rate variation is the next limiting contract risk |
| Thin native playable reference host | Usable core seam; measured output/device integration and focus/lifecycle handling | Actual play/pacing/input becomes the next acceptance outcome; consider SDL3 host-only |
| Actual browser binding and lifecycle proof | A selected core/toolchain; honest JS/Wasm memory, scheduling, A/V and storage mapping | Browser adopter need or a shared stability promise approaches; do not substitute compile-only evidence |
| Independent consumer or independently authored core | Public reproducible SDK/conformance instructions | Shared authors/owned-core conventions are no longer enough evidence for broader adoption claims |

Choose the order from the first proof's results and real adopter need. None of these candidates is a hidden first-milestone completion dependency.

## Mid — proposed repeatable adoption and compatibility

**Outcomes:** independently usable conformance and installed packages; separately qualified native/browser profiles; compatibility/deprecation policy grounded in actual integration costs; precise save/snapshot distinctions and migration where justified.

**Prerequisites/unknowns:** contrasting implementations and consumers, real deployment/update requirements, maintainer capacity and exact distributed component rights/notices. Stable API, binary ABI, machine behavior and state formats are distinct commitments.

**Promotion trigger:** named adopters need predictable upgrades or independent distribution and the project can maintain the required executed profiles. Plugin loading, crash containment and optional libretro compatibility become separate scoped work only when that need exists.

## Long — ambitious, proposed and evidence-led

**Outcomes:** later console generations, additional timing/media/peripheral profiles, hardware graphics, constrained-device qualification, bounded developer observations, replay/speculative play and useful optional tools. Excellent turnkey native/browser experiences remain the destination, with Playstead one possible independent consumer.

**Prerequisites/unknowns:** each capability needs a named consumer, real core/profile, explicit ownership/time/effect semantics, meaningful tests and a maintenance owner. NES plus Atari 7800 does not qualify optical media, variable output, GPU synchronization or arbitrary later systems.

**Promotion trigger:** repeated integration evidence identifies a valuable gap and its prerequisites can be tested. Defer broad abstractions, unsupported capability claims and speculative services without reducing the destination to the first proof.

## Upkeep

Refresh this view at milestone selection/opening, audit/close, meaningful phase transitions and material new evidence. Move delivered outcomes out of immediate work only after verification; retain partial results and unrun profiles honestly. Record changed ordering and promotion/defer reasons in the relevant decision/state, without duplicating active phase tasks or assigning work to other repositories.
