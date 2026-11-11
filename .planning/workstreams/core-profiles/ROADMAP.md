# Roadmap: libfuturo

## v1.0 — Muhtari PAL Profile Qualification

**Workstream:** `core-profiles`  
**Granularity:** standard; two phases follow the local consumer and native/hosted qualification boundaries. Seven requirements do not justify additional phases.

## Overview

A host integrator can explicitly select one Muhtari API 8 PAL profile and observe truthful metadata, bounded video/audio and rejection behavior through the existing public API. First deliver the complete source and relocated installed-consumer proof on macOS arm64, including compatibility regressions. Then qualify the same checks through the existing canonical API 8 route and publish an accurate profile guide. Native Linux/x86_64 and hosted evidence remain pending until the exact final source can be mapped to an authorized remote ref containing the workflow; this does not block local implementation.

## Source, platform and evidence boundaries

- Consume released Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` for API 8. Newer upstream source and sibling-repository operations are outside scope.
- Add a separate PAL identity and joystick-default configuration through existing `lf_*` fields. Public API/ABI, common profile schema, NTSC defaults and snapshot formats do not change. Keep `muhtari-ntsc-v1` API 7/default-off behavior and `muhtari-ntsc-v2` API 8 snapshot behavior as regression obligations, with each route's existing pin and accepted scope.
- PAL metadata is 320x292 INDEX8, frame rate 3,546,894/71,051, 48,000/1 Hz mono S16 audio and a 962-sample maximum. Check the first partial output and steady fractional sample carry against an independently derived fixture oracle. Do not transfer upstream diagnostic hashes to different content or claim a public pixel-aspect-ratio field.
- Use only a project-owned generated A78 fixture. Independently exercise source and relocated installed public consumers and bind the core release/build, LibFuturo source/build, profile/configuration, fixture, binaries and results. Synthetic-only or source-only evidence cannot close the consumer requirement.
- macOS arm64 is the executable local implementation/proof target. Native Linux/x86_64 is a separate selected qualification target; ARM-host emulation is diagnostic only. No target is qualified by this roadmap or by another workstream's historical result.
- Reuse `./scripts/check-muhtari-api8.sh` without `--focus`, its required-result validator and `.github/workflows/muhtari-api8-linux.yml`. Add no production dependency, duplicate job or scenario retry. Focused runs support development only. Measure added route time before proposing optimization.
- PAL snapshot discovery and operations stay unsupported before mutation; PAL battery-save/recovery is not promised. There are no browser, interactive-host, physical-hardware calibration, retail-game compatibility, crash-recovery or cross-build state claims. No release/tag/publication is selected here.
- Before hosted dispatch, bind the exact final tested source commit to an authorized remote ref containing the selected workflow. That mapping is currently absent. The unrelated browser-host PR cannot qualify this route. Record the gate once and revisit only when source/ref/workflow evidence changes; do not repeat unchanged discovery or weaken the machine-state or NES workstream gates.

## Phases

- [x] **Phase 1: PAL Public Consumer Proof** - Deliver the bounded PAL profile through source and relocated installed consumers on macOS arm64 while preserving existing NTSC behavior.
- [ ] **Phase 2: Canonical Native Qualification** - Require PAL evidence in the existing API 8 route, qualify selected targets when the exact-source gate permits it, and document actual support.

## Phase Details

### Phase 1: PAL Public Consumer Proof

**Goal**: A host integrator can safely run one explicit PAL profile through the existing public API and independently installed package on macOS arm64, with exact output evidence and unchanged NTSC behavior.
**Depends on**: Nothing (first phase; existing SDK and canonical routes are the baseline)
**Requirements**: PROFILE-01, PROFILE-02, PROFILE-03, CONS-01, COMPAT-01
**Success Criteria** (what must be TRUE):
  1. A public consumer can query a separately named PAL profile and its joystick-default configuration, receiving the exact released core/build identity, 320x292 INDEX8 geometry, 3,546,894/71,051 cadence, 48 kHz mono audio and 962-sample capacity without changing NTSC/default selectors. (PROFILE-01)
  2. A consumer can create and explicitly load PAL, receive all 292 video rows and bounded audio, and match independently derived literal pixels/PCM and timing/sample expectations for the generated fixture, including the first partial interval and steady 961/962 carry, using the existing public API/ABI. (PROFILE-02)
  3. Unknown or cross-profile configurations, undersized destination spans and PAL snapshot requests are refused without guest progress or partial output; a failed load preserves the prior live profile, continuation and output behavior. Snapshot capability remains unsupported for PAL. (PROFILE-03)
  4. Separate source and relocated installed consumers each reproduce the PAL metadata and generated-fixture oracle using only public LibFuturo APIs; their retained evidence binds exact dependency/profile/configuration/fixture, tested source/build, binaries and run results. (CONS-01)
  5. The canonical API 7/default-off and API 8 NTSC/snapshot regressions still pass on the selected local target, and the PAL fixture/configuration cannot acquire the NTSC battery or snapshot capability. (COMPAT-01)
**Plans**: 3/3 plans complete
- [x] 01-01-PLAN.md
- [x] 01-02-PLAN.md
- [x] 01-03-PLAN.md

**Execution boundary**: Complete local adapter/dispatch, generated-fixture, source/installed consumer and compatibility work here. Native Linux and hosted availability are not entry conditions. Plans 01-01 through 01-03 establish PAL profile/oracle, refusal/NTSC-preservation, relocated installed-consumer, and source/installed identity evidence. Retain these same consumers, controls and evidence for Phase 2; do not build a second PAL proof harness. No Linux result is assumed before execution.

### Phase 2: Canonical Native Qualification

**Goal**: An integrator can distinguish validated PAL support from pending targets using a fail-closed canonical check and an accurate public profile guide bound to the tested source and artifacts.
**Depends on**: Phase 1; native Linux/hosted acceptance additionally requires the exact final source/ref/workflow mapping
**Requirements**: CI-01, DOC-01
**Success Criteria** (what must be TRUE):
  1. The unfiltered canonical API 8 command and required-result validator require the Phase 1 PAL source and relocated-installed evidence alongside existing NTSC checks, reject missing/failed/skipped or mismatched required evidence, and pass on selected macOS arm64 and native Linux/x86_64 targets without scenario retry, a new dependency or an additional CI job. (CI-01)
  2. A passing hosted run of the existing API 8 Linux workflow is bound to the exact final LibFuturo source commit, authorized remote ref, workflow/job and source/installed artifacts. An absent mapping or unrelated PR result leaves this criterion and CI-01 pending. (CI-01)
  3. The public profile guide gives the exact released PAL source, selected identity/configuration, geometry, cadence and audio bounds, describes snapshots as unsupported, and names only actually verified targets while visibly distinguishing pending Linux/hosted evidence and the hardware/gameplay limits. (DOC-01)
**Plans**: 1 plan

Plans:
- [ ] 02-01-PLAN.md — Enforce PAL evidence/documentation contracts and retain final macOS qualification while native Linux/hosted acceptance stays pending.

**Execution boundary**: Integrate the Phase 1 tests and identity evidence into the existing manifest/validator, update the guide, and run the canonical macOS route without waiting for remote availability. Native Linux/hosted execution remains gated by the exact-source route; do not substitute ARM-host emulation or another workstream's run. Once the mapping exists, the agent runs the same canonical command on the selected native Linux runner and records its actual result. Until then, keep CI-01, this phase and milestone acceptance incomplete; the public guide can accurately describe local evidence and the pending qualification.

**Pending gate / next actor**: The maintainer must establish the intended remote branch/PR mapping for this milestone's final source with the API 8 workflow present. The agent then checks that exact binding, executes the existing route and validates its reports. No user-run UAT is needed. This gate does not require an acknowledgment to preserve it and does not stop Phase 1 or independent local Phase 2 work.

## Requirement Coverage

| Phase | Requirements | Count |
|-------|--------------|-------|
| 1 | PROFILE-01, PROFILE-02, PROFILE-03, CONS-01, COMPAT-01 | 5 |
| 2 | CI-01, DOC-01 | 2 |

All 7 v1 requirements are assigned exactly once; no orphans or duplicates. Assignment is not completion. Supporting checks in later phases do not reassign or reimplement Phase 1 requirements.

## Progress

**Execution order:** Phase 1 → Phase 2 local integration/macOS checks → exact-source/ref gate → native Linux/hosted qualification. Local progress can continue while the final gate is pending.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. PAL Public Consumer Proof | 3/3 | Complete | 2026-11-11 |
| 2. Canonical Native Qualification | 0/TBD | Not started; Linux/hosted gate pending | - |

---
*Roadmap created: 2026-11-11. Phase 1 local macOS arm64 acceptance is recorded in `phases/01-pal-public-consumer-proof/01-VERIFICATION.md`. Phase 2 native Linux/hosted qualification and the public guide remain pending.*
