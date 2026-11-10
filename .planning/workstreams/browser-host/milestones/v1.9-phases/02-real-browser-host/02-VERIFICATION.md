---
phase: 02-real-browser-host
verified: 2026-11-10T22:35:31Z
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
covered_digest: "v4:sha256:8cacd7f0a02be5d055e52ef48e0fb76746adc103c24eebf8a80d13f0d8570c72"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: "9/9"
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 2: Real Browser Host Verification Report

**Phase Goal:** A user can run one bounded local A78 session through the installed public consumer in the selected Chromium build, with responsive keyboard control, profile-correct Canvas video, explicitly activated Web Audio and safe interruption/stop behavior.

**Verified:** 2026-11-10T22:35:31Z
**Status:** passed
**Re-verification:** Yes — refreshed the stale source fingerprint against the final exact candidate. The prior phase report had no carried gaps, and no behavior regression was found.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | HOST-01: exact profile and size checks protect local-file reading/copying; empty, oversized, malformed and truncated files do not advance the guest; valid content can be retried, and private file data stays out of evidence and persistence. | ✓ VERIFIED | Exact candidate `51a639c` browser aggregate: `host-content` and `host-ui` both pass; the host-content report asserts zero unwanted reads/copies/loads/progress, valid retry, and privacy checks. Current controller checks profile and size before `arrayBuffer()` and checks read length again before the Wasm copy. |
| 2 | HOST-02: focused Arrow/Space input maps to the five supported bits, ignores repeated keydown while preventing mapped browser defaults, and clears held input on focus or visibility loss. | ✓ VERIFIED | Exact candidate aggregate `host-input` passes with five-bit/combined input, key release, repeat default prevention, focus/hidden clear, and no hidden catch-up. |
| 3 | HOST-02: rational profile cadence produces at most one serialized public advance per due callback, with no overlap or hidden-time catch-up. | ✓ VERIFIED | Exact candidate aggregate `host-input` passes. The controller compares rational deadlines, drops overdue intervals, and checks generation/state before callbacks can advance. |
| 4 | HOST-03: the real host Canvas presents the profile's 320×242 indexed frame and matches independent raw-frame and pixel expectations; a mutated expected pixel is rejected. | ✓ VERIFIED | Exact candidate aggregate `host-tracer` passes raw INDEX8 and Canvas comparisons and rejects the deliberately changed pixel. The C bridge uses the frozen oracle in `tests/installed-consumer/muhtari_oracle.h`. |
| 5 | HOST-04: audio starts only after trusted Start/Resume, then bounded 48 kHz mono PCM and graph activity match independent expectations. | ✓ VERIFIED | Exact candidate aggregate `host-input-audio` passes trusted-activation gating, 48 kHz mono buffer checks, independent sample/count oracle, bounded queue and graph activity; injected failed Start/Resume paths preserve state and allow retry. |
| 6 | HOST-04: audio interruption pauses guest work, clears input and retires queued sources; resumption requires an explicit user action. | ✓ VERIFIED | Exact candidate aggregate `host-input-audio` passes interruption pause, input clear, source retirement, no auto-resume and explicit-resume advancement. Physical speaker output is not inferred. |
| 7 | HOST-05: browser hiding and pagehide pause guest/audio work and clear input; after visibility returns, the session remains paused until explicit Resume, without catch-up. | ✓ VERIFIED | Exact candidate aggregate `host-lifecycle` passes browser-minimize hidden and normal visible events, pagehide cleanup, restored-visible-paused state and explicit-resume behavior. |
| 8 | HOST-05: Stop invalidates scheduled work, destroys the public instance once, and stale callbacks make no later public calls. | ✓ VERIFIED | Exact candidate aggregate `host-lifecycle` passes destroy-once and stale-callback no-call assertions. The controller increments the generation before cancelling/releasing; the lifecycle test drives the captured stale callback. |
| 9 | The approved host controls, focus, status, Canvas semantics, responsive layout and session-only warning are observable through the browser consumer. | ✓ VERIFIED | Exact candidate aggregate `host-ui` passes the named control, focus, status, semantic, responsive-layout and warning checks. I inspected the current-candidate mobile and desktop captures; their content and spacing match the approved UI contract. |

**Score:** 9/9 truths verified (0 present, behavior-unverified)

### Source Identity

The exact candidate is commit `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, tree `665c6e7a0e5e002b321687e9a774e78755a8d9b9`, from a clean isolated checkout. The final browser report classifies it as `archived-head`; the seven named reports all record attempt 1, no retries, and `pass`. The planning checkout has a different HEAD and uncommitted source synchronization, so it is not described as the build source. The covered browser host files were compared byte-for-byte with the isolated candidate. The local browser aggregate is preserved at `build/browser-package/20261110T215551Z-39240/evidence/browser-qualification.json` in that candidate checkout; its source commit/tree match the exact candidate above, and its aggregate SHA-256 is recorded as `abc027be7239a2a0cdf04a003b29145c1328f5490004811ad4ddfa75ea6c4d96` in `03-HOSTED-EVIDENCE.md`.

The earlier Phase 2 reports and native run used product source `1911a59955189e890ac7647f1e6843848561e44d`; those results remain historical. The current candidate's canonical browser and native routes supersede them for the changed source files without repeating the full run. The exact candidate browser aggregate contains all seven scenarios: `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, and `host-ui`.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| tests/web-consumer/consumer.html | Native browser controls and named playfield | ✓ VERIFIED | Contains the browser shell and loads the controller; UI route verifies names, order, focus and responsive layout. |
| tests/web-consumer/consumer-host.js | Local content, input, scheduling, Canvas, audio and lifecycle controller | ✓ VERIFIED | Substantive implementation; called by the shell and wired to the bridge. Final digest matches current input, UI, lifecycle, audio and strict package reports. |
| tests/web-consumer/consumer.c | Bounded public C bridge for profile/load/input/advance/output/destroy | ✓ VERIFIED | Uses public libfuturo headers and lf_* calls; built and exercised through relocated installed artifacts. |
| tests/web-consumer/CMakeLists.txt | Independent installed-consumer target | ✓ VERIFIED | Links the public web package target; package checks exercise relocation and path independence. |
| tests/browser/cdp.mjs | Pinned browser scenario driver | ✓ VERIFIED | Current exact candidate runs all seven scenarios against the relocated consumer, with live state, Canvas, input/audio and lifecycle assertions. |
| tests/browser/host-lifecycle.tdd.test.mjs | Deterministic lifecycle stale-callback control | ✓ VERIFIED | Wired into the lifecycle scenario and corroborated by browser report assertions. |
| scripts/check-browser-host-worktree.sh | Isolated allowlisted scenario route | ✓ VERIFIED | Preserves synthetic snapshot evidence and invokes the strict package scenario path without staging or committing the caller's worktree. |
| scripts/check-browser-package.sh | Clean archived-HEAD package/browser qualification | ✓ VERIFIED | No-argument route passes from the clean archived-head candidate `51a639c`; source/build/core/profile/browser identities and all seven scenarios are recorded. |
| tests/installed-consumer/muhtari_oracle.h and docs/muhtari-session-fixture.md | Independent frame/PCM expectations and fixture definition | ✓ VERIFIED | Oracle literals and generated fixture metadata are independent of the host's observed output; changed-pixel/sample controls reject mutations. |

The plans encode artifact and link must-haves as scalar strings, so the installed structured artifact/link helper does not enumerate them. I checked the declared files and connections directly rather than treating the helper's empty result as proof.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| consumer.html | consumer-host.js | Plain script load and native control handlers | ✓ WIRED | Current-candidate `host-ui` report exercises controls, statuses, responsive layout and canvas semantics. |
| consumer-host.js | consumer.c | Emscripten bridge exports | ✓ WIRED | Current-candidate scenario reports observe bounded load, input, advance, output and destroy counters. |
| consumer.c | Installed public package | libfuturo/libfuturo.h, public lf_* calls and relocated CMake target | ✓ WIRED | Current strict package route builds the public consumer from relocated artifacts and exercises positive/mismatch identity cases. |
| cdp.mjs | Browser consumer | Pinned Chrome DevTools Protocol and generated native file input | ✓ WIRED | Current reports record live page state, Canvas pixels, AudioContext graph and browser lifecycle events. |
| check-browser-host-worktree.sh | check-browser-package.sh | Allowlisted scenario forwarding | ✓ WIRED | The seven-scenario route passes from archived-head source; strict no-argument mode and scenario forwarding are both exercised. |

### Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| consumer-host.js → consumer.c → Canvas | selected bytes → public load/advance → INDEX8 frame → ImageData | Generated A78 fixture through native file input; real installed Muhtari package supplies the frame | Yes; raw frame and Canvas pixels match independent frozen literals; changed-pixel control fails | ✓ FLOWING |
| consumer-host.js → Web Audio | validated PCM → bounded AudioBufferSourceNode queue | Real public-core lf_advance output, checked against independent PCM/count oracle | Yes; exact rate, mono samples, queue bounds and live graph are observed | ✓ FLOWING |
| consumer.html | user-visible controls and status | Host state and browser-observed events | Yes; CDP checks live control/status changes and screenshots | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command / preserved route | Result | Status |
|---|---|---|---|
| File refusal, valid retry and privacy | Candidate `browser-qualification.json`, scenario `host-content` | `pass`, attempt 1; valid retry and privacy assertions pass | ✓ PASS |
| Raw frame and Canvas oracle | Candidate `browser-qualification.json`, scenario `host-tracer` | Raw and Canvas oracle pass; changed-pixel control rejected | ✓ PASS |
| Focused input and cadence | Candidate `browser-qualification.json`, scenario `host-input` | All input, repeat/default, serialization, cadence and hidden assertions pass | ✓ PASS |
| PCM and audio interruption | Candidate `browser-qualification.json`, scenario `host-input-audio` | Exact sample oracle, graph, queue, failed-start/resume preservation and retry assertions pass | ✓ PASS |
| Visibility, pagehide, Stop and stale callback | Candidate `browser-qualification.json`, scenario `host-lifecycle` | All required lifecycle assertions pass | ✓ PASS |
| UI contract and state flow | Candidate `browser-qualification.json`, scenario `host-ui` | Pass; mobile and desktop captures included; layout, semantics and state assertions pass | ✓ PASS |
| Strict package qualification | `scripts/check-browser-package.sh`; candidate `build/browser-package/20261110T215551Z-39240/evidence/` | `qualification-pass` at clean archived-head `51a639c`; positive consumer, mismatch refusal and seven scenarios pass | ✓ PASS |
| Native regression | `./scripts/check.sh`; candidate `build/check/` | CTest 40/40 and required-result validation 51/51 at candidate `51a639c` | ✓ PASS |

### Probe Execution

The plans declare browser feasibility and behavior routes rather than standalone scripts/*/tests/probe-*.sh files. The Wave 0 browser feasibility checks are preserved in the passing host-content route; the final task routes and phase-level gates are listed above. No phase-declared standalone probe path was missing.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---|---|---|
| `tests/browser/cdp.mjs` and its seven scenario reports | HOST-01 through HOST-05 | yes | 0 | none found | Behavioral/value | Pass; the browser checks assert transitions and exact frame/PCM expectations, including changed-pixel/sample controls. |
| `tests/browser/host-lifecycle.tdd.test.mjs` | HOST-05 | yes | 0 | none found | Behavioral | Pass; it runs the lifecycle route and asserts destroy-once and stale-callback no-call outcomes. |

The disabled-test scan found no skipped/todo tests in these requirement-linked files. The expected frame and PCM values come from the independent frozen `muhtari_oracle.h` data, not from the browser host's observed output. No test-quality blocker was found. The routes do not test physical audibility or alternate browsers, which are explicit scope limits.

### Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-01 | 02-01 | Local A78 selection, pre-copy limit, refusal without progress, valid retry | ✓ SATISFIED | Exact candidate `host-content` report plus current controller's profile/size-before-read gates |
| HOST-02 | 02-02 | Supported keyboard input, clearing, bounded rational cadence and no hidden catch-up | ✓ SATISFIED | Exact candidate `host-input` report |
| HOST-03 | 02-01 | Canvas 2D video and independent fixture pixel/frame expectations | ✓ SATISFIED | Exact candidate `host-tracer` report and independent oracle |
| HOST-04 | 02-01, 02-02 | Trusted, bounded Web Audio PCM and interruption cleanup | ✓ SATISFIED | Exact candidate `host-input-audio` report |
| HOST-05 | 02-03 | Safe pause/restore/stop, exact-once destruction and stale callback guard | ✓ SATISFIED | Exact candidate `host-lifecycle` report and focused test |

No Phase 2 requirements are orphaned. VERIFY-01, VERIFY-02 and DOC-01 are assigned to Phase 3 and remain pending; no Phase 2 gap is being deferred to them.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | No blocker or stub found in phase implementation files | — | The only return-null match is a browser test color-parsing helper; console.log matches are build-route path diagnostics. No unreferenced TODO/FIXME/XXX markers or placeholder implementation found. |

The Phase 2 review reports no actionable findings; its security review has zero open threats. The UI review scored the approved contract 24/24. I also inspected the exact candidate mobile and desktop captures. Remaining grep matches are a test helper's color parser returning `null` on invalid CSS color and build-route path diagnostics; neither is a product stub.

### Decision Coverage

The decision-coverage gate returned `skipped: true`, reason `no trackable decisions`, total 0, honored 0, no unhonored decisions.

### Advisory (New Scope, Unevidenced)

None. No new-scope anti-pattern concern was raised during this refresh.

### Human Verification Required

None. The approved UI specification defines the visual contract; the current pinned-browser route asserts its layout/semantics and the exact candidate mobile/desktop screenshots were inspected. The current browser scenarios exercise the full in-scope content-to-session-to-stop path. This is one local agent-run consumer qualification, not a maintainer UAT request.

### Scope Limits

Evidence qualifies one pinned Chrome for Testing Headless Shell build (157.0.8103.50) on Ubuntu 24.04.5/Linux amd64. The native route was run locally on macOS arm64. Physical speaker output, other browsers/platforms and full game-content accessibility are not claimed. BFCache restoration is also not claimed: the pinned delegate reported pageshow.persisted=false and BackForwardCacheDisabledForDelegate/BrowsingInstanceNotSwapped; required minimize/restore and pagehide lifecycle behavior passed independently. The final source's hosted Linux and native results are recorded in Phase 3; branch-protection enforcement remains externally unverified there.

### Gaps Summary

No in-scope gaps found. All five roadmap success criteria and HOST-01 through HOST-05 are verified against the current implementation and exact candidate's passing relocated-consumer browser reports. The three changed covered files that made the earlier digest stale are now included in the regenerated fingerprint; no prior truth regressed. The full local browser and native routes were completed once on candidate `51a639c`; the original Phase 2 source `1911a59` remains historical. The current route also passes 40/40 native CTests and 51/51 required result rows. `02-VALIDATION.md` remains Nyquist-compliant with all mapped task scenarios covered.

---

_Verified: 2026-11-10T22:35:31Z_
_Verifier: gsd-verifier agent_

