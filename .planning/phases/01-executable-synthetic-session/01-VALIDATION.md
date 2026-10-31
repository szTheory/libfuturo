---
phase: "01"
slug: "executable-synthetic-session"
status: draft
nyquist_compliant: false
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
| **Estimated runtime** | Target ≤60 seconds; first measured in Wave 1; cold source fetch/build measured separately in Wave 2 |

---

## Sampling Rate

- **After every task commit:** Run `./scripts/check.sh`
- **After every plan wave:** Run `./scripts/check.sh`
- **Before `$gsd-verify-work`:** Full local suite and Plan 05's required hosted run must be green on the reviewed source; otherwise Phase 1 remains incomplete
- **Max feedback latency:** Target ≤60 seconds; first measure in Wave 1 and record later cold/warm changes

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 01-01 task 2; 01-04 task 1 | 01,04 | 1,4 | SPEC-02 | T-01-12 | Compatibility claims distinguish source API, ABI, behavior, saves and snapshots | documentation + integration | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 1 | 01 | 1 | SDK-01 | T-01-01 | C consumer uses public declarations only | compile + integration | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2 | 01 | 1 | CORE-01 | T-01-01 | Identity, capabilities, limits and unsupported results are explicit | contract | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-03 task 1 | 03 | 3 | CORE-02 | T-01-08 | Owned lifecycle, serialized calls and partial-init cleanup are checked | contract + failure | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2; 01-03 task 1 | 01,03 | 1,3 | CORE-04 | T-01-07 | Fixed logical input sequence follows declared sampling/order | contract | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2; 01-03 task 1 | 01,03 | 1,3 | CORE-05 | T-01-07 | Literal progress, stop reason and permitted overshoot are checked | contract | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-03 task 1 | 03 | 3 | CORE-06 | T-01-07 | Video metadata, extent, lifetime and preflight short-buffer rejection are checked | boundary | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-03 task 1 | 03 | 3 | CORE-07 | T-01-07 | Audio encoding, rate, layout, count and capacity are checked | boundary | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-01 task 2; 01-03 task 2 | 01,03 | 1,3 | CONF-01 | T-01-09 | Synthetic public consumer matches independent literals and the wrong-value control fails its named assertion | integration + control | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-02 task 1 | 02 | 2 | Phase 1 early public-pin prerequisite; no synthetic requirement acceptance | T-01-04,T-01-05 | Exact public static core pin builds/links/creates/destroys without cartridge/frame or upstream campaign execution | bounded feasibility | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-02 task 2 | 02 | 2 | SPEC-02 | T-01-06 | Seam notes distinguish experimental API, ABI, behavior, media and snapshot compatibility; source observations remain distinct from runtime evidence | documentation + probe regression | `./scripts/check.sh` + agent review of seam notes | ❌ pending creation | ⬜ pending |
| 01-04 tasks 1–2 | 04 | 4 | SPEC-02, SDK-01, CONF-01 | T-01-10,T-01-11,T-01-12 | Adopter instructions match local consumer evidence; prepared CI calls canonical route and local checker is calibrated; no hosted claim | documentation + local configuration | `./scripts/check.sh` | ❌ pending creation | ⬜ pending |
| 01-05 task 1 | 05 | 5 | SDK-01, CONF-01 acceptance prerequisite | T-01-13,T-01-14 | Concrete contents review and actual owner/cost/visibility/access evidence precede blocking publication authorization | local regression + authority decision | `./scripts/check.sh`; identity-bound approval separately required | ❌ pending creation | ⬜ pending |
| 01-05 task 2 | 05 | 5 | SDK-01, CONF-01 | T-01-14,T-01-15 | Exact reviewed source runs real arm64 project CI with success, invalid/buffer-boundary and oracle-control checks; missing/skipped/cancelled results fail acceptance | hosted integration | `./scripts/check.sh` and `gh run watch "$LIBFUTURO_CI_RUN_ID" --repo szTheory/libfuturo --exit-status`; inspect bound run/logs | ❌ pending creation | ⬜ pending |

*Concrete plan/task assignments are above. Runtime evidence remains pending. The first tracer task creates the canonical script and runnable harness; no separate foundation-only plan is required. Later plan waves preserve shared build/script file ownership.*

---

## Infrastructure by Plan Wave

| Wave / Plan | Infrastructure created | Required evidence |
|---|---|---|
| 1 / 01 | Public C declarations, experimental notes, CMake, synthetic core, C host, CTest, canonical script, generated fixture and literal oracle | Actual public-only tracer and prescribed synthetic session |
| 2 / 02 | Full-SHA nesturbator FetchContent, bounded lifecycle probe and seam/compatibility notes | Actual build/link/create/destroy, independently reported from synthetic behavior |
| 3 / 03 | Partial-init/boundary harness and wrong-expectation control | Rejection preserves state/buffers; named consequential assertion fails for the wrong literal |
| 4 / 04 | Local macOS arm64 workflow and calibrated workflow checker | Canonical route configured correctly; hosted run remains unrun |

There is no separate Wave 0 plan. `wave_0_complete: false` remains the truthful unexecuted schema field, not an assertion that infrastructure exists. Wave 5 / Plan 05 adds the blocking review/authorization and actual hosted acceptance using the infrastructure above. It does not create another test foundation.

---

## Manual-Only Verifications

All Phase 1 product behaviors have an automated verification path. Plan 05's concrete publication/account decision is identity-bound user work, not a user-run product test. The agent gathers accessible facts and runs hosted checks only after approval; missing account facts, withheld approval or an unsuccessful hosted result leaves Phase 1 incomplete. No repository activation occurs during planning.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verification and ordered creation prerequisites
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Plans 01–04 create every required harness/configuration path in the waves listed above
- [ ] Plan 05 has actual approved hosted execution evidence; local configuration inspection alone is insufficient
- [ ] No watch-mode flags
- [ ] Feedback latency target assessed from actual Wave 1 onward measurements; cold/warm results and overruns recorded honestly
- [ ] `nyquist_compliant: true` set in frontmatter after validation

**Approval:** pending
