---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-06"
subsystem: infrastructure-recovery
tags: [phase8, ubuntu, ssm, desktop, attempt4]
provides:
  - Reviewed fixed attempt-4 sender and readback-only evidence route
  - Immutable follow-up 04 with an eligible zero-send delivery observation
affects: [HOST-13, QUAL-05]
requirements-completed: []
completed: 2026-12-04
status: blocked
result: attempt4-reservation-consumed-before-send
---

# Phase 8 Plan 08-06 Summary: Attempt 4 Stopped Before Send

**The exact attempt-4 route passed its fresh gates and created the one-shot reservation, but its second audit failed local journal validation before send intent. No SSM command or guest operation was sent.**

## Result

Task 1 is complete: the private attempt-4 sender is separate from attempt 3, pins numeric SSM document version 3 and its service digest independently from the local canonical document digest, audits the complete prior command history, and allows only one durable reservation and send. Uncertainty routes only to the exact readback selector. The public capture path is readback-only and validates the immutable follow-up sequence and complete sanitized guest result. The original target, existing IAM scope, document, and 14-package allowlist remain fixed.

The independent review verdict is PASS with no findings. The exact source map, review digest, authorization record, and one-shot operation fingerprint are bound in [08-06-OPERATION-REVIEW.md](08-06-OPERATION-REVIEW.md); see [08-06-REVIEW.md](08-06-REVIEW.md).

The fixed read-only diagnostic wrote immutable [follow-up 04](evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-04.json). It validates as `eligible`, with both EC2 health checks `ok`, SSM `Online`, and `send_count=0`. The outer local capture check returned nonzero after the write on a field-name mismatch in its post-write validation (`outcome` versus validator `status`); direct offline validation confirmed the saved record is valid and eligible. No diagnostic was repeated.

## Execution update: attempt-4 reservation

The administrator SSO session was restored and the exact administrator identity was verified before the selector ran. The selector passed the fresh identity, document, policy, health, and complete-history gates, created the durable attempt-4 reservation, then repeated its document, history, and health checks. The final audit timestamp was 18 seconds later than `reserved_at`; the journal validator incorrectly required the final audit to precede reservation. It stopped with `reservation-audit-invalid` before writing `send_started_at` or calling `ssm:SendCommand`.

The reservation remains present and unchanged, mode `0600`, with valid JSON, no send-intent field, and no command ID. It contains no guest result. The one-shot reservation is consumed under Plan 08-06; this plan does not authorize a second reservation or send. Do not rerun the mutating selector or alter/delete the reservation. No package install, VM lifecycle action, SSH, GUI, or guest command occurred.

The local helper now accepts a final audit within the bounded operation window, requires send intent to follow that audit, and rejects audit/send times outside the available preflight/reservation budgets. The existing operation-review binding is stale after this source change, so it cannot authorize another live operation. The reservation itself remains immutable and is not being rewritten to match the changed source.

The live document, effective policy, and complete command-history gates passed during the attempt-4 invocation; no permission was added. Attempt 5 will repeat only the approved fixed reads immediately before dispatch and stop if any signal is missing, stale, or inconsistent.

## Removing repeated-login ambiguity

The existing generic `login` command targets the scoped runtime/provisioner profile, while this plan's read gates require the configured administrator identity. The fixed `login-admin` helper selects that exact profile, performs sign-in, and verifies the identity before printing success. It made no AWS resource or guest changes. The administrator identity was verified for this invocation; authentication was not the cause of the post-reservation failure. No permission was added.

The exact-profile login helper and visible-terminal fallback have PTY-backed tests for safe and visible login ordering and for stopping after failed login. The current attempt-4 helper adds regression coverage for bounded post-reservation audits and send-intent ordering. Independent review of the final helper and test changes is clean; see [08-06-REVIEW.md](08-06-REVIEW.md). The prior operation binding was valid for the one completed selector invocation, but is stale for any new live operation.

## Verification

- **Passed:** private Phase 8 offline suites — 57 tests (attempt-4, delivery-readonly, and recovery), including bounded-time and send-intent refusal controls.
- **Passed:** public attempt-4 evidence suite — 8 tests.
- **Passed:** Python compilation, private shell syntax, and scoped private `git diff --check`.
- **Passed:** local feasibility preflight (`aws_called=false`, `network_used=false`, `gui_launched=false`), all four delivery follow-ups, and attempt-3 evidence validation.
- **Passed:** independent review of the final helper and regression tests — no findings. The earlier operation binding is stale because the helper source changed.
- **Observed:** a valid attempt-4 reservation exists with no send intent and no command ID. No SSM send, package change, or guest operation occurred.

No attempt-4 guest result evidence exists because send intent was never recorded. SDL remains unselected; HOST-13 and QUAL-05 remain unqualified. Plan 08-09's reboot remains consumed and was not repeated.

## Remaining gate and next action

The attempt-4 reservation remains consumed and unchanged. the maintainer has authorized one distinct attempt-5 route and at most one send under the fixed scope recorded in [08-CONTEXT.md](08-CONTEXT.md). That authorization does not make the stale attempt-4 binding reusable: attempt 5 still needs its own implementation, independent review, fresh gates, and reservation before dispatch. No new permission, document update, reboot, replacement VM, SSH, GUI, or general shell is included in Plan 08-06. The next step is `$gsd-plan-phase 8 --ws macos-player` to plan the separately reserved continuation; the conditional private SSH fallback is recorded as D8-14.

---
*Recorded: 2026-12-04*
