---
phase: 02
status: fixed
---

# Phase 02 review fixes

## Fixed Issues

### WR-01: README still describes completed checks as future work

Updated README.md to state the current local fresh-process save/restart, controlled pre-rename recovery and relocated installed-consumer proof. OS-crash/power-loss durability and other targets remain unqualified.

### WR-02: Seam evidence still reports the pre-Phase-04 test scope

Updated docs/nesturbator-seams.md to the current fourteen CTests plus separate relocated-consumer result, corrected the compiler version from the preserved identity, and retained hosted/hardware/other-target/durability limits.

## Verification

The final canonical regression check and preserved evidence are recorded in [02-VERIFICATION.md](02-VERIFICATION.md). No production implementation or test logic changed.

## Additional Phase 02 review fixes — 2026-11-01

The gap-closure review found two evidence issues, both corrected:

- The load-matrix fixture now allocates each case at its submitted extent. It
  verifies that AddressSanitizer marks the first byte after the content span
  inaccessible and checks the submitted bytes remain unchanged after the
  public load call.
- The current route inventory now includes the separate I04-01 iNES v1
  implicit-CHR-RAM test and reports 20 CTests plus 22 required result rows.

The final `./scripts/check.sh` run passed 20/20 CTests and 22/22 required
results, including both relocated installed-consumer journeys. The standard
follow-up review of the span helper and updated documents was clean with no
findings. CORE-03's broader parser-input completeness remains pending.
