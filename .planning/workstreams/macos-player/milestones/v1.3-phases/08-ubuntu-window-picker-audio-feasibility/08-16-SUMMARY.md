---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-16"
subsystem: infrastructure
tags: [phase8, ubuntu, ssh, apt, xdcv, diagnostic]
requires:
  - phase: 08-15
    provides: "Immutable install-03 failure and blocked readiness evidence"
provides:
  - "Reviewed bounded read-only diagnostic route for install attempt 03"
  - "Fresh sanitized package, Xdcv, dpkg, and apt/dpkg log observations"
affects: [HOST-13, QUAL-05]
requirements-completed: []
key-decisions:
  - "Preserve attempts 01–03 and diagnostic 02/03; no consumed marker is reused"
  - "Do not retry package installation while the captured APT failure cause remains unknown"
  - "Use a new bounded read-only apt readiness diagnostic to investigate before any future package mutation"
patterns-established:
  - "Bound SSH output during streaming and terminate the child on overflow"
  - "Correlate apt log transactions to the exact attempt marker and fail closed when no matching transaction exists"
coverage:
  - id: D1
    description: "Unique fixed diagnostic route, output privacy, and attempt correlation"
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "../aws-personal/tests/test_phase8_ssh.py"
        status: pass
      - kind: review
        ref: "08-16-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "One read-only diagnostic on the original VM with fresh target preflight"
    requirement: HOST-13
    verification:
      - kind: other
        ref: "08-16-XDCV-INSTALL-FAILURE-DIAGNOSTIC-03-OPERATION-REVIEW.md"
        status: pass
      - kind: other
        ref: "evidence/phase8-private-xdcv-install-failure-diagnostic-14-follow-up-03.json"
        status: pass
    human_judgment: false
    rationale: "The result confirms package absence and clean dpkg state, but contains no matching apt/dpkg log signal and leaves the install-03 APT cause unknown."
status: complete
result: package-absent-dpkg-clean-apt-cause-unknown
completed: 2026-12-05
---

# Phase 8 Plan 08-16 Summary: Install Failure Diagnosed, Cause Still Unknown

**The reviewed read-only route completed on the original VM. It confirms `nice-xdcv` remains absent and dpkg is clean, but the APT cause still has no log signal. The consumed install-03 route was not repeated.**

## Implementation and verification

- Added a unique diagnostic-03 route gated on the exact install-03 unknown failure and blocked readiness records.
- Capped SSH stdout/stderr at 4 KiB while streaming, stopped the subprocess on overflow, and returned only an allowlisted status.
- Tied apt history to the consumed install-03 marker time and result time; a prior transaction cannot be reused when attempt 03 has no matching history entry. Local-time parsing handles daylight-saving ambiguity and fails closed.
- The full private helper suite passed: 74 tests. AST/whitespace, generated v1/v2 programs, bounded-capture checks, and missing/incomplete log regressions passed. The independent deep source review found no remaining issues; see [review](08-16-REVIEW.md).

## Live diagnostic

- The fresh exact-target preflight validated ready.
- The immutable diagnostic validated `status=observed`, `package_status=not_installed`, `xdcv_executable=missing`, `dpkg_audit=clean`, `apt_log_signal=no_package_match`, `dpkg_log_signal=no_package_match`, and `apt_failure_class=unknown`.
- The diagnostic-03 marker is consumed. Its operation review binds source, input evidence, fresh preflight, sanitized output and result hashes: [operation review](08-16-XDCV-INSTALL-FAILURE-DIAGNOSTIC-03-OPERATION-REVIEW.md).
- No package, service, session, Xorg, IAM, ingress, or VM mutation occurred. Attempts 01–03 and diagnostics 02/03 remain immutable.

## Remaining blocker

The package is absent, but install attempt 03's nonzero APT result cannot be explained from the sanitized output or current bounded logs. Do not retry installation yet. Continue with a distinct fixed read-only APT readiness probe that runs the exact package simulation against the checksum-verified vendor package and captures only fixed status/allowlisted failure fields. Package installation remains within the existing `nice-xdcv` boundary and still requires a unique reviewed route and fresh exact-target preflight. No user action or SSO login is needed.
