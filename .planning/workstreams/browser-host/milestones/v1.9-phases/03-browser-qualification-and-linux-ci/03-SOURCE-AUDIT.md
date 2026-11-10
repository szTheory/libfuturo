# Phase 3 source coverage and execution graph

Planning scope is browser-host Phase 3 only: VERIFY-01, VERIFY-02 and DOC-01. Existing host/core behavior is consumed, not redesigned. No new dependency, sibling-project operation or release is planned.

The phase CONTEXT.md has unnumbered locked bullets. The D-NN labels below index accepted decision clauses in source-section order; closely related clauses can share a row, and the skipped-check semantics receive a distinct row. They do not change the accepted wording or create new decisions. Deferred Ideas are excluded.

## Multi-source coverage audit

| Source | ID | Required outcome or accepted constraint | Plan | Status |
|--------|----|------------------------------------------|------|--------|
| GOAL | G-01 | One canonical local and matching Linux route reproduces the exact host/public-consumer journey, with identity, failure visibility and accurate instructions | 01–05 | COVERED |
| REQ | VERIFY-01 | Build/install/relocate/HTTP/public-consumer proof with complete identity-bound results | 01, 02, 05 | COVERED |
| REQ | VERIFY-02 | Recurring strict Linux check, separate native check, malformed-result controls | 01, 03, 05 | COVERED; branch-admin enforcement remains externally unverified |
| REQ | DOC-01 | Exact browser route and honest scope/limitations | 04, 05 | COVERED |
| RESEARCH | R-01 | Converged suite advisory: reuse Node CDP, one package/setup, strict exact inventory and malformed-evidence controls | 01, 02 | COVERED |
| RESEARCH | R-02 | Converged Linux CI advisory: one unconditional separate workflow, no aggregator, documented skip/cancel semantics and measured costs | 03, 05 | COVERED |
| RESEARCH | R-03 | Converged docs/adversarial advisory: dedicated guide, distinguish native snapshots, Headless Shell, graph audio, fixture scope and provenance versus authentication | 02, 04, 05 | COVERED |
| CONTEXT | D-01 | No-argument route builds/installs/relocates/compiles once, then identity plus all six named host scenarios on the same JS/Wasm | 01 | COVERED |
| CONTEXT | D-02 | Retain focused compile/package/consumer and scenario modes; they cannot replace the full route | 01 | COVERED |
| CONTEXT | D-03 | Reuse built-in WebSocket/CDP and generated fixtures, add no automation dependency or scenario rebuilds | 01 | COVERED |
| CONTEXT | D-04 | Preserve clean committed-source boundary and distinguish archived commit from synthetic snapshot; canonical qualification requires archived HEAD | 01, 05 | COVERED |
| CONTEXT | D-05 | Aggregate requires every named result exactly once; reject missing/duplicate/skip/cancel/fail/mismatch/retry | 01 | COVERED |
| CONTEXT | D-06 | Executable malformed-aggregate controls create no extra qualification attempts or retry passes | 01 | COVERED |
| CONTEXT | D-07 | Full source/core/tuple/profile/fixture/toolchain/link/archive/JS/Wasm/browser/runner/result/timing identity | 02 | COVERED |
| CONTEXT | D-08 | Actual generated link settings, separate runner/container, Node/runtime versions, resolved but unpinned apt inventory | 02 | COVERED |
| CONTEXT | D-09 | Identity is accidental-mismatch/lineage evidence, not authentication or security attestation | 02, 04 | COVERED |
| CONTEXT | D-10 | Single unconditional Linux browser job, stable name, exact command, bounded timeout/read-only, recurring PR/main/manual/merge-queue routes, separate workflow, no aggregator | 03 | COVERED |
| CONTEXT | D-11 | Recurring native macOS workflow, remove activation skip, preserve check.sh and native profile | 03, 05 | COVERED |
| CONTEXT | D-12 | Branch-protection visibility 403 is an external enforcement limitation, not proof of required administration | 03, 05 | COVERED |
| CONTEXT | D-13 | Least permissions, pinned actions, visible failures/cancellation, no conditional required coverage | 03 | COVERED |
| CONTEXT | D-14 | Preserve documented status-check semantics and avoid skipped-success coverage | 03, 05 | COVERED |
| CONTEXT | D-15 | Local image/setup/build/install/relocation/browser/scenario/total timings; hosted queue comes from run/job metadata without token broadening | 02, 05 | COVERED |
| CONTEXT | D-16 | First hosted qualification measures costs; preserve current verified archive cache/one-pass setup; no added optimization layer without observed benefit | 05 | COVERED |
| CONTEXT | D-17 | Local emulation is not hosted baseline; actual Ubuntu runner is separate from Linux/amd64 SDK container | 02, 05 | COVERED |
| CONTEXT | D-18 | Dedicated docs/browser-host.md linked from README/development/profile | 04 | COVERED |
| CONTEXT | D-19 | Exact Muhtari/tuple/profile/configuration/fixture/SDK/Headless Shell row, all accepted persistence/audio/BFCache/platform/ABI/release and launcher limits | 04 | COVERED |
| CONTEXT | D-20 | Choose smallest maintainable dependency-free local validator/control/workflow interfaces | 01, 03, 05 | COVERED |
| CONTEXT | D-21 | Concise docs derived or validated from same identity inputs | 02, 04 | COVERED |

No Phase 3 RESEARCH.md exists. R-01 through R-03 summarize the existing read-only advisory findings supplied to planning and incorporated into accepted CONTEXT.md; they are not a repeated research pass. The directly relevant existing implementation and Phase 1/2 summaries supply Level 0 discovery evidence: all work uses existing shell/CMake/Node/CDP/GitHub patterns, with no new library or external service integration. GitHub syntax/status semantics receive narrow primary-document verification, not architectural re-research.

## Execution dependencies

| Plan/task | Needs | Creates | Checkpoint |
|-----------|-------|---------|------------|
| 01/1 | Existing relocated consumer and six host CDP routes | One-build full-suite tracer and diagnostic all wrapper | None |
| 01/2 | Full-suite envelope | Strict aggregate/cancellation controls and canonical preflight | None |
| 02/1 | Suite/report interface | Full observed provenance and link/runtime identity | None |
| 02/2 | Same report and route stage boundaries | Complete phase timings and type/range controls | None |
| 03/1 | Existing native command/checker | Recurring native workflow with compatible negative controls | None |
| 03/2 | Final suite/report contract and recurring native policy | Separate recurring Linux job and cheap-contract discovery | None |
| 04/1 | Final suite/report contract | Linked exact-route browser guide | None |
| 04/2 | Guide and authoritative identity inputs | Calibrated documentation drift controls | None |
| 05/1 | Workflows, docs and report contract | Hosted-evidence validator and internal/security review | None |
| 05/2 | Reviewed committed candidate | Actual local/hosted qualification and automated verification/UAT | Only a real newly encountered auth/quota/environment gate |

Waves: **1:** 03-01 → **2:** 03-02 → **3:** 03-03 and 03-04 → **4:** 03-05. Wave 3 has no file overlap. Its tests operate on owned files; neither plan runs the expensive canonical route or publishes a shared candidate. The final source snapshot/publication belongs exclusively to 03-05. Parallel executors must preserve each other's edits.

## Verification grounding and constraints

- Existing commands are grounded in scripts/check-browser-package.sh, scripts/check-browser-host-worktree.sh, scripts/check.sh and cmake/CheckWorkflow.cmake. New named Node tests are created in their owning task before verification.
- Prior focused commands remain unchanged (for example scripts/check-browser-host-worktree.sh host-lifecycle and host-ui); the new all diagnostic mode avoids six expensive rebuilds. Final acceptance uses the existing no-argument package command, expanded as accepted.
- Cheap Node/CMake checks are under 60 seconds. Actual compiler/browser/native routes can exceed that; runtime duration is not an approval gate. The plans require bounded completion and attributable cleanup.
- There are no count/match acceptance gates; behavioral/schema controls are calibrated through deliberate single-fault cases.
- The initial shared tree contains unrelated untracked user/GSD files, and the existing canonical route rejects all untracked content. Preserve those files and qualify a clean isolated checkout of the committed candidate. Never relax the clean-source guard merely to use the shared working directory.
- The initial checkout has no configured Git remote. Hosted qualification must verify the established public szTheory/libfuturo repository and source identity through supported connected/Git capabilities; do not invent an upstream, overwrite history or treat auth failure as a passing check.
- The installed github-workflows guidance references scripts/ci_monitor.cjs, which is absent in this repository/installed skill. Available GitHub connector run/job/step/log reads are the focused fallback; no new monitor dependency is needed.
- No npm/pip/cargo install is planned, so no package legitimacy audit is required. Existing digest-pinned SDK/browser acquisition and authenticated apt runtime inventory remain in their existing scope.
- All acceptance is agent-verifiable. Branch-administration visibility is an explicit external limitation, not a user UAT task, waiver or blocker to completing project-owned implementation/CI evidence.

## Primary references checked during planning

- [GitHub workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax): supported events, job/run fields and permissions.
- [GitHub status checks](https://docs.github.com/en/pull-requests/reference/status-checks): skipped jobs can report success, so required coverage must not be conditional.

Chrome/CfT/Web Audio references and exact pins were already resolved by advisory research and accepted CONTEXT.md; implementation documentation must preserve those accepted distinctions.

## Estimate calibration

estimate-calibration returned factor 1, sample_count 0 and confidence low. Raw plan projections are therefore emitted unchanged. Plans contain two tasks each and no task modifies more than five files. Scope is split by runnable capabilities rather than reducing any accepted decision.
