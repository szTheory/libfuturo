---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-18"
subsystem: infrastructure
tags: [phase8, ubuntu, ssh, apt, xdcv, diagnostic]
requires:
  - phase: 08-17
    provides: "Consumed APT readiness diagnostic 04 with a sanitized pre-APT failure"
provides:
  - "Independent read-only evidence for the pre-APT Ubuntu/DCV/package-state checks"
  - "Fresh exact Roles Anywhere policy readback and exact-target SSH preflight"
affects: [HOST-13, QUAL-05]
requirements-completed: []
key-decisions:
  - "Preserve diagnostic 04 and every earlier consumed marker; use the distinct diagnostic-05 route"
  - "Continue with a separate exact-package APT readiness simulation; do not infer APT readiness from pre-APT stage success"
  - "Do not ask for another per-operation approval inside the already authorized Phase 8 boundary"
patterns-established:
  - "Gate each SSH observation on validated predecessor evidence and a fresh exact-target preflight"
  - "Use fixed guest commands and schema-validated output instead of exposing a general shell"
coverage:
  - id: D1
    description: "Fixed guest stage probe covers the pre-APT Ubuntu, architecture, DCV release mapping, and package-state checks"
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_ssh.py"
        status: pass
      - kind: review
        ref: "08-18-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "One read-only guest probe on the original VM with fresh policy and target gates"
    requirement: HOST-13
    verification:
      - kind: other
        ref: "08-18-APT-STAGE-DIAGNOSTIC-05-OPERATION-REVIEW.md"
        status: pass
      - kind: other
        ref: "evidence/phase8-private-xdcv-apt-stage-diagnostic-14-follow-up-05.json"
        status: pass
    human_judgment: false
status: complete
result: pre-apt-stage-complete-package-absent
completed: 2026-12-05
---

# Phase 8 Plan 08-18 Summary: Pre-APT Stage Confirmed

The new fixed read-only probe completed all pre-APT checks on the original Ubuntu VM. It confirms Ubuntu 24.04 on `amd64`, DCV server `2026.0.25174-1`, supported release mapping `2026.0`/build `25174`, and `nice-xdcv` absent. The earlier readiness result remains an unexplained `diagnosis_failed`; this successful stage probe does not show that the vendor archive or APT simulation is ready.

## Implementation and verification

- Added a route-specific Roles Anywhere reconciliation record and one-shot marker, separate from consumed readbacks.
- The command validates install-03, diagnostic-03, and diagnostic-04, including their saved preflights, before either new marker. It checks policy readback freshness before guest reservation and again immediately before fresh exact-target preflight.
- The guest probe uses only fixed read-only Ubuntu, architecture, DCV version/release, and package-state checks. It has no APT, vendor download, guest temp directory, or package mutation path.
- The focused Phase 8 helper suite passed 91 tests; full private helper discovery passed 183 tests. AST and generated-payload checks, fixed-command/privacy checks, and diff checks passed. Independent source review is clean; see [review](08-18-REVIEW.md) and [plan check](08-18-PLAN-CHECK.md).

## Live diagnostic

- The dedicated Roles Anywhere policy record validated `exact`; the fresh target preflight validated `ready`.
- The immutable stage result validated `observed`, `stage=complete`, and `blocker=none`; package state is `not_installed`. See the [operation review](08-18-APT-STAGE-DIAGNOSTIC-05-OPERATION-REVIEW.md) and [sanitized result](evidence/phase8-private-xdcv-apt-stage-diagnostic-14-follow-up-05.json).
- Its unique policy-readback and guest markers are consumed. No APT simulation, download, install, service/session/Xorg/IAM/ingress change, reboot, or VM replacement occurred. No SSO or GUI operation was needed.

## Remaining work

Diagnostic 04's generic failure is not explained, and APT readiness is still unknown. The next operation must use a distinct reviewed read-only APT simulation route, validate the vendor archive and exact simulated package plan, and preserve the existing package boundary. Do not install unless the exact simulation proves that only `nice-xdcv` would be added. The user has already authorized continuing within these Phase 8 limits; no reauthorization is needed.
