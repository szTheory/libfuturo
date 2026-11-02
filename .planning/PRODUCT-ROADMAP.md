# libfuturo product direction

Updated 2026-11-02 after OpenGSD milestone v1.0 close, selection of the v1.1 outcome, and approval of its two-phase roadmap. [PROJECT.md](PROJECT.md) owns accepted product direction, [the archived v1.0 requirements](milestones/v1.0-REQUIREMENTS.md) record the completed requirement set, and [the archived v1.0 roadmap](milestones/v1.0-ROADMAP.md) records its four phases. The current canonical route passed 20/20 CTests and all 22 required rows on local macOS arm64, including Phase 02's iNES v1 implicit-CHR-RAM proof. CORE-03 is verified for the accepted finite exact-pin parser partition and load-preservation scope, not exhaustive parser safety. All four phase verifiers and the milestone audit passed. Hosted CI after Phase 1, hardware, and other-target qualification remain unclaimed; the hosted allowance is spent. OpenGSD milestones are planning metadata; software release `0.1.0` remains unpublished. This rolling view is not a second task tracker or a support claim.

## Delivered — initial native headless integration (OpenGSD v1.0)

**Outcome:** a developer uses public installed artifacts to run one real core through a native headless consumer, exchange logical input and described A/V, handle defined failures, preserve game-written saves across process restart and close correctly. The selected local macOS arm64 profile now has a passing relocated-consumer route; this does not qualify other profiles.

**Sequence:** Phases 1–4 delivered the synthetic route, a thin adapter for the pinned Nesturbator core, a generated-fixture save journey with two fresh restorers and controlled pre-rename failure recovery, and a relocated installed consumer with the complete canonical acceptance route. Selected trusted core libraries are linked into the host process. All four phases, 20 unique plans and 39 tasks are complete. All four phase verifiers pass for the accepted local profile; Phase 02’s five gap plans executed. OpenGSD milestone `v1.0` passed audit and is archived. The planned first software release is `0.1.0` and remains unpublished.

**Prerequisites:** Phase 3 supplied a generated MMC1 save fixture, explicit save identity/ownership rules, and a host commit failure control. The exact public nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3` passed the generated session and save/restart route on macOS 26.6.2 arm64. Phase 4 then verified that journey against relocated installed artifacts on the same profile. The previously approved hosted run exercised Phase 1; its allowance is spent.

**Remaining verification:** None within the approved v1 scope. Phase 02’s source map and current finite execution evidence resolve every concrete parser partition in the accepted exact-pin profile; the 307-case matrix and 21 allocation layouts do not establish exhaustive parser safety. All four phase reports and the milestone audit are current. The hosted profile remains unsupported and unrun; no new hosted allowance, hardware run, or other-target qualification is authorized here. The `0.1.0` software version is selected as the first release target, but no release artifacts or product tag have been created.

**Promotion/defer trigger:** v1.1 is selected for the second-core proof below. The software release remains separate: create product tag `v0.1.0` only with the actual software release. Preserve the spent hosted allowance and upstream safety stops. Broader compatibility, hardware accuracy, and other profiles require separately authorized evidence.

## Immediate — second-core contract proof (OpenGSD v1.1 selected)

**Outcome:** a separate installed consumer runs one exact-pinned, supported Muhtari profile through libfuturo, checking truthful frame/input/video/audio behavior and host-owned game-progress recovery across fresh processes. The active v1.1 commitment is approved in two phases; see [ROADMAP.md](ROADMAP.md).

**Boundary:** choose one NTSC digital-joystick configuration and a permitted battery-progress fixture. Describe indexed pixels and regional cadence accurately; do not label color indices as RGB or grayscale. Keep snapshots, other controller/region matrices, player UI, browser execution, stable ABI claims, and unrelated core changes out of this proof.

**Why this outcome wins now:** it tests cross-system transfer of the existing host contract while the C API remains experimental. A same-core Nesturbator refresh would test version migration, finer-time/state integration would require a larger contract challenge, and native/browser hosts test separate consumer layers. See the [retained v1.1 decision research](research/v1.1-options.md) and [Muhtari source review](../docs/research/upstream-2026-10-31/10-muhtari-integration.md).

**Authority/evidence limits:** use a pinned public dependency and libfuturo-owned verification. This selection does not authorize sibling edits or workflows, hosted runs, hardware, or a software release. Local macOS remains the only qualified profile.

## Near — actual play and pre-stability contract challenges

| Candidate outcome | Prerequisite / decisive unknown | Promotion trigger |
|---|---|---|
| Thin native playable reference host | Usable core seam; measured output/device integration and focus/lifecycle handling | Actual play, pacing, or physical input becomes the next acceptance outcome; keep SDL3 host-only and optional |
| Finer-time input or machine-state challenge | A named tool/adopter need or an approaching compatibility promise; exact public source and fixture | Resolve the relevant semantics before promising them; do not combine this into v1.1 |
| Nesturbator version requalification | A newer reproducible public source/package with a material behavior or API change | Test migration against the same NES profile; count it as version evidence, not cross-core generalization |
| Actual browser binding and lifecycle proof | A selected core/toolchain and a concrete browser consumer | Browser need or a shared stability promise; exercise loading, scheduling, A/V, storage, and recovery in a real browser |
| Independent consumer or independently authored core | Public reproducible SDK/conformance instructions | Owned-core conventions are no longer enough evidence for broader adoption claims |

These remain distinct outcomes. Promote one when the Muhtari result or adopter need makes that layer the next limit. A Wasm build alone does not qualify browser behavior.

## Mid — proposed repeatable adoption and compatibility

**Outcomes:** independently usable conformance and installed packages; separately qualified native/browser profiles; compatibility/deprecation policy grounded in actual integration costs; precise save/snapshot distinctions and migration where justified; evidence from an independent consumer or independently authored core.

**Prerequisites/unknowns:** contrasting implementations and consumers, real deployment/update requirements, maintainer capacity and exact distributed component rights/notices. Stable API, binary ABI, machine behavior and state formats are distinct commitments. Do not infer independent adoption from two maintainer-owned cores.

**Promotion trigger:** named adopters need predictable upgrades or independent distribution and the project can maintain the required executed profiles. Plugin loading, crash containment and optional libretro compatibility become separate scoped work only when that need exists.

## Long — ambitious, proposed and evidence-led

**Outcomes:** later console generations, additional timing/media/peripheral profiles, hardware graphics, constrained-device qualification, bounded developer observations, replay/speculative play and useful optional tools. Excellent turnkey native/browser experiences remain the destination, with Playstead one possible independent consumer.

**Prerequisites/unknowns:** each capability needs a named consumer, real core/profile, explicit ownership/time/effect semantics, meaningful tests and a maintenance owner. NES plus Atari 7800 does not qualify optical media, variable output, GPU synchronization or arbitrary later systems.

**Promotion trigger:** repeated integration evidence identifies a valuable gap and its prerequisites can be tested. Defer broad abstractions, unsupported capability claims and speculative services without reducing the destination to the first proof.

## Upkeep

Refresh this view at milestone selection/opening, audit/close, meaningful phase transitions and material new evidence. Move delivered outcomes out of immediate work only after verification; retain partial results and unrun profiles honestly. Record changed ordering and promotion/defer reasons in the relevant decision/state, without duplicating active phase tasks or assigning work to other repositories.
