---
phase: "01"
slug: "executable-synthetic-session"
status: validated
nyquist_compliant: true
wave_0_complete: false
created: "2026-10-31"
---

# Phase 01 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake 3.25+ / CTest with project-owned C assertions |
| **Config file** | `CMakeLists.txt` — Plan 01 / Wave 1 creates it |
| **Quick run command** | `./scripts/check.sh` — Plan 01 / Wave 1 creates it |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | Final closeout local CTest suite: 0.48 seconds; Plan 02 recorded a 3.2-second cold dependency populate/configure. Full canonical command remains bounded by its 300-second configure/fetch and 180-second build limits. |

---

## Sampling Rate

- **After every task commit:** Run `./scripts/check.sh`
- **After every plan wave:** Run `./scripts/check.sh`
- **Before `$gsd-verify-work`:** Full local suite and Plan 05's required hosted run must be green on the reviewed source; otherwise Phase 1 remains incomplete
- **Max feedback latency:** Target ≤60 seconds; first measure in Wave 1 and record later cold/warm changes

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command / Evidence | Coverage | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01 task 2; 01-04 task 1 | 01,04 | 1,4 | SPEC-02 | T-01-12 | Compatibility claims distinguish experimental source API, unpromised ABI, core behavior, persistent-media identity, and snapshot compatibility | documentation review + integration | `./scripts/check.sh`; review `README.md`, `docs/synthetic-profile.md`, `docs/development.md` | Existing session consumer; all five distinctions reviewed in docs | green |
| 01-01 task 1 | 01 | 1 | SDK-01 | T-01-01 | A C host compiles and runs using public declarations and the public library interface | compile + integration | `./scripts/check.sh` — `synthetic_tracer`, `synthetic_session`; inspect generated consumer flags | Existing tests; host/session `C_INCLUDES` contains only `include/` | green |
| 01-01 task 2 | 01 | 1 | CORE-01 | T-01-01 | Identity, supported/unsupported capabilities, and numeric limits are explicit | public contract integration | `./scripts/check.sh` — `synthetic_session` | Existing profile/capability assertions | green |
| 01-03 task 1 | 03 | 3 | CORE-02 | T-01-08 | Owned lifecycle, serialized interleaving, allocation failure cleanup, and host-copy lifetime are checked | public boundary + failure | `./scripts/check.sh` — `synthetic_boundaries`, `synthetic_session` | Existing allocator/lifecycle cases | green |
| 01-01 task 2; 01-03 task 1 | 01,03 | 1,3 | CORE-04 | T-01-07 | Fixed logical input sequence follows declared sampling/order; invalid input preserves state | public contract + failure | `./scripts/check.sh` — `synthetic_session`, `synthetic_boundaries` | Existing literal and rejection cases | green |
| 01-01 task 2; 01-03 task 1 | 01,03 | 1,3 | CORE-05 | T-01-07 | Literal progress, stop reason, cumulative guest time, zero overshoot, and work/lifetime limits are checked | public contract + boundary | `./scripts/check.sh` — `synthetic_session`, `synthetic_boundaries` | Existing literal and boundary cases | green |
| 01-03 task 1 | 03 | 3 | CORE-06 | T-01-07 | Video format, dimensions, stride/extent, host ownership, canaries, and preflight short-buffer rejection are checked | public boundary | `./scripts/check.sh` — `synthetic_boundaries`, `synthetic_session` | Existing exact/short/overflow/padding cases | green |
| 01-03 task 1 | 03 | 3 | CORE-07 | T-01-07 | Audio encoding, rate, channel/layout, produced samples, capacity, and untouched tails are checked | public boundary | `./scripts/check.sh` — `synthetic_boundaries`, `synthetic_session` | Existing literal and capacity cases | green |
| 01-01 task 2; 01-03 task 2 | 01,03 | 1,3 | CONF-01 | T-01-09 | Public consumer matches independent literals; a wrong expected video value fails through the same assertion | integration + negative control | `./scripts/check.sh` — `synthetic_session`, `synthetic_boundaries`, `oracle_negative_control` | Existing independent oracle and calibrated control | green |
| 01-02 task 1 | 02 | 2 | Phase 1 early public-pin prerequisite; no synthetic requirement acceptance | T-01-04,T-01-05 | Exact public static core pin builds/links/creates/destroys without cartridge/frame or upstream campaign execution | bounded feasibility consumer | `./scripts/check.sh` — `nesturbator_probe` | Existing public-header lifecycle probe; exact SHA marker passed | green |
| 01-02 task 2 | 02 | 2 | SPEC-02 | T-01-06 | Seam notes distinguish compatibility axes and separate source observations from runtime evidence | documentation review + probe regression | `./scripts/check.sh` — `nesturbator_probe`; review `docs/nesturbator-seams.md` | Existing probe; seam map reviewed against pinned public source | green |
| 01-04 tasks 1–2 | 04 | 4 | SPEC-02, SDK-01, CONF-01 | T-01-10,T-01-11,T-01-12 | Adopter instructions match source-consumer evidence; prepared CI calls the canonical route and rejects unexpected trigger keys | documentation + configuration smoke | `./scripts/check.sh` — workflow checker and its three negative controls; five required CTests | Existing docs and config checks; no hosted claim assigned to Plan 04 | green |
| 01-05 task 1 | 05 | 5 | SDK-01, CONF-01 acceptance prerequisite | T-01-13,T-01-14 | Reviewed contents and owner/cost/visibility/access prerequisites preceded explicit publication/run authorization | identity-bound authority evidence, not product test | `01-05-PUBLIC-CANDIDATE.md` and `01-05-SUMMARY.md` approval record; `./scripts/check.sh` remained green before publication | Approval recorded for exact candidate tree `8ee3f3c`; separate from product-test coverage | complete (approval recorded) |
| 01-05 task 2 | 05 | 5 | SDK-01, CONF-01 | T-01-14,T-01-15 | Reviewed source runs real arm64 CI; every required check executes and passes on the bound source; skipped/cancelled/missing proof fails acceptance | hosted integration | `gh run view 41255584562 --repo szTheory/libfuturo --json databaseId,headSha,headBranch,event,status,conclusion,jobs,url,workflowName,createdAt,updatedAt`; `gh run view 41255584562 --repo szTheory/libfuturo --log` | Existing hosted record: `workflow_dispatch`, SHA `c11145b`; all five named CTests passed, no skipped job/step | green (hosted) |

*The final closeout canonical route ran locally on macOS 26.6.2 arm64 with Apple Clang 21.0.0, CMake/CTest 4.4.3, and SDK 26.5. All five required CTests passed in 0.48 seconds, with no sanitizer diagnostics. The public hosted run and identity-bound approval are separately recorded below and in Plan 05 artifacts.*

---

## Infrastructure by Plan Wave

| Wave / Plan | Infrastructure created | Required evidence |
|---|---|---|
| 1 / 01 | Public C declarations, experimental notes, CMake, synthetic core, C host, CTest, canonical script, generated fixture and literal oracle | Actual public-only tracer and prescribed synthetic session |
| 2 / 02 | Full-SHA nesturbator FetchContent, bounded lifecycle probe and seam/compatibility notes | Actual build/link/create/destroy, independently reported from synthetic behavior |
| 3 / 03 | Partial-init/boundary harness and wrong-expectation control | Rejection preserves state/buffers; named consequential assertion fails for the wrong literal |
| 4 / 04 | Local macOS arm64 workflow and calibrated workflow checker | Canonical route/configuration check; three unexpected-trigger controls rejected |

There is no separate Wave 0 plan. `wave_0_complete: false` remains the truthful unexecuted schema field, not an assertion that infrastructure exists. Wave 5 / Plan 05 recorded the blocking review/authorization and actual hosted acceptance using the infrastructure above. It did not create another test foundation.

---

## Manual-Only Verifications

All Phase 1 product behaviors have an automated verification path. Plan 05's concrete publication/account decision was identity-bound maintainer authorization, recorded against the exact candidate in `01-05-SUMMARY.md`; it was not user-run product testing. The approved hosted run is also agent-owned evidence: run 41255584562 is bound to source commit `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4` and its logs show the canonical route and all five required CTests passing. The plan's conditional publication and single-run allowance are spent; this validation audit performed only read-only inspection and did not dispatch another run.

---

## Validation Sign-Off

- [x] All product tasks have an automated verification command and ordered harness prerequisites; Plan 05's authority checkpoint is separately recorded.
- [x] Sampling continuity: each plan task has automated verification; no three consecutive tasks lack a check.
- [x] Plans 01–04 create the required harness/configuration path and all five required CTests executed.
- [x] Plan 05 has recorded approval and successful hosted execution tied to the reviewed source; local inspection is not substituted for the hosted result.
- [x] No watch-mode flags.
- [x] Feedback latency assessed: latest local CTest suite was 0.39 seconds; the exact full-command wall time was not separately measured here. Earlier cold dependency populate/configure was 3.2 seconds.
- [x] `nyquist_compliant: true` set in frontmatter after this audit.

**Validation:** validated. The identity-bound publication approval remains documented separately in `01-05-SUMMARY.md`.

## Validation Audit 2026-11-01

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 14 |
| Escalated | 0 |

## Current-source reconciliation

On 2026-11-01, the five Phase 1 CTests passed from `build/check` (0.44 seconds). The existing requirement/task map covers all nine Phase 1 requirements; no missing test harness was found. A fresh `./scripts/check.sh` source rebuild then passed all 14 required CTests and all 15 required route results, including the relocated installed consumer; see `evidence/refresh-check.log` and `evidence/refresh-required-results.tsv`. The focused review found and resolved the escaped-trigger and output-span contract gaps; current verifier evidence is recorded in `01-VERIFICATION.md`. The original hosted run remains evidence only for its original source identity; no new dispatch is authorized. `wave_0_complete: false` is preserved because no Wave 0 ran.

## Current-source refresh — 2026-11-01

The later exact-source check at `e23ed6f7b078fc1b0bb104390b115bea78bfd4bb`
passed all 20 CTests and the 22 required local-route rows on macOS 26.6.2 arm64.
The evidence is retained in
`../02-real-core-session-and-defined-failures/evidence/verify-2026-11-01/`;
it includes the Phase 1 synthetic session, boundary, oracle, and exact-pin probe
checks. The current route adds Phase 2 coverage and does not replace or broaden
the single historical hosted result recorded in Plan 05. No hosted rerun or
Wave 0 execution occurred.

The shared seam guide's verifier-status sentence was reconciled with the
current Phase 02 report after this route evidence was captured. That edit is
documentation-only, changes no build/test input, and passes `git diff --check`.

## Validation Audit 2026-11-02

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
