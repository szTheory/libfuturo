---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-15"
subsystem: infrastructure
tags: [phase8, ubuntu, roles-anywhere, ssh, apt, xdcv]
requires:
  - phase: 08-13
    provides: "Roles Anywhere and exact-target SSH through AWS-StartSSHSession"
provides:
  - "A v2 Xdcv installer result with bounded, allowlisted apt failure classification"
  - "Distinct one-shot reconciliation-04 and package-install-03 routes"
  - "Immutable package failure evidence to drive a read-only diagnosis"
affects: [HOST-13, QUAL-05]
requirements-completed: []
key-decisions:
  - "Preserve consumed attempts 01/02 and diagnostic 02; use unique follow-up paths"
  - "Require exact recent Roles Anywhere reconciliation and a fresh exact-target preflight before package attempt 03"
  - "Reject inconsistent v2 apt mutation states: simulation failure means not_started; install failure means unknown"
  - "Do not retry attempt 03; add Plan 08-16 for read-only diagnosis because its failure class is unknown"
patterns-established:
  - "Reduce apt output in memory to a bounded allowlisted enum and never persist raw output"
  - "Separate operation route validity from the operation's blocked result"
coverage:
  - id: D1
    description: "V2 apt classification, privacy, and legacy v1 evidence validation"
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py"
        status: pass
      - kind: review
        ref: "08-15-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "Fixed reconciliation and one-shot install-03 routes"
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_ssh.py"
        status: pass
      - kind: other
        ref: "08-15-RECONCILIATION-04-OPERATION-REVIEW.md"
        status: pass
      - kind: other
        ref: "08-15-XDCV-INSTALL-03-OPERATION-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D3
    description: "Install only the matching nice-xdcv package and obtain fresh desktop readiness"
    requirement: HOST-13
    verification:
      - kind: other
        ref: "evidence/phase8-private-xdcv-install-14-follow-up-03.json"
        status: blocked
      - kind: other
        ref: "evidence/phase8-private-session-readiness-14-after-xdcv-install-03.json"
        status: blocked
    human_judgment: false
    rationale: "The exact one-shot attempt returned apt_install_failed with mutation=unknown and apt_failure_class=unknown; fresh readiness is blocked. Package state is not asserted. Plan 08-16 is the next read-only diagnostic."
status: blocked
result: attempt-03-consumed-with-unknown-apt-failure
completed: 2026-12-05
---

# Phase 8 Plan 08-15 Summary: Install Attempt 03 Captured, Package State Unknown

**The fixed v2 installer and distinct package route passed review and offline tests. Reconciliation 04 was exact, but the single install-03 operation failed with an unknown APT class; the attempt is consumed and no retry will run.**

## Implementation

- Added a v2 installer result that reduces bounded APT output to a fixed failure enum, discards it before serialization, and keeps attempt-01/02 v1 evidence valid.
- Both private and public validators enforce the mutation state: `apt_simulation_failed` requires `not_started`; `apt_install_failed` requires `unknown`.
- Added distinct follow-up-04 reconciliation and install-03 routes with unique markers, immutable results, exact prior-failure/diagnostic gates, reconciliation freshness checks, and fresh target preflight.
- The deep source review is clean; its findings and exact source fingerprints are in [08-15-REVIEW.md](08-15-REVIEW.md).

## Execution

- Reconciliation follow-up 04 ran once through Roles Anywhere and validated `status=exact` at `2026-12-05T19:52:49Z`; see [reconciliation operation review](08-15-RECONCILIATION-04-OPERATION-REVIEW.md).
- Install attempt 03 ran once on the original VM. Its fresh target preflight validated ready, then the installer returned `blocked/apt_install_failed/mutation=unknown/apt_failure_class=unknown`. Its fresh readiness result is blocked. Evidence and marker hashes are recorded in the [install operation review](08-15-XDCV-INSTALL-03-OPERATION-REVIEW.md).
- Attempts 01/02 and diagnostic 02 retain their pre-operation hashes and were not overwritten. No other package was allowed, and no service, session, Xorg, IAM, ingress, reboot, or VM replacement action was run.

## Verification

- Private SSH route suite: 68 tests passed.
- Private recovery suite: 13 tests passed.
- Installer and public v1/v2 validator suite: 11 tests passed.
- Public offline preflight passed with `aws_called=false`, `network_used=false`, and `gui_launched=false`.
- A branch-aware local validator checked the exact immutable reconciliation, install preflight, blocked v2 result, and blocked readiness records; the public v2 result validator also passed.
- Plan structure validation passed for both tasks; scoped `git diff --check` passed.

## Remaining work

The install result's `apt_failure_class=unknown` does not establish why APT failed, and `mutation=unknown` means package state is not yet known. Do not repeat attempt 03. Plan 08-16 adds a new read-only SSH diagnostic with a fresh target preflight and unique marker/result to report package state, dpkg health, and sanitized bounded apt/dpkg log signals. The existing native acceptance work remains blocked until package state and fresh desktop readiness are established.

No user action or renewed per-dispatch approval is needed within the current Phase 8 authorization.
