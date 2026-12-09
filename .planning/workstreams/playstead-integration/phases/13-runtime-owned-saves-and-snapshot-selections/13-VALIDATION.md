---
phase: "13"
slug: "runtime-owned-saves-and-snapshot-selections"
status: halted
nyquist_compliant: false
wave_0_complete: true
created: "2026-11-18"
---

# Phase 13 — Validation Strategy

> Phase 13 write and isolated fixture-test authority is recorded in 13-WAVE0.md. Focused owner-preservation and refusal checks pass; plan 13-04 is halted because both canonical full-suite gates fail on the existing dirty target/environment. Exact evidence is recorded below.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift XCTest over SQLite locally; Phoenix/ExUnit over PostgreSQL on the server (`ecto_sql` 3.14.0). |
| **Config file** | `playstead-mac/TestPlans/Unit.xctestplan`, `playstead-server/config/test.exs`, and `playstead-server/mix.exs`. |
| **Quick run command** | Focused macOS verification runner and unique-database `mix test` commands recorded in 13-WAVE0.md. |
| **Full suite command** | `xcodebuild test ... -testPlan Unit` and unique-database `mix precommit`, exactly as recorded in 13-WAVE0.md. |
| **Observed runtime** | Focused local set: 20.7s; post-fix selected macOS Unit tests: 28.8s; final canonical macOS Unit plan: 173.8s; raw noncanonical server diagnostic: 899.7s. |

---

## Sampling Rate

- **After every task commit:** Run the focused local or server test for the changed persistence boundary once its canonical command is established.
- **After every plan wave:** Run the affected local persistence and server synchronization suites, including migration-upgrade coverage from pre-feature data.
- **Before `$gsd-verify-work`:** Run the complete relevant local and server suites and every preservation/refusal control after authorization.
- **Max feedback latency:** Establish from the first authorized focused test run; no runtime estimate is available from read-only evidence.

---

## Per-Requirement Verification Map

| Requirement | Behavior to verify | Test type | Plan/task assignment | Automated command | Status |
|-------------|-------------------|-----------|----------------------|-------------------|--------|
| RUNTIME-02 | Resolve an existing session and compare its original mGBA runtime, battery line, selected snapshot and complete snapshot history before and after, including IDs, bytes and acknowledgments. | Existing-session resolver integration + persistence integration | 13-03 Task 2 | `cd ../playstead && PLAYSTEAD_CI_BUILD_ROOT=/private/tmp/playstead-phase13-mac playstead-mac/scripts/ci/run-mac-verification.sh --layers unit --only-testing PlaysteadTests/ManualStateRecoveryCaptureIntegrationTests` | 🟡 owner-bound coordinator and non-live persistence checks passed; no mGBA process was launched |
| RECORD-01 | Identical content under mGBA and a synthetic second runtime owner resolves to distinct battery lines; changing one leaves the other line, revisions, and acknowledgments unchanged. | Local + server persistence integration and migration recovery | 13-01 Tasks 1–2; 13-02 Task 1 | Local focused 83-test command below; server focused controller/state/sync command below; separate `--only owner_migration_recovery` run | ✅ local/server owner partition and migration recovery passed |
| RECORD-02 | For the same content and manual slot, both owners retain separate histories and selected heads locally and on the server. Verify reopen and preserve both owners' records across isolated recovery. | Local + API persistence integration and migration recovery | 13-02 Task 2; 13-03 Task 1 | Local focused 83-test command below; server focused controller/state/sync command below; separate `--only owner_migration_recovery` run | ✅ local/server owner-separated histories and selections passed |
| RECORD-03 | Battery-save capture/commit/selection and whole-machine snapshot capture/restore/selection remain separate; restoring a snapshot preserves a newer battery-save revision and acknowledgment. | Persistence integration | 13-03 Task 2 | `cd ../playstead && PLAYSTEAD_CI_BUILD_ROOT=/private/tmp/playstead-phase13-mac playstead-mac/scripts/ci/run-mac-verification.sh --layers unit --only-testing PlaysteadTests/ManualStateRecoveryCaptureIntegrationTests` | 🟡 durable load journal and uploaded battery acknowledgment remain separate; native mGBA restore was not launched |
| RECORD-04 | Wrong owner, content, or profile refuses before record bytes, selected head/slot, or acknowledgment changes. | Negative-control persistence integration | 13-01 Task 2; 13-04 Tasks 1–2 | Local focused 83-test command below plus post-fix selected Unit run; server focused controller/state/sync command below | ✅ local write, state selection, inbound sync, assembled snapshot bootstrap, and server mismatch controls passed |

---

## Final Gate Results — 2026-11-18

**Focused macOS verification — passed.** The authorized runner executed 83 tests, including 25 required controls, with 0 failures. The set covered owner-separated saves, state histories, custody retries, sync convergence, inbound/outbound save sync, refused-owner cursor retention, malformed snapshot rejection, unknown-event compatibility, and the legacy `save_revision` alias.

```sh
cd ../playstead
PLAYSTEAD_CI_BUILD_ROOT=/private/tmp/playstead-phase13-mac playstead-mac/scripts/ci/run-mac-verification.sh --layers unit --only-testing PlaysteadTests/SaveStoreTests PlaysteadTests/SaveUploadLaneTests PlaysteadTests/JournalRevisionMergeTests PlaysteadTests/StateStoreTests PlaysteadTests/ManualStateRecoveryCaptureIntegrationTests PlaysteadTests/StateCustodyIntentTests PlaysteadTests/StateCustodyRetryTests PlaysteadTests/StateCustodyTracerTests PlaysteadTests/StateConvergenceTests PlaysteadTests/SaveUploadLaneLineageTests PlaysteadTests/SyncEngineTests
```

**Post-fix focused Unit selection — passed.** The exact 11 Phase 13 persistence/sync test classes above plus the two assembled snapshot bootstrap tests passed 85 tests, with 0 failures and 0 skips in 28.8 seconds. This direct Xcode Unit-plan run was used because the scoped runner could not produce its allowlisted evidence under sandboxed SwiftPM package resolution; its result bundle is `/private/tmp/playstead-phase13-focused-post-fixture.xcresult`.

```sh
xcodebuild test -project playstead-mac/Playstead.xcodeproj -scheme Playstead -testPlan Unit \
  -destination 'platform=macOS' -derivedDataPath /private/tmp/playstead-phase13-xcode \
  -packageCachePath /private/tmp/playstead-phase13-xcode/SourcePackages \
  -clonedSourcePackagesDirPath /private/tmp/playstead-phase13-xcode/SourcePackages \
  -resultBundlePath /private/tmp/playstead-phase13-focused-post-fixture.xcresult -quiet \
  -only-testing:PlaysteadTests/SaveStoreTests \
  -only-testing:PlaysteadTests/SaveUploadLaneTests \
  -only-testing:PlaysteadTests/JournalRevisionMergeTests \
  -only-testing:PlaysteadTests/StateStoreTests \
  -only-testing:PlaysteadTests/ManualStateRecoveryCaptureIntegrationTests \
  -only-testing:PlaysteadTests/StateCustodyIntentTests \
  -only-testing:PlaysteadTests/StateCustodyRetryTests \
  -only-testing:PlaysteadTests/StateCustodyTracerTests \
  -only-testing:PlaysteadTests/StateConvergenceTests \
  -only-testing:PlaysteadTests/SaveUploadLaneLineageTests \
  -only-testing:PlaysteadTests/SyncEngineTests \
  -only-testing:PlaysteadTests/ShellWiringTests/testFirstSyncBootstrapsFromSnapshotAndStoresItsCursor \
  -only-testing:PlaysteadTests/OnlyCopyWiringTests/testCleanBootstrapFetchesRestoredSaveBytesThroughProductionWiring
```

**Canonical macOS Unit plan — failed after the fixture fixes.** The full plan completed in 173.8 seconds with 984 passed and 21 failed out of 1,005. The two snapshot-bootstrap failures from the earlier run are now passing. Remaining failures comprise UI/contract drift, unrelated MGBA/build/filesystem checks, and an AppKit `_NSWindowTransformAnimation` deallocation crash in an outbox test. Result bundle: `/private/tmp/playstead-phase13-xcode-post-fixture.xcresult`.

**Focused server and migration checks — passed.** The controller/state-choice/sync selection passed 15 tests with 0 failures (one migration-tagged test excluded); migration recovery passed separately with 1 test and 0 failures. Both used newly generated unique `PLAYSTEAD_TEST_DATABASE` values.

```sh
cd ../playstead/playstead-server
PLAYSTEAD_TEST_DATABASE=playstead_phase13_syncfix_retry_$(date -u +%Y%m%d%H%M%S)_$RANDOM MIX_ENV=test mix test test/playstead_web/controllers/api/v1/saves_controller_test.exs test/playstead/saves_state_choice_test.exs test/playstead/sync/state_convergence_test.exs --exclude owner_migration_recovery
PLAYSTEAD_TEST_DATABASE=playstead_phase13_syncfix_migration_$(date -u +%Y%m%d%H%M%S)_$RANDOM MIX_ENV=test mix test test/playstead/saves_state_choice_test.exs --only owner_migration_recovery
```

**Canonical server precommit — blocked before tests.** `mix precommit` stopped at repository-wide `mix format --check-formatted` because these five unrelated pre-existing files are unformatted: `test/playstead_web/return_intent_test.exs`, `test/playstead_web/browser/phase24_acceptance_recovery_test.exs`, `lib/playstead_web/return_intent.ex`, `test/playstead_web/return_intent_resource_authorization_test.exs`, and `test/playstead_web/live/phase24_acceptance_recovery_test.exs`. Scoped formatting checks for the Phase 13 server files passed.

**Raw full server suite — noncanonical diagnostic.** With the official matching ChromeDriver 158.0.8127.36 in private temporary storage, raw `MIX_ENV=test mix test` completed 452 features, 13 properties, and 1,742 tests with 102 failures in 899.7 seconds. This bypassed the documented `required-browser.py --precommit` wrapper and omitted `PLAYSTEAD_PHASE7_EVIDENCE_DIR`; no failure list was retained, so the 102 failures cannot be attributed and are not acceptance evidence. The wrapper supplies an invocation-specific evidence path, while a Phase 24 browser test currently expects a different private-root pattern; this mismatch needs its owning workflow review. The canonical `mix precommit` remains blocked at the unrelated repository-wide formatter check above.

```sh
cd ../playstead/playstead-server
CHROMEDRIVER_PATH=/private/tmp/playstead-phase13-chromedriver-158/chromedriver-mac-arm64/chromedriver PLAYSTEAD_TEST_DATABASE=playstead_phase13_final_retry_$(date -u +%Y%m%d%H%M%S)_$RANDOM MIX_ENV=test mix test
```

**Scope and target.** Playstead remained at branch `feat/dev-standup-and-uat7-closure`, base `cf62b19e61517cd149f978ba0f2d63803ba3c4e4`, with extensive pre-existing dirty work. Scoped `git diff --check` and scoped server formatting checks passed. The two assembled snapshot fixture responders now include the supported representation header. Whole-target `git diff --check` still reports unrelated whitespace in a Phoenix Console evidence file and `playstead-mac/AdapterRuntime/ManagedMGBA/managed-session.patch`. No Phase 13 file was staged or committed. No live database, app stand-up, deployment, release, hardware, or Phase 14 operation ran.

---

## Wave 0 Requirements

- [x] Confirm the intended Playstead source identity and record the Phase 13 write and isolated-fixture authorization.
- [x] Identify the local/server database stacks, test configuration, canonical focused/full commands, and migration test mechanisms from the authorized target.
- [x] Identify the bounded isolated fixture setup for legacy mGBA battery lines, state histories, manual selection, and acknowledgments.
- [x] Specify generated/licensed synthetic-owner fixture data and prohibit tracked/logged raw ROM/save/snapshot bytes.
- [x] Record that no Playstead LibFuturo consumer or package digest exists; exact package identity is assigned to Phase 14 and no placeholder identity may be used in Phase 13.
- [x] Reconcile all 17 probe-edge source identities/statuses and the recall→precision prohibition ledger with no-silent-drop accounting in 13-WAVE0.md; preserve unresolved edges and descriptor-less flagged-unverified prohibitions.
- [x] Specify isolated local/server recovery tests that upgrade a legacy mGBA fixture, add a synthetic second-owner record set, then recover a compatible checkpoint containing both sets.

---

## Manual-Only Verifications

All Phase 13 persistence behaviors must have automated verification. No manual-only behavior is accepted as a substitute for the required local/server preservation and refusal controls.

---

## Validation Sign-Off

- [x] All tasks have an automated verify command or an explicit Wave 0 dependency
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all missing test commands, fixtures, and target-version evidence
- [x] No watch-mode flags
- [x] Feedback latency is measured and bounded
- [ ] `nyquist_compliant: true` set after validation is completed
- [x] Every high-severity security finding is closed; read-only review findings were fixed and re-reviewed.
- [x] Final validation records the exact post-run result/status for each requirement mapping.

**Approval:** Phase 13 execution authority was granted. Phase acceptance remains pending because the canonical full local and server gates did not pass.
