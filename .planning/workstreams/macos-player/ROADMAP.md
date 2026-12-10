# Roadmap: libfuturo

## Milestones

- 🚧 **v1.6 Shareable Player Support Reports** — roadmap created 2026-12-09; Phases 16–19.
- ✅ **v1.5 Player Repro and Diagnostics** — completed and archived 2026-12-09. See the [archived roadmap](milestones/v1.5-ROADMAP.md) and [milestone audit](milestones/v1.5-MILESTONE-AUDIT.md).
- ✅ **v1.4 — Experimental Nesturbator Support in the macOS Player** — completed and archived 2026-12-07. See the [archived roadmap](milestones/v1.4-ROADMAP.md) and [milestone audit](milestones/v1.4-MILESTONE-AUDIT.md).
- ✅ **v1.3 — Linux Profile-Aware Reference Host** — completed and archived 2026-12-06. See the [archived roadmap](milestones/v1.3-ROADMAP.md) and [milestone audit](milestones/v1.3-MILESTONE-AUDIT.md).
- ✅ **v1.2 — Unified macOS Reference Player: GabbaBoy DMG** — completed and archived 2026-11-20. See the [archived roadmap](milestones/v1.2-ROADMAP.md).
- ✅ **v1.1 — A78 Console Select Support** — completed and archived 2026-11-19. See the [archived roadmap](milestones/v1.1-ROADMAP.md).
- ⏸ **v1.0 — Native macOS A78 Dogfood App** — Phase 1 complete. Exact-source and notarization gates remain pending in the [archived roadmap](milestones/v1.0-ROADMAP.md).

## v1.6 — Shareable Player Support Reports

## Overview

Turn the v1.5 opt-in local diagnostics bundle into a support surface a user can actually share. Add session-independent failure-path records, a human-readable plus versioned machine-readable support report with bounded timing evidence, local clipboard and save-panel sharing, and bounded retention controls. Everything stays local and user-triggered.

Failure-path capture is first because the diagnostics writer currently requires session identity at init and a failure record needs a session-independent shape; that is the riskiest contract change. Report generation and the clipboard copy follow because both failure and session records feed the report pair, and the copy action gives the owner a usable share result at phase 2 of 4. Save and retention follow because they need the report artifacts. Product-boundary and documentation closure stays last because it proves the complete shipped surface.

See the [approved requirements](REQUIREMENTS.md), the [v1.5 due diligence](research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md), and [SEED-261206-yg6](../../seeds/SEED-261206-yg6-shareable-player-diagnostics.md).

### Settled boundaries

- Local-only and user-triggered: no upload, network listener, background reporting, crash handler, or screen capture is added or claimed.
- Content is identified only by a lowercase SHA-256 digest and bounded byte length; reports and failure records exclude ROM/save bytes, raw content paths or filenames, credentials, and unrelated machine identifiers.
- The installed Experimental NES route, its Nesturbator v0.1.20 `nesturbator-ntsc-v1` profile, and the existing generated-NROM evidence remain unchanged.
- No new core, profile, platform, or third-party dependency is added.
- No public software release, product tag, or new hosted qualification is created by this milestone.

## Phases

- [x] **Phase 16: Failure-Path Evidence Capture** - Produce and recover bounded support evidence when content fails to open or the player exits abnormally. (completed 2026-12-10)
- [x] **Phase 17: Support Report Generation and Copy** - Generate versioned human and machine reports with identities, failure detail, bounded timing evidence, and a clipboard copy action. (completed 2026-12-10)
- [x] **Phase 18: Save, Retention, and Verification** - Save the report pair locally, manage bounded retained diagnostics, and prove the complete route. (completed 2026-12-10)
- [x] **Phase 19: Product Boundary and Documentation Closure** - Prove the shipped player exposes only the approved support surface and document its limits. (completed 2026-12-10)

## Phase Details

### Phase 16: Failure-Path Evidence Capture

**Goal**: A user can produce bounded, session-independent support evidence when content fails to open and recover incomplete capture evidence after an abnormal exit, with no playback session and no claim that an in-app logger captured the crash.

**Depends on**: Nothing

**Requirements**: FAIL-01, FAIL-02

**Success Criteria** (what must be TRUE):

1. The installed player produces a bounded support record for each named failure stage — content read, profile/identity rejection, and core/session creation — naming the stage and the specific error, and creates no playback session or core for a failed open.
2. The failure record is session-independent: it can be written before or without a session, and it contains player/build identity, core/profile identity, the content SHA-256 digest and bounded byte length, with no raw content path, filename, ROM/save bytes, credentials, or unrelated machine identifier.
3. On the next launch after a simulated abnormal exit during an active capture, the player detects the incomplete bundle, labels it as incomplete in-app evidence, and offers the user a way to inspect or export it without claiming the crash itself was captured.
4. Automated installed-player checks inject each named failure stage and an abnormal-exit recovery, accept the new session-independent record shape, and reject records that omit the stage/error or exceed the bundle bounds.
5. The existing v1.5 opt-in capture, bundle, and finalize contract continues to pass unchanged; extending the writer for failure records does not regress the diagnostics route.

**Plans:** 3/3 plans complete

Plans:
**Wave 1**
- [x] 16-01-PLAN.md — Failure bundle contract: manifest kind, fixed-schema failure.json, last-N ring, fail-closed redaction, verifier coverage.

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 16-02-PLAN.md — Real open-failure capture for content-read, profile-rejection, and session-create, plus alert inspect/reveal.

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 16-03-PLAN.md — Next-launch incomplete-evidence recovery, one-offer preference, menu item, docs contract.

**UI hint**: yes

### Phase 17: Support Report Generation and Copy

**Goal**: A user can generate one complete support report pair — a human-readable summary and a versioned machine-readable document — for a failed open or a captured session, with bounded timing evidence and the settled privacy contract, and can copy the redacted summary to the clipboard.

**Depends on**: Phase 16

**Requirements**: RPT-01, RPT-02, RPT-03, PRIV-03, SHR-01

**Success Criteria** (what must be TRUE):

1. The installed player generates one human-readable support report containing player/build identity, core and profile identity, content digest and bounded byte length, failure stage and error chain where a failure occurred, and a bounded recent-event summary.
2. The human report includes a bounded frame-pacing and input-to-present timing summary derived from recorded events, with explicit units and a stated measurement boundary that excludes physical-display and input-to-photon latency claims.
3. A versioned machine-readable JSON report is produced alongside the human summary with the same identities, failure stage, and bounds, and a maintainer or AI assistant can parse it without reading the human text.
4. Report content excludes ROM/save bytes, raw content paths or filenames, credentials, and unrelated machine identifiers; content is identified only by digest and bounded length, and the report surface links no upload, network, or screen-capture facility.
5. From the player menu, the user can copy the redacted support summary to the clipboard, receives confirmation feedback, and the action performs no network or upload; automated installed-player checks accept the versioned report shapes for failure and session records, reject malformed, over-limit, foreign, or privacy-leaking variants, and prove the copy path.

**Plans:** 3/3 plans complete

Plans:
**Wave 1**
- [x] 17-01-PLAN.md — Report pair contract, deterministic timing summary, manifest `report_schema`, and independent verifier coverage for capture and failure bundles.

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 17-02-PLAN.md — Copy Support Report menu action with non-modal confirmation, installed-player copy journey, report-pair boundary assertions, and measured timeout.

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 17-03-PLAN.md — Report-write-failure hardening, no-partial-report proof, verifier/writer constant cross-check, and in-phase docs with pinned facts.

**UI hint**: yes

### Phase 18: Save, Retention, and Verification

**Goal**: A user can save the redacted support report pair locally and manage retained diagnostics, and the canonical installed-player route proves the complete support-report behavior.

**Depends on**: Phase 17

**Requirements**: SHR-02, RET-01, RET-02, VER-01

**Success Criteria** (what must be TRUE):

1. From a save panel, the user can save the text and JSON report pair to a chosen location; the player confirms exactly what was written, and cancelling leaves no partial artifacts.
2. Starting a capture prunes older bundles so at most 10 remain, never deleting the bundle just created or one the user is inspecting.
3. After confirmation, the player deletes all local diagnostics from the menu and reports what was removed.
4. The canonical installed-player route proves report generation, failure-path capture, clipboard and save output, pruning, and delete-all through injectable seams; its contract verifier accepts the new record shapes and rejects malformed, over-limit, foreign, or privacy-leaking variants.

**Plans:** 3/3 plans complete

Plans:
**Wave 1**
- [x] 18-01-PLAN.md — Save pair end-to-end: Foundation-only export helper, save-panel seam, no-partial publication, and the verify-save oracle.

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 18-02-PLAN.md — Retention store and prune before capture start and failure-record creation, protecting the inspected bundle.

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 18-03-PLAN.md — Two-step delete-all with partial-failure reporting, canonical route closure, verifier reject matrix, and in-phase docs pins.

**UI hint**: yes

### Phase 19: Product Boundary and Documentation Closure

**Goal**: The shipped player is proven to expose only the approved support-report controls and link no broader surface, and the user and maintainer documentation states the local-only, bounded, redacted contract.

**Depends on**: Phase 18

**Requirements**: VER-02

**Success Criteria** (what must be TRUE):

1. Product-boundary checks on the shipped binary prove the new controls — copy support summary, save report pair, and delete all diagnostics — and the approved copy are present.
2. The shipped binary links no upload, network, screen-capture, or crash-handler surface, and the diagnostics test route and test-only seams are excluded from the product.
3. The user guide and maintainer notes document the local-only, user-triggered, bounded, redacted support-report contract, the 10-bundle retention limit, and every excluded surface; docs-contract checks pin those facts.
4. The final canonical check passes on the exact delivered source, and the installed app launches with the support controls available and no diagnostics recording until the user starts one.

**Plans:** 1/1 plans complete

Plans:
**Wave 1**
- [x] 19-01-PLAN.md — Shipped-binary support controls, crash/network/capture exclusions, launch idleness, and the documented redacted contract.

**UI hint**: yes

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 16. Failure-Path Evidence Capture | 3/3 | Complete    | 2026-12-10 |
| 17. Support Report Generation and Copy | 3/3 | Complete    | 2026-12-10 |
| 18. Save, Retention, and Verification | 3/3 | Complete    | 2026-12-10 |
| 19. Product Boundary and Documentation Closure | 1/1 | Complete    | 2026-12-10 |
