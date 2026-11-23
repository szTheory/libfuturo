# Phase 13: Qualification Cleanup and Process Exit - Context

**Gathered:** 2026-11-22
**Status:** Ready for planning

<domain>
## Phase Boundary

Close the three accepted v2.3 qualification-harness findings: preserve and remove the owned source snapshot even when evidence copying fails; independently attempt cleanup of each Mac player temporary input; and report direct Docker CLI process exit separately from stdio closure. Keep this phase local and focused on the browser-host test harness. The hosted source/ref gate, Firefox stop, browser/player routes, native Keychain work, the unrelated project-wide check failure, releases, and sibling repositories remain outside scope.

</domain>

<decisions>
## Implementation Decisions

### Shell cleanup behavior
- Preserve the route's original nonzero status when evidence or cleanup also fails.
- If the route succeeded, report evidence-preservation, snapshot-deletion, or temporary-input cleanup failure as a failed result.
- Continue cleanup of every exact run-owned path after an earlier removal fails. The snapshot is only the `mktemp`-created path; Mac player paths are the generated fixture, extracted browser directory, and this run's partial archive. Leave unrelated paths and the shared browser cache untouched.

### Docker process evidence
- Record the child process `exit` event and stdio `close` event as separate observations.
- An observed signal request, container ID, or `close` without a direct process-exit observation does not establish Docker CLI exit.
- Stop escalation once exit is observed. A command that exceeded its deadline remains failed; missing exit evidence after the bounded termination window is unknown and failed; incomplete required logs cannot pass.
- Treat complete Docker logging as an observed stdio `close` plus the existing required worker report/artifacts. Keep the API 7 route's bounded stdout/stderr tails; do not introduce full transcript retention.

### Verification boundary
- Use focused syntax checks, scratch-only cleanup failure injection, deterministic process-event coverage, and one small real Node child to observe exit before stream closure.
- Do not create a live Docker hang. Run the API 7 headless route only if the wiring changes require one bounded integration check.
- Keep details and assumptions linked to the approved [v2.4 research](../research/v2.4-browser-host-reliability/SUMMARY.md) and [requirements](../REQUIREMENTS.md).

### the agent's Discretion
- Choose the smallest helper/test structure that makes cleanup status and process lifecycle evidence explicit while preserving the existing public route and report boundaries.
- Reuse the existing Node built-in test runner and shell facilities; add no dependency, CI job, or user-facing feature.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/check-browser-host-worktree.sh` already owns an EXIT trap that preserves route evidence and removes the `mktemp` snapshot.
- `scripts/check-browser-macos-player.sh` already tracks the three run-owned temporary input paths in `cleanup_temporary_player_inputs`.
- `tests/browser/docker-container-cleanup.mjs` and `.test.mjs` provide the current Docker child supervisor, container cleanup behavior, and built-in test coverage.

### Established Patterns
- Browser harness contracts use Node's built-in `node:test` runner without a package-manager dependency.
- Qualification reports preserve a primary runtime outcome and record cleanup separately; Docker containers require exact identity and a confirmed absence check.
- The active worktree contains unrelated work from other workstreams. Limit source edits to phase 13 behavior and do not reset, checkout, discard, or broadly clean the shared tree.

### Integration Points
- `scripts/check-browser-host-worktree.sh` snapshots allowlisted untracked browser harness inputs; any newly required test/helper input must be included deliberately.
- `tests/browser/api7-headless-readiness.mjs` consumes the Docker lifecycle helper and writes the qualification report.
- `scripts/check-browser-macos-player.sh` installs the temporary-input EXIT trap before the local browser route runs.

</code_context>

<specifics>
## Specific Ideas

Use explicit status collection at each independent cleanup step. For Docker, preserve the existing exact container-ID and confirmed-absence checks while reporting the CLI's exit observation and stdio/log completeness independently.

</specifics>

<deferred>
## Deferred Ideas

None — the approved phase scope already separates unrelated browser, hosted, release, platform, and product work.

</deferred>
