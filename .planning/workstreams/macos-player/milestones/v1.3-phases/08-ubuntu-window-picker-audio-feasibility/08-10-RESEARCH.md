---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-10"
subsystem: infrastructure-recovery
tags: [phase8, ubuntu, ssm, desktop, attempt5]
---

# Phase 8 Plan 08-10 Research: Distinct Attempt 5

## Findings

- Attempt 5 needs its own fixed sender, durable reservation path, readback-only selector, wrapper command, operation-review binding, and sanitized public evidence route. Keep attempt-4 code, journal, evidence, and validators immutable.
- The attempt-4 reservation has no send-intent marker or command ID. Preserve its bytes. Attempt 5 must bind its digest and verify through complete paginated command history that no command was issued for it. Reject any unknown, active, overlapping, or ambiguous command for the original target; incomplete pagination or deadline exhaustion must stop before attempt-5 reservation.
- The saved follow-up 04 is historical. Re-run only the already-approved fixed delivery/document/policy/history reads for fresh attempt-5 gates immediately before reservation. Require the same VM running, both EC2 checks `ok`, the exact attempt-3 invocation still consistent, and a fresh SSM heartbeat. Verify the pinned numeric v3 document and current existing policy.
- Complete all cloud gates and the full history audit before reserving. After reservation, do not repeat cloud audits: record send intent only after validating the bounded audit timestamps, submit once with SDK retries disabled, then use only the exact readback path. Any post-reservation uncertainty consumes the one-shot.
- Add a separate public attempt-5 evidence schema and offline validator/test. Do not append attempt 5 to the attempt-4 follow-up sequence: its validator is intentionally fixed to four observations and must continue validating the historical attempt-4 record unchanged.
- Rebuild the independent operation review against the attempt-5 source set and D8-13 authorization. The attempt-4 binding is stale after the local timestamp fix and cannot authorize attempt 5.

## Fixed Boundaries

Use the original VM, numeric SSM document version 3, existing IAM scope, and exact 14-package allowlist. Do not change the document, IAM, package list, VM lifecycle, or no-SSH/no-ingress boundary during this attempt. D8-14 makes this the final SSM-only attempt and directs a private SSH access design if complete native evidence is not obtained.

## Evidence Sources

- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-CONTEXT.md` — D8-13 authorization and D8-14 fallback.
- `../aws-personal/scripts/libfuturo-rolesanywhere.py` and `../aws-personal/tests/test_phase8_attempt4.py` — current fixed sender, reservation, paginated history audit, bounded readback, and timestamp regression controls.
- `scripts/check-ubuntu-desktop-feasibility.py` and `tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py` — public capture/validation patterns; the attempt-4 schema and sequence remain unchanged.
- `08-06-SUMMARY.md` — exact reason attempt 4 stopped before send and the preserved zero-send reservation state.

No AWS, SSM, guest, or GUI operation was performed during this research.
