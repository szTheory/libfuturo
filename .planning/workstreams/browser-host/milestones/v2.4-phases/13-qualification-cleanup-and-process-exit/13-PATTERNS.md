# Phase 13: Qualification Cleanup and Process Exit - Pattern Map

**Mapped:** 2026-11-22  
**Files analyzed:** 5 current phase inputs  
**Analogs found:** 4 / 5; no tracked analog implements separate `exit` and `close` evidence

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/check-browser-host-worktree.sh` (modified, tracked) | Qualification runner / shell lifecycle owner | File I/O, EXIT cleanup | `scripts/release-macos-player.sh` | EXIT status and path-guard match |
| `scripts/check-browser-macos-player.sh` (modified, tracked) | Qualification runner / temporary-input owner | File I/O, process lifecycle | `scripts/release-macos-player.sh` | EXIT status and path-guard match |
| `tests/browser/docker-container-cleanup.mjs` (untracked) | Utility and Docker child supervisor | Event-driven, filesystem I/O, request/response | `tests/browser/qualification.mjs` | Process-control match; not a direct event-evidence match |
| `tests/browser/api7-headless-readiness.mjs` (modified, tracked) | Integration runner and report writer | Event-driven, process and file I/O | Existing API 7 call sites in this file | Exact integration seam |
| `tests/browser/docker-container-cleanup.test.mjs` (untracked) | Unit/integration tests | Event-driven, scratch filesystem I/O | `tests/browser/qualification.test.mjs` | Test lifecycle and scratch-fixture match |

`tests/browser/docker-container-cleanup.mjs` and its test file are present but untracked in the shared checkout. Their current contents are partial implementation, not verified analogs. The worktree wrapper, Mac player runner, and API 7 readiness caller are modified tracked files. Preserve edits outside the Phase 13 cleanup and lifecycle behavior.

## Pattern Assignments

### Shell EXIT cleanup in `scripts/check-browser-host-worktree.sh` and `scripts/check-browser-macos-player.sh`

**Analog:** `scripts/release-macos-player.sh` (`cleanup`, lines 25-42)

**Status collection and independent attempts** (lines 81-96):

```bash
cleanup() {
  local status=$?
  trap - EXIT HUP INT TERM
  if [[ $status -ne 0 && -n "$BACKUP" && -e "$BACKUP" ]]; then
    [[ ! -e "${HOME:-}/Applications/LibFuturo.app" ]] || /bin/rm -rf -- "${HOME}/Applications/LibFuturo.app"
    /bin/mv "$BACKUP" "${HOME}/Applications/LibFuturo.app" || status=1
  elif [[ $status -eq 0 && -n "$BACKUP" && -e "$BACKUP" ]]; then
    /bin/rm -rf -- "$BACKUP"
  fi
  if [[ -n "$INSTALL_TEMP" && -e "$INSTALL_TEMP" ]]; then /bin/rm -rf -- "$INSTALL_TEMP"; fi
  for path in "$WORK_DIR" "$DOWNLOAD_DIR"; do
    if [[ -n "$path" && -d "$path" ]]; then
      case "$path/" in "$STAGING_PARENT"/*) /bin/rm -rf -- "$path" ;; *) status=1 ;; esac
    fi
  done
  exit "$status"
}
```

Carry over the useful mechanics: capture the incoming route status first, remove the active EXIT trap before an explicit exit, check each path against its owned parent, and finish with an explicit result. This is a partial analog only: its `rm` error handling is not a sufficient aggregation example for Phase 13. Add explicit failure collection so every cleanup command is attempted, preserve a prior route failure, and return failure when cleanup is the only error. The release script's rollback and published app paths do not apply to this phase.

**Path-containment reference:** `scripts/package-macos-player.sh` lines 60-82 validates its temporary and staging paths against dedicated parents and reports the final status. Apply the ownership-boundary idea to the exact `mktemp` snapshot and the three recorded Mac temporary paths; do not copy the package-specific staging logic.

### Scratch cleanup tests

**Analog:** `tests/browser/mac-player-build.test.mjs` (lines 187-202)

**Disposable fixture lifetime:**

```js
async function makeAssetRoot(t) {
  const root = await mkdtemp(path.join(os.tmpdir(), "libfuturo-web-player-"));
  t.after(() => rm(root, { recursive: true, force: true }));
  // Write test-owned files under root and return the fixture.
}
```

Use this built-in `node:test` fixture pattern for cleanup fault injection. Keep any simulated failures inside a `mkdtemp` directory, assert the later owned paths were still attempted, and verify a separate sentinel/cache path survives. `tests/browser/host-lifecycle.tdd.test.mjs` lines 1-20 is another route-oriented test shape, but it invokes the full wrapper and is not suitable for isolated cleanup failure injection.

### Docker child lifecycle and report wiring

**Process-control analog:** `tests/browser/qualification.mjs` (`runBrowserChild`, lines 1492-1553)

**Relevant controls:**

```js
child.once("error", error => { spawnError = cleanMessage(error.message); });
const requestStop = kind => {
  if (child.exitCode !== null || child.signalCode !== null) return;
  try { child.kill("SIGTERM"); } catch { /* close/error handlers provide the final child facts */ }
  escalationTimer = setTimeout(() => {
    if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL");
  }, CHILD_KILL_GRACE_MS);
};
child.once("close", (code, childSignal) => { void finish(code, childSignal); });
```

Reuse its event-driven timeout/escalation shape and stop-check before signaling. Do not copy it as the Phase 13 result model: it listens to `close` and consults mutable child status fields, but does not record direct `exit` and stdio `close` as separate report facts. The accepted requirement needs explicit event observations, and the current helper in `tests/browser/docker-container-cleanup.mjs` is also close-only.

**API 7 integration seam:** `tests/browser/api7-headless-readiness.mjs` lines 470-489 runs the preflight Docker child, records its lifecycle, then retires the exact cidfile ID. Lines 675-758 do the same for the primary worker and gate `diagnostic.json` reading on confirmed container retirement. Keep this order and preserve the existing full-ID/list/remove/absence contract in the helper (currently lines 32-61 of the untracked `docker-container-cleanup.mjs`). The call sites keep stdout/stderr tails bounded to 250,000/30,000 characters; do not expand this into full transcript retention.

### Event and real-child tests

**Test analog:** `tests/browser/qualification.test.mjs` (lines 1194-1225)

This test uses the real Node executable, writes output into a private scratch directory, waits for a positive readiness marker before canceling, and asserts bounded cleanup. Reuse that shape for one small real-child event-order check. The deterministic timeout/error matrix belongs beside `tests/browser/docker-container-cleanup.test.mjs`; use a controlled `EventEmitter` for `exit`, `close`, timeout, and escalation cases, and always assert that no signal follows observed exit.

## Shared Patterns

### Exit-trap status handling

Source: `scripts/release-macos-player.sh:25-42`  
Apply to: both shell runners.

- Save `$?` before cleanup.
- Disarm the EXIT trap before the cleanup function exits explicitly.
- Attempt all exact run-owned paths independently and capture each command's failure; the release analog does not yet establish this behavior.
- Preserve an existing nonzero route status; turn an otherwise successful route into failure if preservation or cleanup failed.

### Scratch-only tests

Source: `tests/browser/mac-player-build.test.mjs:187-202` and `tests/browser/qualification.test.mjs:1194-1225`  
Apply to: shell cleanup and Docker lifecycle tests.

- Use `node:test`, `mkdtemp`, and `t.after` for ownership and cleanup.
- Inject failures only in disposable scratch paths; do not chmod the checkout/build tree or touch the shared browser cache.
- For the real child, wait on a bounded readiness condition before signaling and always await the child result.

### Docker identity and result gating

Source: `tests/browser/api7-headless-readiness.mjs:470-489,675-758`  
Apply to: lifecycle-helper changes and both caller paths.

- Retain one lifecycle record for the preflight and primary worker children.
- Keep `diagnostic.json` unavailable until container retirement is confirmed.
- Require observed process exit, no timed-out invocation, closed stdio, required report presence, and successful existing retirement evidence before a readiness result can pass.

## No Analog Found

| File/Behavior | Role | Data Flow | Reason |
|---------------|------|-----------|--------|
| Separate direct `exit` and stdio `close` observations in `docker-container-cleanup.mjs` | Process lifecycle utility | Event-driven | No tracked helper currently records both events separately. The untracked current helper only listens for `close`; treat it as the implementation target, not an established pattern. |
| Scratch fault-injection test for the two shell EXIT traps | Test | Event-driven / filesystem I/O | No focused tracked test currently injects evidence-copy or `rm` failures into these exact cleanup paths. |

## Metadata

**Analog search scope:** `scripts/*.sh`, `tests/browser/*.mjs`, and `tests/browser/*.test.mjs`  
**Tracked analogs:** `scripts/release-macos-player.sh`, `scripts/package-macos-player.sh`, `tests/browser/mac-player-build.test.mjs`, `tests/browser/qualification.mjs`, and `tests/browser/qualification.test.mjs`  
**Pattern extraction date:** 2026-11-22  
**Test status:** No tests were run during pattern mapping.
