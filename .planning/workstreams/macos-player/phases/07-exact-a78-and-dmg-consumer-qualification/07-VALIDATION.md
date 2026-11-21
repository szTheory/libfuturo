---
phase: "07"
slug: "exact-a78-and-dmg-consumer-qualification"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-21"
---

# Phase 07 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | CTest plus bounded shell qualification harnesses |
| **Config file** | `CMakeLists.txt`; `tests/installed-consumer/CMakeLists.txt` |
| **Quick run command** | MISSING — Wave 0 defines the fail-closed Linux path-denial preflight and its exact command before expensive builds |
| **Full suite command** | MISSING — Wave 0 records the focused API 7 A78/DMG source and relocated-consumer route after the runner interface is planned |
| **Estimated runtime** | Target: under 30 seconds for preflight; full run depends on exact pinned-source build and tool cache |

---

## Sampling Rate

- **After every task commit:** Run the narrow syntax or focused consumer check introduced by that task.
- **After every plan wave:** Run the phase's focused source and relocated-consumer route if the runner preflight is green.
- **Before `$gsd-verify-work`:** Require fresh exact-source, source-consumer, relocated-consumer, and report-binding evidence.
- **Max feedback latency:** Keep the isolation preflight below 30 seconds; do not begin downloads/builds until it passes.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 07-01-01 | 01 | 1 | QUAL-02 | T-07-01 | Relocated process cannot read checkout/build/original stage | integration | MISSING — Wave 0 isolation preflight | ❌ W0 | ⬜ pending |
| 07-01-02 | 01 | 1 | VERIFY-06 | T-07-01 | Wrong profile, invalid content, and original-prefix controls refuse | integration | MISSING — Wave 0 focused source/installed route | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] A target-matched Ubuntu 24.04 x86_64 runner path is available and identifies whether the execution is native or emulated.
- [ ] A fail-closed process isolation or isolated-scratch preflight blocks access to the checkout, build tree, and original staging path before downstream consumer configuration/build/test.
- [ ] The generated A78 fixture byte count and SHA-256 are recorded; the fixture label is not treated as identity.
- [ ] The canonical focused source and relocated installed-consumer command and test inventory are recorded in the plan before execution.

---

## Manual-Only Verifications

All Phase 7 behaviors have automated verification. Native desktop window, picker, event, and audio checks are deferred to Phase 8 and are not claimed by this phase.

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s for the path-denial preflight
- [ ] `nyquist_compliant: true` set in frontmatter after required checks pass

**Approval:** pending
