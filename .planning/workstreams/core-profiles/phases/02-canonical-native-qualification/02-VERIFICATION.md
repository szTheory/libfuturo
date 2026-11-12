---
phase: 02-canonical-native-qualification
verified: 2026-11-12T00:08:49Z
status: gaps_found
score: 4/6 must-haves verified
covered_files:
  - .planning/workstreams/core-profiles/phases/02-canonical-native-qualification/02-01-PLAN.md
  - .planning/workstreams/core-profiles/phases/02-canonical-native-qualification/02-01-SUMMARY.md
  - README.md
  - build/muhtari-api8/evidence/api8-20261111T235435Z-37076/installed-route.report
  - build/muhtari-api8/evidence/api8-20261111T235435Z-37076/required-results.tsv
  - build/muhtari-api8/evidence/api8-20261111T235435Z-37076/source-route.report
  - cmake/ValidateMuhtariApi8Results.cmake
  - cmake/ValidateMuhtariDocs.cmake
  - docs/muhtari-profile.md
  - scripts/check-muhtari-api8.sh
  - tests/installed-consumer/muhtari_pal.c
  - tests/installed-consumer/relocate-muhtari-api8.sh
  - tests/muhtari-api8-docs-contract.cmake
  - tests/muhtari_api8_result_controls.cmake
covered_digest: "v4:sha256:d0420cdaa1402d691b9e8ecf919d09dcd5db26dbb8d2239343fedff9a0d8b88c"
behavior_unverified: 0
overrides_applied: 0
gaps:
  - truth: "The required API 8 PAL route passes on native Linux/x86_64."
    status: partial
    reason: "Only the selected macOS arm64 route is evidenced. The existing native Linux/hosted gate remains closed until the exact tested source is mapped to an authorized ref containing the workflow."
    artifacts:
      - path: ".planning/workstreams/core-profiles/phases/02-canonical-native-qualification/02-VALIDATION.md"
        issue: "It records the native Linux/x86_64 result as pending; no native Linux result exists in this evidence bundle."
    missing:
      - "A passing unfiltered API 8 run on native Linux/x86_64 using the exact tested LibFuturo source."
  - truth: "A passing hosted API 8 Linux workflow run is bound to the exact final LibFuturo source commit, authorized ref, workflow/job, and route artifacts."
    status: partial
    reason: "No authorized source/ref/workflow mapping is established, so hosted execution was correctly not dispatched. Local route reports cannot satisfy the hosted binding."
    artifacts:
      - path: ".planning/workstreams/core-profiles/phases/02-canonical-native-qualification/02-VALIDATION.md"
        issue: "It records the exact-source/ref/workflow gate as pending."
    missing:
      - "An authorized ref containing the exact tested source and selected API 8 workflow, followed by a passing hosted run with bound artifacts."
---

# Phase 2: Canonical Native Qualification Verification Report

**Phase Goal:** An integrator can distinguish validated PAL support from pending targets using a fail-closed canonical check and an accurate public profile guide bound to the tested source and artifacts.
**Verified:** 2026-11-12T00:08:49Z
**Status:** gaps_found

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | The canonical API 8 validator requires the PAL source and installed route evidence and rejects missing PAL registration and skipped PAL results for the intended reasons. | ✓ VERIFIED | `source-ctest-output.log` records `missing-source-pal-registration`, `missing-installed-pal-registration`, and `skipped-installed-pal-testcase` rejected for the expected diagnostics; the positive route pair is accepted. |
| 2 | The final unfiltered API 8 route passes locally through source and relocated-installed consumers, with PAL input and route artifacts tied to the tested source bytes. | ✓ VERIFIED | Evidence bundle `build/muhtari-api8/evidence/api8-20261111T235435Z-37076/`: both reports say `result=pass`, `ctest_exit_status=0`, Darwin/arm64, Muhtari v0.12.0, and PAL input 16,512 bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`. Each route log contains five matching PAL identity records. Source CTest passed 17/17 and relocated-installed CTest passed 7/7. The report's source commit predates the final parser commit, while `source_worktree_fingerprint` binds the tested bytes; this does not establish the hosted source/ref gate. |
| 3 | The required API 8 route also passes on native Linux/x86_64. | ? UNCERTAIN | No native Linux execution is present. The existing validation record identifies this as externally gated; macOS or emulated execution cannot substitute. See the first structured gap. |
| 4 | A hosted API 8 Linux run is bound to the exact final source commit, authorized ref, workflow/job, and route artifacts. | ? UNCERTAIN | No authorized remote ref/workflow mapping or hosted run exists in the evidence. The hosted route was not dispatched. See the second structured gap. |
| 5 | The public guide states the released PAL identity and exact measured output bounds, identifies macOS arm64 as verified, distinguishes pending Linux/hosted qualification, and limits snapshot/media, hardware, gameplay, platform, and pixel-aspect claims. | ✓ VERIFIED | `docs/muhtari-profile.md` names Muhtari v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state format 1, `muhtari-pal-v1` / `muhtari-pal-joystick-default`, 320x292 INDEX8, 3,546,894/71,051 fps, 48 kHz mono S16, 962 capacity and the observed 960/962/961 sequence. It links the generated fixture and public consumer/oracle, and states the exact local/pending boundary and unsupported limits. `README.md` links the guide and retains Muhtari's default-off status. |
| 6 | CI-01, Phase 2 acceptance, and milestone acceptance remain incomplete until the external exact-source and native Linux/hosted evidence gate is satisfied. | ✓ VERIFIED | `02-VALIDATION.md`, the active workstream roadmap, and requirements record keep CI-01 and Phase 2 pending. The plan explicitly says not to infer acceptance from local or emulated runs. |

**Score:** 4/6 must-haves verified; 2 external qualification truths remain unresolved.

### Required Artifacts

All six artifacts declared in `02-01-PLAN.md` exist and are substantive (GSD `verify.artifacts`: 6/6):

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `tests/muhtari_api8_result_controls.cmake` | Direct PAL registration/JUnit negative controls | ✓ EXISTS + SUBSTANTIVE | Three direct PAL mutations and the positive pair are present; final route output records intended diagnostics. |
| `docs/muhtari-profile.md` | Authoritative profile guide | ✓ EXISTS + SUBSTANTIVE | Contains a separate PAL qualification section and exact scope/limits. |
| `README.md` | Concise PAL-aware profile summary | ✓ EXISTS + SUBSTANTIVE | Names PAL, links the guide, and retains default-off behavior. |
| `cmake/ValidateMuhtariDocs.cmake` | Rendered, section-scoped PAL documentation validation | ✓ EXISTS + SUBSTANTIVE | Reads the public guide, checks the PAL section, and validates README summary claims. |
| `tests/muhtari-api8-docs-contract.cmake` | Production checker mutations | ✓ EXISTS + SUBSTANTIVE | Copies real docs and tests hidden, duplicate, missing, incorrect, and overstated claims. |
| `02-01-SUMMARY.md` | Actual checks, evidence references, and external gate | ✓ EXISTS + SUBSTANTIVE | Records prior phase run and gate; newer fixture-identity evidence is recorded in Quick `261111-pcs` and `02-VALIDATION.md`. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|
| `tests/muhtari_api8_result_controls.cmake` | `cmake/ValidateMuhtariApi8Results.cmake` | Includes production validator and calls `api8_validate_pair` | ✓ WIRED | Confirmed in the mutation test source; the focused controls run in the final source route. |
| `docs/muhtari-profile.md` | `cmake/ValidateMuhtariDocs.cmake` | Checker reads and validates the guide's visible PAL section | ✓ WIRED | Checker sets `_profile_path` to the guide; its contract test copies the baseline and invokes the production checker. |
| `tests/muhtari-api8-docs-contract.cmake` | `cmake/ValidateMuhtariDocs.cmake` | Executes production checker against copied baseline and mutations | ✓ WIRED | Confirmed in test source and final route output. |
| `scripts/check-muhtari-api8.sh` | `cmake/ValidateMuhtariApi8Results.cmake` | Route invokes `ValidateRequiredResults.cmake`, which includes and calls the API 8 pair validator | ✓ WIRED | Confirmed through the script's actual result-validation command and CMake include/call. |

### Data-Flow Trace

No runtime UI or database output is part of this phase. The documentation checker reads the actual guide and README files, normalizes visible Markdown, then checks bounded claims. The route validator reads the generated report, inventory, JUnit, logs, and artifact identities; both PAL reports bind to records in their own route logs.

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|----------|------------------|--------|--------|
| PAL documentation baseline and negative controls | Final route's `muhtari_api8_docs_contract` result in `source-ctest-output.log` | Passed; intended duplicate, hidden, scoped, claim, and README regressions rejected | ✓ PASS |
| PAL evidence registration and skipped-test controls | Final route's `muhtari_api8_result_controls` result in `source-ctest-output.log` | Positive pair accepted; missing source registration, missing installed registration, skipped installed PAL test, and identity mutations rejected for intended reasons | ✓ PASS |
| Source and relocated-installed PAL consumers | Final canonical route reports and CTest logs | Both reports pass and bind the PAL input digest to five matching records in each route's own log | ✓ PASS |

These are retained results from the final route, not tests rerun by this verification. No new route or remote CI run was started.

### Probe Execution

Not applicable. The phase does not declare a probe and is not a migration/tooling phase.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| CI-01 | `02-01-PLAN.md` | API 8 PAL checks, selected macOS and Linux targets, exact hosted source/ref/workflow binding | ? PARTIAL | Mac source/installed routes and fail-closed controls pass; native Linux and hosted evidence remain behind the documented external gate. |
| DOC-01 | `02-01-PLAN.md` | Accurate released PAL route, bounds, verified targets, and limitations | ✓ SATISFIED | Guide and README reviewed; production documentation validator and mutation contract pass. |

No Phase 2 requirements are orphaned. The unchecked requirement registry remains a planning record to reconcile at phase/milestone close; it does not change the verified state of DOC-01 or the pending state of CI-01.

### Anti-Patterns Found

None. The scoped scan found no unresolved `TBD`, `FIXME`, or `XXX` markers, placeholder implementation, or console-only implementation in the phase artifacts. `XXXXXXXX` matches in shell scripts are `mktemp` templates, not debt markers.

## Human Verification Required

None. Local behavior is covered by retained automated source and installed-consumer evidence. The remaining native Linux/hosted gate requires an authorized source/ref/workflow mapping and agent-run hosted execution; it is not a user-run UAT item.

## Gaps Summary

The local macOS PAL route, its source/installed artifact identity checks, the negative evidence controls, and the public guide are verified. Phase acceptance is still incomplete because neither native Linux/x86_64 nor an exact-source-bound hosted run is evidenced. Preserve the existing gate and resume that route only after the authorized source/ref/workflow mapping changes; continue independent LibFuturo work meanwhile.

---

**Verification approach:** Goal-backward against Phase 2 roadmap success criteria plus plan must-haves.
**Must-haves source:** `ROADMAP.md` success criteria merged with `02-01-PLAN.md` frontmatter.
**Automated evidence:** Final focused pair passed 2/2 (17.00 s); final unfiltered API 8 route passed source 17/17 and relocated-installed 7/7 (79.33 s CTest time, per retained validation record). No tests were rerun during verification.
**Human checks required:** 0.

*Verified: 2026-11-12T00:08:49Z*
*Verifier: the agent (gsd-verifier)*
