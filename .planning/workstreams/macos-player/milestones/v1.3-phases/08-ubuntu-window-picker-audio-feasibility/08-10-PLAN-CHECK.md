## VERIFICATION PASSED

**Phase:** 08 — Ubuntu Window, Picker, and Audio Feasibility  
**Plans verified:** 1  
**Plan:** 08-10 — Final fixed Phase 8 desktop attempt  
**Status:** All checks passed; no findings

### Coverage Summary

| Requirement | Plan | Status |
|---|---|---|
| HOST-13 | 08-10 | Covered; candidate selection requires complete A78/DMG stream and device-degradation evidence |
| QUAL-05 | 08-10 | Covered; candidate selection requires complete native Ubuntu window, picker, and event-loop evidence |

### Plan Summary

| Plan | Tasks | Files | Wave | Status |
|---|---:|---:|---:|---|
| 08-10 | 3 | 9 | 1 | Valid |

### Goal-Backward Checks

- Attempt 4 remains a distinct consumed reservation. The plan requires digest and no-send-marker validation plus complete paginated command history proving no SSM command before attempt-5 reservation. Existing public attempt-4 evidence is hashed before and after capture, and its four-follow-up validator remains unchanged.
- D8-13 gates—identity, target, pinned v3 document, unchanged effective policy, attempt-3 terminal metadata, EC2 health, fresh SSM heartbeat, and complete history—are completed before reservation. The plan permits one parameter-free send with retries disabled. After reservation, it allows only local timestamp validation and exact bounded readback; any uncertainty consumes the attempt.
- The reviewed `libfuturo-phase8-attempt5.py` source is linked to the fixed wrapper and operation-review binding. The public checker is separately linked to the attempt-5 evidence record through readback-only capture and validation.
- Candidate selection requires the full Phase 8 native contract: Ubuntu/X11 desktop window resize and fullscreen; picker open, cancel, retry, accept, and quit with responsive event loop and callback-owned path transfer; the specified A78/DMG stream tuples and lifecycle; device-unavailable/loss reporting; and session, process, and lock cleanup.
- Evidence exclusions cover account IDs, ARNs, principal/profile names, credentials, raw service responses, and personal data. Incomplete native evidence leaves HOST-13 and QUAL-05 unqualified and follows D8-14 without another SSM attempt or public ingress.
- All three tasks have files, action, automated verification, stated failing direction, validate-only status, acceptance criteria, and done conditions. The phase validation artifact exists. No dependency, task-count, or same-wave ordering issue was found.

### Scope Estimate

Plan 08-10: 8,000 calibrated tokens; budget 100,000; `over_budget: false`; calibration confidence `med` (5 completed samples). Nine modified files are below the 10-file warning threshold.

Plans verified. Run `$gsd-execute-phase 8 --ws macos-player` to proceed.
