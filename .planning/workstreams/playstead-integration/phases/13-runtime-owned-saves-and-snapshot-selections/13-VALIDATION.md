---
phase: "13"
slug: "runtime-owned-saves-and-snapshot-selections"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-18"
---

# Phase 13 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution. All Playstead checks remain unrun until sibling write and operational authorization is granted.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Playstead local and server test frameworks; framework names and versions are not established by the authorized read-only review. |
| **Config file** | Not established by the authorized read-only review; identify after the implementation target is authorized. |
| **Quick run command** | `MISSING — Wave 0 must identify the canonical focused local and server test commands after authorization.` |
| **Full suite command** | `MISSING — Wave 0 must identify the canonical full local and server test commands after authorization.` |
| **Estimated runtime** | Not established; measure after canonical commands are identified. |

---

## Sampling Rate

- **After every task commit:** Run the focused local or server test for the changed persistence boundary once its canonical command is established.
- **After every plan wave:** Run the affected local persistence and server synchronization suites, including migration-upgrade coverage from pre-feature data.
- **Before `$gsd-verify-work`:** Run the complete relevant local and server suites and every preservation/refusal control after authorization.
- **Max feedback latency:** Establish from the first authorized focused test run; no runtime estimate is available from read-only evidence.

---

## Per-Requirement Verification Map

| Requirement | Behavior to verify | Test type | Plan/task assignment | Automated command | Status |
|-------------|-------------------|-----------|----------------------|-------------------|--------|
| RUNTIME-02 | Existing sessions still select the original mGBA runtime, line, revisions, state selection, bytes, and acknowledgments. | Persistence integration | Assign from finalized plan decomposition | `MISSING — Wave 0 must identify the focused existing-session persistence test command after authorization.` | ⬜ pending |
| RUNTIME-03 | New records retain the exact core/build, installed package, profile/effective configuration, content digest, and applicable save/state format; changing any identity is refused before mutation. | Unit + persistence integration | Assign from finalized plan decomposition | `MISSING — Wave 0 must identify focused compatibility and persistence test commands after authorization.` | ⬜ pending |
| RECORD-01 | Identical content under mGBA and LibFuturo resolves to distinct battery lines; changing one leaves the other line, revisions, and acknowledgments unchanged. | Local + server persistence integration | Assign from finalized plan decomposition | `MISSING — Wave 0 must identify local and server battery-line test commands after authorization.` | ⬜ pending |
| RECORD-02 | Runtime-owned state history and manual selection/head resolution are independent locally and on the server, while the mGBA selection remains intact. | Local + API persistence integration | Assign from finalized plan decomposition | `MISSING — Wave 0 must identify local and server state-selection test commands after authorization.` | ⬜ pending |
| RECORD-03 | Battery-save capture/commit/selection and whole-machine snapshot capture/restore/selection remain separate; restoring a snapshot preserves a newer battery-save revision and acknowledgment. | Persistence integration | Assign from finalized plan decomposition | `MISSING — Wave 0 must identify the focused save-versus-snapshot integration test command after authorization.` | ⬜ pending |
| RECORD-04 | Wrong owner, content, or profile refuses before record bytes, selected head/slot, or acknowledgment changes. | Negative-control persistence integration | Assign from finalized plan decomposition | `MISSING — Wave 0 must identify the focused refusal-before-mutation test command after authorization.` | ⬜ pending |

---

## Wave 0 Requirements

- [ ] Confirm the intended Playstead source identity and obtain the separate authorization required before any sibling write or operational check.
- [ ] Identify the local/server database stacks, test configuration, canonical focused commands, canonical full-suite commands, and migration test mechanism from the authorized implementation target.
- [ ] Create a bounded pre-feature fixture with an existing mGBA battery line, state history, manual selection, and acknowledgments; preserve and compare exact IDs and bytes across migration and refusal cases.
- [ ] Add generated or licensed content fixtures for same-content cross-runtime cases; do not use private commercial ROM/BIOS material.

---

## Manual-Only Verifications

All Phase 13 persistence behaviors must have automated verification. No manual-only behavior is accepted as a substitute for the required local/server preservation and refusal controls.

---

## Validation Sign-Off

- [ ] All tasks have an automated verify command or an explicit Wave 0 dependency
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all missing test commands, fixtures, and target-version evidence
- [ ] No watch-mode flags
- [ ] Feedback latency is measured and bounded
- [ ] `nyquist_compliant: true` set after validation is completed

**Approval:** pending
