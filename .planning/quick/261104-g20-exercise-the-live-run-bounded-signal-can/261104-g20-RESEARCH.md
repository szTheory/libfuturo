# G20: Live `run_bounded` Signal Cancellation — Research

**Researched:** 2026-11-04  
**Domain:** POSIX shell subprocess ownership, process-group cancellation, and relocated-consumer cleanup  
**Confidence:** MEDIUM (source paths are verified; the regression has not been run)

## User Constraints

- Exercise signal cancellation through the live relocated `run_bounded` function, not only the generic child-cleanup helper.
- Keep evidence bounded; do not rerun `./scripts/check.sh` or launch a native app.
- This is read-only research: no source edits or test execution. Preserve unrelated untracked files.

## Summary

The unverified seam is `run_bounded` in `tests/installed-consumer/relocate-consumer.sh`. It installs signal handlers, starts the stage in its own process group, cleans that group, records host process facts, and returns a signal/timeout/child status. Its caller, `run_isolated_stage`, restores the protected checkout and build permissions after capturing the return status. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:388-500`]

The smallest durable regression is to extract the relocated wrapper’s bounded-stage and path-protection functions into a private sourced shell helper, then extend the already-registered `process_tree_cleanup` probe to exercise those same functions. Use only temporary fixture paths and a deterministic shell child; retain the existing focused CTest timeout and run that one test directly. This tests the live implementation without the full canonical route or native host.

**Primary recommendation:** Share the existing `run_bounded` and `run_isolated_stage` implementation with `scripts/probe-process-tree-cleanup.sh`; test normal nonzero exit, timeout, and controller-sent TERM with a TERM-resistant descendant, and assert wrapper status, host facts, dead process group, and restored temporary path modes.

## Project Constraints (from AGENTS.md)

- Keep the work inside this checkout and the assigned quick task; preserve unrelated working-tree files and Phase 9’s external stop.
- Keep subprocess ownership and cleanup explicit. Signal only the probe-owned wrapper PID and process group it launched; do not use broad process-name matching.
- Use deterministic local evidence and report precisely which focused check ran. The present research turn runs no tests.

## Existing Evidence

- `run_bounded` stores `LF_PROCESS_TREE_ACTIVE_PID`, handles HUP/INT/TERM through `lf_process_tree_cancel_handler`, and writes `signal` and `timed_out` process facts for the `macos-host` label. It prioritizes cleanup failure, then signal, timeout, and child exit. The source returns signal statuses verbatim:

  ```sh
  case "$bounded_signal" in
    HUP) return 129 ;;
    INT) return 130 ;;
    TERM) return 143 ;;
  esac
  if [ "$timed_out" -eq 1 ]; then
    echo "relocation consumer: $label exceeded ${timeout_seconds}s" >&2
    return 124
  fi
  if [ "$command_status" -ne 0 ]; then
    echo "relocation consumer: $label failed (exit $command_status)" >&2
    cat "$SCRATCH/$label.log" >&2
    return "$command_status"
  fi
  ```
  [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:461-478`]

- The process-tree helper sends TERM to the owned group, waits through a two-second grace period, then KILLs any surviving group and waits for the leader. [VERIFIED: `scripts/process-tree-cleanup.sh:18-57`]
- `run_isolated_stage` records the stage status, calls `restore_original_paths`, then returns that status. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:480-499`]
- `process_tree_cleanup` is already a required CTest with a 15-second timeout, and its current probe directly exercises the generic cancellation handler. [VERIFIED: `CMakeLists.txt:543-548`; `scripts/probe-process-tree-cleanup.sh:57-79`]
- BJ7’s gap record says the successful canonical run had `signal=none` and `timed_out=no`; the generic cleanup pass therefore did not close the live `run_bounded` signal transition. [VERIFIED: `.planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-VERIFICATION.md`]

## Recommended Regression Shape

| File | Small scoped change |
|---|---|
| `tests/installed-consumer/relocate-bounded-stage.sh` (new) | Hold the exact private `run_bounded`, path-protection/restoration, and `run_isolated_stage` functions currently embedded in the consumer wrapper. Keep their globals/call contract unchanged. |
| `tests/installed-consumer/relocate-consumer.sh` | Source the helper and remove the moved definitions; retain all production call sites and shell mode. |
| `scripts/probe-process-tree-cleanup.sh` | Drive the shared functions from a temporary fixture. Exercise a fast nonzero child exit, a bounded timeout, and TERM sent to the wrapper after a child-ready marker. For TERM, make the group leader spawn a TERM-resistant descendant so the live handler must escalate and clean up. |

Use `umask 077` and a private scratch directory. Put mock checkout/build/staging paths inside it; never chmod the real checkout or build tree. Have the controller signal only the runner PID after the child creates a readiness marker. Capture the child PID/group from the launched test and assert the group is gone. Capture the outer status and `macos-host.process-facts.txt`: normal child exit should report no signal/no timeout and preserve its exit status; timeout should return 124 with `signal=none`, `timed_out=yes`; TERM should return 143 with `signal=TERM`, `timed_out=no`. After the signal case, assert the temporary checkout/build mode bits match their original values.

The cancellation handler’s cleanup helper waits for the leader, and `run_bounded` subsequently calls `wait` on the same PID. Therefore assert cancellation through the wrapper status plus `signal`/`timed_out` facts; do not treat the second `wait`’s `exit_status` as the cancellation oracle until the focused run confirms its shell behavior. [VERIFIED: `scripts/process-tree-cleanup.sh:43-44`; `tests/installed-consumer/relocate-consumer.sh:438-456`]

## Footguns and Validation

- Synchronize on a ready file and keep the child alive until cancellation. A signal that lands just before `LF_PROCESS_TREE_ACTIVE_PID` is assigned is still valid: `run_bounded` checks the recorded signal after launching and has a cleanup branch for the active PID. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:401-435`]
- The helper uses shell job control and `kill` process-group forms. Run the focused probe under the project’s existing Darwin/arm64 `/bin/sh` environment; do not imply universal shell portability. [VERIFIED: `tests/installed-consumer/relocate-consumer.sh:1-19`; `scripts/process-tree-cleanup.sh:5-22`]
- The existing 15-second CTest timeout is the outer bound. Keep the three scenarios small and avoid extra multi-second cleanup controls; if measured focused runtime approaches the limit, adjust only this test’s timeout and record why. [VERIFIED: `CMakeLists.txt:544-548`]
- The path-access probe tests directory permissions and can behave differently when run as root. Detect a root run and report it as unsupported/skipped; do not count mode-bit changes alone as proof that the production access-blocking probe worked. [ASSUMED]

**Focused verification command after implementation:** `ctest --test-dir build/check -R '^process_tree_cleanup$' --output-on-failure`. It runs only the existing focused CTest; it does not invoke `./scripts/check.sh` or a native app. [VERIFIED: `CMakeLists.txt:543-548`]

## Evidence That Closes BJ7

One bounded focused result should show: (1) the shared production `run_bounded` returned the expected nonzero-exit, timeout, and TERM classifications; (2) host facts distinguish TERM from timeout; (3) the TERM-resistant descendant/process group is absent after handler cleanup; and (4) the actual shared caller restored the temporary checkout/build modes before returning status 143. Save the focused CTest output and per-case facts under this quick task. Do not infer that the full relocated route was rerun or that native-host behavior changed.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | The focused check will run as a non-root user, as the existing macOS workflow does. | Footguns and Validation | As root, the access probe can bypass mode bits; the test must report unsupported/skipped and cannot close the path-restoration portion. |

## Metadata

**Confidence breakdown:** implementation boundary HIGH (opened local source); regression design MEDIUM (proposed, unexecuted); runtime estimate LOW until measured.  
**Research date:** 2026-11-04  
**Valid until:** 2026-12-04, or until the wrapper/helper implementation changes.
