# Native macOS player milestones

## v1.6 Shareable Player Support Reports (Shipped: 2026-12-10)

**Phases completed:** 4 phases, 10 plans, 29 tasks

**Key accomplishments:**
- Session-independent failure bundles through the existing diagnostics writer: manifest kind, fixed-schema failure.json, last-32 event ring, fail-closed message redaction, and a kind-branched verifier.
- Real content-read, profile-rejection, and session-create open failures each write a verifier-accepted, session-independent failure bundle before the alert, with a bounded last-32 event witness, an attempted profile, digest-only content, and a Show Diagnostics reveal action.
- Abnormal-exit recovery that detects an INCOMPLETE bundle on the next launch, labels it incomplete in-app evidence, offers Show in Finder exactly once per bundle, keeps a menu item enabled while evidence exists, and leaves the bundle byte-for-byte unchanged.
- Versioned report.json/report.txt pair generated at capture and failure finalize, with a deterministic timing summary and an independent stdlib verifier that recomputes every reported fact.
- A Game menu action copies the redacted report.txt to the clipboard verbatim with a non-modal announcement, backed by bounded private-file reads and native journeys that prove byte equality, zero-event validity, failure-record copying, and unchanged evidence.
- A report-write failure can no longer publish a partial report: the capture keeps an accepted interrupted shape, the failure record publishes nothing, verifier bounds are mechanically tied to the writer, and the shipped report/copy/privacy facts are documented and pinned.
- A user can save the finalized report.txt/report.json pair into a chosen folder with exact confirmation, atomic replacement, and no partial artifacts on cancel or failure — proven end-to-end by the installed player and a standalone saved-pair verifier.
- Starting a capture or recording an open failure now prunes older diagnostics bundles to a 10-bundle cap — oldest finalized first, incomplete only after, and never the bundle the user is inspecting.
- Delete All Local Diagnostics now requires a second confirmation, deletes every bundle and the root with exact count/bytes/incomplete reporting, and the canonical installed-player route proves all 27 journeys including a saved failure pair.
- The shipped saved-build boundary now proves the four support-report controls, rejects crash-handler and launch-time capture surfaces, and the user and maintainer docs state and pin the local-only contract on the exact delivered source.

---

## v1.5 Player Repro and Diagnostics (Shipped: 2026-12-09)

**Phases completed:** 3 phases, 8 plans, 17 tasks

**Key accomplishments:**
- The installed NES test app now emits an attributable three-checkpoint replay report beside an independent relocated-package result.
- The relocated public consumer and installed test app now replay the same supplied NES scenario and compare independently attributed guest observations.
- Installed NES replay now produces bounded, correlated event and frame evidence while preserving independent correctness checks.
- Failed NES replays now preserve compact local diagnostics, and native CI uploads the same validated bundle for three days.
- Always-compiled, off-by-default diagnostics writer and LFHostSession observer seam that turn Phase 14's test-only evidence mechanics into a production capture path, with a private bundle, JSONL sidecar, atomic finalize, and at-open content digest.
- Opt-in Game-menu diagnostics with a footer recording indicator, exact approved alerts and announcements, finalize-on-open/quit, deterministic core/app frame pairs, and a seven-journey supervised native CTest that the Phase 15 verifier accepts.
- A stdlib-only Python oracle that accepts exactly the three diagnostics bundle shapes `LFHostDiagnostics` can emit and rejects every malformed, over-limit, non-private, foreign, or privacy-leaking variant, wired into the installed-host CTest suite as `diagnostics_evidence_contract`.
- The product-boundary checker now proves the shipped player exposes the diagnostics controls and approved copy, rejects the diagnostics test route, compiles LFHostDiagnostics.m with LF_HOST_DIAGNOSTICS only, and links no screen-capture or network surface; the maintainer guide states the local, bounded, redacted contract and the docs gate pins each fact.

---

## v1.4 Experimental Nesturbator Support in the macOS Player (Complete: 2026-12-07)

**Phases completed:** 2 phases, 6 plans, 11 tasks

**Key accomplishments:**
- Phase 11's historical v0.1.15 package consumer established the exact-release and relocation pattern.
- Phase 12 refreshed that route to Nesturbator v0.1.20, whose published receipt and archive passed digest, attestation, relocated-consumer, and refusal checks.
- The installed macOS player uses that v0.1.20 package; generated NROM playback passed 39 native tests, and all 14 installer controls passed.
- The signed app at `~/Applications/LibFuturo.app` passed exact install readback and launch checks.

**Support boundary:** The app remains **Experimental NES**. The acceptance scope covers generated NROM content and one NTSC profile, not broad game/board compatibility or persistent NES saves. No public software release or product tag was created.

See the [milestone audit](milestones/v1.4-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.4-ROADMAP.md), [archived requirements](milestones/v1.4-REQUIREMENTS.md), and [phase evidence](milestones/v1.4-phases/).

---

## v1.3 Linux Profile-Aware Reference Host (Completed: 2026-12-06)

**Status:** OpenGSD milestone complete. No public software release or product tag was created.

**Closeout:** Override closeout. The milestone audit passed 11/11 requirements, 4/4 phase verifications, 3/3 integration handoffs, and 3/3 end-to-end flows. Four open artifacts (one partial quick task and three dormant seeds) were acknowledged and deferred; see the workstream [state](STATE.md#deferred-items).

**Known verification overrides:** 4 newly acknowledged, 0 carried forward (see [deferred items](STATE.md#deferred-items)).

**Phases completed:** 4 phases, 20 plans, 17 completed summaries, and 40 declared plan tasks/operation steps. The runtime summary-only counter found five task markers; many operational summaries do not repeat their plan task counts.

**Key accomplishments:**
- Qualified the pinned API 7 A78 and DMG profiles through source and relocated installed consumers, including refusal controls and the coverage matrix.
- Selected SDL 3.4.20 after the original Ubuntu desktop passed native window, picker, and audio probes; verified temporary access grants were removed.
- Delivered an installed-package Linux player for both profiles, with tested content routing, controls, output, replacement, and shutdown behavior.
- Passed DMG save recovery and the real Ubuntu desktop journey, then separately passed hosted qualification bound to its approved source and artifacts.

**Evidence limits:** Qualification covers generated fixtures on Ubuntu 24.04 x86_64 and software audio submission. It does not establish physical audio audibility or wider Linux compatibility.

See the [milestone audit](milestones/v1.3-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.3-ROADMAP.md), [archived requirements](milestones/v1.3-REQUIREMENTS.md), and [phase evidence](milestones/v1.3-phases/).

---

## v1.2 Unified macOS Reference Player: GabbaBoy DMG (Completed: 2026-11-20)

**Status:** OpenGSD milestone complete; no software release or product tag was created.

**Phases completed:** 3 phases, 12 plans, 20 tasks

**Key accomplishments:**
- Fresh source and relocated installed consumers pass for the pinned GabbaBoy DMG profile.
- Profile-aware result checks stop contradictory SDK metadata before native output while preserving both valid DMG STOP behaviors.
- The fixture-free macOS player now contains its failed-open feedback and retry flow plus ordered close and quit cleanup, with binary checks tied to implementation call sites.
- Window close and app-menu quit now join the retiring session's serialized teardown during content replacement.
- Local DMG battery saves restore an independent guest checkpoint in a fresh app process; failure recovery and the player guide are verified.

See the [milestone audit](milestones/v1.2-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.2-ROADMAP.md), and [archived requirements](milestones/v1.2-REQUIREMENTS.md).

---

## v1.1 A78 Console Select Support (Completed: 2026-11-19)

**Status:** OpenGSD milestone complete; no software release or product tag was created.

**Phases completed:** 1 phase, 4 plans, 9 tasks

**Key accomplishments:**
- The exact pinned API 7 core and generated guest passed the Select pulse gate with the documented 800/801 full-frame cadence.
- Public API 7 NTSC Select is proven through source and relocated installed consumers using the generated guest oracle.
- API 8 NTSC and PAL refuse Select while the SDK guide and example describe the normal API 7 NTSC contract.
- The macOS Game menu sends a one-advance Select pulse through the serialized host session, with automated NTSC behavior and PAL absence checks.

See the [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md), [archived roadmap](milestones/v1.1-ROADMAP.md), [requirements](milestones/v1.1-REQUIREMENTS.md), and [phase evidence](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md).

## Current direction

v1.4 Experimental Nesturbator Support in the macOS Player is complete and archived. v1.5 Player Repro and Diagnostics is now active, with approved requirements and a three-phase roadmap awaiting approval in [ROADMAP.md](ROADMAP.md); its accepted research and capture boundary remain in [due diligence](research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md). Browser-host, Playstead, machine-state, and core-profiles retain their independent status and gates.

## Earlier milestone still incomplete

- **v1.0 — Native macOS A78 Dogfood App** (Phase 1 complete; Phase 2 release gates pending). Do not treat local development installation as a release. Exact source/ref/workflow mapping and notarization access remain required. Its [context](milestones/v1.0-MILESTONE-CONTEXT.md), [state](milestones/v1.0-STATE.md), [requirements](milestones/v1.0-REQUIREMENTS.md), [roadmap](milestones/v1.0-ROADMAP.md), and [phases](milestones/v1.0-phases/) remain preserved.
