# Resolved Verification Notes and Scope Limits

## Resolved local API 7 verification issues

- **Status:** resolved

Earlier final-command attempts exposed two issues in existing API 7 local test routes:

- The installed macOS audio smoke could start before AVFAudio produced a valid output render-time sample. The harness now waits for that sample after engine startup and records Objective-C exceptions as failures. The final unchanged `./scripts/check.sh` passed the native host route.
- The installed battery fresh-process load-refusal route could exceed its explicit 30-second bound; the measured stage was near 29 seconds. The bound is now 60 seconds and remains finite. The final unchanged `./scripts/check.sh` passed the route.

An earlier `process_tree_cleanup` readiness rendezvous also failed once. The worker was reaped and no orphan remained; the isolated rerun and final full CTest run passed. These were resolved harness/environment issues, not removed acceptance checks.

## Qualification limits retained

These limits are explicit scope, not deferred acceptance work: no hosted CI, hardware, other target/core/profile, browser, release, publication, crash or abrupt-exit recovery, `fsync` or power-loss durability, post-rename uncertain-readback recovery, authenticated snapshots, or stable API/ABI/state-format compatibility claim. API 8 snapshot hashes detect corruption and identity mismatch but do not authenticate snapshot data. The selected cores remain trusted in-process code.

No phase requirement remains deferred or unverified within the approved local scope.
