# libfuturo

## What This Is

libfuturo is an independent open-source interface between console emulator cores and their hosts, intended for core authors, host integrators and tool builders. It develops a specification, a small C-compatible SDK, executable conformance and focused reference integrations together. Excellent native and browser play are the destination; the experimental contract now has native headless consumer evidence and one interactive macOS host through selected Nesturbator and Muhtari integrations.

## Core Value

A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Current State

The project has completed experimental headless, selected real-core, machine-state, browser, profile and interactive-host proofs across independent workstreams; these establish only their named routes and executed targets. Current local outcomes and pending gates are tracked in the [rolling product roadmap](PRODUCT-ROADMAP.md). Browser-host v2.2 is stopped after its single Firefox attempt; core-profiles v1.0 and machine-state v1.9 have local macOS evidence with Linux/exact-source hosted gates pending; GabbaBoy v1.0 is complete. The maintainer selected `macos-player` v1.0 to productize the existing single-profile Muhtari A78 host as a gated macOS app for personal dogfooding. This is one local reference app, not a general-purpose player or broad compatibility claim. The independent Nesturbator v1.3 gate remains blocked: as of 2026-11-12 19:38Z, v0.1.13 is published and its current candidate/resulting-main/release CI is green, but its profile remains `candidate-only`, the release-bound receipt is absent, and no LibFuturo relocated consumer has qualified that package. The local sibling checkout remains dirty on v0.1.12-era work and is not release evidence. The precise gate and upstream references are in the [Phase 9 audit](workstreams/nes-through-libfuturo/phases/09-released-package-gate-and-installed-consumer/09-EXTERNAL-GATE-AUDIT.md). A blocked route is not a project-wide stop. The project remains experimental. Software release 0.1.0 was published on 2026-12-10 as the first repo-wide release tag; GSD auto-tagging remains disabled and release tags are created manually at milestone close. Hosted LibFuturo CI is authorized when a recurring check merits it; exact source/ref/workflow binding is required before dispatch. Hardware and other platform targets remain unqualified.

## Current Milestone: v1.3 NES Through LibFuturo

**Goal:** Prove one released Nesturbator NTSC profile through a relocated installed LibFuturo consumer and LibFuturo-owned native host, using one licensed gameplay scenario and an independent oracle.

**Target features:**
- Require the exact package/profile/scenario receipt and the specified exact-candidate and resulting-main hosted CI results before pinning or qualifying the release.
- Run one licensed NES gameplay scenario through the public `lf_*` API and verify input, guest progress, output, and orderly cleanup independently of an upstream scenario runner.
- Bind evidence to released package/profile, fixture and license, installed package, consumer/host binaries, and run results; reject identity mismatches and missing or invalid evidence.
- Limit timing and format claims to the released profile metadata; use manually stepped gameplay if cadence is undeclared. Target one native platform, with macOS arm64 as the evidence-backed default subject to the released receipt.

The exact version-bound profile remains open until the hard entry gate is evidenced. This does not select Playstead integration, broader NES compatibility, other platforms, browser support, hardware qualification, sibling-repository work, hosted execution from this checkout, or software release activity.

<details>
<summary>Archived OpenGSD milestone v1.2 — Native Interactive Host</summary>

**Goal:** Give the maintainer an early local dogfood route through one native host consuming the installed libfuturo package and existing Muhtari NTSC profile on the selected macOS arm64 environment.

**Delivered:** A separate relocated macOS host accepts caller-supplied A78 content through `muhtari-ntsc-v1`; it presents indexed video, maps keyboard controls, follows the profile cadence, handles content errors and retry, and sends PCM through the macOS audio path. Automated evidence captures literal generated-diagnostic pixels and geometry from the production `LFHostView` and binds the result to relocated artifacts.

**Verification:** Both phase verifiers passed; 7/7 requirements, 30/30 CTests and 35/35 required results passed for the selected local macOS 26.6.2 arm64 route. See the [v1.2 roadmap archive](milestones/v1.2-ROADMAP.md), [requirements archive](milestones/v1.2-REQUIREMENTS.md), and [milestone audit](milestones/v1.2-MILESTONE-AUDIT.md).

**Known follow-ups:** At v1.2 close, the audit recorded that HOST-05 did not validate the full audio-format metadata tuple before interpreting samples, and that the outer relocated-host timeout was shorter than its nested smoke-test timeout. Later Quick work fixed both; Quick `261109-ela` added focused steady-advance refusal and cleanup evidence for the metadata guard. The Phase 7 and 8 UI reviews also recommended status and sizing polish; these remain advisory and do not broaden the accepted host claims.

**Scope limits:** The local host is not a general player or portability claim. A separate title try is optional and does not establish compatibility. This milestone does not select Playstead integration, machine-state APIs, finer-time/event input, browser support, another core/profile, hardware qualification, hosted execution or release work.

</details>

<details>
<summary>Archived OpenGSD milestone v1.1 — Muhtari Second-Core Contract Proof</summary>

**Goal:** A separate consumer runs one exact-pinned Muhtari profile through libfuturo and observes truthful frame, input, video/audio, and host-owned save/restart behavior, showing which parts of the experimental contract transfer to another system.

**Delivered:** One bounded NTSC digital-joystick profile, an independently verified public session through relocated installed artifacts, a public example, and a host-owned battery save/recovery journey across fresh processes. The canonical local route reports 29/29 CTests and 33/33 required results; both phase verifications and the milestone audit passed.

**Scope limits:** Snapshots, other regions and controller families, player UI, browser support, stable ABI claims, sibling edits/workflows, hosted runs, hardware, and other-platform qualification remain outside this milestone. The selected cores remain trusted in-process libraries; no crash isolation is claimed.

</details>

## Requirements

### Validated

- ✓ **SPEC-02, SDK-01, CORE-01, CORE-02, CORE-04–07, CONF-01** — Phase 1 public C consumer and synthetic session on local macOS arm64.
- ✓ **CORE-03, CORE-08, CONF-02, REAL-01** — Phase 2 finite parser-partition, allocation, real/synthetic failure, and exact-pin Nesturbator consumer evidence on local macOS arm64. CORE-03 is verified for the accepted finite selected-pin scope, not exhaustive parser safety.
- ✓ **SAVE-01–04, REAL-02** — Phase 3 stable save copy/import, two fresh-process restorers, controlled pre-rename failure recovery, and generated fixture provenance through the public consumer on local macOS arm64.
- ✓ **SPEC-01, CONF-03, CONS-01–02, AUTO-01–03** — Phase 4 normative baseline, calibrated conformance, relocated installed consumer, and fail-closed canonical verification on local macOS arm64.
- ✓ **CORE-09, REAL-03, CORE-10, CONS-03** — Phase 5's selected Muhtari session, truthful profile and A/V observations, refused-load behavior, and relocated installed consumer on local macOS arm64.
- ✓ **SAVE-05, SAVE-06, AUTO-04** — Phase 6's identity-checked battery copy/import, fresh-process save recovery, controlled pre-rename recovery, and fail-closed canonical verification on local macOS arm64.
- ✓ **HOST-01–HOST-07** — v1.2's relocated one-profile macOS host, bounded caller-content flow, production-view video evidence, keyboard input, guest cadence, native audio path and ordered shutdown; verified for the selected local macOS arm64 profile.

### Active

- The released Nesturbator package, version-bound NTSC profile, licensed scenario and required upstream CI results must be evidenced before any version-specific integration is pinned or qualified.
- A relocated installed consumer and LibFuturo-owned host run one licensed gameplay scenario through the released profile and verify input, progress, output and cleanup with an independent oracle.
- Evidence binds the package/profile receipt, fixture and license, installed package, binaries and run reports, and rejects mismatched identity, fixture/license, expected output, metadata/capacity, missing evidence or failed cleanup.
- Timing and format claims use only declared profile values; if cadence is absent, the route is manually stepped or pacing remains unresolved. Qualification is limited to one selected native target.

### Out of Scope

**Initial milestone deferrals:**

- Full product player GUI, Playstead integration, physical-device qualification and broad visible-play claims — v1.2 selects only a thin one-profile native reference host; it cannot establish product UX, hardware accuracy, broad game compatibility or other-platform behavior.
- Browser play qualification — remains a major product goal, with an actual browser binding and consumer required before a shared stability or browser-support promise.
- Independently installable native plugins, stable plugin ABI/loading and crash isolation — the accepted initial deployment links selected trusted core libraries into the host process.
- Mandatory machine snapshots — game-save persistence is required; continuation snapshots are separate and optional. If native restore is offered, rejection must preserve the active machine and committed progress; an incapable core/adapter must report restore unsupported before mutation.
- Rewind, run-ahead, rollback/netplay, portable cross-core/build states and stable input movies — need real snapshot, timing, determinism and external-effect evidence first.
- Mandatory libretro bridge or host-side legacy loader — different compatibility routes to select when a consumer needs them; neither may weaken the native contract.
- A second real-core integration as a hidden v1.0 completion dependency — v1.0 did not require Muhtari; v1.1 now scopes the second-core proof explicitly.
- Broad OS/device/core support and numerical performance promises — only executed named profiles can be qualified; no thresholds are invented from source inspection.

**Product exclusions:**

- PC-game/Proton compatibility runtime, storefront, account service, universal media database or monolithic player application — separate domains outside the console core/host contract.
- Host UI frameworks, physical device APIs, application configuration files, credentials and synchronization policy inside the core semantics — hosts and consuming products own those concerns.
- Mandatory tracing, universal debugger, game-specific interpretation or AI actions in the hot path — optional tool consumers must justify bounded capabilities separately.

## Context

### Starting point and research

The project began as a greenfield effort with authored upstream context and research. It now has an experimental C SDK, a synthetic conformance path, and thin adapters that have run the selected real cores through public consumers, including generated-fixture and Muhtari battery save/recovery with controlled host-write failures. [START-HERE.md](../START-HERE.md) and [the bootstrap brief](../docs/bootstrap/brief.md) describe the purpose and ambitious destination; [the research synthesis](../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md) retains source-backed alternatives and counterarguments. Explicit maintainer choices and current project-owned planning artifacts govern accepted execution scope.

The maintainer requested substantial fresh-context GPT-6 Luna research before scope questioning, including relevant stakeholder perspectives, primary sources, adversarial review and a stop at diminishing returns. That work is retained under [upstream research](../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md). Further research should target concrete unknowns that can change a decision; executable prototypes should settle runtime questions.

### First proof and core coordination

Phase 1 delivered the synthetic conformance core and public host path; Phase 2 added a thin nesturbator adapter and passed a generated real-core session with literal output and named failure checks; Phase 3 verified generated-fixture save/restart and controlled pre-rename recovery. The synthetic implementation supplies known patterns and controllable failures; it does not emulate NES hardware. Phase 4 separately established the relocated installed-consumer proof.

Read-only reviews found existing public C library/installed-package seams in [nesturbator](../docs/research/upstream-2026-10-31/09-nesturbator-integration.md) and [muhtari](../docs/research/upstream-2026-10-31/10-muhtari-integration.md). Nesturbator is the preferred first candidate because its source-level contract covers frame execution, caller-owned A/V, logical input, battery saves and snapshots. Its frame granularity, tick overshoot, palette conversion, battery-span imports and identity rules must be mapped honestly; no arbitrary-cycle/sub-frame promise is inferred.

Muhtari is selected for the v1.1 second-core comparison of Atari 7800 input, indexed output, regional cadence, and HSC/EEPROM persistence. The reviewed public API exposes persistent battery media but lacks machine snapshots. The selected profile is bounded; it does not claim support for every Atari device, region, or game. SameBoy remains a fallback or independently authored comparison, rather than an additional requirement.

The cores retain one canonical machine implementation and their existing libretro routes. The libfuturo-owned adapter uses the pinned nesturbator public C library without requiring an upstream libfuturo release. The exact pin `2338608ab184f040620a30d17756f5e06a42d4e3` ran through the public consumer on local macOS arm64. Phase 3 added a project-generated MMC1 battery fixture, two fresh-process restore checks, and recovery from a controlled pre-rename host write failure. Phase 4 verified the same journey from relocated installed artifacts on that profile. Other-target qualification is not established. Coordinate changes upstream only for a concrete unsupported requirement that cannot be adapted honestly.

The maintainer reports successful RetroArch use and substantial nesturbator gameplay through ES-DE on Steam Deck. This is user-reported evidence for that existing host route, not independently verified qualification of a libfuturo adapter.

### Runtime, support and adoption

Selected trusted cores initially run in-process, linked with the consumer. A faulty native core can crash or corrupt its host; a C API is not a sandbox. Malformed media and save inputs still need bounded validation and defined failure behavior. Independent plugin deployment or untrusted-core containment would change the current architecture and scope.

The executed Phase 1–8 profiles are local macOS 26.6.2 arm64; this establishes only the named local consumer paths. Hosted execution after Phase 1, Linux, Windows, Linux devices, Steam Deck and browsers remain unqualified until their corresponding consumer paths run.

The checkout contains about 26,500 lines across C, Objective-C and headers in the SDK, adapters, examples, native host and tests. The SDK remains C17 with CMake and CTest; the reference host uses Objective-C and Apple AppKit, QuartzCore and AVFAudio outside the SDK's mandatory runtime surface. The v1.2 audit passed requirements and integration checks while preserving the metadata, timeout and UI follow-ups described above. No evidence from this milestone qualifies a different platform, profile or core.

The first adopter is the developer integrating a core/host through public artifacts. A clean separate consumer proves a useful packaging boundary; independently authored adoption is a stronger later signal. Playstead is an intended consumer, not a service dependency or authority over this project's scope. Owned cores can accelerate negotiation, but shared authors/conventions are not independent evidence of generality. Contrasting media, timing, graphics and external consumers must challenge broad promises before they harden.

### Reference player and frontend boundary

The LibFuturo player is a small, profile-aware reference and dogfood host, not a separate app per console and not a required launcher layer. A supported desktop platform should have one player capable of opening the supported core/profile routes; add host-specific adapters at real seams instead of multiplying console-specific shells or building a speculative universal UI framework. Playstead and third-party launchers integrate through the public LibFuturo API directly. They may provide richer libraries, content custody, accounts, synchronization, save history, and visual customization without making those features part of the reference player. Treat this as the working architecture across milestone discussions; reopen it only for explicit maintainer direction or material new evidence. macOS, Linux, Windows, browser, and constrained-device targets require separate qualification and are not implied by one another.

## Constraints

- **Semantics:** Specify ownership, lifetimes, allowed calls, guest-time units/sample points, actual progress, limits, failures and observable effects. Guest-work bounds do not imply wall-time deadlines or hard preemption. Start with serialized public calls per instance; interleaving, concurrency and linked-machine scheduling are separate evidence claims.
- **Binding:** Use a small C-compatible public surface and straightforward C glue around the selected C core. Keep language-specific objects, exceptions/panics and allocator ownership behind explicit boundaries. Exact signatures, language standard and build/toolchain versions remain downstream choices.
- **Output and hosts:** Software output is the initial profile route, not a universal GPU readback requirement. Hosts own presentation, physical input, storage and pacing. Core-private bounded capture callbacks may be adapted without exposing public host reentry during advancement. No mandatory detailed input trace or fabricated timestamp precision.
- **Progress:** Separate persistent game media, machine snapshots, host durable revisions/checkpoints and input recordings. Storage acknowledgments must correspond to the exact bytes/generation written; a dirty flag or serialization result is not durability. Avoid adding cloud/revision/database machinery without a consumer.
- **Reproducibility:** Build/test from this checkout and exact declared public sources/artifacts. No hidden sibling-checkout includes, unreleased local changes, proprietary firmware or commercial content in public tests. Generated fixtures need source, provenance and applicable notices.
- **Cross-project authority:** Preserve nesturbator's existing CI/campaign stop and muhtari's unresolved host-flow evidence. Read-only investigation did not authorize changes, workflow advancement or operational runs in either repository. A future libfuturo consumer check must not invoke stopped upstream gates indirectly.
- **Dependencies:** Prefer small, flat dependency trees and owned understandable helpers when they reduce lifetime cost. Copied code still needs rights, provenance, tests and an update owner; complex parser/crypto/platform/media work can justify maintained dependencies. Keep host-only and test-only dependencies outside the SDK's mandatory runtime surface.
- **Licensing and privacy:** Open source is accepted; Apache-2.0 is planned for new original work, subject to rights/notice verification before application. Upstream components retain their own terms. Keep credentials, PII, raw private saves and restricted content out of tracked files, fixtures and logs.
- **Evidence:** Distinguish source observation, implementation, executed tests, supported profiles and user-reported play. Conformance is not hardware accuracy; shared-core adapter parity is route consistency. Required unexpected skips/cancellations or absent proof cannot become green.
- **Workflow and authority:** Follow installed GSD validation/configuration/requirements/roadmap gates. The maintainer's 2026-11-09 standing authorization covers autonomous rolling progress through accepted project-owned phases and milestones, agent-run verification, recurring-value LibFuturo CI, and release at milestone close when the exact artifact passes established gates and a release is suitable; see [.planning/WORKFLOW.md](WORKFLOW.md). Preserve explicit stops, real scope/authority/resource gates, upstream or sibling-repository operations, hardware runs, and public release gates not covered by that authorization. No calendar deadline or implementation budget has been selected.
- **Standing engineering defaults:** [.planning/WORKFLOW.md](WORKFLOW.md) governs due diligence before discussion recommendations, maintainer feedback on material choices, agent-owned automated verification, evidence-led CI/CD efficiency, and installing a gated macOS app release for local dogfooding when one exists. Target zero user-run test/UAT tasks; hand off only the residual user-dependent check or required workflow decision with its reason. The dogfood preference was explicitly added at the maintainer's request on 2026-11-12.

## Key Decisions

Choices below are accepted direction; outcomes are limited to the evidence stated in each row, with later acceptance criteria still open.

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Independent open-source project named libfuturo | Own coherent core/host semantics without affiliation or unmeasured superiority claims | The approved source-only package is public under Apache-2.0; software release 0.1.0 is published, while independent adoption remains unmeasured. |
| Experimental C API with opaque owned instances and serialized synchronous calls | Keep lifecycle, ownership and guest progress explicit at the public boundary | Synthetic and selected real-core consumer paths pass; Muhtari reports completed guest intervals because its selected API exposes no native tick getter. Concurrency, cancellation and crash containment remain outside the claim. |
| Spec, small C-compatible SDK, conformance and focused references co-evolve in one repository | Keep obligations, examples and checks aligned while semantics change | Synthetic, selected real-core, save/restart, controlled failure and relocated installed-consumer paths pass locally |
| Native headless integrator proof first | Prove the central consumer seam with controlled scope while preserving native/browser ambitions | Complete synthetic, real-core, save/restart and installed-consumer routes pass on local macOS arm64 |
| One-profile native host follows the completed headless proofs | Reach an early local dogfood session while keeping the generated diagnostic as the repeatable oracle and separating audio from the first silent host | v1.2 delivered caller-supplied A78 paths through the relocated installed Muhtari NTSC profile, production-view video evidence, keyboard and cadence, and PCM on the macOS output path. A user-selected title is optional and creates no compatibility claim. The audit's metadata, timeout and UI follow-ups remain recorded. See [v1.2 native-host scoping evidence](research/v1.2-native-host.md). |
| Promote the selected one-profile host into a gated macOS dogfood app | Give the maintainer an installable reference host without turning LibFuturo into a full player product | OpenGSD `macos-player` v1.0 is selected for the existing Muhtari NTSC A78 route. Publish/install only the exact verified app artifact; keep user content local and claims limited to the tested route. See the [archived v1.0 milestone context](workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md) and [current workstream roadmap](workstreams/macos-player/ROADMAP.md). |
| Keep caller-content loading bounded and recoverable | Picker and command-line paths must share validation and cleanup without leaking private paths | Both entry points use the same bounded reader and session-open path; malformed or unreadable content reaches ordered cleanup and can retry. |
| Sample native input at the documented guest boundary | UI events can arrive while serialized guest work is running | All ten selected logical controls use documented physical key positions, focus loss releases held input, and the session samples the latest mask before `lf_set_input` and `lf_advance`. |
| Keep native event handling independent from guest work | Synchronous core calls can block and cannot be preempted by the host | Core work stays on a serialized owner; rational deadlines skip expired frames instead of catching up, and close drains reserved work before destruction. A genuinely hung core call remains unbounded. |
| Verify pixels at the production host boundary | A separate test layer cannot establish that the real view presents the expected raster | The relocated smoke captures the attached `LFHostView`, checks literal RGBA and observed fit/letterbox geometry, and requires identity-bound marker evidence plus negative controls. |
| Keep native audio bounded and separate from guest work | Audio callbacks must not call libfuturo or block on core work | Preallocated buffers, a fixed pool and control-path teardown passed the local system-output checks. Pool/prime measurements are provisional; playback completion does not establish physical audibility. |
| Bind host evidence to the relocated artifacts and exact child results | A native-window callback alone does not prove the installed consumer or process completed correctly | The canonical route requires the relocated identities, report/log markers, ordered tests and child-exit facts; missing or altered evidence is rejected. |
| Synthetic conformance core first; real-core gate mandatory | Enable deterministic development and faults while preventing synthetic-only completion | Synthetic path, exact-pin real session, save/restart, and installed-consumer acceptance pass locally |
| Nesturbator preferred first; Muhtari selected for the second-core proof | Existing public C APIs allow thin adapters while the contract remains experimental | The exact Nesturbator and Muhtari pins passed selected installed-consumer session/save journeys on local macOS arm64; broader support remains unqualified |
| Use canonical upstream name Nesturbator | The public project is `szTheory/nesturbator` | Current docs and future planning use Nesturbator; historical API evidence remains pinned to commit `2338608ab184f040620a30d17756f5e06a42d4e3` |
| Challenge cross-system semantics before broad compatibility claims | A same-core version refresh and a host runtime test different layers than a second core | v1.1 selects Muhtari; finer-time/state, native play, browser qualification, and a newer public Nesturbator pin remain separately triggered outcomes |
| Keep Muhtari optional and default-off; pin real-core source and generate fixture/oracle independently | Preserve the base SDK dependency surface and exact reproduction while keeping expected results separate from fixture generation | Nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3`, Muhtari pin `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, and independent session/battery oracles pass through relocated consumers; no upstream workflow was run during v1.1. |
| Add configuration-aware discovery while preserving the existing default | Expose the named Muhtari battery diagnostic without changing existing core/profile callers | Existing synthetic, Nesturbator, and Muhtari callers explicitly pass `NULL`; only the named Muhtari diagnostic exposes battery copy/import, with identity and extent checks exercised by the installed consumer. |
| Keep parser instrumentation private to tests and describe parser coverage as finite | Catch selected malformed-input and allocation failures without contaminating installed artifacts or overstating safety | The accepted exact-pin corpus and private ASan/UBSan route pass; exhaustive parser safety is not claimed. |
| Game-written persistent saves across fresh processes are initial acceptance | Preserving progress is distinct from merely producing output or snapshot bytes | Nesturbator and Muhtari save/recovery journeys pass on local macOS arm64, including Muhtari's fresh-process 1/1 restore and 2/2 continuation after a controlled staging failure; broader crash/platform guarantees remain unqualified |
| Keep durable save identity and commit policy in the host | A core's write generation is not a host's durable revision | Both tested host save journeys acknowledge exact persisted bytes; Muhtari additionally binds the envelope to content/configuration/media identity and exact extent. Multi-writer and power-loss recovery remain unqualified. |
| Selected trusted source/static integration initially | Fits existing library seams and defers plugin ABI/loader/isolation obligations | Exact-pin static library used in-process by the tested local consumer; crash isolation remains deferred |
| Require relocated installed-consumer proof and fail-closed result aggregation | Verify what a separate adopter receives and distinguish missing, failed, skipped and unsupported evidence | The v1.1 save/recovery and v1.2 native-host routes pass with 29/29 and 30/30 CTests respectively and all required result rows; the hosted profile remains explicitly unsupported and other profiles remain unqualified. |
| Native restore is optional but rejection-safe if offered | Legacy or core limitations cannot weaken the native recovery postcondition | — Pending feasibility and targeted proof |
| Small flat dependencies with deliberate copying/ownership | Limit maintenance/security cost without hand-owning complex subsystems unnecessarily | — Pending concrete dependencies |
| Rolling product direction separate from active milestone commitments | Preserve ambitious horizons without turning candidates into current requirements | — Initial roadmap approved; ongoing upkeep required |
| Software SemVer and OpenGSD milestone IDs are separate | Software releases communicate public API maturity; GSD milestones organize planning and phase work | Software release 0.1.0 is published; OpenGSD milestones are planning metadata. Product tags are created only for actual software releases, and GSD auto-tagging is disabled. |
| Use OpenGSD's standard milestone and continuous phase numbering | Keep internal planning identifiers conventional and independent from product release versions | OpenGSD v1.0–v1.2 and Phases 1–8 are archived; the next phase continues at 9 if later approved. |
| Vertical slices for initial phases | Expose working integration capabilities early and carry their specification, implementation and verification together | Phases 1–8 and 36 plans have passing phase verifiers. v1.1 passed its milestone audit; v1.2 passed requirements and integration checks with the two implementation warnings and UI follow-ups retained as non-blocking debt. |

## Evolution

This document evolves at meaningful phase transitions and milestone boundaries. Keep [PRODUCT-ROADMAP.md](PRODUCT-ROADMAP.md) as the rolling immediate/near/mid/long view; detailed selected-milestone commitments belong in the approved [ROADMAP.md](ROADMAP.md).

After each phase transition:

1. Move invalidated requirements out of active scope with the reason; move validated requirements to Validated only with implementation and verification evidence.
2. Add newly accepted requirements and record material decisions, constraints or blockers.
3. Refresh What This Is and current context if behavior or direction changed.
4. Update affected product horizons and promotion triggers when evidence changes what should happen next; avoid repeating the full research dossier.

At milestone selection and audit/close:

1. Review all sections and whether the core value remains the right priority.
2. Reconcile actual delivered/partial outcomes, unrun profiles and remaining debt.
3. Review deferrals and alternatives; explain why the next outcome wins.
4. Refresh the rolling product roadmap within the actual lifecycle step, preserving the distinction between accepted immediate scope and proposed future direction.

---
*Last updated: 2026-12-09 after refreshing Phase 13 verification on a reconciled clean tree; v1.5 Phase 15 remains.*
