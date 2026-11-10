---
phase: 02-real-browser-host
verified: 2026-11-10T09:57:06Z
status: passed
score: 9/9 must-haves verified
covered_files:
  - .planning/workstreams/browser-host/phases/02-real-browser-host/02-01-PLAN.md
  - .planning/workstreams/browser-host/phases/02-real-browser-host/02-01-SUMMARY.md
  - .planning/workstreams/browser-host/phases/02-real-browser-host/02-02-PLAN.md
  - .planning/workstreams/browser-host/phases/02-real-browser-host/02-02-SUMMARY.md
  - .planning/workstreams/browser-host/phases/02-real-browser-host/02-03-PLAN.md
  - .planning/workstreams/browser-host/phases/02-real-browser-host/02-03-SUMMARY.md
  - scripts/check-browser-host-worktree.sh
  - scripts/check-browser-package.sh
  - tests/browser/cdp.mjs
  - tests/browser/host-lifecycle.tdd.test.mjs
  - tests/web-consumer/CMakeLists.txt
  - tests/web-consumer/consumer-host.js
  - tests/web-consumer/consumer.c
  - tests/web-consumer/consumer.html
covered_digest: "v4:sha256:3ad6cb1393cc49955cbe32f115991f2e4f14f121b8377c0013f9d933885d10b4"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 2: Real Browser Host Verification Report

**Phase Goal:** A user can run one bounded local A78 session through the installed public consumer in the selected Chromium build, with responsive keyboard control, profile-correct Canvas video, explicitly activated Web Audio and safe interruption/stop behavior.

**Verified:** 2026-11-10T09:57:06Z  
**Status:** passed  
**Re-verification:** No — initial phase-level verification. The existing 02-01-VERIFICATION.md is a plan-level report and has no carried gaps section.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | HOST-01: exact profile and size checks protect local-file reading/copying; empty, oversized, malformed and truncated files do not advance the guest; valid content can be retried, and private file data stays out of evidence and persistence. | ✓ VERIFIED | host-content report shows zero read/copy/load/progress for empty and oversized files, zero progress for malformed/truncated loads, successful valid retry and clean privacy scans. The exact final UI route also exercises accepted and refused content states. Final controller was inspected at tests/web-consumer/consumer-host.js. |
| 2 | HOST-02: focused Arrow/Space input maps to the five supported bits, ignores repeated keydown while preventing mapped browser defaults, and clears held input on focus or visibility loss. | ✓ VERIFIED | Refreshed host-input route passes all five bits, combined input, keyup, repeat suppression/default prevention, focus-loss clear and hidden clear. |
| 3 | HOST-02: rational profile cadence produces at most one serialized public advance per due callback, with no overlap or hidden-time catch-up. | ✓ VERIFIED | Refreshed host-input route reports rational cadence, exact 60 Hz scheduler probe, reentrant rejection, no catch-up and no hidden catch-up. Controller sequencing and generation checks were inspected. |
| 4 | HOST-03: the real host Canvas presents the profile's 320×242 indexed frame and matches independent raw-frame and pixel expectations; a mutated expected pixel is rejected. | ✓ VERIFIED | host-tracer browser report records raw INDEX8 oracle pass, Canvas oracle pass and rejection of the changed-pixel control. Current consumer still routes checked lf_advance video output through the Canvas renderer; the exact final UI route passes its rendered session state. |
| 5 | HOST-04: audio starts only after trusted Start/Resume, then bounded 48 kHz mono PCM and graph activity match independent expectations. | ✓ VERIFIED | Exact host-input-audio report records trusted activation, no context before Start, 48 kHz mono buffers, PCM/count oracle pass, active graph, bounded queue and rejected changed-sample control. It also preserves failed Start/Resume state and retry assertions. |
| 6 | HOST-04: audio interruption pauses guest work, clears input and retires queued sources; resumption requires an explicit user action. | ✓ VERIFIED | host-input-audio report records suspension pause, input clear, source retirement, no auto-resume and explicit-resume advancement. Physical speaker output is not inferred. |
| 7 | HOST-05: browser hiding and pagehide pause guest/audio work and clear input; after visibility returns, the session remains paused until explicit Resume, without catch-up. | ✓ VERIFIED | Refreshed host-lifecycle route records actual minimized hidden and normal visible transitions, pagehide cleanup, restored-visible-paused state, no hidden catch-up and explicit-resume advancement. |
| 8 | HOST-05: Stop invalidates scheduled work, destroys the public instance once, and stale callbacks make no later public calls. | ✓ VERIFIED | Refreshed host-lifecycle route records stop_destroys_once and stale_callback_no_calls; lifecycle implementation was inspected for generation invalidation before cancellation and release. |
| 9 | The approved host controls, focus, status, Canvas semantics, responsive layout and session-only warning are observable through the browser consumer. | ✓ VERIFIED | Exact final host-ui route records the semantic, layout, responsive, focus, color-mode, state-copy and interruption assertions; mobile/desktop captures were inspected by the committed UI review, which found no in-scope fixes (24/24). |

**Score:** 9/9 truths verified (0 present, behavior-unverified)

### Source Identity

The final product source is 1911a59955189e890ac7647f1e6843848561e44d. Current HEAD f63d9e8b86550310cd3c87fe06c814a3a8373796 adds five planning documents only; git diff --name-only 1911..HEAD contains no application source. The strict browser package report is from an archived clean HEAD at 1911a59, and the native check ran from the same source commit. The final UI route's synthetic snapshot tree matches the 1911 product tree. The refreshed input route uses a synthetic worktree-snapshot identifier because its wrapper snapshots the current worktree; its host-controller digest matches the final UI and strict-package reports (f064a0dd…392dbbf). Synthetic snapshot commit IDs are not treated as product source commits.

The preserved tracer/content runs predate some later host-controller changes. Their browser reports establish the frame oracle and file-refusal behavior; I also inspected the final controller and the exact final UI route's accepted/refused states. The product-source identity gates below qualify the exact shipped source/build identity.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| tests/web-consumer/consumer.html | Native browser controls and named playfield | ✓ VERIFIED | Contains the browser shell and loads the controller; UI route verifies names, order, focus and responsive layout. |
| tests/web-consumer/consumer-host.js | Local content, input, scheduling, Canvas, audio and lifecycle controller | ✓ VERIFIED | Substantive implementation; called by the shell and wired to the bridge. Final digest matches current input, UI, lifecycle, audio and strict package reports. |
| tests/web-consumer/consumer.c | Bounded public C bridge for profile/load/input/advance/output/destroy | ✓ VERIFIED | Uses public libfuturo headers and lf_* calls; built and exercised through relocated installed artifacts. |
| tests/web-consumer/CMakeLists.txt | Independent installed-consumer target | ✓ VERIFIED | Links the public web package target; package checks exercise relocation and path independence. |
| tests/browser/cdp.mjs | Pinned browser scenario driver | ✓ VERIFIED | Injects generated test fixtures through the native file input and checks live browser state, Canvas, input/audio and lifecycle outputs. |
| tests/browser/host-lifecycle.tdd.test.mjs | Deterministic lifecycle stale-callback control | ✓ VERIFIED | Wired into the lifecycle scenario and corroborated by browser report assertions. |
| scripts/check-browser-host-worktree.sh | Isolated allowlisted scenario route | ✓ VERIFIED | Preserves synthetic snapshot evidence and invokes the strict package scenario path without staging or committing the caller's worktree. |
| scripts/check-browser-package.sh | Clean archived-HEAD package/browser qualification | ✓ VERIFIED | No-argument strict route retained; exact archived source 1911a59 passes positive and identity-mismatch browser cases. |
| tests/installed-consumer/muhtari_oracle.h and docs/muhtari-session-fixture.md | Independent frame/PCM expectations and fixture definition | ✓ VERIFIED | Oracle literals and generated fixture metadata are independent of the host's observed output; changed-pixel/sample controls reject mutations. |

Plan must_haves.artifacts and must_haves.key_links are scalar strings, while the installed GSD helper expects structured mappings; its artifact/link query returned zero entries. I therefore checked the declared files and connections directly rather than interpreting that empty helper result as proof.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| consumer.html | consumer-host.js | Plain script load and native control handlers | ✓ WIRED | Live UI route exercises the controls and status states. |
| consumer-host.js | consumer.c | Emscripten bridge exports | ✓ WIRED | Browser scenarios observe bounded load, input, advance, output and destroy counters. |
| consumer.c | Installed public package | libfuturo/libfuturo.h, public lf_* calls and relocated CMake target | ✓ WIRED | Strict package route confirms relocated positive identity and refuses mismatch before content access. |
| cdp.mjs | Browser consumer | Pinned Chrome DevTools Protocol and generated native file input | ✓ WIRED | Preserved reports record actual page state, Canvas pixels, AudioContext graph and browser lifecycle events. |
| check-browser-host-worktree.sh | check-browser-package.sh | Allowlisted scenario forwarding | ✓ WIRED | Each named scenario produced its own pass report; strict no-argument archived-HEAD mode is separately retained. |

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| consumer-host.js → consumer.c → Canvas | selected bytes → public load/advance → INDEX8 frame → ImageData | Generated A78 fixture through native file input; real installed Muhtari package supplies the frame | Yes; raw frame and Canvas pixels match independent frozen literals; changed-pixel control fails | ✓ FLOWING |
| consumer-host.js → Web Audio | validated PCM → bounded AudioBufferSourceNode queue | Real public-core lf_advance output, checked against independent PCM/count oracle | Yes; exact rate, mono samples, queue bounds and live graph are observed | ✓ FLOWING |
| consumer.html | user-visible controls and status | Host state and browser-observed events | Yes; CDP checks live control/status changes and screenshots | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command / preserved route | Result | Status |
|---|---|---|---|
| File refusal, valid retry and privacy | host-content browser report | browser-pass; zero unintended guest progress; valid retry and privacy checks pass | ✓ PASS |
| Raw frame and Canvas oracle | host-tracer browser report | Raw and Canvas oracle pass; changed-pixel control rejected | ✓ PASS |
| Focused input and cadence | scripts/check-browser-host-worktree.sh host-input | Refreshed run exit 0; all input, repeat, serialization, cadence and hidden assertions pass | ✓ PASS |
| PCM and audio interruption | host-input-audio browser report | Exact sample oracle, graph, queue, failed-start/resume preservation and retry assertions pass | ✓ PASS |
| Visibility, pagehide, Stop and stale callback | host-lifecycle browser report | Refreshed run passes all required lifecycle assertions | ✓ PASS |
| UI contract and state flow | Exact final host-ui browser report | Pass; mobile and desktop captures included; all asserted layout, semantics and state facts true | ✓ PASS |
| Strict package qualification | scripts/check-browser-package.sh, report under build/browser-package/20261110T093155Z-97240/evidence/ | browser-pass at archived product source 1911a59; positive consumer and mismatch refusal pass | ✓ PASS |
| Native regression | ./scripts/check.sh, evidence under build/native-check/phase2-1911a59/ | CTest 40/40 and required result validation 51/51 at product source 1911a59 | ✓ PASS |

### Probe Execution

The plans declare browser feasibility and behavior routes rather than standalone scripts/*/tests/probe-*.sh files. The Wave 0 browser feasibility checks are preserved in the passing host-content route; the final task routes and phase-level gates are listed above. No phase-declared standalone probe path was missing.

### Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-01 | 02-01 | Local A78 selection, pre-copy limit, refusal without progress, valid retry | ✓ SATISFIED | host-content, final host-ui, current controller inspection |
| HOST-02 | 02-02 | Supported keyboard input, clearing, bounded rational cadence and no hidden catch-up | ✓ SATISFIED | Refreshed host-input report |
| HOST-03 | 02-01 | Canvas 2D video and independent fixture pixel/frame expectations | ✓ SATISFIED | host-tracer report and current renderer inspection |
| HOST-04 | 02-01, 02-02 | Trusted, bounded Web Audio PCM and interruption cleanup | ✓ SATISFIED | host-input-audio report |
| HOST-05 | 02-03 | Safe pause/restore/stop, exact-once destruction and stale callback guard | ✓ SATISFIED | Refreshed host-lifecycle report |

No Phase 2 requirements are orphaned. VERIFY-01, VERIFY-02 and DOC-01 are assigned to Phase 3 and remain pending; no Phase 2 gap is being deferred to them.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | No blocker or stub found in phase implementation files | — | The only return-null match is a browser test color-parsing helper; console.log matches are build-route path diagnostics. No unreferenced TODO/FIXME/XXX markers or placeholder implementation found. |

The committed code review reports no actionable findings; security review has zero open threats. The UI review scores the approved UI contract 24/24 and reports no required fixes. The independent frame/PCM controls avoid circularly using observed output as their own oracle.

### Decision Coverage

No trackable phase decisions were present in 02-CONTEXT.md; decision coverage is 0/0, with no unhonored decisions.

### Human Verification Required

None. The approved UI specification defines the visual acceptance contract; the pinned browser route checks the rendered layout, focus, color modes and responsive states, and the independent UI review inspected the mobile/desktop screenshots with no in-scope fixes. Behavioral routes exercise the complete in-scope content-to-session-to-stop path.

### Scope Limits

Evidence qualifies one pinned Chrome for Testing Headless Shell build (157.0.8103.50) on Ubuntu 24.04.5/Linux amd64. Physical speaker output, other browsers/platforms and full game-content accessibility are not claimed. BFCache restoration is also not claimed: the pinned delegate reported pageshow.persisted=false and BackForwardCacheDisabledForDelegate/BrowsingInstanceNotSwapped; required minimize/restore and pagehide lifecycle behavior passed independently.

### Gaps Summary

No in-scope gaps found. All five roadmap success criteria and HOST-01 through HOST-05 are verified against the implementation and passing preserved browser routes. The strict browser package and native regression gates bind to the exact product source commit 1911a59955189e890ac7647f1e6843848561e44d; the later HEAD change is documentation-only. 02-VALIDATION.md is Nyquist-compliant because every mapped task route and both phase-level gates pass.

---

_Verified: 2026-11-10T09:57:06Z_  
_Verifier: gsd-verifier agent_

