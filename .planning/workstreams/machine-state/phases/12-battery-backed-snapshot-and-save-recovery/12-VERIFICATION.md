---
phase: 12-battery-backed-snapshot-and-save-recovery
verified: 2026-11-06T01:03:51Z
status: passed
score: 6/6 must-haves verified
covered_files:
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-01-PLAN.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-01-SUMMARY.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-02-PLAN.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-02-SUMMARY.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-03-PLAN.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-03-SUMMARY.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-04-PLAN.md
  - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-04-SUMMARY.md
  - CMakeLists.txt
  - build/check/ctest-output.log
  - build/check/ctest-results.junit.xml
  - build/check/relocation-reports/relocate-libfuturo-relocate.NeDJgM.txt
  - build/check/relocation-reports/relocate-libfuturo-relocate.fDbHJL.txt
  - build/check/verification-identity.txt
  - cmake/ValidateRequiredResults.cmake
  - docs/nesturbator-profile.md
  - scripts/check.sh
  - src/nesturbator_adapter.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/nesturbator_session.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/nesturbator_session.c
covered_digest: "v4:sha256:b9d4c62735b39b0b6399e4458a51a1949f08736b2e4514bf3f9ea2ec6422e5e2"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 10
  total: 10
  not_honored: []
re_verification:
  previous_status: passed
  previous_score: 6/6
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 12: Battery-Backed Snapshot and Save Recovery Verification Report

**Phase Goal:** A LibFuturo consumer can restore the selected battery-backed machine state and safely reconcile the resulting media with host-owned durable save revisions.
**Verified:** 2026-11-06T01:03:51Z
**Status:** passed
**Re-verification:** Yes — refreshed against the committed source and latest canonical run. The preceding verification already closed the two original gaps.

### Current Verification Identity

The latest `./scripts/check.sh` run is `libfuturo-relocate.NeDJgM`, bound to source commit `1f26ceb0718a11613317927ed46034ea42582483`. It passed 35/35 CTests and 42/42 required results, including the installed battery recovery route and the installed macOS host timing/audio/playback route. The checker records `source_worktree=dirty` because unrelated untracked files remain preserved; its `source_worktree_fingerprint` is the SHA-256 of the empty tracked diff (`sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The source and relocated installed consumer routes execute the generated MMC1 battery recovery journey, and the canonical acceptance route requires both results. | ✓ VERIFIED | Source CTests and exact markers are registered in CMakeLists.txt:401 and scripts/check.sh:237, 464. Run `libfuturo-relocate.NeDJgM` has 35/35 CTests and 42/42 required results; the installed battery result is required and passed at verification-identity.txt:269. |
| 2 | Restore in the same live instance and successful-load session recovers all 8192 battery bytes and the independent machine, video, audio, and progress literals. | ✓ VERIFIED | Source and installed consumers assert the literal endpoint and full copied media; the source test passed in ctest-output.log, and the current installed report records the full replay marker at relocate-libfuturo-relocate.NeDJgM.txt:117. |
| 3 | A changed-byte restore increments this pinned profile's guest generation once, an identical restore leaves it unchanged, and neither changes the host's prior acknowledgment. | ✓ VERIFIED | Both consumer journeys compare generation and acknowledgment fields and payload bytes around each restore. Their successful marker records generation=changed-once,identical-unchanged; the host acknowledgment advances only after selected-file readback. |
| 4 | A partial replacement failure preserves the newer selected save and exact acknowledgment; a later successful replacement selects and reopens the distinct restored bytes. | ✓ VERIFIED | Both consumer journeys inject a prefix staging failure, compare the prior file/header/payload and acknowledgment, then reopen the restored payload after a successful commit. The canonical source and installed markers record failed-replacement=prior-commit-and-ack-preserved and recovery=prior-exact,restored-selected,reopened-exact. |
| 5 | Qualification is tied to the accepted source/core/profile/configuration/fixture/target and moved artifacts; wrong literal expectations reject, and the public contract remains connected to the consumer checks. | ✓ VERIFIED | Identity binds source commit `1f26ceb0718a11613317927ed46034ea42582483` and the empty tracked-diff fingerprint; the relocation report binds core release/revision, profile, configuration, fixture digest/extent, Darwin/arm64 route, and moved hashes. Required-result controls reject false or incomplete evidence, and contract_traceability passed in the current run. |
| 6 | Same-size altered MMC1 and battery-backed MMC3 content are refused by exact-fixture eligibility before capture or native restore, without changing the consumer-visible state. | ✓ VERIFIED | get_snapshot_native_size returns LF_UNSUPPORTED for unqualified battery routes before native state sizing; both public consumers check sizing/capture/restore refusal, output preservation, and subsequent continuation/media. The required marker records foreign=altered-mmc1,mmc3-refused. |

**Score:** 6/6 truths verified (0 present, behavior-unverified).

### Deferred Items

None. The machine-state workstream roadmap has no later phase assigned to these criteria.

### Advisory (New Scope, Unevidenced)

None. The static scan found no new-scope blocker or other unresolved implementation concern.

### Required Artifacts

The supported artifact query passed all 18 artifact declarations across Plans 12-01 through 12-04. Passed artifacts received the required regression sanity check; the two previously failed areas (current-source qualification and foreign-content refusal) received a full implementation and wiring review.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| src/nesturbator_adapter.c | Exact generated-fixture eligibility, envelope preflight, and native-before-adapter-publication ordering | ✓ VERIFIED | Substantive checks at get_snapshot_native_size and lf_nesturbator_restore_snapshot; linked by the source consumer through public snapshot/media APIs. |
| tests/nesturbator_save_oracle.h and tests/installed-consumer/nesturbator_save_oracle.h | Independent full-media and replay literals | ✓ VERIFIED | Fixed byte, frame, tick, video, and audio constants; installed copy is used by the relocated consumer. |
| tests/nesturbator_session.c and tests/installed-consumer/nesturbator_session.c | Source and installed recovery, refusal, negative-oracle, and save-recovery journeys | ✓ VERIFIED | Public consumer calls, state comparisons, save readbacks, and exact marker emitted only after assertions pass. |
| tests/nesturbator_save_fixture.h and tests/installed-consumer/nesturbator_save_fixture.h | Generated positive fixture and alternate MMC1/MMC3 refusal fixtures | ✓ VERIFIED | Builders are used by the consumer refusal checks; positive fixture digest stays fixed. |
| include/libfuturo/libfuturo.h and docs/contract.md | Public snapshot/media semantics and separation from host durability acknowledgment | ✓ VERIFIED | Existing documented contract agrees with profile-specific restore behavior and does not treat guest generation as a save revision. |
| docs/nesturbator-profile.md and docs/nesturbator-save-fixture.md | Exact profile boundary, generation effects, and independent fixture oracle | ✓ VERIFIED | Exact generated route and same-session limits are stated; the fixture document links the literals to executable assertions. |
| cmake/CheckContract.cmake | Contract-to-source/installed consumer traceability | ✓ VERIFIED | Required contract text maps to actual consumer assertion strings; contract_traceability passed in the canonical record. |
| CMakeLists.txt and tests/installed-consumer/CMakeLists.txt | Required source and installed recovery/oracle checks | ✓ VERIFIED | Dedicated tests and success markers are present; both are in the canonical required inventory. |
| tests/installed-consumer/relocate-consumer.sh and scripts/check.sh | One relocated installed route and canonical result collection | ✓ VERIFIED | The existing --save-restart route invokes the installed battery stage; current report contains the moved package hashes and marker. |
| cmake/ValidateRequiredResults.cmake | Fail-closed validation of battery identity, markers, child results, and moved artifacts | ✓ VERIFIED | Validator checks the exact producer fields and has negative controls; required_result_controls passed. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| src/nesturbator_adapter.c | tests/nesturbator_session.c | Public snapshot/media calls and linked test target | WIRED | The generic link query could not infer the runtime API boundary; direct consumer calls and canonical source CTest prove the connection. |
| tests/installed-consumer/nesturbator_session.c | installed oracle mirror | Local include and literal assertions | WIRED | Relocation keeps a downstream oracle copy; its replay constants and full-media model match the source oracle. |
| tests/nesturbator_save_fixture.h | tests/nesturbator_session.c | Fixture builders called by refusal checks | WIRED | Same-size alternate MMC1 and MMC3 fixtures reach the public eligibility controls. |
| tests/installed-consumer/nesturbator_session.c | include/libfuturo/libfuturo.h | Public API calls only | WIRED | Installed consumer uses exported API and no private adapter test seam. |
| cmake/CheckContract.cmake | docs/contract.md | Required normative text mapped to real assertions | WIRED | The query verified this link; the canonical contract_traceability check passed. |
| docs/nesturbator-profile.md | tests/nesturbator_save_oracle.h | Profile → fixture document → oracle | WIRED | The profile references the fixture contract, which identifies the source oracle and its independent literals. |
| scripts/check.sh | tests/installed-consumer/relocate-consumer.sh | Existing --save-restart relocation | WIRED | The canonical route invokes one moved-prefix install and records the installed battery result. |
| cmake/ValidateRequiredResults.cmake | tests/installed-consumer/relocate-consumer.sh | Parsed report fields and installed-file hashes | WIRED | The producer writes the battery report; scripts/check.sh passes it to the validator, which rejects missing or mismatched proof. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| src/nesturbator_adapter.c | Native snapshot payload | nesturbator_save_state / nesturbator_load_state on the live core | Yes | ✓ FLOWING |
| src/nesturbator_adapter.c | Battery bytes and guest generation | Core save span and nesturbator_save_generation, copied through lf_copy_media | Yes | ✓ FLOWING |
| Source and installed consumers | Selected durable save and acknowledgment | Copied public media → staged envelope → selected-file readback → host acknowledgment | Yes | ✓ FLOWING |

### Behavioral Spot-Checks

No tests were rerun during this verification, per instruction. These results are from the latest canonical `./scripts/check.sh` run. The source worktree is reported dirty due to preserved untracked files; the recorded fingerprint matches the empty tracked diff.

| Behavior | Command / evidence | Result | Status |
|---|---|---|---|
| Source battery recovery, complete refusal vector, generation and save-recovery assertions | build/check/ctest-output.log, nesturbator_battery_snapshot_recovery | Passed; source marker contains all required recovery fields. | ✓ PASS (recorded canonical run) |
| Source wrong-oracle controls | build/check/ctest-output.log, nesturbator_battery_snapshot_oracle_control | Progress, video, audio, and media mismatches were each rejected at their intended assertion. | ✓ PASS (recorded canonical run) |
| Relocated installed battery recovery and negative controls | build/check/relocation-reports/relocate-libfuturo-relocate.NeDJgM.txt | Exit 0; exact pin, fixture, moved archive/executable hashes, recovery marker, and wrong-oracle marker present. | ✓ PASS (recorded canonical run) |
| Contract traceability and required-result negative controls | build/check/ctest-output.log, contract_traceability and required_result_controls | Passed. | ✓ PASS (recorded canonical run) |
| Current source identity and full acceptance inventory | build/check/verification-identity.txt and git diff --binary HEAD | Commit `1f26ceb0718a11613317927ed46034ea42582483`; tracked diff fingerprint `sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`; 35/35 CTests and 42/42 required results passed. | ✓ PASS (recorded canonical run) |
| Installed macOS host timing, audio lifecycle, and playback | macos_host_report_ref → build/check/relocation-reports/relocate-libfuturo-relocate.fDbHJL.txt | Installed host timing/audio and system playback evidence passed; the report binds to the same source commit. | ✓ PASS (recorded canonical run) |

### Probe Execution

No standalone probe command is declared in a PLAN. Phase 12 changed scripts/probe-process-tree-cleanup.sh as the helper for the process_tree_cleanup CTest; that CTest is recorded as passed in the canonical run and was not rerun separately.

| Probe | Command | Result | Status |
|---|---|---|---|
| No separate probe | N/A | process_tree_cleanup passed in the recorded canonical run. | N/A |

### Test Quality Audit

| Test File / Route | Linked Requirement | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---|---|---|
| tests/nesturbator_session.c / source battery recovery | SNAP-06, SNAP-07, SAVE-07, SAVE-08 | Yes | 0 found | No | Behavioral and exact-value | Passed in canonical run |
| tests/installed-consumer/nesturbator_session.c / installed battery recovery | SNAP-06, SNAP-07, SNAP-08, SAVE-07, SAVE-08 | Yes | 0 found | No | Behavioral and exact-value | Passed in relocated report |
| Source and installed wrong-oracle controls | SNAP-07, QUAL-01 | Yes | 0 found | No | Deliberate value-level rejection | Passed in canonical and relocated records |
| cmake/ValidateRequiredResults.cmake / required_result_controls | QUAL-01 | Yes | 0 found | No | Positive evidence plus one-at-a-time negative mutations | Passed in canonical run |
| cmake/CheckContract.cmake / contract_traceability | DOC-01 | Yes | 0 found | No | Required contract text mapped to consumer assertions | Passed in canonical run |

Static scan found no disabled linked tests or self-generated expected replay values. The fixture is generated input; the expected media/A/V/progress values remain independent literals.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| SNAP-06 | 12-01, 12-04 | Capture and restore the selected released profile with generated battery-backed MMC1 content in the same live session | ✓ SATISFIED | Source and relocated installed public-consumer recovery markers and exact identity evidence. |
| SNAP-07 | 12-01, 12-02, 12-04 | Restore battery RAM and machine state, then match independent progress/video/audio expectations | ✓ SATISFIED | Full-span and literal assertions plus four wrong-oracle controls passed. |
| SNAP-08 | 12-02, 12-04 | Refuse malformed, truncated, and incompatible snapshots before mutation | ✓ SATISFIED | Refusal vector compares continuation, media, generation, selected save, and acknowledgment; alternate battery routes refuse at eligibility. |
| SAVE-07 | 12-01, 12-02, 12-04 | Observe generation change and copy restored bytes through the public media API | ✓ SATISFIED | Changed restore +1, identical restore unchanged, and exact 8192-byte copy are checked by both consumers. |
| SAVE-08 | 12-01, 12-02, 12-04 | Preserve the prior durable revision through failed replacement and select restored bytes after successful reopen | ✓ SATISFIED | Injected prefix failure preserves prior file/ack; successful readback selects the distinct restored payload. |
| QUAL-01 | 12-01, 12-02, 12-04 | Require identity-bound source and relocated installed evidence, including negative controls | ✓ SATISFIED | Current diff identity, core/profile/configuration/fixture/target and moved artifact hashes all match the final record. |
| DOC-01 | 12-03, 12-04 | Keep public contract and profile rules aligned with battery restore and host save obligations | ✓ SATISFIED | Header, contract, profile, fixture oracle, and passed contract_traceability map. |

All seven requirement IDs assigned to Phase 12 appear in the current plans; none is orphaned.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No actionable debt markers, placeholders, empty implementations, or disabled linked tests found. | — | return NULL matches are test-helper error paths; XXXXXX matches are mktemp templates. |

### Decision Coverage

All 10 trackable decisions in 12-CONTEXT.md are honored by shipped artifacts. This gate is advisory and does not affect status.

### Prohibition Resolution

Plans 12-01 and 12-03 now mark their judgment-tier prohibitions resolved and provide concrete rationale and supporting evidence. The resolutions follow the maintainer instructions supplied with this task: keep guest generation separate from host durability; retain the same-process/session boundary and in-process trust limit; preserve external stops and the separate blocked gameplay gate. The public contract, profile, and consumer assertions reflect those decisions. No human checkpoint remains.

### Human Verification Required

None. This API/core phase has no user-facing interaction to test, and the previously open judgment items were explicitly resolved in the updated plans.

### Gaps Summary

Both prior gaps are closed. The final canonical evidence matches the current tracked source diff and qualifies the source plus relocated installed consumer route. The former native-identity attempt was an unreachable criterion after the reviewed exact-fixture eligibility restriction; the updated plan and security disposition now require the safer preflight refusal, which both consumers verify. No implementation gap or human decision remains for Phase 12.

---

_Verified: 2026-11-06T01:03:51Z_
_Verifier: the agent (gsd-verifier)_
