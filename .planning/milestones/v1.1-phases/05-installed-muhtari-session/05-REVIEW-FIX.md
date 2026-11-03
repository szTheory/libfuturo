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

**Verification:** The focused `muhtari_package_modes` CTest passed with both target conflicts rejected. The final `./scripts/check.sh` run passed all 28 CTests and all 31 required results, including relocated consumer proofs. Latest run identity: `libfuturo-relocate.uWLLkb`.

### WR-01: Location record parsing breaks paths containing a pipe

The config now validates each imported-location property in place, without serializing the property name and path through a delimiter. The package-mode control installs and configures the enabled package from a prefix containing `|`, then verifies the Muhtari conflict is rejected by the Muhtari identity check specifically.

**Verification:** The focused `muhtari_package_modes` CTest passed, including `pipe-prefix=accepted`. The final `./scripts/check.sh` run passed all 28 CTests and all 31 required results with that marker included. Latest run identity: `libfuturo-relocate.uWLLkb`.
