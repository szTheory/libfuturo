---
milestone: v1
milestone_name: Initial experimental native headless integration
milestone_release_version: null
audited: "2026-11-01T17:20:02+00:00"
status: gaps_found
scores:
  requirements: 24/25
  phases: 0/4
  historical_phase_reports: 4/4
  integration: 18/18
  flows: 7/7
gaps:
  requirements:
    - id: CORE-03
      status: partial
      phase: "02"
      claimed_by_plans:
        - .planning/phases/02-real-core-session-and-defined-failures/02-01-PLAN.md
        - .planning/phases/02-real-core-session-and-defined-failures/02-02-PLAN.md
      completed_by_plans: []
      verification_status: passed
      requirement_verification_status: partial
      evidence: "Phase 02 report passes its named plan behaviors but explicitly leaves CORE-03 partial. REQUIREMENTS.md is unchecked; no SUMMARY completes it. Broader parser-input load-preservation evidence is absent."
  phases:
    - phase: "01"
      status: stale
      report: .planning/phases/01-executable-synthetic-session/01-VERIFICATION.md
      evidence: "CMakeLists.txt; README.md; docs/development.md; docs/nesturbator-seams.md; docs/synthetic-profile.md; examples/synthetic/main.c; include/libfuturo/libfuturo.h; scripts/check.sh; src/synthetic.c; tests/synthetic_boundaries.c"
      next_command: "$gsd-execute-phase 01"
    - phase: "02"
      status: stale
      report: .planning/phases/02-real-core-session-and-defined-failures/02-VERIFICATION.md
      evidence: "CMakeLists.txt; docs/development.md; docs/nesturbator-profile.md; docs/nesturbator-seams.md; docs/synthetic-profile.md; examples/synthetic/main.c; include/libfuturo/libfuturo.h; scripts/check.sh; src/libfuturo_internal.h; src/nesturbator_adapter.c; src/synthetic.c; tests/nesturbator_session.c; tests/synthetic_boundaries.c"
      next_command: "$gsd-execute-phase 02"
    - phase: "03"
      status: stale
      report: .planning/phases/03-game-progress-across-process-restart/03-VERIFICATION.md
      evidence: "CMakeLists.txt; docs/nesturbator-profile.md; docs/synthetic-profile.md; include/libfuturo/libfuturo.h; scripts/check.sh; src/synthetic.c"
      next_command: "$gsd-execute-phase 03"
    - phase: "04"
      status: stale
      report: .planning/phases/04-reproducible-installed-consumer/04-VERIFICATION.md
      evidence: "build/check/ctest-inventory.json; build/check/ctest-output.log; build/check/ctest-process-facts.txt; build/check/ctest-results.junit.xml; build/check/required-results.tsv; build/check/verification-identity.txt"
      next_command: "$gsd-execute-phase 04"
  integration: []
  flows: []
orphaned_requirements: []
tech_debt:
  - phase: 01-executable-synthetic-session
    items:
      - "Legacy VALIDATION.md uses status complete, outside the current validated/draft contract; run validate-phase 1 to reconcile. Discovery only; not auto-invoked."
  - phase: 04-reproducible-installed-consumer
    items:
      - "Deliberate implementation variants calibrate two of eight obligations, as approved; broader mutation coverage is optional future debt, not a missing selected acceptance behavior."
nyquist:
  compliant_phases: ["02", "03", "04"]
  partial_phases: []
  not_validated_phases: ["01"]
  missing_phases: []
  overall: not_validated
evidence:
  execution: retained_local_results_only
  product_tests_run_during_audit: false
  snapshot: .planning/audits/v1-evidence.json
  integration_report: .planning/audits/v1-INTEGRATION.md
---

# Initial milestone audit — gaps found

The milestone is **not ready to archive**. The three-source cross-reference supports 24 of 25 v1 requirements on the selected local profile; CORE-03 remains partial. All four historical phase reports say `passed`, but the supported GSD freshness check marks every report stale. The current retained regression results and cross-phase trace are green; they do not replace verifier refresh or complete parser coverage.

## Scope and definition of done

Scope is the approved four-phase **Initial experimental native headless integration** milestone, all 15 plans, and all 25 approved v1 requirements. The definition of done requires every v1 requirement to be implemented and verified, a real core through public installed artifacts, generated fixtures, fresh-process save recovery, calibrated controls, truthful result aggregation, and aligned source/artifact identity. No v2 candidate is included.

The roadmap names this initial milestone without assigning a release version, so `init.milestone-op` returns null version/name and reports zero completed phases despite the explicit completed checklists and progress table. This audit uses **v1** solely as the accepted requirement-set identifier and filename. It does not invent a semantic release version or a release/tag decision. The explicit roadmap and phase artifacts establish the four-phase scope. Reconcile version metadata before a later archive/tag action.

## Evidence and score meaning

| Dimension | Result | Meaning |
|---|---|---|
| Requirements | 24/25 supported; 1 partial | Traceability + verification rows + summary completion lists agree. Current verifier freshness is tracked separately. |
| Phase verification | 0/4 fresh; 4/4 historical passes | All reports exist; every current fingerprint check is stale. |
| Integration | 18/18 wired | All expected export/consumer/data connections traced. |
| End-to-end flows | 7/7 complete in retained evidence | No demonstrated broken flow; coverage limits remain explicit. |
| Retained canonical results | 14/14 CTests; 15/15 required rows passed | Clean source identity; no audit-time product execution. |

The workflow-required integration checker traced the current C/CMake implementation and retained evidence. The orchestrator independently parsed the JUnit/results/process records, checked required referenced files and eight isolated consumer stages, compared the recorded clean source to the current product files, queried all four verification statuses, and performed the requirements cross-reference. [Integration detail](audits/v1-INTEGRATION.md) and [durable evidence snapshot](audits/v1-evidence.json) preserve the findings.

The retained run identifies source `dcb12c36ab38794ddaf34a306f5be544d0332a18`, worktree `clean`, and run `libfuturo-relocate.v19mmV`. Its selected profile is macOS 26.6.2 arm64, Apple Clang 21.0.0 (clang-2100.1.1.101), CMake/CTest 4.4.3, SDK 26.5, Debug, with address/undefined instrumentation on the tested consumer. It uses exact Nesturbator revision `2338608ab184f040620a30d17756f5e06a42d4e3`. This clean run is newer than the dirty-source run referenced in Phase 4’s original report. Product files have no delta from the retained clean source at audit capture. Planning-only audit edits do not change that implementation.

No product tests were rerun during this audit: the audit contract aggregates existing verifications and integration evidence. Fresh document/evidence consistency checks validate this report, rather than implying a new product run. Raw mutable build evidence remains under `build/check`; the committed snapshot preserves identities, statuses, references and hashes for later reconciliation without copying machine-identifying log content.

## Three-source requirement cross-reference

All 25 traceability entries have a verification row and at least one claiming plan. There are no orphaned requirements. Every satisfied row is checked in REQUIREMENTS.md and listed in at least one SUMMARY `requirements-completed` field. CORE-03 is unchecked, explicitly partial in Phase 2, and absent from every summary completion list. Phase 2’s overall `passed` value is not used to override its requirement-level partial result.

| Requirement | Primary phase | REQUIREMENTS | VERIFICATION row | Completing summaries | Audit status |
|---|---:|---|---|---|---|
| SPEC-01 | 4 | Checked / Complete | SATISFIED | 04-03 | satisfied |
| SPEC-02 | 1 | Checked / Complete | SATISFIED | 01-01, 01-02, 01-04 | satisfied |
| SDK-01 | 1 | Checked / Complete | SATISFIED | 01-01, 01-04, 01-05 | satisfied |
| CORE-01 | 1 | Checked / Complete | SATISFIED | 01-01 | satisfied |
| CORE-02 | 1 | Checked / Complete | SATISFIED | 01-01, 01-03 | satisfied |
| CORE-03 | 2 | Unchecked / Pending | PARTIAL | None | partial |
| CORE-04 | 1 | Checked / Complete | SATISFIED | 01-01, 01-03 | satisfied |
| CORE-05 | 1 | Checked / Complete | SATISFIED | 01-01, 01-03 | satisfied |
| CORE-06 | 1 | Checked / Complete | SATISFIED | 01-01, 01-03 | satisfied |
| CORE-07 | 1 | Checked / Complete | SATISFIED | 01-01, 01-03 | satisfied |
| CORE-08 | 2 | Checked / Complete | SATISFIED | 02-03 | satisfied |
| SAVE-01 | 3 | Checked / Complete | SATISFIED | 03-01 | satisfied |
| SAVE-02 | 3 | Checked / Complete | SATISFIED | 03-01, 03-02 | satisfied |
| SAVE-03 | 3 | Checked / Complete | SATISFIED | 03-01, 03-03 | satisfied |
| SAVE-04 | 3 | Checked / Complete | SATISFIED | 03-03 | satisfied |
| CONF-01 | 1 | Checked / Complete | SATISFIED | 01-01, 01-03, 01-04, 01-05 | satisfied |
| CONF-02 | 2 | Checked / Complete | SATISFIED | 02-03 | satisfied |
| CONF-03 | 4 | Checked / Complete | SATISFIED | 04-03 | satisfied |
| REAL-01 | 2 | Checked / Complete | SATISFIED | 02-01, 02-02, 02-03 | satisfied |
| REAL-02 | 3 | Checked / Complete | SATISFIED | 03-01, 03-03 | satisfied |
| CONS-01 | 4 | Checked / Complete | SATISFIED | 04-01, 04-02, 04-04 | satisfied |
| CONS-02 | 4 | Checked / Complete | SATISFIED | 04-04 | satisfied |
| AUTO-01 | 4 | Checked / Complete | SATISFIED | 04-01, 04-02, 04-04 | satisfied |
| AUTO-02 | 4 | Checked / Complete | SATISFIED | 04-04 | satisfied |
| AUTO-03 | 4 | Checked / Complete | SATISFIED | 04-04 | satisfied |

The snapshot stores the full requirement text, claiming/completing plan paths, exact verification row, and traceability state for every row. This is a three-source acceptance check, not merely a count of checked boxes.

## Blocking gap: CORE-03 load preservation

**What is established:** bounded valid content, named malformed/truncated/unsupported content, configuration and size refusals, and controlled allocation failure preserve the previous usable session in same-history tests. The loader is connected through the real adapter and public consumer.

**What is missing:** broader parser-input classification and evidence for the prior-session postcondition across those classes. No later phase accepted or completed this gap. It remains an engineering verification gap; no runtime break is asserted and no user-run product test is needed. The approved requirement stays unchanged and unchecked. This forces `gaps_found`, regardless of passing nominal flows.

**Recommended closure:** select a bounded follow-up phase for CORE-03. Define a finite generated malformed-content/configuration matrix from the selected parser’s admission rules, including length/header/mapper/truncation and relevant allocation boundaries. Through the public C consumer, assert exact rejection/status behavior, unchanged metadata/input/media as applicable, and continuation against an independently matched control. Keep the exact public dependency pin, generated lawful inputs, serialized-call trust model, and canonical route. Fix demonstrated adapter defects in this repository; an upstream limitation needs an explicit disposition rather than an unauthorized upstream edit. Do not promise exhaustive arbitrary-byte or malicious-native-code containment.

If the maintainer instead wants narrower acceptance, that requires an explicit requirement revision with its remaining risk stated. This audit does not accept that risk or silently revise scope.

## Phase verification freshness

| Phase | Historical verdict | Current supported status | Reason / required refresh |
|---|---|---|---|
| 01 | passed | stale | Later phases changed shared source/docs. `$gsd-execute-phase 01` resumes the verifier gates. |
| 02 | passed | stale | Later phases changed shared source/docs. `$gsd-execute-phase 02` resumes the verifier gates. |
| 03 | passed | stale | Later phases changed shared source/docs. `$gsd-execute-phase 03` resumes the verifier gates. |
| 04 | passed | stale | A newer run replaced covered evidence files; source behavior is not reported broken. `$gsd-execute-phase 04` resumes the verifier gates. |

The exact changed-file lists are in the snapshot. Phase 3 and Phase 4 staleness is newly surfaced beyond the existing project note about Phases 1/2. Historical reports and fingerprints are preserved; this audit does not restamp them from passing test counts. The installed tool explicitly says `verify-work` alone cannot refresh a stale report; use `execute-phase`, which resumes at verification gates for completed plans. Reuse existing historical hosted approval/evidence and preserve the spent allowance; no new dispatch or publication is authorized.

## Integration and flows

The integration checker found no missing connection, orphaned operation, or broken nominal/error flow. Its 18 seams connect the public SDK and synthetic path, pinned real adapter, media/import/save/recovery, installed package/dependency, downstream consumer, normative contract, manifests, aggregation/identity, and CI invocation. Its seven flows are synthetic session, real session, named failure behavior, save/restart, failed-write recovery, relocated installed adoption, and required evidence aggregation. [Full path and requirement map](audits/v1-INTEGRATION.md).

The CORE-03 path is wired but only partially verified; it is not mislabeled as a runtime connection failure. CI-to-script wiring is verified independently from hosted execution.

## Nyquist validation discovery

The `verify:post` validate-phase capability is active. Discovery only was performed; this audit did not auto-invoke validate-phase.

| Phase | VALIDATION.md | Recorded status / fields | Audit classification | Action |
|---|---|---|---|---|
| 01 | Present | `status: complete`, `nyquist_compliant: true`, `wave_0_complete: false`; task rows green/approved | NOT-VALIDATED (legacy schema) | `$gsd-validate-phase 1` |
| 02 | Present | `status: validated`, compliant true, wave 0 true; planned task checks pass | COMPLIANT for planned checks | CORE-03 breadth remains a separate requirement gap |
| 03 | Present | `status: validated`, compliant true, wave 0 true; all six task checks covered | COMPLIANT | None for discovery |
| 04 | Present | `status: validated`, compliant true, wave 0 true; all eight task checks have passing evidence | COMPLIANT | None for discovery |

Phase 1’s old `complete` value cannot establish compliance under the current contract, which requires `status: validated`. Its task map and historical audit exist, so this is a legacy record requiring reconciliation, not a newly discovered failed product test. Its false wave-0 field is intentional historical representation of no separate wave-0 plan; do not flip it just to obtain green metadata. Phase 2’s planned-task validation does not discharge its explicitly pending requirement.

## Debt and accepted evidence limits

- All recorded code-review findings have fixed dispositions and zero open items; all four SECURITY.md reports record verified mitigation status. These are historical scoped audits, not new security certification.
- Conformance mutation controls cover the two obligations selected in the approved Phase 4 plan. Expanding mutation calibration to the other six is optional future work; it does not make the current CONF-03 acceptance unsatisfied.
- Current hosted execution, other OS/architectures, browser/native player behavior, hardware accuracy, broad game/board compatibility, crash containment, and general save recovery remain unqualified. They are scope/profile limits, not silently added closure work.
- Save recovery covers serialized local process restart and controlled pre-rename failure. It does not establish OS-crash/power-loss/post-rename/multiple-writer/cross-core guarantees.
- The single authorized Phase 1 hosted dispatch is spent. No hosted retry, upstream campaign, hardware run, sibling modification, publication, tagging, or release was performed or renewed.

## Routing and next actor

The **maintainer initiates the next workflow** at this milestone boundary. Recommended next command:

```text
$gsd-execute-phase 01
```

It resumes Phase 1’s verification gates for already completed plans and refreshes the stale report. Preserve the completed publication/hosted checkpoint as historical evidence; do not repeat it. Refresh the remaining stale phase reports with their listed execute-phase commands. Run `$gsd-validate-phase 1` to reconcile the legacy validation file; discovery here does not run that workflow.

Then select bounded parser-gap closure using the standard audit route:

```text
$gsd-phase --insert 4 "Close gap: CORE-03 load-failure preservation"
```

Use the new phase number returned by insertion for discuss → plan → execute. This command is a recommendation, not an already authorized new phase or an executed scope change. Re-audit after the requirement and verification records are complete. Do not archive the milestone based on the current historical passes.

The audit, evidence snapshot, integration findings, remaining limits and next position are saved under `.planning`. Context can be cleared once the document checks and local preservation step recorded at closeout are complete.
