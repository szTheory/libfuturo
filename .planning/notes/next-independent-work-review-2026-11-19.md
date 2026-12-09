# Next independent LibFuturo outcome review

**Reviewed:** 2026-11-19  
**Original decision:** Close `macos-player-pal` v1.0; do not open a new product milestone yet. **Superseded on 2026-11-19** after the maintainer clarified that substantial independent LibFuturo/player work must continue during the Playstead delay.
**Scope:** Select the next LibFuturo-owned outcome without making progress depend on Playstead's separate release schedule.

## Original recommendation (superseded)

This was the original conclusion; it is no longer the next action. It treated the lack of a newly named adopter request as a reason to defer milestone selection, despite the maintainer's rolling-progress direction and existing code-backed gaps.

This does not make LibFuturo wait for Playstead. The recommendation follows LibFuturo's own rolling roadmap and the requirements for each candidate.

## Candidate review

| Candidate | Evidence and value | Constraint | Decision |
|---|---|---|---|
| `macos-player` v1.0 Phase 2 release | Local package, artifact controls, and gated release tooling are implemented. | Exact tested-source/ref/workflow mapping and notarization access are still missing; publication, tag, and install must remain gated. | Resume only when those inputs change. |
| Machine-state v1.9 Linux qualification | The macOS source/installed route and focused CMake 3.28 contract checks are recorded. | Native Linux/x86_64 qualification and exact-source hosted evidence remain open; the previous ARM-host emulation failure and no-retry instruction stay intact. | Resume when a qualifying native Linux/source-ref route becomes available. |
| Core-profiles v1.0 PAL qualification | The local PAL source and relocated installed consumer route is verified. | Native Linux and exact-source hosted evidence remain open. | Preserve the route-local gate; do not repeat unchanged discovery. |
| Browser-host v2.2 Firefox | The harness ordering defect was fixed and its regression checks passed. | The single actual Firefox attempt stopped; the browser was not retried and the stop is explicit. | Do not reopen without a material evidence or authorization change. |
| Standalone player features (Select, controller, Settings) | These are possible improvements to the dogfood player. | The accepted player direction ranks them below Playstead readiness and contains no specific title/adopter acceptance case. Controller qualification also requires hardware, which is outside the current authorization. | Do not promote without a concrete software-only need and acceptance scenario. |
| Additional core/profile qualification | Could broaden LibFuturo's profile coverage. | The rolling roadmap requires a concrete gap, exact released source, and fixture; no candidate is currently promoted on those grounds. | Wait for a specific gap and source/fixture evidence. |
| Playstead Phase 13 | The integration workstream has a concrete plan and value. | It is parked at Playstead-wide target gates; the maintainer asked LibFuturo to continue independently. | Do not use it as the project-wide blocker. Resume only when its own gate changes. |

## Review lenses

- **Product/adopter:** Current documented player features lack a selected need; profile additions lack a named consumer gap. Existing external gates do not imply a new feature request.
- **Technical:** The accepted local implementations are complete. Remaining verification is source/ref or target-specific, and cannot be substituted with cached-package, emulated Linux, or unbound hosted evidence.
- **Security/release:** Keep source identity, signing, notarization, and final artifact checks fail-closed. Do not turn a local milestone close into a public release claim.
- **Quality/iteration:** Cheap syntax, documentation, and workflow-contract checks already precede the longer PAL package/native checks. No hosted timing evidence exists for an additional CI optimization claim.
- **Adversarial:** Opening a speculative milestone would add maintenance and evidence burden without resolving an accepted product requirement. Calling an external-gated route “blocked” must not become a reason to halt unrelated LibFuturo work.

## Triggers and next actor

The root orchestrator resumes when one of these changes: a valid exact source/ref/workflow mapping appears; an authorized native Linux/x86_64 route is available; notarization access is established for the Mac player; Firefox stop conditions change with explicit evidence/authorization; or a concrete product requirement selects a new player/profile outcome.

Until a trigger changes, no user action is needed and no new milestone command is appropriate. At the next material update, run `$gsd-next` in the relevant workstream to route to the supported planning or execution command. Do not repeat unchanged remote discovery or the stopped Firefox attempt.

## Provenance

- [Rolling product roadmap](../PRODUCT-ROADMAP.md)
- [Workflow defaults and gates](../WORKFLOW.md)
- [macos-player-pal v1.0 audit](../workstreams/macos-player-pal/milestones/v1.0-MILESTONE-AUDIT.md)
- [macos-player v1.0 state](../workstreams/macos-player/STATE.md)
- [machine-state v1.9 state](../workstreams/machine-state/STATE.md)
- [core-profiles v1.0 state](../workstreams/core-profiles/STATE.md)
- [browser-host v2.2 state](../workstreams/browser-host/STATE.md)
- [Playstead integration v1.5 state](../workstreams/playstead-integration/STATE.md)

## Superseding maintainer correction (2026-11-19)

The maintainer pointed out that this review treated the absence of a newly named adopter requirement as a reason to stop milestone progression, despite the standing rolling-progress authorization and recorded player/core gaps. That was too conservative. The PAL companion v1.0 milestone is closed; the correct next step is a fresh-context GSD new-milestone workflow for substantial LibFuturo-owned work. The main `macos-player` v1.0 remains separately incomplete at its exact-source/ref/workflow and notarization release gates; preserve those gates rather than treating the PAL closeout as completion of the main player release.

The current recommended candidate is A78 console Select support through the existing Muhtari API 7 adapter and native macOS player. The installed Muhtari header and bundled implementation expose Select and route it to the console switch register, while LibFuturo's API 7 profile mask and adapter currently expose Reset only. The implementation copy inspected is ignored build output, so phase research must re-confirm behavior from the exact selected Muhtari 0.10.0 source and a generated A78 fixture before planning acceptance. See the [focused milestone-selection handoff](next-milestone-handoff-2026-11-19.md).
