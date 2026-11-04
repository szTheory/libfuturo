---
phase: quick-261104-cop
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-SUMMARY.md
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
  - .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md
  - .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-VERIFICATION.md
  - .planning/STATE.md
autonomous: true
requirements: [HOST-05, WR-01]
estimate:
  tokens: 6000
  raw_tokens: 12000
  tasks: 1
  confidence: med
must_haves:
  truths:
    - Exactly one full canonical check is attempted outside the workspace sandbox after reviewing the resolved AVFAudio boundary; no full rerun is permitted.
    - A passing claim requires fresh root required results, all nested installed-host tests including audio and native windows, matching run identities, and attributable process/window cleanup.
    - Earlier failed runs remain historical failures; only freshly covered route gaps may close, while metadata failure-injection and live signal-cancellation remain unverified.
    - Failure preserves both earlier tasks as Gaps and records the failing or unavailable stages without source changes, weaker checks, or retries.
    - Phase 9 remains parked on its unchanged external release evidence gate; unrelated untracked files are preserved.
  artifacts:
    - path: .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log
      provides: Complete stdout and stderr of the sole outside-sandbox canonical execution
    - path: .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit
      provides: Actual canonical shell exit status
    - path: .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md
      provides: Outcome, retained evidence identities, cleanup, and residual coverage limits
    - path: .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-SUMMARY.md
      provides: Durable task outcome and record reconciliation
  key_links:
    - from: scripts/check.sh
      to: tests/installed-consumer/relocate-consumer.sh
      via: Required installed_macos_host invokes the relocated installed consumer and nested native tests
    - from: build/check/required-results.tsv
      to: .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md
      via: Fresh root and nested reports are copied and identified before earlier records reference this run
    - from: .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md
      to: .planning/STATE.md
      via: Truthful summary and schema-backed quick-task row preserve current phase and external stop
---

<objective>
Run one full canonical check outside the workspace sandbox and reconcile the earlier installed-host verification records only to the extent its fresh evidence supports.

Purpose: close the full-route evidence question left after the same current host_timing executable and fixture failed inside, passed outside, failed inside again, and passed three more times outside.
Output: one captured run, retained root/nested evidence, accurate prior-task updates when justified, and durable continuity. This quick task addresses the verification follow-ups to HOST-05 and archived warning WR-01; it does not reopen a phase.
</objective>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@.planning/STATE.md
@.planning/debug/resolved/avfaudio-host-timing.md
@.planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
@.planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
@.planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md
@.planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-VERIFICATION.md
@scripts/check.sh
@tests/installed-consumer/relocate-consumer.sh
@tests/installed-macos-host/CMakeLists.txt

Discovery level 0: verification and documentation using the existing canonical command, report validator, cleanup mechanisms and resolved differential diagnosis. No research or discussion phase, dependencies, schema changes or unresolved product choice is needed. Tracer mode here means one complete existing verification path; no implementation expansion tasks apply.

API coverage: no external API integration is introduced. Native AVFAudio is exercised through the existing installed-host route; no external service, endpoint or SDK capability is added. If the configured detector fires on incidental wording, create .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/COVERAGE.md with this reasoned non-applicability declaration. Assumption delta: no-change; the execution boundary is supported by the resolved experiment and introduces no new product or trust-policy decision. No schema file is touched or schema push applicable.

Authority: exactly one canonical execution through exec_command with sandbox_permissions=require_escalated. This removes the workspace sandbox for the authorized native verification; it does not change the selected trusted in-process core model. No source/check/timeout edits, hosted CI, sibling repository operations, Phase 9 planning/gate changes, hardware qualification or release work. Preserve pre-existing untracked .DS_Store, .planning/research/.cache/, docs/coordination/, and macos-host-evidence-controls/, plus any newly observed unrelated files.
</context>

<tasks>
<task type="tracer">
  <name>Capture the sole outside-sandbox canonical run and reconcile its actual coverage</name>
  <files>.planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log, .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit, .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/, .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-SUMMARY.md, .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md, .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md, .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md, .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md, .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-VERIFICATION.md, .planning/STATE.md</files>
  <action>
    Review the resolved debug record before execution: focused host_timing proves the environment differential only, not host_audio, native windows, or the canonical route. Record current source identity, tracked diff, untracked inventory, start time and attributable process baseline in this task's evidence directory. Ensure no canonical execution is already active or already recorded for this task. Preserve any earlier root report files that would otherwise be overwritten if they are still needed for historical references. If this task already has an execution, inspect it rather than run again.

    Invoke the automated command below exactly once with exec_command, sandbox_permissions=require_escalated, shell=/bin/bash, login=false, and workdir resolved to this checkout's root. Explain the escalation as the approved full native verification outside the proven workspace-sandbox boundary. Retain the actual session ID and poll that same session to completion; polls and read-only evidence inspections are not reruns. Do not impose another short timeout around the canonical script's existing bounded stages. Keep progress updates factual. If escalation is rejected, report the rejection and leave the full route unrun; do not fall back to a sandbox run or claim an exit status for an unstarted process.

    On exit, retain fresh evidence under .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/: root required-results.tsv, required-route-results.txt, required-tests.txt, ctest-inventory.json, ctest-results.junit.xml, ctest-output.log, ctest-process-facts.txt, verification-identity.txt if generated, and every report and host-artifact or host-failure path actually referenced by this run. Preserve directory structure and record relative paths, SHA-256 identities, command boundary, timestamps and exit status in 261104-cop-VERIFICATION.md. Label files absent because a stage never ran; distinguish them from stale files left by earlier executions. Do not select the newest-looking report without binding it to this run's log/report references.

    Inspect all required result rows, the root installed_macos_host result and the nested inventory/JUnit/log/process facts. A complete pass must include host_tracer, host_content, host_input, host_input_session, host_timing, host_display, host_audio, native_window_smoke, native_smoke_cleanup_controls, native_smoke_protocol_controls, native_open_retry and native_lifecycle, their required success markers and installed-artifact identities. Verify the final canonical identity and audio validation evidence. Retain system-output/completion/format/player-stop/engine-stop claims at their measured scope; this is not proof of physical audibility or other platforms.

    Inspect process/window cleanup through the same approved outside-sandbox tool boundary: compare recorded child PIDs, executable/bundle paths and scratch-run IDs with live processes, inspect native cleanup markers, and establish restoration of protected checkout/build/staging paths. Record the inspection and result in evidence/cleanup.txt. Terminate only positively attributable leftover descendants with the existing bounded cleanup approach when necessary; never terminate ambiguous or user-owned processes. Do not introduce a cancellation/failure injection or rerun a test. If cleanup cannot be established, retain that gap even when the main command exited zero.

    PASS BRANCH: require exit zero and complete fresh required root/nested evidence plus cleanup before recording full-route success. Update both earlier summaries and verification reports with a dated reconciliation pointing to this task's retained evidence; preserve their original failed-run history. Close only the full canonical route gap. Keep AJD's unsupported-result/profile metadata failure-injection and cleanup-transition gaps, and BJ7's live signal-cancellation gap, explicitly unverified. A normal canonical pass does not exercise those branches. Their overall verification statuses remain gaps_found and their STATE rows remain Gaps while these gaps remain. Do not erase unrelated findings or promote source-reviewed behavior to runtime proof.

    FAILURE BRANCH: record the exact failing stage, exit/signal/timeout facts, executed/passed/failed/unrun tests, missing artifacts and cleanup outcome in this task's verification and summary. Leave earlier records/statuses as Gaps; do not rewrite their historical failures as this failure or make source changes, loosen assertions or repeat the canonical route. A run that exits zero but lacks required evidence is also a verification gap.

    After either outcome, save continuity in STATE without changing Phase 9's position, release-gate text or authority stops. Use the schema-backed quick-tasks-append route for this task's row after its evidence commit: invoke the resolved gsd_run launcher with quick-tasks-append --quick-id 261104-cop --slug run-one-full-canonical-check-outside-the --task 'Run one full canonical check outside the workspace sandbox after confirming the AVFAudio boundary, then reconcile the earlier host verification records' --status Verified on complete success, or --status Gaps otherwise. Never hand-build that row; use quick-tasks-migrate first only if the registry reports a legacy table. Review scoped documentation diffs and retained evidence after the final edit; use read-only validation for these record changes, not another canonical run. Commit only the task-owned and explicitly authorized reconciliation files. Do not stage unrelated files or bulk-add build output.
  </action>
  <verify>
    <automated>./scripts/check.sh &gt; .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log 2&gt;&amp;1
canonical_status=$?
printf '%s\n' "$canonical_status" &gt; .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit
exit "$canonical_status"</automated>
    Execute the decoded shell redirections once, outside the sandbox as specified above. This is the sole full run, intentionally longer than a short task check. The verifier consumes its recorded results and must not rerun it. Inspect retained root/nested manifests, JUnit/log/process facts and cleanup; an exit code alone does not establish success.
  </verify>
  <done>
    The sole execution has an exact log/exit record and retained, run-bound evidence, or an escalation rejection is explicitly recorded as unrun. On pass, both prior tasks cite only freshly established route coverage and retain their separate metadata/signal gaps. On failure, their Gaps statuses remain and the new failure is accurately recorded without retry or source changes. STATE continuity and the schema-backed task row reflect the result; Phase 9 and unrelated files remain unchanged.
  </done>
</task>
</tasks>

<threat_model>
ASVS level 1; high-severity findings block completion. No package-manager install task exists.

## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Agent to outside-sandbox native processes | Authorized local check may launch audio and windows; existing bounds and attributable cleanup remain required. |
| Mutable build evidence to durable verification records | Stale or partial evidence must not become a passing claim or close unrelated gaps. |
| Scoped record edits to repository state | Documentation reconciliation must preserve source, unrelated work and the external Phase 9 stop. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-quick-261104-cop-01 | Denial of service | Canonical native process tree | medium | mitigate | Execute once with existing bounded stages; inspect identified descendants/windows and perform only attributable bounded cleanup. |
| T-quick-261104-cop-02 | Tampering | Root/nested reports and prior verification | medium | mitigate | Bind retained evidence to this execution's source, timestamps, report references, hashes and exit/process facts; preserve historical failures and branch-specific gaps. |
| T-quick-261104-cop-03 | Information disclosure | Logs and retained evidence | low | mitigate | Preserve sanitized framework reports and generated fixtures only; review staged evidence for credentials, private data and prohibited bytes. |
| T-quick-261104-cop-04 | Elevation of privilege | Outside-sandbox tool invocation | medium | mitigate | Escalate only the explicitly authorized local canonical check and needed attributable inspection; preserve all sibling, CI, release and Phase 9 restrictions. |
| T-quick-261104-cop-SC | Tampering | Dependency installation | high | mitigate | Add no packages or dependency changes; canonical existing public dependency resolution remains within the established route. |
</threat_model>

<source_audit>
| Source | Item | Coverage |
|--------|------|----------|
| GOAL | One full outside-sandbox check, then evidence-limited reconciliation | Single tracer action, exactly-once command, pass/failure branches and retained evidence. No roadmap phase goal is modified. |
| REQ | HOST-05 and WR-01 follow-up route verification | Root installed-host and every nested host result checked; original metadata and cancellation gaps remain. |
| RESEARCH | Resolved same-binary AVFAudio sandbox differential and its limits | Debug record read first; no extra focused/full retries or diagnosis extension; full route must qualify itself. No new RESEARCH.md applies. |
| CONTEXT | No source/CI/sibling/Phase 9 changes, preserve untracked work, truthful statuses and schema-backed continuity | Task actions, done criteria and threat mitigations cover all assigned restrictions. No numbered CONTEXT decisions or deferred ideas apply. |
</source_audit>

<verification>
The only runtime test command is the one recorded canonical execution. Review its complete fresh required results and exact nested host report references through audio and native windows; retain cleanup and restoration facts. Verify the final diff contains only this task's records/evidence, authorized earlier record reconciliations and STATE continuity. Validate structured documentation without executing tests again. High-severity security findings block a successful closeout.
</verification>

<success_criteria>
A complete fresh outside-sandbox canonical pass with inspected nested/native evidence and cleanup establishes only that local current-source route. Any failure, denial, absent evidence or uncertain cleanup remains explicit. Earlier task-specific metadata failure-injection and signal-cancellation gaps remain; neither task becomes fully Verified solely from this run. No source or gate changes and no repeated full run occur.
</success_criteria>

<output>
Create .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-SUMMARY.md and 261104-cop-VERIFICATION.md; retain exact run logs/status and identified evidence under this directory. Record actual outcome, residual limits and next actor; confirm whether context is safe to clear once records and continuity are committed.
</output>
