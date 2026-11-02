# Roadmap: libfuturo

## Milestones

- ✅ **v1.0 Initial experimental native headless integration** — completed and archived 2026-11-01; Phases 1–4, 20 plans. See the [roadmap archive](milestones/v1.0-ROADMAP.md), [requirements archive](milestones/v1.0-REQUIREMENTS.md), and [milestone audit](milestones/v1.0-MILESTONE-AUDIT.md).
- 🚧 **v1.1 Muhtari Second-Core Contract Proof** — approved Phases 5–6; phase execution has not started.

## Overview

One exact-pinned Muhtari NTSC digital-joystick profile challenges the experimental public contract through a separate relocated installed consumer. First establish truthful profile metadata and real input/frame/indexed-video/audio behavior; then extend the same consumer with host-owned battery recovery across fresh processes and fail-closed canonical verification. These are two end-to-end delivery boundaries, not separate implementation layers. Software release 0.1.0 remains unpublished; OpenGSD milestone completion does not authorize a release.

## Phases

Numbering continues from the completed v1.0 Phases 1–4. Execute Phase 5, then Phase 6; each phase requires its own authorization.

- [x] **Phase 5: Installed Muhtari Session** - A separate installed consumer observes a truthful, bounded real-core session and refused-load preservation. (completed 2026-11-02)
- [x] **Phase 6: Durable Muhtari Progress and Verification** - The installed consumer restores committed game progress across fresh processes and detects persistence/output/verification failures. (completed 2026-11-02)

## Phase Details

### Phase 5: Installed Muhtari Session

**Goal**: An integrator can run the selected real Muhtari profile from relocated public artifacts and correctly interpret its input, guest progress, indexed video, and audio.
**Depends on**: Phase 4 (completed v1.0 installed-consumer baseline)
**Requirements**: CORE-09, REAL-03, CORE-10, CONS-03
**Success Criteria** (what must be TRUE):
  1. A host can query the exact rational frame cadence, indexed 8-bit color-number format and geometry, digital-joystick inputs and sample point, audio format and bounds, and applicable limits; absent capabilities, including snapshots, are explicitly unsupported.
  2. A consumer creates and loads the selected NTSC digital-joystick profile using a recorded reproducible public Muhtari pin and permitted owned diagnostic; after a refused load, the prior session remains usable with unchanged expected continuation behavior.
  3. The consumer submits joystick state at the documented sample point and advances bounded frame work; reported progress, indexed pixels, and audio match independent expected values, and declared buffer boundaries remain intact.
  4. A separate consumer configures, builds, and runs that session after the installed prefix is relocated, resolving public headers, libraries, and declared dependencies without source-tree, build-tree, or sibling-checkout paths.
**Plans:** 3/3 plans complete

Plans:
**Wave 1**
- [x] 05-01-PLAN.md — Run the installed Muhtari tracer with truthful metadata and independent two-port indexed/audio expectations.

**Wave 2**
- [x] 05-02-PLAN.md — Prove refused-load continuation, exact output/work boundaries, and ordinary oracle failure controls.

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 05-03-PLAN.md — Verify default-off package consumption and align the public example, contract, and reproduction evidence.

**Execution and verification seams**:

- Start with the smallest public-consumer run that can settle the exact pin, lawful diagnostic, indexed-output, cadence, and input mapping. The research pin is a source-inspected candidate, not an executed qualification. Resolve concrete feasibility gaps here before expanding the adapter.
- Keep one canonical upstream machine implementation and a thin libfuturo-owned adapter. Make only justified experimental source-API extensions for indexed values and rational cadence, keeping declarations, contract/profile documentation, existing profiles, examples, and assertions aligned. Keep the core optional to the base SDK dependency surface where packaging permits.
- Use public C calls for behavioral evidence; keep fixture construction/provenance separate from expected output values. Record the precise selected local source/toolchain/artifact profile. Reuse the existing installed-consumer isolation mechanism instead of creating a packaging-only phase.
- Carry automated checks with the slice through `./scripts/check.sh`. A successful normal session, a refused-load continuation comparison, bounded-buffer controls, and a deliberate indexed-output mismatch establish meaningful acceptance; the mismatch must fail the same independent comparator used by the normal run. Existing synthetic/Nesturbator behavior must remain covered after public contract changes.

### Phase 6: Durable Muhtari Progress and Verification

**Goal**: A host using the installed Muhtari artifacts can recover game-written battery progress in a fresh process, preserve its last committed save after a failed commit, and obtain an honest canonical verification result.
**Depends on**: Phase 5
**Requirements**: SAVE-05, SAVE-06, AUTO-04
**Success Criteria** (what must be TRUE):
  1. A host identifies the selected loaded content's battery media, copies stable owned bytes, and imports compatible bytes; wrong identity or extent is rejected before active save data changes, with a valid subsequent session confirming preservation.
  2. After one process commits game-written diagnostic battery bytes, a fresh process restores those exact bytes and demonstrates continued diagnostic progress against an independent expected result through the relocated installed consumer.
  3. A controlled host commit failure leaves the previous durable save intact; a fresh process can still recover it and continue the diagnostic, without treating a copied payload or dirty indication as a durable commit.
  4. One `./scripts/check.sh` invocation includes the Muhtari installed-session and save/restart proofs and reports missing, skipped, failed, and unsupported results distinctly; absent or unsuccessful required evidence cannot produce overall success.
  5. A deliberate output mismatch makes the independent oracle and the required canonical result fail, while the corresponding unmodified run succeeds.
**Plans**: 4/4 plans complete

Plans:

**Wave 1**
- [x] 06-01-PLAN.md — Trace Muhtari battery progress across a relocated installed consumer.

**Wave 2** *(depends on Wave 1; the two plans run independently)*
- [x] 06-02-PLAN.md — Reject incompatible saves and recover the prior commit after pre-rename failure.
- [x] 06-04-PLAN.md — Migrate all remaining profile and capability callers while preserving their default selections.

**Wave 3** *(depends on Wave 2)*
- [x] 06-03-PLAN.md — Require identity-bound save evidence and a calibrated save-oracle failure in the canonical check.

**Execution and verification seams**:

- Extend the Phase 5 consumer and moved-prefix route rather than substituting a source-linked persistence test. Verify the actual selected battery geometry and identity rules, import timing, owned copies, and fresh-process recovery through the public C boundary.
- Keep media serialization and host durability separate. Reuse the bounded host commit policy and controlled pre-commit failure mechanism where applicable; do not imply power-loss, OS-crash, post-commit, multi-writer, cross-core, or migration guarantees from this proof.
- Include happy, rejection, and failure paths with independently authored battery/progress expectations. Calibrate output mismatch and required-result aggregation using bounded controls, retaining cancellation/missing-evidence handling and existing distinct regression coverage without redundant harnesses.
- Plans must name executable checks, exact consumer seams, independent oracles, source/artifact identity, and structured automated coverage. The agent owns authorized local builds, checks, review, fixes, and bounded retests; no user-run verification task is expected. None of these checks has run for v1.1 yet.

## Scope and Evidence Limits

- Only the approved single NTSC digital-joystick Muhtari profile and permitted owned battery diagnostic are committed. Local macOS arm64 is the selected execution target; v1.0 qualification does not qualify Muhtari before it runs.
- Selected trusted cores remain in-process. Error handling is not crash isolation. Indexed values are color numbers, not grayscale or RGB; rational cadence is metadata, not host pacing or a wall-time guarantee.
- No snapshots, finer-time/state work, controller/region matrices, player/native/browser host delivery, hardware, other-platform qualification, stable API/ABI promise, software release, publication, sibling edits/workflows, or hosted dispatch is included. Existing safety stops and the spent hosted allowance remain in force.
- A newer Nesturbator pin would test same-core migration; finer-time/state and native/browser hosts test separate layers. Their promotion triggers remain in [PRODUCT-ROADMAP.md](PRODUCT-ROADMAP.md) and [v1.1 options research](research/v1.1-options.md), not this milestone.

## Coverage

| Requirement | Owning phase |
|-------------|--------------|
| CORE-09 | Phase 5 |
| REAL-03 | Phase 5 |
| CORE-10 | Phase 5 |
| SAVE-05 | Phase 6 |
| SAVE-06 | Phase 6 |
| CONS-03 | Phase 5 |
| AUTO-04 | Phase 6 |

All 7 approved v1.1 requirements map to exactly one phase. None is verified by roadmap creation.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 5. Installed Muhtari Session | v1.1 | 3/3 | Complete    | 2026-11-02 |
| 6. Durable Muhtari Progress and Verification | v1.1 | 4/4 | Complete    | 2026-11-02 |

Plan counts are determined during phase planning. Approval of this roadmap precedes phase discussion/planning/execution; there is no automatic phase advance.
