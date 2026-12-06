---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-19"
subsystem: infrastructure
tags: [phase8, ubuntu, ssh, apt, xdcv, diagnostic]
requires:
  - phase: 08-18
    provides: "Successful pre-APT Ubuntu/DCV/package observation and exact historical policy record"
provides:
  - "Bounded, stage-aware fixed APT readiness simulation route"
  - "Validated exact-package simulation evidence for the original Ubuntu VM"
affects: [HOST-13, QUAL-05]
requirements-completed: []
key-decisions:
  - "Keep Plan 08-18's consumed policy readback as historical exact evidence; require a distinct fresh readback for each current operation"
  - "Preserve the exact-package simulation as read-only; installation remains a separate fixed operation"
  - "Continue within the standing Phase 8 authorization without per-dispatch approval"
patterns-established:
  - "Stream untrusted archive inspection under explicit member and expanded-byte bounds before a second bounded extraction pass"
  - "Bound subprocess output before buffering and preserve fixed sanitized failure-stage records"
  - "Separate historical exact policy evidence from current-operation freshness gates"
coverage:
  - id: D1
    description: "The fixed diagnostic route verifies the official DCV-matched package and simulates only its exact package delta"
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_ssh.py"
        status: pass
      - kind: review
        ref: "08-19-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "One read-only APT simulation on the original VM with fresh policy and target gates"
    requirement: HOST-13
    verification:
      - kind: other
        ref: "08-19-APT-READINESS-DIAGNOSTIC-06-OPERATION-REVIEW.md"
        status: pass
      - kind: other
        ref: "evidence/phase8-private-xdcv-apt-readiness-diagnostic-14-follow-up-06.json"
        status: pass
    human_judgment: false
status: complete
result: apt-simulation-ready-nice-xdcv-only-package-absent
completed: 2026-12-06
---

# Phase 8 Plan 08-19 Summary: Exact APT Simulation Ready

The fixed route completed its read-only APT simulation on the original Ubuntu VM. It verified the official `nice-xdcv` package matching DCV `2026.0.25174-1` and found that the only simulated package change is `nice-xdcv` (`2026.0.715-1`). The package remains absent; this plan did not install it or update package indexes.

## Implementation and verification

- Added a distinct one-shot route with exact predecessor validation, a fresh Roles Anywhere readback, a fresh original-target preflight, and the existing per-connection EIC/private SSH path.
- Preserved `Release` mapping in the generated guest payload; bounded archive member count and expanded bytes, two-pass extraction, `dpkg-deb` output, APT streams, and SSH transport output; retained only fixed sanitized stage/result fields.
- Focused private helper tests passed (98), full private helper discovery passed (190), and the installer suite passed (15). AST parsing, generated-payload compilation, static no-mutation checks, and whitespace checks passed.
- Independent deep source review is clean; the plan check has no blockers and one file-count warning. See [review](08-19-REVIEW.md), [plan check](08-19-PLAN-CHECK.md), and [operation review](08-19-APT-READINESS-DIAGNOSTIC-06-OPERATION-REVIEW.md).

## Live diagnostic

- The route-specific Roles Anywhere policy record validated `exact`; the original-target preflight validated `ready` immediately before the connection.
- The immutable v2 result validated `ready`, `stage=complete`, `blocker=none`, `apt_plan=only_nice_xdcv`, and `package_status=not_installed`. See the [sanitized result](evidence/phase8-private-xdcv-apt-readiness-diagnostic-14-follow-up-06.json).
- Both unique one-shot markers are consumed. All ten predecessor evidence records retain their pre-operation hashes.
- No package, package index, service, session, Xorg, IAM, ingress, or VM lifecycle state was changed. No SSO or GUI operation was needed.

## Remaining work

Install only the verified `nice-xdcv` package through its own reviewed fixed route, then capture fresh strict readiness and continue the native window, picker, event-loop, and audio probes on this same VM. The maintainer already authorized these Phase 8 package and native feasibility steps; no per-dispatch approval is needed. Do not claim native desktop or audio acceptance from this simulation.
