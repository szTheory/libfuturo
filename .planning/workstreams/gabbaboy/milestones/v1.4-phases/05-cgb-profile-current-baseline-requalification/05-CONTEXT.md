# Phase 5: CGB Profile Current-Baseline Requalification - Context

**Gathered:** 2026-11-14  
**Status:** Ready for planning

<domain>
## Phase Boundary

Make the optional `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` profile durable in the current LibFuturo source and qualify native-CGB and DMG-compatibility generated fixtures through source and relocated installed consumers on local macOS arm64. Verify profile metadata, ROM-header mode selection, RGB24 output, input/audio/frame behavior, refusal preservation, exact-source/package evidence, compatibility regressions, and bounded support guidance.

This phase does not add CGB battery persistence, RTC, snapshots, new public API/ABI, a new core version, browser or other-platform support, hosted qualification, or a release. The v1.1 archive remains historical evidence. The CGB implementation, tests, fixtures, and support guide are now committed; current-source qualification remains incomplete because Plan 05-04's canonical source report lost the newline before its target identity field.

</domain>

<decisions>
## Implementation Decisions

### Profile and fixture scope
- **D-01:** Keep the accepted profile/configuration identifiers and pinned GabbaBoy v0.3.0 CGB-CPU-E software model. The ROM header alone selects native CGB or DMG-compatibility behavior; do not add a host mode toggle.
- **D-02:** Use project-owned generated fixtures only: one native CGB ROM-only fixture and one DMG-compatibility fixture. Check fixture-derived frame/input/audio behavior and the deterministic RGB555-to-RGB24 expansion with independent literals and boundary controls.
- **D-03:** Limit the claim to the selected software model and local macOS arm64 consumer evidence. Do not infer game-library, hardware, or perceptual accuracy.

### Compatibility and delivery
- **D-04:** Preserve the public API/ABI/enums, pinned dependency, optional/default-off packaging, and existing DMG ROM-only/MBC1/MBC5 battery-save behavior. Keep API 7/default-off and Muhtari API 8 NTSC/PAL regressions in the canonical route.
- **D-05:** Preserve relocated-consumer path isolation and bind reports to the current LibFuturo source, pinned core, fixtures, installed package, and consumer. Never change live checkout/build permissions to prove isolation.
- **D-06:** Reuse the existing CI job topology. Current timing evidence does not justify caching, sharding, a new job, or other CI changes.
- **D-07:** Treat the source CGB tests and MBC5 preflight already run on this dirty tree as short preliminary checks only. The full source/installed CGB route and canonical evidence still need to run against the final phase source.
- **D-08:** The user approved one separate qualification route under Plan 05-04. Plan 05-03's single `./scripts/check.sh` invocation remains spent and failed. Before Plan 05-04 invokes the canonical command, run the existing relocated-consumer MBC5 preflight and its checkout/build read-denial probes through the host-permission path (`sandbox_permissions=require_escalated`). Continue only if the child sandbox launches and both checkout/build reads are denied; otherwise stop before the canonical route. If preflight passes, invoke `./scripts/check.sh` exactly once through the same host-permission path. Do not retry Plan 05-04, change live permissions, edit implementation or CI, or claim the prior run passed; record both canonical outcomes distinctly.
- **D-09:** After Plan 05-04, the user authorized one new plan to restore the source-report newline and add a cheap automated producer-contract check before one final qualification attempt. Preserve Plan 05-03 and 05-04 evidence unchanged. The short result-control and shell-syntax checks must pass first; then run the relocated MBC5 preflight through the host-permission path and continue only if it proves the child sandbox launches and checkout/build reads are denied. If it passes, invoke `./scripts/check.sh` exactly once through that same path. Stop before the canonical route if any preflight fails, and do not retry if the canonical invocation fails. Preserve unrelated dirty work, never change live checkout/build permissions, and do not change CI.

### The agent's Discretion
- Keep the consumer and save-test helpers organized around existing patterns, provided both MBC1 and MBC5 save routes remain covered alongside the CGB checks.
- Use the cheapest exact-source fixture/consumer preflight before the full canonical route; do not repeat broad checks without new evidence.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Current scope and project decisions
- `.planning/workstreams/gabbaboy/ROADMAP.md` — v1.4 Phase 5 scope and success criteria.
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` — v1.4 requirements, evidence limits, and exclusions.
- `.planning/WORKFLOW.md` — rolling progress, preflight, isolation, and CI-efficiency defaults.
- `.planning/PROJECT.md` — product direction and architecture constraints.

### Historical profile and compatibility evidence
- `.planning/workstreams/gabbaboy/milestones/v1.1-REQUIREMENTS.md` — the originally selected CGB profile contract and its historical evidence boundary.
- `.planning/workstreams/gabbaboy/milestones/v1.1-ROADMAP.md` — original CGB generated-fixture and consumer scope.
- `.planning/workstreams/gabbaboy/milestones/v1.1-MILESTONE-AUDIT.md` — historical completion audit; it does not establish that current HEAD still contains the profile.
- `.planning/workstreams/gabbaboy/milestones/v1.3-REQUIREMENTS.md` — preserved DMG MBC5 save contract and compatibility requirements.
- `.planning/workstreams/gabbaboy/milestones/v1.3-MILESTONE-AUDIT.md` — exact v1.3 scope and local qualification boundary.

### Implementation and consumer seams
- `src/gabbaboy_adapter.c` — profile selection, CGB core initialization, ROM probing, and replacement preservation.
- `src/libfuturo_internal.h` — internal GabbaBoy profile/state declarations.
- `tests/installed-consumer/gabbaboy_session.c` — public source/installed consumer scenarios, generated fixtures, and save-route regression controls.
- `tests/installed-consumer/gabbaboy_oracle.h` — independent fixture-derived RGB24 output oracle.
- `tests/installed-consumer/relocate-gabbaboy.sh` — relocated installed-package proof and per-process checkout/build denial.
- `tests/installed-consumer/CMakeLists.txt` — downstream installed consumer test registration.
- `CMakeLists.txt` — source consumer tests and canonical required test inventory.
- `cmake/ValidateGabbaBoyResults.cmake` — source/installed result and identity validation.
- `scripts/check.sh` — canonical local qualification and required evidence rows.

### Support guidance
- `docs/gabbaboy-profile.md` — public profile guide.
- `docs/support/gabbaboy-cgb-v1.md` — CGB support and claim-boundary record.

No external specifications are needed; the selected behavior is already defined by the accepted project requirements and pinned dependency.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- The GabbaBoy adapter already shares the public frame/input/audio route and has a CGB profile branch plus ROM-header probing logic in the dirty implementation.
- The consumer has generated CGB fixture construction, a literal RGB24 frame oracle, and dedicated source/installed tests for session output, refusals, and boundaries.
- Existing `relocate-gabbaboy.sh`, result validator, and `scripts/check.sh` provide the installed-package isolation and evidence framework.
- The MBC1/MBC5 save lifecycle is route-parameterized in committed HEAD; keep its restored dispatches and test registrations intact while carrying the CGB work.

### Established Patterns
- Core profile and dependency are optional/default-off; public consumers exercise only `lf_*` APIs.
- Content is probed and validated before replacing a live guest, with refusal and output-span controls checking preservation.
- Installed consumers are staged outside the checkout/build tree and run with per-process read/write denial; permissions on the live tree stay unchanged.
- Canonical evidence binds source/core/fixture/package identities, and the same required test path is used locally and by existing CI.

### Integration Points
- `src/gabbaboy_adapter.c` connects the public profile to GabbaBoy's `GBB_PROFILE_CGB_CPU_E` and the pinned source's header-selected CGB/compatibility modes.
- Source CTests and installed CTests use the same public consumer modes and fixture digest.
- `cmake/ValidateGabbaBoyResults.cmake` and `scripts/check.sh` turn those results into required source/package evidence and protect existing routes.
</code_context>

<specifics>
## Specific Ideas

Carry forward the already selected `LF_VIDEO_RGB24` contract: 160x144 pixels, R/G/B byte order, minimum stride 480, and deterministic expansion from 5-bit channels. Keep frame cadence, input, complete stereo S16 output, and all evidence limited to the two generated fixtures and pinned software model.

</specifics>

<deferred>
## Deferred Ideas

No new ideas were raised. CGB battery saves, RTC, snapshots, retail-game/hardware/perceptual qualification, browser/other-platform support, hosted runs, and publication remain outside this phase.
</deferred>

---

*Phase: 5-cgb-profile-current-baseline-requalification*  
*Context gathered: 2026-11-14*
