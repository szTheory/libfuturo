---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "07"
subsystem: operations
tags: [aws, roles-anywhere, ssm, ec2, read-only-diagnostics]

requires: [08-04]
provides:
  - Region-limited invocation read attached only to the existing machine role
  - Fixed zero-send read route for the pinned attempt-3 invocation and VM health
  - Immutable first and corrected diagnostic snapshots
affects: [08-06-gated-feasibility-attempt]

actuals:
  tasks: 3
  live_guest_sends: 0

tech-stack:
  added: []
  patterns: [fixed machine-profile operation, sanitized evidence, separate immutable retry path]

key-files:
  created:
    - evidence/desktop-feasibility-delivery-diagnostic-authorized-read-retry-2.json
    - 08-07-SUMMARY.md
  modified:
    - ../aws-personal/scripts/libfuturo-rolesanywhere.py
    - scripts/check-ubuntu-desktop-feasibility.py
    - tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py

key-decisions:
  - "Keep the one-time `ssm:GetCommandInvocation` grant on the Roles Anywhere AgentRole, limited to `us-east-2`; do not add SSH or another permission."
  - "Preserve the first blocked snapshot and write the corrected observation to its own fixed path."
  - "The corrected read remains blocked at EC2 health; a new diagnostic operation requires a fresh scope decision, and no guest command is authorized."

requirements-completed: []
coverage:
  - id: D8-07
    description: "Sync the authorized invocation-read policy and capture a sanitized zero-send delivery snapshot."
    verification:
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_delivery_readonly.py"
        status: pass
      - kind: unit
        ref: "tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py"
        status: pass
      - kind: other
        ref: "../aws-personal/scripts/check-libfuturo-aws-local.sh"
        status: pass
      - kind: other
        ref: "scripts/check-ubuntu-desktop-feasibility.py --preflight"
        status: pass
      - kind: other
        ref: "both authorized-read validators and the immutable attempt-3 validator"
        status: pass
    human_judgment: true

completed: 2026-12-04
status: complete
---

# Phase 8 Plan 08-07: Machine-Role Read and Delivery Diagnosis

**The approved machine-role read path is installed and its corrected diagnostic is safely recorded. The VM is running, but EC2 health was unavailable, so Phase 8 remains blocked.**

## Outcome

- The one authorized policy change completed: `ssm:GetCommandInvocation` is attached as a separate inline policy to the existing Roles Anywhere `AgentRole`, with `Resource: "*"` and `aws:RequestedRegion=us-east-2`. The shared provisioner policy and Identity Center permission set were not changed.
- The first diagnostic reached AWS and confirmed attempt 3 as `Failed`/`Undeliverable` with response code `-1`, and the VM lifecycle as `running`. It stopped at EC2 health because the helper passed `--include-all-instances false`, an invalid AWS CLI boolean syntax. Its sanitized blocked record is preserved at [the first snapshot](evidence/desktop-feasibility-delivery-diagnostic-authorized-read.json).
- The helper now uses `--no-include-all-instances`; a regression assertion and an independent review cover the corrected request. The first snapshot remains byte-for-byte unchanged.
- The one corrected read again confirmed the invocation as `Failed`/`Undeliverable`/`-1` and lifecycle as `running`, but EC2 returned no usable status-health result. The helper therefore stopped before the SSM heartbeat read. The corrected snapshot records `ec2.unavailable`, `candidate_selected=false`, and `send_count=0` at [the retry-2 snapshot](evidence/desktop-feasibility-delivery-diagnostic-authorized-read-retry-2.json).
- Both diagnostic snapshots and the immutable attempt-3 evidence validate. No guest command, new SSM send, attempt-4 reservation, SSH session, or GUI action occurred.

## Checks and Review

- Private helper tests: `PYTHONDONTWRITEBYTECODE=1 python3 tests/test_phase8_delivery_readonly.py` — 8 tests passed.
- Private AWS offline preflight: `PYTHONDONTWRITEBYTECODE=1 bash scripts/check-libfuturo-aws-local.sh` — passed with no network use.
- LibFuturo read-route tests: `PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py` — 10 tests passed.
- LibFuturo Phase 8 preflight passed with `aws_called=false`, `network_used=false`, and `gui_launched=false`.
- Both authorized-read records and immutable attempt-3 evidence passed their validators.
- The independent [Plan 08-07 review](08-07-REVIEW.md) and follow-up reviews reported no findings.

## Remaining Gate

Phase 8 cannot proceed to desktop qualification because the corrected read has no EC2 health result and did not reach the SSM heartbeat read. The current plan's one corrected diagnostic is consumed. A new read-only diagnostic would use the existing machine role and permissions, but it requires a fresh scope decision because this plan says to stop after the corrected read. No login, SSH key, or additional IAM permission is needed for the current evidence.

Plan 08-06 and the separate attempt-4 guest-send decision remain gated. SDL stays unselected; Phases 9 and 10 remain gated. The approved VM remains running.
