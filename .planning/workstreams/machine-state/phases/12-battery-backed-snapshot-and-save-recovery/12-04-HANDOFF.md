# Phase 12 plan 12-04 handoff

**Status:** Complete. The canonical local gate passed after identifying and correcting the execution environment for the macOS host route.

**Supersedes:** The earlier blocked-run handoff and report IDs below. Current canonical identity and report references are in `build/check/verification-identity.txt`; see [12-04-SUMMARY.md](12-04-SUMMARY.md) and [12-VALIDATION.md](12-VALIDATION.md).

## Completed and committed

- Added dedicated source recovery and wrong-oracle CTests, plus installed-consumer equivalents in the existing relocated `--save-restart` route.
- Added a required `installed_consumer_battery_snapshot` result with fail-closed validation for exact core/source/profile/configuration/fixture/target identities, state format/API/behavior revisions, recovery and oracle markers, stage outcomes, and moved archive/executable hashes.
- Added independent mutation controls for missing and conflicting identities, false recovery literals, missing artifact hashes, failed/skipped/cancelled children, and legacy snapshot-only/save-only reports.
- Removed duplicate battery recovery/oracle calls from the legacy snapshot routes. Dedicated battery routes now carry that evidence while the battery-free snapshot tests retain their checks.
- Corrected the expected Nesturbator state format to 3, matching the pinned release.

Relevant implementation commits: `725a252`, `494e700`, `7b586d6`, and `749c725`.

## Verification

- Passed: source battery recovery and wrong-oracle CTests.
- Passed: `required_result_controls`, including complete-report acceptance and the independent negative controls.
- Passed: `./tests/installed-consumer/relocate-consumer.sh --save-restart`; the report under `build/check/relocation-reports/` contains the current pin, installed artifacts, full-span restore marker, failed-replacement preservation, successful reopen, and oracle-control evidence.
- Passed: actual battery consumer report validation against the relocated report.
- Passed: `./scripts/check.sh` outside the workspace sandbox. All 35 top-level CTests and 42 required result rows passed; the relocated save/restart consumer passed.
- Passed: installed macOS host report at `macos_host_report_ref` in `build/check/verification-identity.txt`, including `host_timing`, `host_audio`, and real playback evidence.
- Passed: battery recovery marker and installed artifact identities in the relocation report referenced by `build/check/verification-identity.txt`.
- After review, exact-fixture battery eligibility was enforced in the adapter. Altered MMC1 and MMC3 routes return `LF_UNSUPPORTED` before caller buffers or live machine state change; the current marker is in the referenced relocation report.
- Root cause: the workspace sandbox exposes zero AudioToolbox components to the test process. The same read-only probe outside the sandbox found 129 system components, after which the unchanged canonical host test passed. No source or test was skipped or weakened.
- The canonical identity and required-result rows are preserved in `build/check/verification-identity.txt`.

## Closeout

Phase 12 verification and requirement tracking are complete. The next actor is the maintainer, who can clear context and choose the next milestone workflow. No hosted CI, hardware run, release, publication, or sibling-repository operation was performed.
