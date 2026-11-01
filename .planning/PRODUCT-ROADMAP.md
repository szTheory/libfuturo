# libfuturo product direction

Updated 2026-11-01 after the [initial milestone audit](v1-MILESTONE-AUDIT.md). [PROJECT.md](PROJECT.md) owns accepted product direction, [REQUIREMENTS.md](REQUIREMENTS.md) contains the approved v1 requirements and [ROADMAP.md](ROADMAP.md) owns the approved four-phase vertical-slice commitments. Phases 1–4 pass through the public consumer on local macOS arm64; the final canonical route passed 14/14 CTests and all 15 required result rows. Phase 4 verified the installed consumer and save/restart journey from relocated artifacts. CORE-03 remains pending for broad parser-input coverage, and the audit found all four phase verifier records stale. Phase 02 has since received a current verifier report with a CORE-03 gap. Phase 01 passed a supported refresh but is stale again after two shared documentation corrections; Phases 03–04 remain stale. The milestone remains open. This rolling view is not a second task tracker or a support claim.

## Immediate — approved initial milestone

**Outcome:** a developer uses public installed artifacts to run one real core through a native headless consumer, exchange logical input and described A/V, handle defined failures, preserve game-written saves across process restart and close correctly. The selected local macOS arm64 profile now has a passing relocated-consumer route; this does not qualify other profiles.

**Sequence:** Phases 1–4 delivered the synthetic route, a thin adapter for the pinned nesturbator core, a generated-fixture save journey with two fresh restorers and controlled pre-rename failure recovery, and a relocated installed consumer with the complete canonical acceptance route. Selected trusted core libraries are linked into the host process. All original four-phase tasks are complete; five new Phase 02 gap plans are unrun; Phase 02 acceptance remains pending; the audit supports 24/25 requirements with all expected integration paths wired. The initial milestone remains open for CORE-03 coverage and later refresh of affected Phase 01/03/04 verifier records.

**Prerequisites:** Phase 3 supplied a generated MMC1 save fixture, explicit save identity/ownership rules, and a host commit failure control. The exact public nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3` passed the generated session and save/restart route on macOS 26.6.2 arm64. Phase 4 then verified that journey against relocated installed artifacts on the same profile. The previously approved hosted run exercised Phase 1; its allowance is spent.

**Decisive unknowns:** CORE-03's broad parser-input coverage remains unverified. The [Phase 02 gap discussion](phases/02-real-core-session-and-defined-failures/02-CONTEXT.md) now defines a finite exact-pin partition corpus, meaningful battery-session preservation checks and calibrated load/state controls for planning; it does not revise the requirement down to existing named cases. The checked [finite matrix](phases/02-real-core-session-and-defined-failures/02-LOAD-MATRIX.md) now enumerates 307 static cases and 21 allocation layouts with fixed byte/frame/time bounds; runtime and isolated test-only parser instrumentation remain unestablished until execution. Save identity/import/export, fresh-process continuation, controlled prior-save recovery, and the relocated consumer have local evidence for the selected profile. Phase 02's verifier records the CORE-03 gap. Phase 01 was refreshed and its legacy validation reconciled, but the current README/seam fixes invalidate that snapshot; Phase 03/04 snapshots remain stale. Retained regression results do not update the old fingerprints. Hosted CI after Phase 1, hardware, and broader runtime qualification remain unrun, and the hosted-run allowance remains spent.

**Promotion/defer trigger:** approved REQUIREMENTS.md and ROADMAP.md define scope and phase commitments. Phases 1–4 delivered their original planned tasks with synthetic, selected-profile real-core, local save/restart, and relocated installed-consumer evidence; Phase 02 acceptance remains pending. The maintainer selected focused discussion and delegated following the bounded research recommendations. Five additional closure plans (02-04–02-08) have passed independent planning review and all requirement/decision coverage gates, retaining the three completed Phase 02 plans. The next maintainer action is `$gsd-execute-phase 02 --gaps-only` to implement and verify those new plans; see [planning checks](phases/02-real-core-session-and-defined-failures/02-GAP-PLAN-CHECK.md). Finish pending shared source/docs changes before refreshing affected Phase 01/03/04 records again, avoiding repeated checks for snapshots another accepted change will invalidate. Planning produced the finite matrix and five plans; no implementation or product test ran, and no new phase was selected or started. Resolve the gaps before a fresh audit and close. A material core blocker may promote muhtari or the researched SameBoy fallback only through an explicit revision preserving the real-core/progress outcome. Preserve existing upstream stops and the spent one-run authorization.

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
