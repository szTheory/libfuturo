# Milestones

## v2.4 Browser Host Reliability Closeout (Completed: 2026-11-23; OpenGSD milestone; no software release or tag)

**Phases completed:** 1 phase, 2 plans, 4 tasks

**Key accomplishments:**
- Browser worktree and Mac player cleanup now attempt every owned cleanup operation without hiding the route result.
- The API 7 supervisor now distinguishes Docker CLI exit from stdio closure and refuses to qualify incomplete or timed-out process evidence.

**Verification and boundaries:** All three v2.4 requirements passed; Phase 13 verification passed 4/4 truths, Nyquist validation is compliant, and the integration audit found four connected flows with no blockers. The bounded Docker route observed both CLI exits and exact container removal, then failed browser readiness because the preserved bundle had no player factory export. It does not qualify the player. The unrelated full-suite failure at the app-bundle notice boundary was not rerun.

**Accepted technical debt:** T-11-13 remains medium and non-blocking. If Docker CLI exit/close cannot be observed after the bounded TERM/KILL wait, qualification fails closed, but the harness cannot prove the OS retired the direct child. See the [v2.4 audit](milestones/v2.4-MILESTONE-AUDIT.md). This OpenGSD milestone is complete with that limitation carried forward; no software release or tag was created.

**Stats:** 1 phase, 2 plans, 4 tasks; 25 files changed in the phase commit range (2,688 insertions, 194 deletions). Source LOC totals are not reported separately.

**What's next:** No unblocked successor is selected. Reassess the full portfolio when the Linux desktop target or an exact-source gate changes; then run `$gsd-new-milestone --ws browser-host`.

---

## v2.3 Mac Browser Player (Completed: 2026-11-22; no software release or tag)

**Delivered:** A local Muhtari v0.10.0/API 7 browser player and relocated package path, qualified in visible Chrome on native macOS arm64.

**Phases completed:** Phases 10–12.1 (4 phases, 10 plans, 17 tasks)

**Key accomplishments:**
- Added the distinct API 7 Web package and proved relocated public-API consumption while preserving the separate API 8 package identity.
- Qualified the local API 7 player in pinned visible Chrome on native macOS arm64: 10/10 scenarios, with local file selection and no upload or persistence.
- Preserved the separate Linux/amd64 API 8 Chrome regression route, which passed 8/8 scenarios on a different source tree.
- Improved player controls and profile guidance, then closed the localized picker clipping issue at 320 CSS pixels and actual 200% zoom.

**Verification and boundaries:** All four phase verifiers pass, all nine requirements are complete, all four Nyquist records are compliant, and the integration check connects six local flows. Hosted exact-source qualification remains pending. The Firefox one-attempt stop remains in force. The prior full scripts/check.sh run failed 89/90 CTests at the unrelated macOS product-bundle notice check and was not rerun.

**Known debt retained at close:** WR-01 and WR-02 cleanup warnings and the open medium T-11-13 Docker close-observation limitation remain in the [audit](milestones/v2.3-MILESTONE-AUDIT.md). The native report records mock-Keychain mode but does not establish system-Keychain isolation.

**Stats:** 4 phases, 10 plans, 17 tasks. File and LOC totals are not reported because the shared checkout contains mixed workstream changes and no isolated source diff is available.

**What's next:** Run $gsd-new-milestone to rank the full portfolio and select the next outcome; no product release or tag was created.

---

## v2.2 Firefox Browser Host Qualification (Stopped: 2026-11-12; no software release)

**Scope:** Add one exact Firefox/Gecko Linux/amd64 qualification row through the relocated Muhtari v0.12.0/API 8 NTSC/PAL consumer, preserve Chrome, and require the existing eight scenario outcomes with strict browser/source/artifact evidence. Phase 8 stopped at its single trusted-input attempt after a harness ordering defect; the correction passed local tests, Firefox was not retried, HOST-10/VERIFY-05 remain unqualified, and Phase 9 was not started.

**Phases:** Phase 8 stopped at the feasibility gate; Phase 9 remains unstarted. Hosted source/ref/workflow binding remains pending. Safari, mobile, hardware, other targets, release, tag and publication are out of scope.

**Decision context:** [v2.2 milestone context](milestones/v2.2-MILESTONE-CONTEXT.md) records the product/QA, harness, CI and primary-source review.

**Archive:** [v2.2 requirements](milestones/v2.2-REQUIREMENTS.md), [roadmap](milestones/v2.2-ROADMAP.md), [state](milestones/v2.2-STATE.md), and [phase history](milestones/v2.2-phases/).

---

## v2.1 PAL Playback in the Browser Host (Completed: 2026-11-12; no software release)

**Phases completed:** 2 phases, 6 plans, 10 tasks

**Key accomplishments:**
- Muhtari v0.12.0 browser package identity now binds the ordered NTSC/PAL profiles and compiles a guarded profile-aware C consumer.
- Muhtari’s released PAL profile now drives the browser raster, rational audio cadence and capability boundary, with stale session work retired on profile changes.
- The final-source installed-consumer route passes all eight pinned-Chrome scenarios on the first attempt, including PAL output, NTSC save persistence, and old-build save refusal/preservation/deletion/restore.
- Each browser scenario now proves which profile it exercised, with strict validation and privacy-safe aggregate reporting.
- The installed browser host now proves old-build save refusal, real no-save play, selected-only deletion, and current-build save restoration at zero guest progress.
- The browser guide now matches the exact profile and save contract, and the final committed source passes the complete local Chrome qualification route.

**Delivery boundary:** This closes the OpenGSD planning milestone only. No software tag, release, publication, hosted CI pass, or branch-protection pass is claimed.

---

## v2.0 Browser Battery Save Persistence (Completed: 2026-11-11; no software release)

**Phases completed:** 2 phases, 6 plans, 12 tasks

**Key accomplishments:**
- The installed browser consumer now observes Muhtari battery media through a bounded public copy after every successful guest advance and records the measured cost in sanitized pinned-Chrome evidence.
- A pinned current-source Chrome scenario proves battery save readback, same-origin reload, restore-before-advance, and an independently acknowledged 2/2 continuation.
- The pinned Chrome save route now proves real IndexedDB rollback, stale-writer rejection, refusal, privacy, and scoped deletion, while strict aggregation rejects incomplete or malformed evidence.
- The browser guide describes the qualified save identity and limits; the final rebuilt consumer passes all eight pinned Chrome scenarios with exact evidence metadata.

---

## v1.9 Browser Host Real-Core Proof (Completed: 2026-11-10; not released)

**Phases completed:** 3 phases, 10 plans, 12 tasks

**Key accomplishments:**
- Added an opt-in Muhtari-only Emscripten package for the exact v0.11.1/API 8 route. The existing native package identity remains separate, and the post-merge native regression route passes.
- The relocated LibFuturo web package now builds a public C consumer into JavaScript/WebAssembly and executes its positive and mismatch identity cases in a checksum-pinned Chrome for Testing browser.
- The relocated Muhtari consumer now loads a generated A78 fixture through a real browser host, verifies the 320×242 Canvas output, and fails closed on invalid content.
- The pinned browser host now maps focused controls to exact Muhtari inputs, advances one frame per rational deadline, and queues validated PCM only after trusted audio activation.
- The pinned browser consumer now pauses safely across hidden/pagehide transitions, stops the public instance exactly once, and exposes the approved keyboard-accessible session controls and status states.
- One relocated Muhtari consumer now runs seven serial Chromium scenarios with strict source, package, browser, and artifact identity plus a fail-closed aggregate validator.
- Browser evidence now binds the real CMake link command and served artifacts to a validated, clock-domain-aware report; only host finalization can mark qualification passed.
- Separate recurring native and Linux browser checks now use strict, tested workflow contracts and preserve the existing qualification commands.
- Exact Muhtari API 8 browser route documented with linked integration guidance and executable drift controls
- The reviewed browser host now passes the exact local route and both recurring first-attempt hosted checks.

---
