# Phase 2: Real Browser Host - Pattern Map

**Mapped:** 2026-11-09  
**Files analyzed:** 5 existing extension points; one optional controller-module split  
**Analogs found:** 5 / 6; a separate browser controller has no true analog

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `tests/web-consumer/consumer.c` | service / C bridge | request-response, frame streaming | same file; `tests/installed-macos-host/LFHostSession.m` for session structure | partial: consumer currently checks identity/create/destroy only |
| `tests/web-consumer/consumer.html` | component / host page | event-driven | same file | partial: loader/result shell, no host UI |
| `tests/browser/cdp.mjs` | test / browser runner | request-response, event-driven | same file | role match: current scenarios prove package identity only |
| `tests/web-consumer/CMakeLists.txt` | config | batch | same file | exact if bridge sources change |
| `scripts/check-browser-package.sh` | utility / route orchestration | batch | same file | conditional: extend this route or use the scoped successor allowed by research |
| `tests/web-consumer/<host-controller>.js` (only if split; filename undecided) | controller | event-driven, streaming | none | no browser session controller exists |

RESEARCH.md leaves exact new filenames to planning. The CMake and route-script changes are conditional on how the bridge and scenario are wired. Keep public records/calls in C and browser state/UI in plain HTML/CSS/JavaScript.

## Pattern Assignments

### `tests/web-consumer/consumer.c` — public C bridge

**Analog:** `tests/web-consumer/consumer.c`; structural session analog: `tests/installed-macos-host/LFHostSession.m`.

The consumer uses only the installed public header, compile-time identity values, and a sized profile record. Preserve the query-before-use check (`consumer.c:1-20,22-50`):

```c
lf_profile profile = {.struct_size = sizeof(lf_profile)};
lf_instance *instance = NULL;
const lf_status status =
    lf_get_profile(EXPECTED_PROFILE_ID, EXPECTED_CONFIGURATION_ID, &profile);
if (status != LF_OK || profile.profile_id == NULL || profile.core_id == NULL ||
    profile.build_id == NULL || profile.effective_configuration_id == NULL ||
    strcmp(profile.profile_id, EXPECTED_PROFILE_ID) != 0 ||
    strcmp(profile.core_id, "muhtari") != 0 ||
    strcmp(profile.build_id, EXPECTED_CORE_BUILD_ID) != 0 ||
    profile.api_revision != 8U || profile.behavior_revision != 6U ||
    strcmp(profile.effective_configuration_id, EXPECTED_CONFIGURATION_ID) != 0) {
  return 0;
}
```

`LFHostSession.m:291-352` is the bounded-call pattern: reserve one call, set input, request one work unit into caller-owned video/audio spans, then reject invalid status, work count, overshoot, format, extent, or sample count before publishing output. Its profile check (`:253-269`) is API 7 / `muhtari-ntsc-v1` with a two-port mask; copy the bounds/validation structure only. Phase 2 uses API 8, `muhtari-ntsc-v2`, diagnostic configuration, and mask `0xF1`.

`tests/web-consumer/CMakeLists.txt:9-17,59-61,101-117` passes exact expected identity at configure time and links only `libfuturo::web`. Do not mirror C layouts in JS or call private core APIs.

### `tests/web-consumer/consumer.html` — browser host page

**Analog:** `tests/web-consumer/consumer.html:13-65`.

The existing shell loads `/consumer.js`, captures results, rejects duplicate scenarios, and writes a JSON result with `textContent` (`:13-23,33-64`). Reuse that loader/error-reporting shape. Replace its identity-only content with the approved native controls, concise status region, instructions, and focusable Canvas; it provides no visual styling pattern.

### `tests/browser/cdp.mjs` — browser integration runner

**Analog:** `tests/browser/cdp.mjs`.

Reuse its built-in Node/CDP client, pinned-browser launch, fresh profile, loopback-only file server/CSP, artifact digest checks, and `finally` cleanup (`:53-123,187-212,227-269,421-479`). CDP commands have IDs and bounded timeouts (`:108-122`):

```javascript
const id = ++this.nextId;
return new Promise((resolve, reject) => {
  const timer = setTimeout(() => {
    this.pending.delete(id);
    reject(new Error(`timed out waiting for CDP ${method}`));
  }, 10_000);
  this.pending.set(id, { method, resolve, reject, timer });
  this.socket.send(JSON.stringify({ id, method, params }));
});
```

Extend the runner for file assignment, trusted control/key input, Canvas readback, and observed page visibility/history. A successful CDP command or synthetic lifecycle event alone is not proof. `scripts/check-browser-package.sh:60-65` requires a clean checkout before it archives source; `:334-346` invokes this runner from the pinned route. Preserve that identity gate if adding a warmed scenario path or a successor script.

### Native input, audio, display, and lifecycle references

- **Input — `tests/installed-macos-host/LFInputState.m:11-22,68-119,144-178`:** copy logical port-0 bits and held-key aggregation/clear-on-focus-loss. Do not copy AppKit key codes. Browser input is Arrow keys plus Space, tracked by browser key identifiers, focused on the Canvas, and cleared on blur, hidden/pagehide, Pause, and Stop.
- **Audio — `tests/installed-macos-host/LFAudioOutput.m:239-310` and `LFAudioBufferPool.c`:** useful only for bounded produced-sample ownership and retiring queued buffers after completion. It is AVAudioEngine, not a Web Audio template. Follow Phase 2’s trusted Start/Resume, running-context gate, and four-frame/3,204-sample queue; no browser audio analog exists.
- **Display — `tests/installed-macos-host/LFDisplayAdapter.m:81-125`:** validates stride/extent, snapshots INDEX8 pixels, then expands palette entries into owned RGBA bytes. It is not a Canvas/readback analog. If reusing its palette, retain `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md` with the source and license notice.
- **Stop — `tests/installed-macos-host/LFHostSession.m:811-880`:** marks stopping and disables the timer, disarms audio and cancels the timer before queued cleanup stops audio, calls `lf_destroy` once, and releases buffers. Browser code must also follow CONTEXT.md’s generation invalidation first and guard stale rAF/audio callbacks.

## Shared Patterns

- **Profile/content:** query exact profile/configuration before reading; reject empty/over-limit `File.size` before `arrayBuffer`; let public `lf_load` validate format. Use `docs/muhtari-profile.md:97-115` and `.planning/workstreams/browser-host/research/v1.9-browser/FEATURES.md:15-18,38,45-50,68-82` for API 8 contract and selected generated fixture/oracle. `LFContentReader.m:112-141` is a native size-before-allocation reference. The older session vectors include port 1 controls; do not copy those into the API 8 diagnostic mask `0xF1`.
- **Timing/ownership:** use one serialized controller; one due rAF callback may issue at most one advance. Validate and copy output before another public call; discard overdue deadlines and reset on explicit Resume. Native rational-deadline reference: `LFHostSession.m:67-76,500-584`.
- **Evidence/privacy:** retain the pinned browser, loopback-only routes, digest binding, strict unexpected-request failures, and generic errors. Keep file names/bytes/hashes out of URLs, storage, console, and evidence. Require browser-observed visibility/restoration and trusted activation.

## No Analog Found

| File or capability | Role | Data Flow | Reason |
|---|---|---|---|
| `tests/web-consumer/<host-controller>.js` if split | controller | event-driven / streaming | No browser session controller, File API flow, rAF scheduler, or browser lifecycle state machine exists. |
| Canvas 2D presentation/readback | component / transform | transform | Native palette conversion exists, but no local Canvas implementation or browser pixel readback. |
| Explicitly activated Web Audio graph | service / output | streaming / event-driven | Native audio is only a bounded-buffer reference; no local AudioContext/source-node implementation exists. |

## Metadata

**Analog search scope:** `tests/web-consumer/`, `tests/browser/`, `tests/installed-consumer/`, `tests/installed-macos-host/`, `scripts/`, and profile/fixture records.  
**Tracked-source check:** Every named analog path was verified with `git ls-files`; no generated build mirror is cited.  
**Inspection:** Read-only; no build or tests run.
