# libfuturo

## What This Is

libfuturo is an independent open-source interface between console emulator cores and their hosts, intended for core authors, host integrators and tool builders. It develops a specification, a small C-compatible SDK, executable conformance and focused reference integrations together. Excellent native and browser play are the destination; the initial milestone proves the integration contract through a native headless consumer and a real core.

## Core Value

A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Requirements

### Validated

- ✓ **SPEC-02, SDK-01, CORE-01, CORE-02, CORE-04–07, CONF-01** — Phase 1 public C consumer and synthetic session on local macOS arm64.
- ✓ **CORE-08, CONF-02, REAL-01** — Phase 2 named real/synthetic failure behavior and exact-pin Nesturbator session through the public consumer on local macOS arm64.
- ✓ **SAVE-01–04, REAL-02** — Phase 3 stable save copy/import, two fresh-process restorers, controlled pre-rename failure recovery, and generated fixture provenance through the public consumer on local macOS arm64.
- ✓ **SPEC-01, CONF-03, CONS-01–02, AUTO-01–03** — Phase 4 normative baseline, calibrated conformance, relocated installed consumer, and fail-closed canonical verification on local macOS arm64.

### Active

One accepted v1 requirement remains open in [REQUIREMENTS.md](REQUIREMENTS.md), mapped into the approved four-phase [ROADMAP.md](ROADMAP.md). Phases 1–4 delivered working local consumer paths; the remaining requirement is:

- [ ] **CORE-03:** Complete broad parser-input coverage; named malformed, unsupported, size and allocation cases pass, but the unclassified parser-input space remains unverified.

Synthetic-only success cannot complete the milestone. Phase 4 established the relocated installed-consumer and save/restart route on local macOS arm64, including controlled pre-rename recovery. The [milestone audit](v1-MILESTONE-AUDIT.md) supports 24/25 requirements and found no broken integration flow, but CORE-03 remains partial. Phase 01’s supported verifier refresh and legacy validation reconciliation now pass; Phase 02 now has a current `gaps_found` report for CORE-03. The shared README/seam fixes made Phase 01 stale again; Phase 03/04 records remain stale before milestone close. This does not establish hosted, hardware, or other-target support.

### Out of Scope

**Initial milestone deferrals:**

- Full player GUI, physical-device qualification and visible play — the selected first outcome is an integrator-facing headless proof; it cannot establish latency, pacing, focus, controller or accessibility quality on devices.
- Browser play qualification — remains a major product goal, with an actual browser binding and consumer required before a shared stability or browser-support promise.
- Independently installable native plugins, stable plugin ABI/loading and crash isolation — the accepted initial deployment links selected trusted core libraries into the host process.
- Mandatory machine snapshots — game-save persistence is required; continuation snapshots are separate and optional. If native restore is offered, rejection must preserve the active machine and committed progress; an incapable core/adapter must report restore unsupported before mutation.
- Rewind, run-ahead, rollback/netplay, portable cross-core/build states and stable input movies — need real snapshot, timing, determinism and external-effect evidence first.
- Mandatory libretro bridge or host-side legacy loader — different compatibility routes to select when a consumer needs them; neither may weaken the native contract.
- A second real-core integration as a hidden first-milestone dependency — muhtari is the leading next comparison, subject to explicit later scope and feasibility evidence.
- Broad OS/device/core support and numerical performance promises — only executed named profiles can be qualified; no thresholds are invented from source inspection.

**Product exclusions:**

- PC-game/Proton compatibility runtime, storefront, account service, universal media database or monolithic player application — separate domains outside the console core/host contract.
- Host UI frameworks, physical device APIs, application configuration files, credentials and synchronization policy inside the core semantics — hosts and consuming products own those concerns.
- Mandatory tracing, universal debugger, game-specific interpretation or AI actions in the hot path — optional tool consumers must justify bounded capabilities separately.

## Context

### Starting point and research

The project began as a greenfield effort with authored upstream context and research. It now has an experimental C SDK, a synthetic conformance path, and a thin adapter that has run the selected real core through a public consumer, including generated-fixture save/restart and controlled host-write recovery. [START-HERE.md](../START-HERE.md) and [the bootstrap brief](../docs/bootstrap/brief.md) describe the purpose and ambitious destination; [the research synthesis](../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md) retains source-backed alternatives and counterarguments. Explicit maintainer choices and current project-owned planning artifacts govern accepted execution scope.

The maintainer requested substantial fresh-context GPT-6 Luna research before scope questioning, including relevant stakeholder perspectives, primary sources, adversarial review and a stop at diminishing returns. That work is retained under [upstream research](../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md). Further research should target concrete unknowns that can change a decision; executable prototypes should settle runtime questions.

### First proof and core coordination

Phase 1 delivered the synthetic conformance core and public host path; Phase 2 added a thin nesturbator adapter and passed a generated real-core session with literal output and named failure checks; Phase 3 verified generated-fixture save/restart and controlled pre-rename recovery. The synthetic implementation supplies known patterns and controllable failures; it does not emulate NES hardware. Phase 4 separately established the relocated installed-consumer proof.

Read-only reviews found existing public C library/installed-package seams in [nesturbator](../docs/research/upstream-2026-10-31/09-nesturbator-integration.md) and [muhtari](../docs/research/upstream-2026-10-31/10-muhtari-integration.md). Nesturbator is the preferred first candidate because its source-level contract covers frame execution, caller-owned A/V, logical input, battery saves and snapshots. Its frame granularity, tick overshoot, palette conversion, battery-span imports and identity rules must be mapped honestly; no arbitrary-cycle/sub-frame promise is inferred.

Muhtari is the leading later comparison for Atari 7800 device/save topology and rate differences. Its reviewed public API exposes HSC/EEPROM persistence but lacks machine snapshots. SameBoy remains a fallback or independently authored comparison, rather than another required first integration. A substitution must preserve the accepted real-core/progress outcome and record its evidence and scope consequences.

The cores retain one canonical machine implementation and their existing libretro routes. The libfuturo-owned adapter uses the pinned nesturbator public C library without requiring an upstream libfuturo release. The exact pin `2338608ab184f040620a30d17756f5e06a42d4e3` ran through the public consumer on local macOS arm64. Phase 3 added a project-generated MMC1 battery fixture, two fresh-process restore checks, and recovery from a controlled pre-rename host write failure. Phase 4 verified the same journey from relocated installed artifacts on that profile. Other-target qualification is not established. Coordinate changes upstream only for a concrete unsupported requirement that cannot be adapted honestly.

The maintainer reports successful RetroArch use and substantial nesturbator gameplay through ES-DE on Steam Deck. This is user-reported evidence for that existing host route, not independently verified qualification of a libfuturo adapter.

### Runtime, support and adoption

Selected trusted cores initially run in-process, linked with the consumer. A faulty native core can crash or corrupt its host; a C API is not a sandbox. Malformed media and save inputs still need bounded validation and defined failure behavior. Independent plugin deployment or untrusted-core containment would change the current architecture and scope.

The executed Phase 1–4 profiles are local macOS 26.6.2 arm64 with Apple Clang 21.0.1.101, CMake/CTest 4.4.3 and SDK 26.5. This establishes only the named local consumer path. Hosted execution after Phase 1, Linux, Windows, Linux devices, Steam Deck and browsers remain unqualified until their corresponding consumer paths run.

The first adopter is the developer integrating a core/host through public artifacts. A clean separate consumer proves a useful packaging boundary; independently authored adoption is a stronger later signal. Playstead is an intended consumer, not a service dependency or authority over this project's scope. Owned cores can accelerate negotiation, but shared authors/conventions are not independent evidence of generality. Contrasting media, timing, graphics and external consumers must challenge broad promises before they harden.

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
- **Workflow and authority:** Follow installed GSD validation/configuration/requirements/roadmap gates. No automatic phase/milestone advance, publication, external account action, hardware run or renewed operational budget is implied. No calendar deadline or implementation budget has been selected.
- **Standing engineering defaults:** [.planning/WORKFLOW.md](WORKFLOW.md) governs due diligence before discussion recommendations, maintainer feedback on material choices, agent-owned automated verification and evidence-led CI/CD efficiency. Target zero user-run test/UAT tasks; hand off only the residual user-dependent check or required workflow decision with its reason.

## Key Decisions

Choices below are accepted direction; outcomes are limited to the evidence stated in each row, with later acceptance criteria still open.

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Independent open-source project named libfuturo | Own coherent core/host semantics without affiliation or unmeasured superiority claims | — Pending implementation/adoption evidence |
| Spec, small C-compatible SDK, conformance and focused references co-evolve in one repository | Keep obligations, examples and checks aligned while semantics change | Synthetic, selected real-core, save/restart, controlled failure and relocated installed-consumer paths pass locally |
| Native headless integrator proof first | Prove the central consumer seam with controlled scope while preserving native/browser ambitions | Complete synthetic, real-core, save/restart and installed-consumer routes pass on local macOS arm64 |
| Synthetic conformance core first; real-core gate mandatory | Enable deterministic development and faults while preventing synthetic-only completion | Synthetic path, exact-pin real session, save/restart, and installed-consumer acceptance pass locally |
| Nesturbator preferred first; muhtari leading next comparison | Existing owned C APIs permit direct adapters and concrete upstream negotiation | Exact public pin and thin adapter session pass on local macOS arm64; broader compatibility unqualified |
| Game-written persistent saves across fresh processes are initial acceptance | Preserving progress is distinct from merely producing output or snapshot bytes | Two separate fresh restorers and controlled pre-rename recovery pass on the selected local macOS arm64 profile; broader crash/platform guarantees remain unqualified |
| Selected trusted source/static integration initially | Fits existing library seams and defers plugin ABI/loader/isolation obligations | Exact-pin static library used in-process by the tested local consumer; crash isolation remains deferred |
| Native restore is optional but rejection-safe if offered | Legacy or core limitations cannot weaken the native recovery postcondition | — Pending feasibility and targeted proof |
| Small flat dependencies with deliberate copying/ownership | Limit maintenance/security cost without hand-owning complex subsystems unnecessarily | — Pending concrete dependencies |
| Rolling product direction separate from active milestone commitments | Preserve ambitious horizons without turning candidates into current requirements | — Initial roadmap approved; ongoing upkeep required |
| Vertical slices for initial phases | Expose working integration capabilities early and carry their specification, implementation and verification together | Phases 1–4 plans complete; audit found CORE-03 partial and stale verifier records; Phase 01 refresh and validation reconciliation now pass, Phase 02 refreshed with CORE-03 gap; Phase 01 stale again after shared-doc fixes and Phases 03–04 still stale |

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
*Last updated: 2026-11-01 after Phase 02 verification refresh; current local checks and documentation review fixes pass, with CORE-03 partial and affected Phase 01/03/04 verifier records requiring later refresh.*
