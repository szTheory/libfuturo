---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-20"
subsystem: infrastructure
tags: [ubuntu, ssh, apt, xdcv]
requires:
  - phase: 08-19
    provides: "Exact vendor archive/package digests and single-package simulation"
provides:
  - "Installed the verified Xdcv package on the original Ubuntu VM"
  - "Validated native session readiness and recorded the remaining console gate"
affects: [HOST-13, QUAL-05]
requirements-completed: []
status: complete
result: exact-package-installed-native-session-branch-blocked
completed: 2026-12-06
coverage:
  - id: D1
    description: "Install only the verified DCV-matched Xdcv package on the original Ubuntu VM"
    requirement: HOST-13
    human_judgment: false
    verification:
      - kind: other
        ref: "evidence/phase8-private-xdcv-install-14-staged-08.json"
        status: pass
      - kind: review
        ref: "08-20-XDCV-INSTALL-05-OPERATION-REVIEW.md"
        status: pass
  - id: D2
    description: "Capture fresh native session readiness without taking a session recovery action"
    requirement: QUAL-05
    human_judgment: false
    verification:
      - kind: other
        ref: "evidence/phase8-private-session-readiness-14-after-xdcv-install-08.json"
        status: pass
---

# Phase 8 Plan 08-20 Summary

The original VM installed the verified `nice-xdcv` package. The package result, exact-target preflight and desktop readiness all validated. The host recorded only `nice-xdcv` as a package change, with Xorg, diversions and tracked service invariants unchanged.

The decisive experiment was APT's actual call to dpkg with package writes refused by a stub. Dependency simulation and archive acquisition passed even without staging, but only a hash-verified copy staged in APT's private cache reached the unpack request. The staged installer used temporary APT configuration, rejected unverified install hooks and retained package locking. The independent review and final installer and private helper suites passed. See the [operation evidence](08-20-XDCV-INSTALL-05-OPERATION-REVIEW.md).

Desktop readiness reports one Ubuntu-owned idle console, zero connected clients, zero active graphical user sessions and a working Xdcv executable. The remaining native branch would close that console before starting a virtual session. Plan 08-14 excludes that branch under its restoration requirement. No native probe ran, SDL remains unselected, and HOST-13 and QUAL-05 remain open. Establish the console's current configuration and what can be restored before any session change.
