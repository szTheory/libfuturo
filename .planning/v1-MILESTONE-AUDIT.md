---
milestone: v1
milestone_name: Initial experimental native headless integration
milestone_release_version: null
audited: "2026-11-02T02:14:04Z"
status: passed
scores:
  requirements: 25/25
  phases: 4/4
  integration: 22/22
  flows: 7/7
gaps:
  requirements: []
  phases: []
  integration: []
  flows: []
  orphaned_requirements: []
tech_debt: []
nyquist:
  compliant_phases: ["01", "02", "03", "04"]
  partial_phases: []
  not_validated_phases: []
  missing_phases: []
  overall: compliant
evidence:
  execution: current_retained_local_results
  canonical_route_run_during_audit: true
  hosted_dispatch_during_audit: false
  snapshot: .planning/audits/v1-evidence.json
  historical_snapshot: .planning/audits/v1-evidence-2026-11-01.json
  integration_report: .planning/audits/v1-INTEGRATION.md
---

# Initial milestone audit — passed

This is the audit copy under the accepted **v1 requirement-set label**, captured before the versioning decision. The current OpenGSD milestone audit is [v1.0-MILESTONE-AUDIT.md](v1.0-MILESTONE-AUDIT.md); it records software release target 0.1.0 and is the report the completion workflow should use.

The approved four-phase initial milestone passes its current audit. All 25 requirements are checked, verified, and linked to completed plan summaries; all four current phase verifiers pass; the integration review found 22/22 expected seams and 7/7 end-to-end flows. No blocking gap remains in the accepted scope.

## Scope and decision

This audit covers the **Initial experimental native headless integration** requirement set, four completed phases, 20 plans, and 25 v1 requirements. `v1` is the accepted requirement-set label, not an assigned release version. The roadmap and state still have no release version, so this audit does not archive the milestone or create a tag. Resolve the release version before the later archive workflow.

## Evidence summary

| Dimension | Result | Meaning |
|---|---:|---|
| Requirements | 25/25 satisfied | REQUIREMENTS checkboxes, phase verification rows, and SUMMARY completion lists agree. |
| Phase verification | 4/4 passed | Supported freshness queries pass for Phases 01–04. Scores are 20/20, 19/19, 15/15, and 9/9 truths. |
| Integration seams | 22/22 wired | No missing or orphaned expected connections. |
| End-to-end flows | 7/7 complete | Synthetic, real-core, refusal, save/restart, failure recovery, relocated consumer, and evidence aggregation flows pass. |
| Canonical local route | 20/20 CTests; 22/22 required rows | Includes separate installed save/restart and load/refusal proofs. |
| Instrumentation controls | 10 passed; 22/22 actual flag records | Positive scope evidence plus controls rejecting sanitizer disables and frame-pointer removal. Installed archives/links remain sanitizer-runtime-free. |
| Nyquist validation | 4/4 compliant | All phase validation reports use `status: validated` and declare coverage. |
| Security registers | 0 open threats | Each phase's configured scoped threat review records no open threats. |

The final canonical run is `libfuturo-relocate.lVXlbr`. It records source commit `c4d908401ba4b89471812c8edb9e80dff44fd3ff` with a **dirty worktree**, macOS 26.6.2 arm64, Apple Clang 21.0.0.101, CMake/CTest 4.4.3, SDK 26.5, and Nesturbulator `2338608ab184f040620a30d17756f5e06a42d4e3`. Installed artifact identities and run reports are preserved under [current run evidence](phases/02-real-core-session-and-defined-failures/evidence/verify-2026-11-02/) and summarized in [the evidence snapshot](audits/v1-evidence.json). The prior audit and its evidence are preserved as [the 2026-11-01 report](audits/v1-MILESTONE-AUDIT-2026-11-01.md) and [snapshot](audits/v1-evidence-2026-11-01.json).

One code-review finding in the instrumentation-scope checker was fixed: the checker now rejects sanitizer-disable and frame-pointer-removal flags, with four added negative controls. The final canonical route ran after that change and passed. No hosted workflow was dispatched; the single approved hosted-run allowance remains spent.

## Three-source requirement cross-reference

Every approved requirement has one primary phase, a satisfied verification row, and at least one completed plan summary. There are no orphaned requirements.

| Requirement | Phase | REQUIREMENTS | VERIFICATION | Completing summaries | Result |
|---|---:|---|---|---|---|
| SPEC-01 | 4 | Checked | Satisfied | 04-03 | Satisfied |
| SPEC-02 | 1 | Checked | Satisfied | 01-01, 01-02, 01-04 | Satisfied |
| SDK-01 | 1 | Checked | Satisfied | 01-01, 01-04, 01-05 | Satisfied |
| CORE-01 | 1 | Checked | Satisfied | 01-01 | Satisfied |
| CORE-02 | 1 | Checked | Satisfied | 01-01, 01-03 | Satisfied |
| CORE-03 | 2 | Checked | Satisfied for accepted finite exact-pin scope | 02-08 | Satisfied within scope |
| CORE-04 | 1 | Checked | Satisfied | 01-01, 01-03 | Satisfied |
| CORE-05 | 1 | Checked | Satisfied | 01-01, 01-03 | Satisfied |
| CORE-06 | 1 | Checked | Satisfied | 01-01, 01-03 | Satisfied |
| CORE-07 | 1 | Checked | Satisfied | 01-01, 01-03 | Satisfied |
| CORE-08 | 2 | Checked | Satisfied | 02-03 | Satisfied |
| SAVE-01 | 3 | Checked | Satisfied | 03-01 | Satisfied |
| SAVE-02 | 3 | Checked | Satisfied | 03-01, 03-02 | Satisfied |
| SAVE-03 | 3 | Checked | Satisfied | 03-01, 03-03 | Satisfied |
| SAVE-04 | 3 | Checked | Satisfied | 03-03 | Satisfied |
| CONF-01 | 1 | Checked | Satisfied | 01-01, 01-03, 01-04, 01-05 | Satisfied |
| CONF-02 | 2 | Checked | Satisfied | 02-03 | Satisfied |
| CONF-03 | 4 | Checked | Satisfied | 04-03 | Satisfied |
| REAL-01 | 2 | Checked | Satisfied for selected pin/profile | 02-01, 02-02, 02-03 | Satisfied within scope |
| REAL-02 | 3 | Checked | Satisfied | 03-01, 03-03 | Satisfied |
| CONS-01 | 4 | Checked | Satisfied | 04-01, 04-02, 04-04 | Satisfied |
| CONS-02 | 4 | Checked | Satisfied | 04-04 | Satisfied |
| AUTO-01 | 4 | Checked | Satisfied locally; hosted unrun | 04-01, 04-02, 04-04 | Satisfied within selected profile |
| AUTO-02 | 4 | Checked | Satisfied | 04-04 | Satisfied |
| AUTO-03 | 4 | Checked | Satisfied | 04-04 | Satisfied |

CORE-03 is closed for the accepted finite parser partition and load-preservation scope after source-map review, the 307-case matrix, the supplemental iNES v1 implicit-CHR-RAM case, observed allocation failures, same-history preservation checks, and selected installed refusal evidence. This does not claim exhaustive parser safety, arbitrary-byte fuzz coverage, or qualification on another platform.

## Integration and end-to-end flows

The workflow-required integration checker found all 22 expected seams wired, including the public SDK and synthetic path, exact-pin adapter and parser corpus, instrumentation evidence, game-written save import/export, fresh-process recovery, relocatable installed artifacts, conformance, fail-closed result aggregation, and CI-to-canonical-command wiring. All seven end-to-end flows are complete in the current retained local evidence. The [integration report](audits/v1-INTEGRATION.md) records the provides/consumes map and qualification limits.

## Accepted limits

- Qualification is limited to the selected exact pin and local macOS 26.6.2 arm64 profile. Hosted current-profile execution remains unsupported and unrun; the prior one-run allowance is spent.
- CORE-03 evidence is finite and source-mapped; it is not exhaustive parser-safety proof.
- Save recovery covers serialized fresh-process relaunch and a controlled pre-rename failure. OS-crash, power-loss, post-rename, multi-writer, cross-core, and broader-platform recovery are unqualified.
- Trusted in-process integration provides no crash containment. Other platforms, browser behavior, hardware accuracy, and broad title/board compatibility remain unqualified.
- Two of eight shared normative obligations have deliberate implementation variants, as accepted by the Phase 04 plan. Broader mutation coverage is optional future work, not a missed milestone requirement.

These are explicit profile and evidence limits, not open requirements or broken flows in the approved scope. No new phase, hosted run, publication, or upstream/sibling operation is authorized by this audit.

## Next actor

The **maintainer** acts next at the milestone boundary. The version decision is recorded in [the OpenGSD v1.0 audit](v1.0-MILESTONE-AUDIT.md): the software release target is 0.1.0, not yet published. Use that versioned audit for any later `$gsd-complete-milestone 1.0` workflow. The milestone remains unarchived; no software release or tag has been made.

The version decision is now recorded in [the current OpenGSD v1.0 audit](v1.0-MILESTONE-AUDIT.md). The audit, current evidence snapshot, integration report, phase verifications, requirements cross-reference, and current position are saved under `.planning`. The worktree is uncommitted because this environment cannot write `.git`; the files remain preserved in the shared workspace. Context can be cleared safely; the milestone remains unarchived pending the maintainer's completion approval.
