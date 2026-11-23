<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Shell cleanup behavior
- Preserve the route's original nonzero status when evidence or cleanup also fails.
- If the route succeeded, report evidence-preservation, snapshot-deletion, or temporary-input cleanup failure as a failed result.
- Continue cleanup of every exact run-owned path after an earlier removal fails. The snapshot is only the `mktemp`-created path; Mac player paths are the generated fixture, extracted browser directory, and this run's partial archive. Leave unrelated paths and the shared browser cache untouched.

#### Docker process evidence
- Record the child process `exit` event and stdio `close` event as separate observations.
- An observed signal request, container ID, or `close` without a direct process-exit observation does not establish Docker CLI exit.
- Stop escalation once exit is observed. A command that exceeded its deadline remains failed; missing exit evidence after the bounded termination window is unknown and failed; incomplete required logs cannot pass.

#### Verification boundary
- Use focused syntax checks, scratch-only cleanup failure injection, deterministic process-event coverage, and one small real Node child to observe exit before stream closure.
- Do not create a live Docker hang. Run the API 7 headless route only if the wiring changes require one bounded integration check.
- Keep details and assumptions linked to the approved [v2.4 research](../research/v2.4-browser-host-reliability/SUMMARY.md) and [requirements](../REQUIREMENTS.md).

### the agent's Discretion
- Choose the smallest helper/test structure that makes cleanup status and process lifecycle evidence explicit while preserving the existing public route and report boundaries.
- Reuse the existing Node built-in test runner and shell facilities; add no dependency, CI job, or user-facing feature.

### Deferred Ideas (OUT OF SCOPE)

None — the approved phase scope already separates unrelated browser, hosted, release, platform, and product work.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| CLEAN-01 | “When the browser-host worktree check exits, the wrapper attempts snapshot deletion even if evidence preservation fails. It preserves an existing route failure, and reports preservation or cleanup failure if the route otherwise succeeded.” | The current `EXIT` trap calls evidence preservation before snapshot deletion under `set -e`; plan independent result collection and scratch-only fault injection. [VERIFIED: scripts/check-browser-host-worktree.sh:2,37-39,133-139] |
| CLEAN-02 | “Mac player cleanup attempts each run-owned temporary path independently. It reports cleanup failures without hiding the route result or touching shared browser caches.” | The current cleanup function issues three sequential removals; test each exact generated fixture, extraction directory, and partial archive path independently. [VERIFIED: scripts/check-browser-macos-player.sh:45-65,315,368-394] |
| PROC-01 | “The qualification supervisor records Docker CLI process exit separately from stdio closure. A signal request or container ID does not count as exit evidence, and a timed-out invocation cannot pass without the required exit and log evidence.” | The helper currently listens for `close`, not `exit`; the API 7 caller consumes the helper result for both prerequisite and main Docker invocations. Preserve exact-ID retirement checks. [VERIFIED: tests/browser/docker-container-cleanup.mjs:32-61,77-98,100-149; tests/browser/api7-headless-readiness.mjs:470-489,675-759] |
</phase_requirements>

# Phase 13: Qualification Cleanup and Process Exit — Research

**Researched:** 2026-11-22  
**Domain:** Local browser-host shell cleanup and Node.js child-process supervision  
**Confidence:** HIGH for the existing source seams and accepted behavior; MEDIUM for implementation details because the phase changes have not been exercised.

## Summary

The phase is a focused reliability closeout for three recorded findings: evidence-copy failure can prevent removal of the temporary source snapshot; one failed Mac player cleanup can prevent later cleanup attempts; and the Docker supervisor records stdio `close` but not a distinct process `exit` observation. The accepted v2.4 research recommends explicit status collection for cleanup, preserving the route’s original failure, and reporting cleanup failure when the route itself succeeded. [VERIFIED: .planning/workstreams/browser-host/milestones/v2.3-MILESTONE-AUDIT.md:20-27,83-88; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:16-32]

Use the existing Bash scripts and Node built-ins. Do not add a dependency or CI job. Keep shell cleanup and Docker lifecycle checks in separate plan tasks so each has a direct failure oracle. Use scratch-only failure injection and deterministic child-event tests, then one small real Node child to observe exit separately from stream closure. A bounded API 7 headless integration route is conditional on wiring changes; do not create a live Docker hang. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:26-33; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:34-47]

**Primary recommendation:** Make each owned cleanup operation independently observable and attemptable, and treat direct child exit, stdio closure, timeout, and required log completeness as separate evidence. Preserve the exact Docker container-ID and confirmed-absence checks already present. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:16-28; tests/browser/docker-container-cleanup.mjs:32-61]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Worktree snapshot and Mac temporary-input cleanup | Host shell | Filesystem | Bash EXIT traps own run completion and remove only paths created or recorded by the run. [VERIFIED: scripts/check-browser-host-worktree.sh:37-39,133-139; scripts/check-browser-macos-player.sh:45-65] |
| Docker CLI lifecycle evidence | Node supervisor | Qualification report | The Node child-process owner observes process events and returns lifecycle evidence; the API 7 route records that evidence and uses the result to classify readiness. [VERIFIED: tests/browser/docker-container-cleanup.mjs:77-98,100-149; tests/browser/api7-headless-readiness.mjs:480-489,675-759] |
| Docker container retirement | Docker CLI / host tooling | Node cleanup helper | The helper reads the run’s cidfile, lists full IDs, removes only the matching exact ID, then confirms that ID is absent. [VERIFIED: tests/browser/docker-container-cleanup.mjs:4-5,32-61] |

```text
Qualification route
  ├─ worktree wrapper EXIT → preserve evidence → remove exact mktemp snapshot
  ├─ Mac player EXIT → remove fixture → remove extraction directory → remove this run's partial archive
  └─ API 7 route → spawn Docker CLI → observe exit + stdio close → classify result/logs
                                      └→ retire only cidfile ID → confirm absence
```

## Standard Stack

### Core

| Component | Version observed | Purpose | Why standard |
|-----------|------------------|---------|--------------|
| Bash and core shell commands | GNU Bash 5.2.37 in this environment | Existing wrapper/player cleanup and EXIT traps | The phase extends existing scripts and uses the already accepted shell facilities; no new shell package is needed. [VERIFIED: scripts/check-browser-host-worktree.sh:1-2,37-39,133-139; scripts/check-browser-macos-player.sh:58-65; environment probe] |
| Node.js built-ins | Node v26.10.0 in this environment | `node:child_process`, `node:events`, and `node:test` for supervision and tests | Existing helper and tests use Node ESM and the built-in test runner without a package-manager dependency. [VERIFIED: tests/browser/docker-container-cleanup.mjs:1-2,100-149; tests/browser/docker-container-cleanup.test.mjs:1-8; environment probe] |

### Supporting

No additional library is recommended. Docker is an existing external CLI used by the optional bounded API 7 integration route; it was available as Docker 29.5.2 in this environment, but the phase does not need a live Docker hang or routine Docker run to verify exceptional lifecycle paths. [VERIFIED: tests/browser/api7-headless-readiness.mjs:475-480,666-684; environment probe; .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:26-28]

**Installation:** None. Do not add packages. [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:33-36; .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:31-33]

## Architecture Patterns

### Current code seams and partial implementation

- The worktree wrapper creates its owned snapshot with `mktemp`, then its `EXIT` trap calls `preserve_evidence` followed by `rm -rf "$SNAPSHOT_DIR"`. The script starts with `set -euo pipefail`, and evidence-preservation operations include unguarded `mkdir` and `cp`; a failure can prevent the later removal attempt. [VERIFIED: scripts/check-browser-host-worktree.sh:1-2,37-39,41-88,133-139]
- The Mac player script tracks `FIXTURE_DIR`, `CHROME_EXTRACT_DIR`, and a PID-specific `CFT_DOWNLOAD_TEMP`. Its cleanup function removes these in sequence, and its EXIT trap calls that function. The fixture and extraction directories are created under this run’s directory; the partial archive is under the shared cache, so cleanup must target only the exact per-run temporary archive path, never the cache directory or pinned archive. [VERIFIED: scripts/check-browser-macos-player.sh:45-65,290-315,368-394]
- The Docker helper already has a good cleanup boundary: it rejects malformed or symlink cidfiles, validates a full ID, lists with `--no-trunc`, removes that exact ID, and confirms absence afterward. Preserve this flow while changing process lifecycle observations. The checked-in code contains these exact declarations: `const CONTAINER_ID = /^[a-f0-9]{64}$/;` and `const RUN_NAME = /^lf-api7-(?:preflight|ready)-[a-f0-9]{24}$/;`. [VERIFIED: tests/browser/docker-container-cleanup.mjs:4-5,32-61]
- The current child helper attaches `spawn`, `error`, and `close` listeners, then escalates TERM/KILL on timeout; it does not attach an `exit` listener or check for observed exit before each escalation. Its report currently records `started`, `close_observed`, `timed_out`, and `close_wait_expired`. These are source facts, not evidence that the phase acceptance is already met. [VERIFIED: tests/browser/docker-container-cleanup.mjs:77-98,100-149]
- `api7-headless-readiness.mjs` calls this helper for both the prerequisite probe and primary Docker invocation, records its lifecycle result, retires the container, and classifies the worker using `dockerCommandFailed`. The helper is copied into the container input bundle, so changes to its shape must stay aligned with the consumer and report schema. [VERIFIED: tests/browser/api7-headless-readiness.mjs:457-489,675-759]
- The current dirty worktree already contains an untracked `docker-container-cleanup.mjs` and `docker-container-cleanup.test.mjs`, and modified Mac/worktree/API7 scripts. Treat this as partial phase work only: no test or route was run during this research, so current files do not prove successful behavior. The worktree wrapper’s untracked-input allowlist contains the helper but not the helper test; add the test deliberately if the snapshot route is expected to include it before it is tracked. [VERIFIED: scripts/check-browser-host-worktree.sh:156-178; git status --short for the scoped files]

### Recommended patterns

1. **Collect cleanup statuses explicitly.** Save the route’s status before cleanup; attempt evidence preservation and snapshot removal as separate guarded operations; for Mac, attempt every exact owned path independently; aggregate cleanup failures only after all attempts. A prior route failure remains the result, while cleanup failure converts an otherwise-successful route to failure. This follows the locked decision and avoids relying on `errexit` to sequence cleanup. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:16-19; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:18-26]
2. **Track process exit separately from stream completion.** Node documents that `exit` means the child process ended while its stdio streams may still be open; `close` follows process end and stdio closure. Capture both observations and do not infer exit from a signal request, cidfile, or `close` alone. [CITED: https://nodejs.org/api/child_process.html#event-exit; https://nodejs.org/api/child_process.html#event-close]
3. **Keep timeout monotonic and fail closed.** Once the deadline is exceeded, the invocation stays failed even if it later exits successfully. Stop signal escalation after an observed exit. If the bounded termination window ends without exit evidence, report unknown/failure; do not allow incomplete required logs to pass. These are locked acceptance decisions. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:21-24]

### Code Example: Node lifecycle observations

The documented event names and distinction support this pattern; the specific result-field names remain an implementation choice. [CITED: https://nodejs.org/api/child_process.html#event-exit; https://nodejs.org/api/child_process.html#event-close]

```js
child.once("exit", (code, signal) => {
  exitObservation = { code, signal };
});
child.once("close", (code, signal) => {
  closeObservation = { code, signal };
});
```

The timeout callbacks should check the recorded exit observation before sending each later signal. The final command classification should require an observed exit, a non-timeout result, a successful exit code, and whatever stream/log completeness the route explicitly requires. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:21-24; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:28-43]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|------------|-------------|-----|
| Child process completion | PID polling or interpreting `kill()` success as process death | Direct Node child `exit` and `close` events | `exit` is direct process-ended evidence; streams can remain open after it. Node documents that a successful signal operation does not itself establish termination. [CITED: https://nodejs.org/api/child_process.html#event-exit; https://nodejs.org/api/child_process.html#subprocesskillsignal] |
| Docker resource identity | Name-based inspection/removal or broad prune | Existing cidfile validation, full ID matching, exact-ID removal, and post-removal absence check | This protects unrelated/pre-existing containers and is already covered by helper tests. [VERIFIED: tests/browser/docker-container-cleanup.mjs:4-5,32-61; tests/browser/docker-container-cleanup.test.mjs:30-103] |
| Cleanup orchestration | New cleanup package or generic recursive cache cleanup | Existing Bash facilities and explicit per-path result collection | The locked scope needs three known owned paths and no new dependency. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:16-19,31-33] |

## Common Pitfalls

### 1. A cleanup failure masks the route result or skips later work

**What goes wrong:** Under `set -e`, an unhandled failure during evidence preservation or an early `rm` may stop the cleanup function before snapshot deletion or later Mac paths. [VERIFIED: scripts/check-browser-host-worktree.sh:2,133-139; scripts/check-browser-macos-player.sh:60-65]  
**How to avoid:** Capture the incoming status before cleanup, attempt each operation independently, and decide the final status after collecting outcomes. [VERIFIED: .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:18-26]  
**Warning signs:** A mocked first failure prevents the next owned-path attempt, or a successful route exits successfully despite a reported cleanup failure. [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:11-12]

### 2. `close` is treated as the only process-exit record

**What goes wrong:** A lifecycle report can say streams closed without showing the direct `exit` observation required by this phase. Conversely, exit can be known while streams remain open. [VERIFIED: tests/browser/docker-container-cleanup.mjs:90-98,122-149; CITED: https://nodejs.org/api/child_process.html#event-exit; https://nodejs.org/api/child_process.html#event-close]  
**How to avoid:** Record both events, prevent additional signals once exit is observed, and make timeout and log completeness independently visible. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:21-24]  
**Warning signs:** Tests only emit `close`, or lifecycle JSON has only `close_observed` and cannot distinguish exit-known/streams-open from exit-unknown. [VERIFIED: tests/browser/docker-container-cleanup.test.mjs:126-140]

### 3. A requested signal or cidfile is mistaken for termination

**What goes wrong:** The `kill()` return value and a container ID identify a request/resource, not the direct Docker CLI’s observed exit. [CITED: https://nodejs.org/api/child_process.html#subprocesskillsignal; VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:21-24]  
**How to avoid:** Keep the existing exact container cleanup but gate process success on direct exit evidence and the route’s required closed logs. [VERIFIED: tests/browser/docker-container-cleanup.mjs:32-61; .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:21-24]

### 4. A test passes only the new helper, not the consumer wiring

**What goes wrong:** The helper is copied into the API 7 container and its lifecycle result controls whether worker evidence is read; a helper-only test cannot establish this wiring. [VERIFIED: tests/browser/api7-headless-readiness.mjs:457-489,675-759]  
**How to avoid:** Keep helper contract assertions aligned with the API 7 caller and run one bounded API 7 headless route only if the lifecycle/report wiring changes. Do not use a live hang to test no-exit behavior. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:26-28]

## Validation Architecture

Nyquist validation is enabled in `.planning/config.json`; use the existing built-in runner and scoped checks. No test was run during this research. [VERIFIED: .planning/config.json:21-25]

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Node.js built-in `node:test`; no third-party package. [VERIFIED: tests/browser/docker-container-cleanup.test.mjs:1-8; .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:45-47] |
| Config file | None needed for the built-in runner. [VERIFIED: tests/browser/docker-container-cleanup.test.mjs:1-8] |
| Focused command | `node --test tests/browser/docker-container-cleanup.test.mjs` and `node --test tests/browser/qualification-shell-cleanup.test.mjs`. Both are pending phase execution. |
| Shell syntax | `bash -n scripts/check-browser-host-worktree.sh && bash -n scripts/check-browser-macos-player.sh`. Pending phase execution. |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| CLEAN-01 | Evidence-copy failure still attempts exact snapshot removal, preserves a prior route error, and reports cleanup failure for an otherwise successful route. | Scratch integration/failure injection | `node --test tests/browser/qualification-shell-cleanup.test.mjs` | Pending creation in Plan 13-01 Task 1. |
| CLEAN-02 | A failed first removal does not prevent attempts for the other exact run-owned paths. Shared cache and unrelated paths remain intact. | Scratch integration/failure injection | `node --test tests/browser/qualification-shell-cleanup.test.mjs` | Pending expansion in Plan 13-01 Task 2. |
| PROC-01 | Spawn/error, nonzero/signal exit, exit-before-close, timeout-then-exit, no-exit timeout, stop-after-exit escalation, and required-log completeness. | Unit + one real child process | `node --test tests/browser/docker-container-cleanup.test.mjs` plus the added bounded real-child assertion. [VERIFIED: tests/browser/docker-container-cleanup.test.mjs:126-191; command not executed] | ⚠️ Partial, untracked test exists; current tests cover close-oriented and timeout paths but do not emit an `exit` event or prove its relation to `close`. [VERIFIED: tests/browser/docker-container-cleanup.test.mjs:126-191; git status --short] |

### Verification Ladder

1. Syntax-check the two shell scripts and changed Node modules. [VERIFIED: .planning/workstreams/browser-host/ROADMAP.md:41; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:34-40]
2. Inject snapshot preservation/deletion and early Mac-path removal failures only in isolated scratch directories; assert all later owned cleanup attempts, status precedence, and no changes to shared cache/unrelated paths. Do not change permissions on the shared checkout or build tree. [VERIFIED: .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:36-43; .planning/WORKFLOW.md:84-94]
3. Extend deterministic child-event tests for each accepted state, then run one bounded real Node child to observe exit before stream closure. [VERIFIED: .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:39-43; .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:26-28]
4. If API 7 lifecycle wiring changes, run only the existing bounded API 7 headless route needed to establish the caller/report connection. Never create a live Docker hang; preserve full-ID and confirmed-absence cleanup evidence. [VERIFIED: .planning/workstreams/browser-host/ROADMAP.md:34-41; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:41-43]

## Security Domain

Security enforcement is enabled with ASVS Level 1 and high-severity blocking in the current configuration. This phase has no authentication, session, or cryptography surface; its relevant security boundary is destructive cleanup and Docker resource selection. [VERIFIED: .planning/config.json:50-52; scripts/check-browser-host-worktree.sh:37-38,133-139; tests/browser/docker-container-cleanup.mjs:32-61]

| ASVS Category | Applies | Standard control |
|---------------|---------|------------------|
| V2 Authentication | No | No user authentication surface in this local harness cleanup phase. [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:9-16] |
| V3 Session Management | No | No user session surface in this local harness cleanup phase. [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:9-16] |
| V4 Access Control | No | No application authorization surface is changed; host resource ownership is addressed below. [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:9-16] |
| V5 Input Validation | Yes | Restrict deletion to exact run-owned paths and preserve the Docker full-ID and cidfile validation checks. [VERIFIED: scripts/check-browser-host-worktree.sh:37-38; scripts/check-browser-macos-player.sh:45-65; tests/browser/docker-container-cleanup.mjs:4-5,32-61] |
| V6 Cryptography | No | No cryptographic behavior changes in scope. [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:9-16] |

| Threat pattern | STRIDE | Mitigation |
|---------------|--------|------------|
| Cleanup reaches a shared cache or unrelated path | Tampering / Denial of Service | Use only the `mktemp` snapshot and the three exact run-owned Mac paths; failure tests must verify a shared browser archive/cache remains intact. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:16-19] |
| Cleanup removes an unrelated Docker container | Tampering / Denial of Service | Keep full 64-hex ID validation, exact-ID removal, and Docker-confirmed absence. [VERIFIED: tests/browser/docker-container-cleanup.mjs:4-5,32-61] |
| Timeout looks successful because a signal was sent | Denial of Service / Repudiation | Preserve the timeout failure and record direct exit plus stream closure independently. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:21-24] |

## Project Constraints (from AGENTS.md)

- Current user decisions and the active workstream requirements, roadmap, and state own accepted scope; do not treat bootstrap recommendations as frozen implementation facts. [VERIFIED: AGENTS.md:5-8]
- Preserve unrelated dirty worktree content; do not broadly clean, reset, checkout, or discard it. [VERIFIED: .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:45-48; .planning/workstreams/browser-host/STATE.md:62-68]
- Do not modify sibling/upstream repositories or run their workflows; public tests should use this checkout and declared public dependencies. [VERIFIED: AGENTS.md:29,42]
- Keep docs, declarations, examples, tests, and compatibility policy aligned; run the current scoped checks after the final change and report unrun/failed checks distinctly. [VERIFIED: AGENTS.md:39-42]
- Use low-risk scratch-only failure injection. Never change permissions on the live checkout or build tree to simulate denied access. [VERIFIED: .planning/WORKFLOW.md:84-94]
- Keep Docker cleanup task-owned and exact; do not use broad prune commands or delete shared/pre-existing pinned resources. [VERIFIED: .planning/WORKFLOW.md:115-123]

## Open Questions (RESOLVED)

1. **API 7 log completeness (RESOLVED).** Observe the Docker child’s `close` event for completed stdio and require the existing preflight marker output and the primary worker’s `diagnostic.json` and other required route artifacts. The runner’s bounded stdout and stderr tails remain at 250,000 and 30,000 characters. Publishing a valid failed diagnostic and confirming cleanup can still give the publisher a successful process result. [VERIFIED: 13-CONTEXT.md, Docker process evidence; tests/browser/api7-headless-readiness.mjs, runDockerProbe, inspectContainerPrerequisites, runOuter and validateReport; CITED: https://nodejs.org/api/child_process.html#event-close]
2. **Shell cleanup fault injection (RESOLVED).** Plan 13-01 runs the real worktree wrapper with a stub route in a scratch Git repository and uses path-scoped commands to inject preservation and deletion failures. The Mac test runs the actual Bash cleanup and EXIT handler on scratch paths with the same injection boundary. Teardown only removes the test-owned scratch root. [RESOLVED: 13-01-PLAN.md, Tasks 1 and 2]

## Environment Availability

| Dependency | Required by | Available | Version observed | Fallback |
|------------|-------------|-----------|------------------|----------|
| Node.js | Built-in supervisor tests and scripts | Yes | v26.10.0 | None needed. [VERIFIED: environment probe] |
| Bash | Existing shell wrappers | Yes | GNU Bash 5.2.37 | None needed. [VERIFIED: environment probe] |
| Docker CLI | Optional bounded API 7 integration route | Yes | 29.5.2 | Skip integration if lifecycle wiring does not require it; do not simulate a live hang. [VERIFIED: environment probe; .planning/workstreams/browser-host/phases/13-qualification-cleanup-and-process-exit/13-CONTEXT.md:26-28] |

**Missing dependencies with no fallback:** None identified for focused local checks. [VERIFIED: environment probe]

## Sources

### Primary project sources

- `.planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md` — accepted findings and verification ladder. [VERIFIED: lines 8-54]
- `.planning/workstreams/browser-host/milestones/v2.3-MILESTONE-AUDIT.md` — origin and exact debt items WR-01, WR-02, and T-11-13. [VERIFIED: lines 20-30,83-91]
- Phase 13 context, requirements, roadmap, state, `.planning/WORKFLOW.md`, and `AGENTS.md` — locked scope, verification boundary, and project constraints. [VERIFIED: cited inline above]
- `scripts/check-browser-host-worktree.sh`, `scripts/check-browser-macos-player.sh`, `tests/browser/docker-container-cleanup.mjs`, `tests/browser/docker-container-cleanup.test.mjs`, and `tests/browser/api7-headless-readiness.mjs` — current implementation seams and partial-test coverage. [VERIFIED: cited inline above]

### Official documentation

- [Node.js child process `exit` event](https://nodejs.org/api/child_process.html#event-exit) — direct process-ended semantics; stdio may remain open. [CITED]
- [Node.js child process `close` event](https://nodejs.org/api/child_process.html#event-close) — occurs after process end and stdio closure. [CITED]
- [Node.js `subprocess.kill()`](https://nodejs.org/api/child_process.html#subprocesskillsignal) — signaling is not proof of termination. [CITED]
- [GNU Bash `set` builtin](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html) and [Bourne shell builtins / `trap`](https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html) — `errexit` contexts and EXIT trap semantics. [CITED]
- [Docker `--cidfile`](https://docs.docker.com/reference/cli/docker/container/run/#capture-container-id---cidfile) — container identity capture; it does not replace direct Node process-exit evidence. [CITED]

## Assumptions Log

Both implementation questions are resolved above. Runtime verification remains pending.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — existing Bash and Node built-ins already own the route and tests; no external package is required. [VERIFIED: scoped source and context]
- Architecture: HIGH — source consumers and cleanup boundaries were read directly; the new `exit` behavior remains unimplemented/unproven. [VERIFIED: cited source lines]
- Pitfalls: MEDIUM — Bash and Node event semantics are documented, but failure injection and actual-child checks remain unrun. [CITED: official documentation; .planning/workstreams/browser-host/research/v2.4-browser-host-reliability/SUMMARY.md:49-54]

**Research date:** 2026-11-22  
**Valid until:** 2026-12-22 for this narrow code seam; recheck if Node/Bash process semantics or project scope changes.
