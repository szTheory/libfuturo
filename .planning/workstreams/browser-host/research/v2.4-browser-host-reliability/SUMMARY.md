# Browser Host Reliability Closeout — Research Summary

**Project:** libfuturo browser-host workstream  
**Milestone:** OpenGSD v2.4, Browser Host Reliability Closeout  
**Researched:** 2026-11-22  
**Confidence:** High for shell and Node event semantics; medium for the smallest process-supervision change until exercised by focused tests.

## Executive Summary

Keep v2.4 limited to the three concrete v2.3 audit findings: snapshot cleanup after evidence-preservation failure (WR-01), continuing temporary-input cleanup after one removal fails (WR-02), and positive observation of the Docker CLI child process exit (T-11-13). The current checkout still has the two sequential shell cleanup patterns and a Node supervisor that observes `close` but does not separately record `exit`.

Use explicit cleanup status collection and preserve the original route result. In Node, track process exit separately from stdio closure; lack of exit evidence after bounded termination remains unknown/failed. Cover both with scratch-only failure injection and deterministic process-event tests, plus one small real Node child test for actual `exit`-before-`close` ordering. No new dependency, unrelated full suite, native browser run, Firefox retry, or hosted run is indicated.

## Key Findings

### WR-01 — Evidence preservation and snapshot deletion

The `EXIT` trap in `scripts/check-browser-host-worktree.sh` calls `preserve_evidence` before `rm -rf "$SNAPSHOT_DIR"`. Under `set -e`, a failed evidence-directory creation or copy can prevent the snapshot deletion attempt.

**Recommendation:** Save the incoming route status, prevent trap re-entry, attempt preservation and deletion as separate operations, and collect both outcomes. Preserve an existing route failure. If the route otherwise succeeded but preservation or deletion failed, return a failure and report the cleanup issue. Continue deleting only the `mktemp`-owned snapshot path.

### WR-02 — Temporary browser-input cleanup

`cleanup_temporary_player_inputs` removes the generated fixture, extracted browser directory, and PID-specific partial download in sequence. A failed earlier `rm` can prevent later cleanup attempts.

**Recommendation:** Attempt each known run-owned path independently and aggregate failures after all attempts. Preserve an existing route failure; turn a successful route into failure if required cleanup fails. Do not widen removal to shared browser caches or directories outside the recorded run paths.

### T-11-13 — Docker CLI child lifecycle

The Node helper currently listens for `close`. Node documents that `exit` means the process ended, while `close` follows after stdio closure. A successful `kill()` only means a signal was sent, and `unref()` only lets the parent event loop stop waiting; neither proves termination. Docker `--cidfile` provides a container ID and is closed by `docker run`, but that does not prove the direct Docker CLI child exited.

**Recommendation:** Record `exit` code/signal and `close` status as separate evidence. Do not send additional signals after exit is observed. If the bounded TERM/KILL path ends without an exit event, keep process state unknown/failed. If process exit is known but streams have not closed, report stream/log completeness separately and do not pass a route that requires complete logs.

## Recommended Verification Ladder

1. Run syntax checks for the two shell scripts and changed Node modules before longer work.
2. Inject a preservation failure in isolated scratch space; prove snapshot deletion is still attempted and final status is truthful.
3. Inject an early temporary-path removal failure; prove later owned paths are still attempted and unrelated/cache paths are untouched.
4. Cover Node spawn failure, nonzero exit, signal exit, a post-spawn error, `exit` before `close`, timeout followed by observed exit, and timeout with no observed exit. A timeout remains a failed command even if the child later exits.
5. Add one controlled real Node child-process check to establish the runtime's exit/close ordering. Clean up only the test-owned child and fixture.
6. If wrapper wiring changes, consider one bounded existing API 7 headless route for integration evidence. It can validate the real Docker invocation and container-ID cleanup, but cannot prove the exceptional no-exit branch. Do not create a live Docker hang to test that branch.

Use scratch fixtures and command injection seams instead of changing permissions on the shared checkout or build tree. Keep the existing exact CID-file, full-ID, and Docker-confirmed container-absence checks. No new CI job is justified unless the focused checks are otherwise absent from all existing automated routes and provide a distinct recurring failure boundary.

## Roadmap Implications

One phase is sufficient because the findings share one goal: truthful failure handling and cleanup in the local browser-host qualification harness. Keep the shell cleanup and Node lifecycle checks as separate plans or clearly separated tasks so their failure oracles stay independent. Start with syntax and scratch-only tests; exercise the real API 7 route only if integration wiring changes. No phase should reopen browser UX, profiles, hosted qualification, Firefox, or native Keychain state.

## Boundaries and Uncertainties

- **Out of scope:** the previous 89/90 `scripts/check.sh` failure, hosted exact-source qualification, Firefox, native visible Chrome/Keychain work, product features, release/tag/publication, and changes to upstream or sibling repositories.
- A mocked `EventEmitter` matrix cannot prove Node's actual event ordering; the controlled real-child check addresses that one gap.
- A real API 7 route cannot prove the no-exit timeout branch; keep that branch covered by a controlled child test and preserve unknown/failure semantics.
- The exception path should not use PID polling as its primary exit oracle; PID reuse makes identity ambiguous.

## Sources

### Primary documentation

- [GNU Bash `trap` builtin](https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html) — EXIT traps.
- [GNU Bash `set` builtin](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html) — `errexit` behavior and exceptions.
- [Node.js child-process `exit` event](https://nodejs.org/api/child_process.html#event-exit) — process-ended semantics and stdio may remain open.
- [Node.js child-process `close` event](https://nodejs.org/api/child_process.html#event-close) — process and stdio closure semantics.
- [Node.js `kill()`](https://nodejs.org/api/child_process.html#subprocesskillsignal) and [`unref()`](https://nodejs.org/api/child_process.html#subprocessunref) — signaling and event-loop behavior.
- [Docker `--cidfile`](https://docs.docker.com/reference/cli/docker/container/run/#capture-container-id---cidfile) — container ID capture and file lifecycle.

---
*Research completed: 2026-11-22*  
*Ready for requirements: yes*
