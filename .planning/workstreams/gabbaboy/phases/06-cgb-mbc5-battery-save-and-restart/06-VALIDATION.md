---
phase: "6"
slug: "cgb-mbc5-battery-save-and-restart"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-15"
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CMake + CTest, C17 consumers, shell/Python evidence validators |
| **Config file** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | `cmake --build "$BUILD_DIR" --target gabbaboy_source_consumer --parallel 2`; then focused CTests for the new fixture/media/save modes |
| **Full suite command** | `./scripts/check.sh` |
| **Estimated runtime** | New route not measured. Comparable v1.4 canonical runs took 315–374 seconds; use those as historical context, not a Phase 6 prediction. |

## Sampling Rate

- **After every implementation task:** Compile the changed adapter/consumer object first, then run the narrowest relevant CTest.
- **After every plan wave:** Run all focused source CGB MBC5 media/save/refusal tests; run the relocated installed focused cases when their package/staging work is complete.
- **Before phase verification:** Run `./scripts/check.sh` once against the final Phase 6 source and its current evidence, then the established API 8 regression sequentially if not already included.
- **Max feedback latency:** Keep compile/header checks within a short preflight; actual timings for new cases are not yet measured.

## Per-Task Verification Map

Plan task IDs are filled after the planner creates the executable plans.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| TBD | TBD | TBD | CONTENT-04 | — | Candidate header and exact mode/geometry are checked before guest replacement | unit/contract | focused fixture/header preflight | ❌ W0 | ⬜ pending |
| TBD | TBD | TBD | MEDIA-05, MEDIA-06 | — | Exact identity/extent; full-span oracle; invalid calls preserve guest/output | consumer | focused source CTest for CGB MBC5 media | ❌ W0 | ⬜ pending |
| TBD | TBD | TBD | SAVE-07 | — | Fresh process restores before guest advance; independent second checkpoint | process integration | focused source save/restart CTest | ❌ W0 | ⬜ pending |
| TBD | TBD | TBD | SAVE-08, SAVE-09 | — | Bad records and failed replacement preserve guest and previous complete save | failure injection | focused refusal/replacement CTests | ❌ W0 | ⬜ pending |
| TBD | TBD | TBD | CONS-06, CHECK-02 | — | Relocated installed consumer cannot access checkout/build; result identity is current | installed consumer | focused relocation route, then `./scripts/check.sh` | ❌ W0 | ⬜ pending |
| TBD | TBD | TBD | PROFILE-10, COMPAT-06, DOC-06 | — | Profile revision and existing profiles/package claims stay accurate | contract/regression | profile CTests, API 7/default-off and API 8 regressions, docs contracts | ✅ existing infrastructure | ⬜ pending |

## Wave 0 Requirements

Existing CMake/CTest, source consumer, relocated consumer, and canonical evidence infrastructure cover the phase. Add no test framework. The phase must add its CGB MBC5 fixture/header/oracle preflight and focused CTests before the full route is used as acceptance evidence.

## Manual-Only Verifications

All phase behaviors are intended to have automated verification. No user-run test or hardware check is required.

## Validation Sign-Off

- [ ] Every plan task has an automated verify command or documented Wave 0 dependency.
- [ ] Sampling continuity: no three consecutive implementation tasks lack focused automated checks.
- [ ] The exact fixture/header preflight and changed-object compile run before a long native route.
- [ ] No watch-mode flags.
- [ ] `nyquist_compliant: true` set after the planned validation map is complete.

**Approval:** Pending plan review.
