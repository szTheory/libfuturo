# Roadmap: libfuturo

## Milestone v1.3 — NES Through LibFuturo

**Status:** Approved; Phase 9 discussion has not started.
**Goal:** Qualify one released Nesturbator NTSC profile through a relocated installed LibFuturo consumer and LibFuturo-owned native host, using one licensed gameplay scenario and an independent oracle.
**Phase numbering:** Continues from v1.2 Phase 8; this milestone uses Phases 9–10.

**Hard external gate:** The candidate-specific published receipt and required exact-candidate/resulting-main CI evidence are not established by current evidence. Public research found the v0.1.12 release record, but it does not establish the requested candidate profile/scenario receipt; no CI status was queried. Phase 9 must stop before version-specific work if the complete receipt and passing upstream results are unavailable. Do not substitute v0.1.12, trigger upstream CI, or call preparation work NES qualification.

### Phase 9: Released Package Gate and Installed Consumer

**Goal:** Verify the selected released package and establish a clean, relocatable macOS arm64 consumer before making a gameplay claim.

**Requirements:** GATE-01, GATE-02, PKG-01

**External dependency:** The candidate's immutable package/source/build identity, version-bound profile, licensed scenario and terms, and passing exact-candidate and resulting-main CI results must be published. Until then, Phase 9 is blocked at the gate; no version-specific dependency, fixture or profile assumption may be introduced.

**Success Criteria** (what must be TRUE):
1. A published receipt identifies the exact package/source/build, profile and licensed scenario, with digest and permitted-use/notice terms.
2. The receipt links complete, passing exact-candidate and resulting-main CI results to the selected release identity.
3. A separate macOS arm64 consumer builds against the exact released Nesturbator and installed LibFuturo packages and still resolves its headers, libraries and dependencies after relocation without source, build or staging paths.

### Phase 10: Licensed NES Gameplay Proof

**Goal:** Run the receipt's licensed scenario through a LibFuturo-owned native host and prove its expected gameplay result through an independent oracle.

**Requirements:** HOST-08, HOST-09, GAME-01, EVID-01, EVID-02, AUTO-05, PACE-01, HOST-10

**Depends on:** Phase 9 passing its external receipt, CI and relocated-consumer gates.

**Success Criteria** (what must be TRUE):
1. The host loads only the receipt's licensed scenario through public `lf_*` calls and uses the exact released profile's supported capabilities.
2. The host applies the defined logical input at the documented sample point and captures actual guest progress and profile-declared output within metadata and buffer limits; an independent oracle confirms the expected gameplay result.
3. Run evidence binds the package receipt/digest, source/build/profile, scenario/license, installed LibFuturo artifacts, consumer/host binaries, selected target and run reports.
4. The same acceptance path rejects wrong identities or fixture terms, wrong expected results, invalid output metadata/capacity, absent or failed evidence, and failed cleanup.
5. The host uses declared cadence, or manual stepping when cadence is absent; success and error paths perform ordered shutdown and process exit, and the canonical local check requires the route and fails closed.

## Out of Scope

Playstead adoption, browser or additional platform/profile support, hardware accuracy, broad NES/game compatibility, machine snapshots, replay/rollback, crash isolation, stable API/ABI claims, software release, LibFuturo hosted CI, and upstream repository changes or CI dispatch.

## Previous Milestones

- ✅ **v1.0 Initial experimental native headless integration** — Phases 1–4 shipped 2026-11-01. [Roadmap](milestones/v1.0-ROADMAP.md) · [requirements](milestones/v1.0-REQUIREMENTS.md) · [audit](milestones/v1.0-MILESTONE-AUDIT.md)
- ✅ **v1.1 Muhtari Second-Core Contract Proof** — Phases 5–6 shipped 2026-11-02. [Roadmap](milestones/v1.1-ROADMAP.md) · [requirements](milestones/v1.1-REQUIREMENTS.md) · [audit](milestones/v1.1-MILESTONE-AUDIT.md)
- ✅ **v1.2 Native Interactive Host** — Phases 7–8 shipped 2026-11-03. [Roadmap](milestones/v1.2-ROADMAP.md) · [requirements](milestones/v1.2-REQUIREMENTS.md) · [audit](milestones/v1.2-MILESTONE-AUDIT.md)
