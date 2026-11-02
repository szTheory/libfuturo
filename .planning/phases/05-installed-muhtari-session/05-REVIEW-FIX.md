---
phase: "05"
review: "05-REVIEW.md"
status: fixed
---

# Phase 05 Code Review Fixes

## Fixed Issues

### CR-01: Existing core targets bypass the colocated package identity check

The installed libfuturo config now requires each declared core target to be an imported static library and checks every declared, active, mapped, generic, and NOCONFIG archive location against the archive beside that core's installed package config. A mismatched or incomplete target causes `find_package(libfuturo)` to fail with an identity-specific message.

The installed-consumer package control now preloads conflicting same-named Nesturbator and Muhtari imported targets from outside the installation and verifies both are rejected. The canonical package-mode result requires both controls.

**Verification:** The focused `muhtari_package_modes` CTest passed with both target conflicts rejected. The final `./scripts/check.sh` run passed all 28 CTests and all 31 required results, including relocated consumer proofs. Run identity: `libfuturo-relocate.WawD6M`; the tested source changes were committed unchanged with this fix record.
