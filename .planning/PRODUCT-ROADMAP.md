# libfuturo product direction

Updated 2026-11-01 after OpenGSD milestone v1.0 close. [PROJECT.md](PROJECT.md) owns accepted product direction, [the archived v1.0 requirements](milestones/v1.0-REQUIREMENTS.md) record the completed requirement set, and [the archived v1.0 roadmap](milestones/v1.0-ROADMAP.md) records its four phases. The current canonical route passed 20/20 CTests and all 22 required rows on local macOS arm64, including Phase 02's iNES v1 implicit-CHR-RAM proof. CORE-03 is verified for the accepted finite exact-pin parser partition and load-preservation scope, not exhaustive parser safety. All four phase verifiers and the milestone audit passed. Hosted CI after Phase 1, hardware, and other-target qualification remain unclaimed; the hosted allowance is spent. OpenGSD milestone `v1.0` is internal planning metadata; `0.1.0` is the selected target for the first software release, which has not been published or tagged. This rolling view is not a second task tracker or a support claim.

## Delivered — initial native headless integration (OpenGSD v1.0)

**Outcome:** a developer uses public installed artifacts to run one real core through a native headless consumer, exchange logical input and described A/V, handle defined failures, preserve game-written saves across process restart and close correctly. The selected local macOS arm64 profile now has a passing relocated-consumer route; this does not qualify other profiles.

**Sequence:** Phases 1–4 delivered the synthetic route, a thin adapter for the pinned Nesturbulator core, a generated-fixture save journey with two fresh restorers and controlled pre-rename failure recovery, and a relocated installed consumer with the complete canonical acceptance route. Selected trusted core libraries are linked into the host process. All four phases, 20 unique plans and 39 tasks are complete. All four phase verifiers pass for the accepted local profile; Phase 02’s five gap plans executed. OpenGSD milestone `v1.0` passed audit and is archived. The planned first software release is `0.1.0` and remains unpublished.

**Prerequisites:** Phase 3 supplied a generated MMC1 save fixture, explicit save identity/ownership rules, and a host commit failure control. The exact public nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3` passed the generated session and save/restart route on macOS 26.6.2 arm64. Phase 4 then verified that journey against relocated installed artifacts on the same profile. The previously approved hosted run exercised Phase 1; its allowance is spent.

**Remaining verification:** None within the approved v1 scope. Phase 02’s source map and current finite execution evidence resolve every concrete parser partition in the accepted exact-pin profile; the 307-case matrix and 21 allocation layouts do not establish exhaustive parser safety. All four phase reports and the milestone audit are current. The hosted profile remains unsupported and unrun; no new hosted allowance, hardware run, or other-target qualification is authorized here. The `0.1.0` software version is selected as the first release target, but no release artifacts or product tag have been created.

**Promotion/defer trigger:** The next milestone is not selected. Use `$gsd-new-milestone` to choose among these candidates and any adopter evidence, then define fresh requirements before committing scope. No fuzz campaign or requirement-scope revision is selected. Create product tag `v0.1.0` only with the actual software release. Preserve the spent hosted allowance and upstream safety stops. Broader compatibility, hardware accuracy, and other profiles require separately authorized evidence.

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
