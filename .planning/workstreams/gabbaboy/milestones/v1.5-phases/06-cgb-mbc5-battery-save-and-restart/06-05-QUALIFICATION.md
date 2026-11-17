---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "05"
status: current-source qualification incomplete
authorization_status: authorized
source_fingerprint: sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884
source_commit: 1b897a85b9b31f51a3631fd914f1204c5dd7a324
target: Darwin/arm64
core_revision: a3f3390451f9a893aa47475f15a722ada86daaa6
canonical_authorized: TRUE
api8_authorized: TRUE
canonical_started: TRUE
api8_started: FALSE
evidence_setup_status: ready
---

# Phase 06-05 Current-Source Qualification Record

## Maintainer authorization

The maintainer explicitly selected **Authorize both** in response to the blocking-human checkpoint. The response was received and recorded at **2026-11-17T15:32:05Z**. This authorizes the exact source fingerprint `sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884`, checkout commit `1b897a85b9b31f51a3631fd914f1204c5dd7a324`, pinned GabbaBoy revision `a3f3390451f9a893aa47475f15a722ada86daaa6`, and target Darwin/arm64.

Read-only identity checks matched: repository root is `$HOME/projects/libfuturo`; `uname` reports Darwin/arm64; the source-worktree fingerprint helper returned the approved fingerprint; the worktree is dirty, as already disclosed, and no existing source files were changed for this record. The exact GabbaBoy revision is present in the project's pinned route and validator configuration.

## Command authorization and execution context

- Canonical: one attempt of exactly `bash scripts/check.sh` is authorized.
- API 8: one attempt of exactly `bash scripts/check-muhtari-api8.sh` is separately authorized, conditional on complete canonical success on the unchanged source.
- Context: `functions.exec_command` native host-shell request from the checkout root, `sandbox_permissions=require_escalated`, `tty:false`, `yield_time_ms:1000`; run in a background session only. The tool exposes the requested escalation path. Workspace reviewer acceptance is still required at invocation; this statement does not claim sandbox application has succeeded.
- Canonical limits: retain the script's 300-second configure/dependency-fetch bound, 180-second build bound, 300-second bounds on each of its three relocated installed routes, existing per-test CTest timeouts and supervised process cleanup. No new aggregate timeout or limit override.
- API 8 limits: retain existing per-test CTest limits and ordinary process handling. The script has no aggregate timeout; none is added.
- No retry or fallback: a changed fingerprint, unavailable/rejected context, failure, timeout, cancellation, incomplete evidence, or sandbox-application failure stops progression. No source repair, preflight, probe, focused rerun, Docker/VM substitute, permission mutation, sandbox bypass, or alternative execution context is authorized. Existing attributable-process cleanup must preserve unrelated processes.

API 8 may start only after the canonical route fully passes its complete required-results gate and exact-source installed-isolation checks. If canonical fails or the source changes, API 8 remains unrun. Historical qualification at `885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932` and the previously failed current-source attempt remain separately bound and unchanged.

## Evidence setup

Created `build/gabbaboy/phase06-05-qualification` after confirming its parent components were real directories without symlinks and the final path did not exist. The new directory is writable/searchable, empty at setup completion, and contains none of the eight reserved route capture paths. Each capture must be created exclusively by its route before invocation; never reopen with truncating redirection. Existing canonical failure outputs must be preserved with hashes before `scripts/check.sh` can replace them.

At this task boundary, neither route has started.

authorization_status=authorized
canonical_authorized=TRUE
api8_authorized=TRUE
canonical_started=TRUE
api8_started=FALSE
evidence_setup_status=ready
stop_reason=

## Prior canonical failure retained before the new route

Before the canonical script can replace `build/check` captures, preserved the prior current-source failure and its supporting evidence in `build/gabbaboy/phase06-05-qualification/prior-current-canonical-failure/`. The copy contains 26 report, log, inventory, JUnit, process-fact, relocation-consumer, and package/consumer artifact files (3,060,202 bytes). SHA-256 manifest: `build/gabbaboy/phase06-05-qualification/prior-current-canonical-failure/manifest.tsv` (`sha256:7b7462529cd1a5e15babc76f969676cf2ef647ebdca75585dd7d401ad6beb1fb`). Every copied file matched its source hash; the original files remain in place. The source-worktree fingerprint remains bound to the approved `a63a932a…b7461884` snapshot.

## Canonical route attempt

Started at 2026-11-17T15:40:51Z UTC in the approved background native host-shell context: bash scripts/check.sh. The route invocation is limited to this single attempt.

## Canonical attempt outcome

The workspace reviewer accepted the requested native-shell escalation, and the authorized `bash scripts/check.sh` invocation ran once in the background. CTest passed 82/82 in 231.43 seconds. The source CGB report passed on the approved commit/fingerprint/core. The relocated GabbaBoy installed report passed 27/27, including the CGB MBC5 cases and checkout/build denial; its run ID is `libfuturo-gabbaboy-relocate.b9g3TFZM` and its report SHA-256 is `12ea4324a9348a0b4bba5e366a6d87df1c6cb88030bf1fec21c2653700195ae7`.

The canonical aggregate **failed**. Its final validator reported `required=95, failed=1, ctest_exit=0`. The retained required-results table identifies the failed row as `installed_muhtari_session`, detail `muhtari-normal-link-or-marker-incomplete`; the CGB source and installed rows are passed. This means Phase 6 current-source qualification is still incomplete even though its CGB-specific source and installed cases passed.

The capture wrapper then failed while recording the script exit: the host shell was zsh, where `status` is read-only. As a result, `canonical.exit` and `source-fingerprint.after` are empty, and the script's exact exit code and post-run fingerprint were not captured. These required captures are left as-is; they are not recreated. The canonical log SHA-256 is `23a6515cfdd4c23a247658cb9234ceb3fc40507504fa52a98056eebd5614a61f`; `source-fingerprint.before` contains the authorized fingerprint. A read-only inspection of the retained required-results table confirms 94/95 required rows passed and the single Muhtari row failed.

The current route reports and supporting CTest, package, consumer, inventory, and process evidence are preserved under `build/gabbaboy/phase06-05-qualification/canonical-attempt-artifacts/`. Its `manifest.tsv` SHA-256 is `4b5a6001a955e41ff28ee07abf29088fd1332b5026bb3d03c139600a629436b7`. The earlier failed attempt remains preserved separately under `prior-current-canonical-failure/`.

API 8 was **not run** because the canonical aggregate did not pass. No retry, repair, alternate route, or API 8 execution was made. The explicit no-retry boundary remains in force; this gap-closure plan is incomplete.
