---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-13"
subsystem: infra
tags: [ubuntu, ssh, ssm, roles-anywhere, evidence]

requires:
  - phase: 08-10
    provides: "Consumed final SSM feasibility attempt and same-VM target binding"
provides:
  - "Exact-target SSH access over Session Manager using Roles Anywhere credentials and ephemeral EIC keys"
  - "Sanitized read-only diagnosis of the original Ubuntu VM"
affects: [Phase 8, Linux desktop qualification]

tech-stack:
  added: []
  patterns:
    - "Routine AWS access through the existing Roles Anywhere credential_process"
    - "One-use ED25519 key over AWS-StartSSHSession with no inbound SSH"
    - "Allowlisted guest diagnosis with no saved SSH transcript"
key-files:
  created:
    - ../aws-personal/scripts/libfuturo-phase8-ssh.py
    - ../aws-personal/tests/test_phase8_ssh.py
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-13-OPERATION-REVIEW.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/phase8-private-ssh-preflight-13.json
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/phase8-private-ssh-diagnosis-13.json
  modified:
    - ../aws-personal/scripts/libfuturo-rolesanywhere.py
    - ../aws-personal/tests/test_phase8_delivery_readonly.py
    - .planning/workstreams/macos-player/STATE.md

key-decisions:
  - "Install only the reviewed exact-instance SSH policy; keep inbound port 22 closed and public ingress unchanged."
  - "Use SSO only for the privileged policy bootstrap; routine AWS calls and SSH use Roles Anywhere."
  - "Treat the read-only diagnosis as inconclusive about the earlier DCV inventory failure; do not repair from this snapshot alone."
  - "Keep HOST-13, QUAL-05, and SDL selection pending until real Ubuntu desktop acceptance passes."

patterns-established:
  - "Reconcile exact deployed CloudFormation and IAM policy before retrying an ambiguous operation."
  - "Separate control-plane SSM heartbeat/version evidence from guest-side service observations."
requirements-completed: []
coverage:
  - id: D1
    description: "Exact-target machine-authenticated private SSH route"
    requirement: HOST-13
    verification:
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_ssh.py"
        status: pass
      - kind: other
        ref: "08-13-OPERATION-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "Sanitized SSH diagnosis through the original VM"
    requirement: QUAL-05
    verification:
      - kind: other
        ref: "evidence/phase8-private-ssh-preflight-13.json"
        status: pass
      - kind: other
        ref: "evidence/phase8-private-ssh-diagnosis-13.json"
        status: pass
    human_judgment: false
  - id: D3
    description: "Native window, picker, event-loop, and audio acceptance"
    requirement: QUAL-05
    verification:
      - kind: other
        ref: "evidence/phase8-private-ssh-diagnosis-13.json"
        status: unknown
    human_judgment: false
    rationale: "The diagnosis reports no active X11 session; native acceptance did not run."
duration: "not measured"
completed: 2026-12-05
status: complete
---

# Phase 08 Plan 08-13 Summary

**The exact private SSH route is working, and the first read-only guest diagnosis is saved. The native Linux desktop probe remains pending.**

## Accomplishments

- Added and independently reviewed the fixed SSH launcher and exact `LibFuturoPhase8SSH` policy for the original VM. The policy was applied once and read back exactly; no other permissions, ingress, guest state, or VM lifecycle settings changed.
- The exact-target preflight passed through Roles Anywhere with both EC2 checks healthy, a fresh SSM heartbeat, and the minimum agent version. Routine AWS and SSH calls use the machine credential process.
- Opened SSH through the AWS-managed Session Manager SSH document using a task-owned ephemeral ED25519 key. No local GUI or SSM shell was used.
- Saved validated diagnosis fields only: DCV inventory valid, SSHD active, portal/audio available, and no active X11 session. SSHD configuration/port and EIC key state remain unknown; guest-side SSM Agent observations conflict with the fresh control-plane heartbeat/version and remain unresolved.
- The diagnosis does not explain attempt 5's earlier `dcv_inventory_invalid` result. No guest repair, package install, service restart, probe, or SSM feasibility send occurred.

## Verification

- Private SSH suite: 17 passed; delivery-readonly suite: 13 passed.
- Exact policy/template projection validation passed, and the grant sync reported `status=verified` after readback.
- Preflight and diagnosis evidence validators passed. The current sanitized files are [preflight evidence](evidence/phase8-private-ssh-preflight-13.json) and [diagnosis evidence](evidence/phase8-private-ssh-diagnosis-13.json).
- Planning diff whitespace check passed.

## Remaining Work

HOST-13 and QUAL-05 remain pending; SDL 3.4.20 is unselected. Plan 08-14 must reconcile the attempt-5 inventory failure with the current valid-inventory/no-X11 diagnosis, add a current read-only session-readiness gate, and obtain independent source and operation reviews before any guest repair or native probe. If the evidence does not establish a precise safe repair, leave the guest unchanged and record the blocker.

The Phase 8 SSH policy remains limited to the exact original instance and will be removed only after native acceptance passes and a separate reviewed cleanup sync proves the other role policy content is unchanged. If native acceptance remains blocked, keep the narrow grant for continuation.

## Decision

The one-time administrator session was used only to install and verify the narrow role policy. Routine VM access now uses the existing Roles Anywhere identity, so normal SSH work does not need repeated SSO. Attempt 5 remains consumed; no public ingress or SSM shell is part of the route.
