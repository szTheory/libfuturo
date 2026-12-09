# Phase 15: Local Player Diagnostics - Research

**Researched:** 2026-12-09
**Domain:** Native macOS AppKit player, bounded local evidence writing, session event instrumentation, privacy-safe diagnostics
**Confidence:** HIGH for existing repository seams and constraints; MEDIUM for the proposed production observer/writer design (no code exists yet)

## Summary

Phase 15 is not a greenfield diagnostics subsystem bolted onto the side of the player. It has to promote the Phase 13/14 replay evidence path from a test-only branch into an always-compiled production feature, while leaving the replay evidence contract intact. Two structural facts drive the whole plan:

1. **Every Phase 14 capture mechanism is compiled only under `LF_MACOS_HOST_TESTING`.** The product target is compiled with `LF_MACOS_HOST_PRODUCT_ENTRY=1` and nothing else; the production delegate even calls a different `LFHostSession` initializer with no observer. The event stream needed for diagnostics (input sampled, core advance start, audio submission, invalidation, render) therefore does not exist in the product today. This phase must add a production observer seam in `LFHostSession` and a production frame-capture path in `LFHostView`, or diagnostics cannot meet DIAG-01/DIAG-02. [VERIFIED: `src/macos-host/CMakeLists.txt:31-39,300-330`; `tests/installed-macos-host/CMakeLists.txt:212-251,269-311`; `src/macos-host/LFHostApplication.m:6395-6408`]

2. **The Phase 14 report schema 2 cannot describe an arbitrary user playback session.** `validate_report` requires exactly `schema_version, monotonic_time_unit, scenario_sha256, scenario, release, consumer, app, events, frames, capture_status, outcome, failure_stage`, and `_validate_event_stream` resolves the final advance from a fixed three-step scenario and requires a complete lifecycle for every guest advance. A user-selected ROM has no known final advance, no fixed checkpoints, and no relocated-consumer boundary. Reusing the schema-2 *validator* would force fabricated evidence. The workable interpretation of the locked decision is: reuse the Phase 14 event/frame *record shape* and bounds, and add a diagnostics-session manifest schema. This is the one place the phase should confirm intent before locking the bundle format. [VERIFIED: `tests/installed-macos-host/replay_evidence.py:992-1051,188-327`]

Everything else is tractable with existing repo patterns: private 0700/0600 writers with `O_NOFOLLOW` and atomic publication, a Python evidence verifier with redaction regexes, the `installed_macos_host` CTest route driven by `--test-*` arguments, the native smoke supervisor for launch/termination, and `check-product-boundary.py` for compile/link/symbol assertions on the real product binary. No new dependency is needed.

**Primary recommendation:** Add a production `LFHostDiagnostics` component (bundle writer plus bounds), a production diagnostics observer on `LFHostSession`, an unconditional `LFHostView` app-frame capture, and wire the Game-menu toggle, footer segment, finalize/reveal, and a `--test-diagnostics` route into `installed_macos_host`. Verify with a new Python diagnostics verifier and a native CTest journey covering clean stop, limit stop, write failure, and abrupt `_exit` interruption. Extend the product-boundary checker to assert the diagnostics methods, approved copy, and the absence of capture/network frameworks in the product binary.

## User Constraints (from CONTEXT.md)

### Locked Decisions

**Control surface**
- Start/Stop items in the existing Game menu, with capture state shown in the footer status line.
- The control is off by default; ordinary playback never records.

**Bundle location and inspection**
- Save the bundle under the app's own support folder (`~/Library/Application Support/libfuturo/diagnostics/<timestamp>/`) and reveal it in Finder when the session ends.
- The user inspects the files directly in Finder: `summary.txt`, versioned events, identity, and selected frames. No in-app viewer.

**Capture format and bounds**
- Reuse the Phase 14 versioned event/frame evidence format and report schema 2, with a diagnostics-session envelope/manifest. — **Reversibility:** costly — the bundle format is persisted evidence a later tool or support flow may read.
- Reuse the established bounds (duration, event count, frame pairs, image size, report/bundle size) and stop automatically at any limit.

**Incremental evidence and abnormal exit**
- Append events to a bounded sidecar as the session runs; finalize into the bundle on a clean stop. — **Reversibility:** costly — recovery tooling depends on the on-disk shape.
- On abnormal exit, leave the already-written sidecar readable and clearly marked incomplete; recovery is local and best effort, not a crash-dump service.

**Privacy and redaction**
- Exclude ROM/save bytes, raw content paths and filenames, credentials, and unrelated machine identifiers. Identify user-selected content generically with a digest.
- Keep the bundle local; no upload, network listener, or automatic sharing. Offer only a user-directed reveal/share step.

**Automated verification**
- Extend the native host test route to exercise a user-selected test file and inspect successful, failed, and interrupted output; assert opt-in, local output, cleanup, no screen-recording prompt, no network listener, and no background capture after the session ends.

**Decided autonomously**
- [Capture format] Q: "Which evidence format should diagnostics reuse?" → Selected: "Phase 14 versioned events/frames, report schema 2, plus a session manifest" — cheap to undo before any bundle is published, and it avoids a second format.
- [Bounds] Q: "New limits or reuse the replay limits?" → Selected: "Reuse the Phase 14 duration/event/frame/size caps" — local constants, cheap to change.
- [Identity] Q: "How to identify user content?" → Selected: "Generic label plus SHA-256 digest; no path or filename" — reversible metadata detail.
- [Menu wiring] Q: "How to expose start/stop?" → Selected: "Game menu items toggling with the footer status line" — reversible UI wiring.
- [Tests] Q: "Where to add the controls?" → Selected: "Extend the installed-macos-host CTest suite" — reversible test wiring.

### Claude's Discretion
- Exact footer status wording, indicator styling, and the bundle directory name/timestamp format.
- The precise diagnostics event names/envelope fields, provided the bundle remains versioned and redacted.

### Deferred Ideas (OUT OF SCOPE)
- ScreenCaptureKit/system screen recording — deferred; app-owned output is the default.
- Encoded video clips — deferred unless a specific reproduced issue needs them.
- Upload/sharing service — out of scope; user-directed local sharing only.
- In-app bundle browser — deferred; Finder is sufficient for now.

## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| DIAG-01 | Explicit start/stop of a bounded local diagnostic session in the macOS player; inspectable bundle with readable summary, versioned events, build/core/profile identity, failure details, selected visual evidence. | Production observer seam in `LFHostSession`; production app-frame capture in `LFHostView`; new `LFHostDiagnostics` writer; Game-menu + footer wiring; finalize/reveal on stop, open-new-content, and quit. |
| DIAG-02 | Incremental event writes so an abnormal exit leaves bounded session evidence; best effort, not a crash handler. | Append-only `events.jsonl` sidecar with per-line `write()`, `INCOMPLETE` marker and start-time manifest/summary; `_exit` test hook proves partial evidence survives without cleanup. |
| PRIV-01 | Output excludes ROM/save bytes, raw paths/filenames, credentials, unrelated machine identifiers; content identified without exposing its path; bundle stays local until the user shares. | Content SHA-256 computed from already-read bytes inside `LFHostSession`; fixed-template summary/manifest; no basename/path in diagnostics; new bundle verifier scanning for sentinels and forbidden patterns; no network frameworks or listener in the product. |

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| Start/Stop menu item and footer recording state | macOS host app (AppKit delegate) | — | The control surface is app chrome; it must follow the existing `Pause`/`Resume` one-item and footer-label patterns. |
| Bounded event capture and timing | Host session (model layer) | Host app observer adapter | Events originate at the input/advance/audio/invalidation seams and must be timestamped there, not reconstructed in the view. |
| Content identity digest | Host session (content open) | Diagnostics writer | Hashing the bytes the session already read avoids a second read and a TOCTOU window; the path never enters diagnostics. |
| Core-output frame selection | Host app presentation path | Diagnostics writer | Core frames are delivered on the session callback; selection is driven by the same advance/frame identity as the events. |
| App-rendered frame capture | `LFHostView` (main thread) | Diagnostics writer (encode/write) | AppKit layer rendering must occur on the main thread; PNG encoding and disk writes can be queued off-main. |
| Bundle creation, sidecar append, finalize, redaction | Diagnostics store component (host process) | Filesystem | One bounded, fail-closed writer owns every byte and every permission; the UI never writes files directly. |
| Reveal in Finder | AppKit / `NSWorkspace` | — | `activateFileViewerSelectingURLs:` is the approved API; it has no failure return, so detection needs a separate check. |
| Product-level capability assertions | Product boundary checker (Python) | — | The product binary cannot be scripted; compile/link/symbol/copy assertions are the agent-verifiable product check. |
| Behavioral journey (success/failure/interrupt) | Installed host app + CTest runner | Python verifier | The installed host compiles the same application source with test hooks and runs outside filesystem isolation. |

## Standard Stack

No new libraries, packages, or services. Everything needed is already in the repository or the macOS SDK.

### Core

| Library / tool | Version | Purpose | Why standard |
|---|---|---|---|
| Objective-C / AppKit | macOS SDK 26.5, host 26.6.2 | Menu item, footer label, alerts, announcements, Finder reveal | Existing player chrome; no new UI framework. |
| Foundation + `CommonCrypto` | system | SHA-256 digests, file management, JSON serialization | Already imported by `LFHostApplication.m` (`CC_SHA256` usage at `lf_nes_replay_sha256`). [VERIFIED: `src/macos-host/LFHostApplication.m:20,145-156`] |
| CoreGraphics + ImageIO | system | Metadata-free lossless PNG encoding | Existing `lf_nes_replay_png_data` path reopens via ImageIO and rejects metadata chunks. [VERIFIED: `src/macos-host/LFHostApplication.m:183-296`] |
| CMake + CTest | CMake 4.4.3 local | Targets, test registration, canonical suite | Existing host build and test inventory. |
| Python 3 stdlib | 3.15.2 local | Bundle verification, redaction checks, contract tests | Existing `replay_evidence.py` / `test_replay_evidence.py` pattern. |

### Supporting

| Library / tool | Version | Purpose | When to Use |
|---|---|---|---|
| `product_app_supervisor` | in-repo | Launch the product bundle and confirm identity/picker/clean termination | Product launch smoke and boundary controls. |
| `native_smoke_supervisor` | in-repo | Launch a test app instance with arguments and drive bounded termination | The `--test-diagnostics` journey. |
| `sandbox-exec` | macOS system | Path isolation for consumer tests | Not needed for diagnostics (no consumer boundary), but existing suite relies on it elsewhere. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| New `LFHostDiagnostics` component | Inline diagnostics code in `LFHostApplication.m` | Inline repeats the writer/permission/bounds logic in an already 8.7k-line file and cannot be unit-tested without AppKit. Reject. |
| Production observer property on `LFHostSession` | Compiling `LF_HOST_SESSION_TESTING` into the product | Adds test-only manual-timer/mutation seams to the product and trips the existing product-boundary controls. Reject. |
| Append-only JSONL sidecar | Rewriting a JSON array every event | O(n²) writes, larger crash window, and a torn final line is harder to tolerate. Reject. |
| `NSFileManager` directory creation for the bundle | `mkdir(2)` with retry | `createDirectory` hides collision semantics; the contract needs `YYYY-MM-DDTHH-MM-SS` plus `-2`, `-3` on collision. Use `mkdir` and EEXIST retry. |
| Finder reveal for verification | Scripting Finder/Accessibility | Requires accessibility permission and adds an unstable external dependency. Use an injected reveal recorder in the test host. |

### Package Legitimacy Audit

No new external package is proposed. There is no registry, version, download, or postinstall check to run. Phase 15 consumes only the macOS SDK and the existing repository toolchain. If planning later proposes a logging, crash-reporting, or capture dependency, re-run the package legitimacy gate before approving it; the accepted design deliberately needs none.

## Architecture Patterns

### System Architecture Diagram

```text
User selects Game > Start Diagnostics (only when a session is Ready)
        |
        v
+----------------------------+        +-----------------------------------+
| LFHostApplicationDelegate  |        | LFHostSession (production)        |
|  - menu validate/title     |        |  input received / sampled         |
|  - footer segment + AX     |<------>|  advance start / core advance     |
|  - stop / limit / quit      |  events|  audio output / submitted         |
|  - finalize + reveal        |        |  advance completed (frame)        |
+-------------+--------------+        |  invalidation scheduled          |
              |                       |  content-opened (SHA-256 bytes)   |
              |                       +----------------+------------------+
              | frame on main thread                   |
              v                                        v
+----------------------------+        +-----------------------------------+
| LFHostView                 |        | LFHostDiagnostics                 |
|  captureProductionView     |------->|  serial queue, bounds, writer     |
+----------------------------+  RGBA  |  events.jsonl append, frames      |
                                       |  manifest/summary, INCOMPLETE     |
                                       +----------------+------------------+
                                                        |
                                                        v
                       ~/Library/Application Support/libfuturo/diagnostics/<ts>/
                         manifest.json  summary.txt  events.jsonl(/events.json)
                         frames/core-frame-0N.png  frames/app-frame-0N.png
                         INCOMPLETE (removed only on clean finalize)
```

### Recommended Project Structure

```text
src/macos-host/
├── LFHostDiagnostics.h        # diagnostics record types, writer API, bounds
├── LFHostDiagnostics.m        # bundle dir, sidecar append, PNG/frame writes, finalize
├── LFHostApplication.m        # menu/footer/alerts/reveal wiring + observer adapter
├── LFHostSession.m            # production diagnostics observer + content digest
└── LFHost.h                   # minimal observer/event declarations (private contract)

tests/installed-macos-host/
├── diagnostics_evidence.py    # new bundle verifier + redaction/bounds checks
├── test_diagnostics_evidence.py
├── run-native-diagnostics.sh  # launch test app, inspect root, cleanup
└── CMakeLists.txt             # host_diagnostics unit test + native_diagnostics CTest

docs/
└── native-macos-host.md       # user-facing bundle/privacy/limits documentation
```

### Pattern 1: One bounded writer owns every byte

**What:** `LFHostDiagnostics` is the only component that creates directories, opens files, appends events, writes images, rewrites the manifest/summary, and removes the `INCOMPLETE` marker. The app delegate tells it "start", "event", "frame", "stop", "limit", "abandon"; it never touches the filesystem itself.

**When to use:** Every start/stop, every event, every frame, every failure path.

**Why:** Bounds, file modes, `O_NOFOLLOW`, digest computation, redaction, and finalize ordering are only correct if they are implemented once. It also makes the unit test possible without launching AppKit.

**Skeleton:**

```objc
// SPDX-License-Identifier: MIT
typedef NS_ENUM(NSUInteger, LFHostDiagnosticsStopReason) {
  LFHostDiagnosticsStopUser = 1,
  LFHostDiagnosticsStopDuration,
  LFHostDiagnosticsStopEvents,
  LFHostDiagnosticsStopFrames,
  LFHostDiagnosticsStopSize,
  LFHostDiagnosticsStopQuit,
  LFHostDiagnosticsStopWriteFailure,
};

@interface LFHostDiagnostics : NSObject
- (nullable instancetype)initWithRootURL:(NSURL *)rootURL
                             appVersion:(NSString *)appVersion
                               buildRev:(NSString *)buildRev
                                 error:(NSError **)error;
- (BOOL)appendEvent:(NSDictionary *)event error:(NSError **)error;
- (BOOL)writeFrameForBoundary:(NSString *)boundary
                     checkpoint:(NSUInteger)checkpoint
                         rgba:(NSData *)rgba
                        width:(size_t)width
                       height:(size_t)height
                  monotonicNS:(uint64_t)monotonicNS
                guestAdvanceID:(NSUInteger)advanceID
               hostCallbackID:(NSNumber *)callbackID
                        error:(NSError **)error;
- (BOOL)finalizeWithReason:(LFHostDiagnosticsStopReason)reason
                    status:(NSString *)status
                     error:(NSError **)error;
- (void)abandon;                 // process is dying; flush what is already written
- (BOOL)isActive;
- (NSURL *)bundleURL;
@end
```

### Pattern 2: Append-only JSONL sidecar, whole-file finalize

**What:** While recording, each event is one JSON object on its own line appended to `events.jsonl` with a single `write(2)` to a descriptor opened `O_WRONLY | O_CREAT | O_APPEND | O_EXCL | O_CLOEXEC | O_NOFOLLOW` at `0600`. On clean stop, rewrite the complete set as `events.json` in the Phase 14 shape (`schema_version`, `events`, `frames`, `capture_status`) via a temp file plus `rename(2)`, then unlink `events.jsonl`.

**When to use:** Always for events; images are written once per selected checkpoint with `O_EXCL` and fsync.

**Why:** A process kill preserves bytes already returned by `write(2)` because they live in the kernel page cache; `fsync` is required only for machine-crash durability, which is out of scope. Per-event `fsync` at 60 fps would be a severe I/O amplification. This claim is an assumption until the interrupted test proves it on this host (see Assumptions A2).

**Skeleton:**

```objc
// single-line append; no fsync per event
NSData *line = [NSJSONSerialization dataWithJSONObject:event
                                               options:NSJSONWritingSortedKeys
                                                 error:nil];
NSMutableData *payload = [line mutableCopy];
[payload appendBytes:"\n" length:1];
ssize_t written = write(fd, payload.bytes, payload.length);
// one write() must complete; reject partial writes rather than looping into a torn line
```

### Pattern 3: Finalize ordering that cannot claim "complete" too early

**What:** On clean stop: (1) write/close frames, (2) write `events.json` atomically, (3) write `summary.txt` atomically, (4) rewrite `manifest.json` with `status` and counts atomically, (5) `unlink` `INCOMPLETE`, (6) `fsync` the bundle directory. On a crash, step 4 never happens, so `manifest.json` still says `"status":"recording"` and `INCOMPLETE` still exists.

**When to use:** Every stop path including quit and open-new-content.

**Why:** This gives an unambiguous observable distinction between "completed capture" and "partial evidence" without a crash handler. It also means a failure during finalize leaves an incomplete bundle rather than a bundle that lies.

### Pattern 4: Production diagnostics observer, test replay observer side by side

**What:** In `LFHostSession`, enable the observe macro under `LF_HOST_SESSION_TESTING || LF_HOST_DIAGNOSTICS`; keep the existing `_observer` slot for the test replay path and add a second `_diagnosticsObserver` slot set by a pre-open setter. The macro calls both slots. The production app installs a diagnostics observer that checks an `active` flag; ordinary playback has `active == NO`, so nothing is recorded and no allocation happens.

**When to use:** Always in the product and installed host.

**Why:** It preserves the existing replay route exactly, avoids compiling test-only seams into the product, and keeps the "off by default" requirement structural rather than relying on UI state.

**Skeleton:**

```objc
#if defined(LF_HOST_SESSION_TESTING) || defined(LF_HOST_DIAGNOSTICS)
#define LF_HOST_SESSION_OBSERVE(owner, ...)                                 \
  do {                                                                      \
    if ((owner)->_observer != nil) { (owner)->_observer(__VA_ARGS__); }     \
    if ((owner)->_diagnosticsObserver != nil) {                             \
      (owner)->_diagnosticsObserver(__VA_ARGS__);                           \
    }                                                                       \
  } while (0)
#else
#define LF_HOST_SESSION_OBSERVE(owner, ...) ((void)0)
#endif
```

### Pattern 5: Content digest from bytes already read

**What:** In `LFHostSession openContentAtPath:`, after `LFContentReader` returns the bounded `contentBytes` and before releasing them, compute SHA-256 and publish one `content-opened` diagnostics record with `content_kind: "user-selected"`, byte count, and digest. Never pass the path or basename.

**When to use:** Once per opened session, only when diagnostics is active (compute only if the observer/active flag is set; otherwise skip the hash).

**Why:** Avoids a second file read (NES allows up to 64 MiB) and avoids a TOCTOU mismatch between the identity digest and the bytes actually executed. [VERIFIED: `src/macos-host/LFHostSession.m:1596-1620,1785-1864`]

### Anti-Patterns to Avoid

- **Putting diagnostics behind `LF_MACOS_HOST_TESTING`.** That is exactly the current state of replay evidence, and it is why the product cannot record today. The product must compile diagnostics without any test macro.
- **Recording `contentBasename` or `panel.URL.path` "for context".** The window title already exposes the basename for normal playback; diagnostics must not. The only content identity is the digest.
- **Building the summary by concatenating arbitrary error strings.** Alerts and summaries must use fixed templates and bounded enum/status values; otherwise NSError descriptions can leak paths.
- **`fsync` on every event.** It will stall the session queue. Write once per event, fsync at finalize and per image.
- **Finalizing asynchronously on quit.** The termination path must not reply to AppKit before the bundle is finalized, or quit can truncate evidence.
- **Reusing the schema-2 `validate_report` for a user session.** It will fail on missing scenario/consumer/final advance. Add a diagnostics validator.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Bounded, private, atomic file publication | A new ad-hoc writer with `NSFileManager` | The existing `lf_nes_replay_write_private_file` pattern (O_EXCL, 0600, fsync, unlink on failure) generalized in `LFHostDiagnostics` | The repository already has the exact fail-closed semantics; copying them avoids mode/TOCTOU regressions. [VERIFIED: `src/macos-host/LFHostApplication.m:358-397`] |
| Metadata-free PNG encoding | A new image library or `NSBitmapImageRep` | Existing `lf_nes_replay_png_data` (CGImageDestination, metadata stripped, reopened) | Already validated by Phase 14 and avoids a dependency. [VERIFIED: `src/macos-host/LFHostApplication.m:183-296`] |
| Log/evidence redaction policy | Ad-hoc regexes in the writer | Existing `_sanitize_diagnostic_log` patterns and `_DIAGNOSTIC_*` regexes, adapted into `diagnostics_evidence.py` | The deny rules for paths, home, private identifiers, ANSI, and control characters already exist and are tested. [VERIFIED: `tests/installed-macos-host/replay_evidence.py:19-62,1415-1459`] |
| Evidence contract testing | A new test framework | Python `unittest` + CTest registration | Existing suite runs in 0.35 s for 56 tests; no new harness needed. |
| Launch/terminate supervision | Direct `NSTask`/`kill` in the test runner | `native_smoke_supervisor` control protocol | Existing exact-instance termination, status publication, and cleanup semantics. |
| Product capability checks | New scripts | Extend `check-product-boundary.py` | It already inspects compile records, `otool -tvV`, symbols, and strings for the product bundle. [VERIFIED: `tests/installed-macos-host/check-product-boundary.py:26-139,166-245,402-417`] |

**Key insight:** In this repository, evidence durability and privacy are already solved problems with a strict, tested style. The new work is wiring and scope, not inventing a file format or a security model.

## Runtime State Inventory

This is not a rename/refactor phase. There is no stored string to migrate. The phase does introduce a new persistent directory and must answer the runtime-state questions anyway:

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | New bundles under `~/Library/Application Support/libfuturo/diagnostics/`; existing DMG battery saves live under `~/Library/Application Support/org.libfuturo.player/Battery Saves`. | No migration. New directory only. Note the two different roots and do not delete or relocate battery saves. |
| Live service config | None. No daemon, login item, agent, or background service. | None. Do not add one. |
| OS-registered state | None. No LaunchServices registration beyond the normal app bundle. | None. |
| Secrets/env vars | None read or written. Diagnostics must not record environment variables. | None. |
| Build artifacts | New `LFHostDiagnostics.m` joins `LF_MACOS_HOST_PRODUCTION_SOURCES`; the product target and installed test target must both recompile. | Update `src/macos-host/CMakeLists.txt` and add the source to `PRODUCT_SOURCES` in `check-product-boundary.py` so its compile record is checked. |

**Canonical question:** After the phase ships, the only new runtime state is the diagnostics folder. Nothing else caches, registers, or persists the recording state (it is per-process by requirement).

## Common Pitfalls

### Pitfall 1: Diagnostics methods accidentally excluded from the product
**What goes wrong:** The feature works in `installed_macos_host` tests but the shipped `libfuturo_player` has no Game menu item because the code is inside `#if defined(LF_MACOS_HOST_TESTING)`.
**Why it happens:** `LFHostApplication.m` is compiled twice with different defines; the test host defines `LF_MACOS_HOST_TESTING=1`, the product does not.
**How to avoid:** Introduce `LF_HOST_DIAGNOSTICS=1` and add it to both the product and installed host targets; make the capture method and delegate wiring unconditional or diagnostics-guarded, never test-guarded.
**Warning signs:** Product-boundary disassembly has no `toggleDiagnostics:`; the product strings lack the approved menu/footer copy.

### Pitfall 2: Product-boundary checker rejects the new production selector
**What goes wrong:** The new `LFHostSession` initializer or observer setter matches a forbidden test selector/string and the product boundary test fails.
**Why it happens:** `FORBIDDEN_SELECTORS` includes the exact test initializer `initWithFrameHandler:callbackQueue:clock:observer:outputAllocator:audioOutput:` and the property regex matches any `test...`/`setTest...` name. [VERIFIED: `tests/installed-macos-host/check-product-boundary.py:47-80`]
**How to avoid:** Use production names and a distinct selector, e.g. `setDiagnosticsObserver:`; add new `--test-diagnostics-*` arguments to `FORBIDDEN_ARGUMENTS` so the product is proven to reject them.
**Warning signs:** `product_bundle_boundary` fails with `binary-test-selector` or `binary-host-test-property`.

### Pitfall 3: The 15-second duration cap surprises users and tests
**What goes wrong:** A user starts diagnostics, plays for 20 seconds, and capture silently stopped at 15 seconds; or a test waits for a manual stop that never happens.
**Why it happens:** The locked decision reuses the replay cap: `MAX_REPLAY_DURATION_SECONDS = 15`. [VERIFIED: `tests/installed-macos-host/replay_evidence.py:32`]
**How to avoid:** Add `Limit: duration reached` to the summary/manifest and use the limit-stop announcement; make the test cover the auto-stop path with an injected short bound, not by waiting 15 seconds.
**Warning signs:** Unexpected `Status: Stopped at limit` in bundles; tests that take > 15 s in the stop phase.

### Pitfall 4: Torn or interleaved sidecar lines
**What goes wrong:** A crash during a multi-`write` append leaves a partial JSON line, and the recovery reader rejects the whole sidecar.
**Why it happens:** Appending a large event in multiple writes, or two threads writing to the same descriptor.
**How to avoid:** Serialize all writes on one diagnostics queue; build the full line in memory and issue one `write(2)`; the reader tolerates and ignores a single trailing partial line while requiring every earlier line to parse.
**Warning signs:** Verifier reports `event-json-trailing` on an interrupted bundle.

### Pitfall 5: Footer width changes mid-session or clips
**What goes wrong:** Starting diagnostics widens the window or truncates `Diagnostics: Recording`; the minimum-size test fails.
**Why it happens:** `maximumAudioFooterWidth` only measures the audio variants today. [VERIFIED: `src/macos-host/LFHostApplication.m:2606-2617`]
**How to avoid:** Add a `recording` parameter to the footer text builder and compute the maximum across muted on/off and recording on/off at window creation, before `contentMinSize` is set.
**Warning signs:** `minimum-size` progress lines show a width change after start; `_statusLabel` clips or the segment wraps.

### Pitfall 6: Reveal cannot report failure
**What goes wrong:** The "Reveal failure alert" is never reachable because `activateFileViewerSelectingURLs:` returns `void`.
**Why it happens:** The API has no success/error result and silently does nothing if Finder cannot fulfill the request. [CITED: https://developer.apple.com/documentation/appkit/nsworkspace/activatefileviewerselecting(_:)]
**How to avoid:** Treat reveal failure as: bundle directory missing/not a directory, or Finder not running shortly after the call (`NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.finder"`). Keep the approved copy; test the alert by injecting a reveal handler that fails and by testing the precondition check, not by breaking Finder.
**Warning signs:** No test can force the reveal alert; code dismisses the requirement.

### Pitfall 7: Diagnostic warnings get captured as "evidence"
**What goes wrong:** A DMG battery-save warning replaces the footer for 8 seconds (`_batterySaveWarningText`), so the recording segment disappears and a test asserting the segment fails.
**Why it happens:** `updateAudioMuteControl` prefers the warning text over the normal legend. [VERIFIED: `src/macos-host/LFHostApplication.m:2652-2673`]
**How to avoid:** Compose the diagnostics segment with the warning text, or explicitly document/test that the menu title remains the capture-state indicator during a warning. Prefer composing so the UI contract holds.
**Warning signs:** Footer shows only the battery warning while recording.

### Pitfall 8: Open-new-content mixes two contents in one bundle
**What goes wrong:** User starts diagnostics, opens a second ROM, and the bundle contains events from both sessions.
**Why it happens:** The open flow replaces `_session` without consulting diagnostics.
**How to avoid:** In `completeOpenPanel:`/`openSelectedContentAtPath:` entry, before stopping the old session, finalize and reveal the active bundle; then proceed. Add a test that opens content while recording and asserts two distinct bundles and no cross-session events.
**Warning signs:** One bundle has two `content-opened` records with different digests.

### Pitfall 9: Quit truncates the bundle
**What goes wrong:** Quit while recording leaves `INCOMPLETE` even though the user quit normally.
**Why it happens:** `applicationShouldTerminate:` defers with `NSTerminateLater` and replies from the drain completion; finalize must happen before that reply. [VERIFIED: `src/macos-host/LFHostApplication.m:7245-7282`]
**How to avoid:** Finalize synchronously in `requestDrainWithCompletion` before session stop/completions, or at the top of the terminate completion before `replyToApplicationShouldTerminate:`. Test with the existing `--test-drain-quit` style journey plus diagnostics active.
**Warning signs:** Normal quit produces `Status: Incomplete`.

## Code Examples

Verified patterns from the existing repository. Names are illustrative for the new component; the APIs and conventions are current.

### Insert the Game-menu toggle (after Pause, with separator)

```objc
// Source: src/macos-host/LFHostApplication.m:3004-3033 (existing menu construction)
NSMenuItem *pauseItem = [[NSMenuItem alloc]
    initWithTitle:@"Pause"
           action:@selector(toggleGamePause:)
    keyEquivalent:@""];
pauseItem.target = self;
_pauseMenuItem = pauseItem;
[_gameMenu addItem:pauseItem];

[_gameMenu addItem:[NSMenuItem separatorItem]];
NSMenuItem *diagnosticsItem = [[NSMenuItem alloc]
    initWithTitle:@"Start Diagnostics"
           action:@selector(toggleDiagnostics:)
    keyEquivalent:@""];              // no key equivalent: recording must never start by accident
diagnosticsItem.target = self;
_diagnosticsMenuItem = diagnosticsItem;
[_gameMenu addItem:diagnosticsItem];
```

### Validate the toggle against session readiness

```objc
// Source pattern: src/macos-host/LFHostApplication.m:3704-3756
- (BOOL)canStartDiagnostics {
  return !_diagnosticsActive && [self canOperateGame];
}
- (BOOL)canStopDiagnostics {
  return _diagnosticsActive;
}
- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
  if (menuItem.action == @selector(toggleDiagnostics:)) {
    menuItem.title = _diagnosticsActive ? @"Stop Diagnostics" : @"Start Diagnostics";
    return _diagnosticsActive ? [self canStopDiagnostics] : [self canStartDiagnostics];
  }
  /* existing open/reset/select/pause rules unchanged */
  return YES;
}
```

### Compose the footer segment and reserve width

```objc
// Source pattern: src/macos-host/LFHostApplication.m:2523-2547,2606-2617,2652-2673
- (NSString *)audioFooterTextForMutedState:(BOOL)muted recording:(BOOL)recording {
  NSString *base = /* existing profile-specific legend, unchanged */;
  if (!recording) return base;
  return [NSString stringWithFormat:@"%@   ● Diagnostics: Recording", base];
}
```
Use `attributedStringValue` so only the dot is `NSColor.systemRed`; set `accessibilityLabel` to the plain text without the glyph and `accessibilityValue` to the audio state, then post `NSAccessibilityValueChangedNotification`.

### Reveal the finished bundle

```objc
// Source: Apple NSWorkspace API (selector activateFileViewerSelectingURLs:)
[[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[bundleURL]];
// No return value: verify the directory exists first, and optionally check Finder is running.
```

### Append one event safely

```objc
// Source pattern: src/macos-host/LFHostApplication.m:358-397 (private-file writer)
NSData *json = [NSJSONSerialization dataWithJSONObject:event
                                               options:NSJSONWritingSortedKeys
                                                 error:&error];
NSMutableData *line = [json mutableCopy];
[line appendBytes:"\n" length:1];
ssize_t count = write(_eventsFD, line.bytes, line.length);
if (count != (ssize_t)line.length) { /* mark write failure; stop capture */ }
```

### Phase 14-shaped final events document

```json
{
  "schema_version": 1,
  "events": [
    {"event_seq": 1, "event_type": "advance-started", "monotonic_ns": 123,
     "guest_advance_id": 1, "guest_frame_sequence": null, "host_callback_id": null}
  ],
  "frames": [],
  "capture_status": "complete"
}
```
This is the shape produced by `publishNESReplayCaptureStatus:forSession:` and consumed by `validate_capture_evidence`. It can be reused for the *post-finalize* document; it cannot be reused as the incremental sidecar or as the schema-2 report. [VERIFIED: `src/macos-host/LFHostApplication.m:1864-1879`; `tests/installed-macos-host/replay_evidence.py:504-519`]

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Replay evidence captured only in the test host, published as one JSON file at the end | Diagnostics must stream bounded events during a real user session and survive process death | Phase 15 | Promote the observer/capture from test-only to production; add an append-only sidecar. |
| Failure evidence retained only for replay (`replay.diagnostics`) | User bundle in Application Support with `INCOMPLETE` marker and Finder reveal | Phase 15 | New persistent location and lifecycle; no upload, no crash handler. |
| Product behavior asserted by launch smoke + static boundary | Add diagnostics method/copy/linkage assertions to the same checker | Phase 15 | Keeps the product verifiable without scripting its menu. |

**Deprecated/outdated:**
- Using `LF_MACOS_HOST_TESTING` as the gate for any capability the product must have. That gate is for test seams only.
- Treating the schema-2 replay report as a general evidence document. It is a replay-oracle report.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | A completed bundle should carry a diagnostics-specific manifest schema because schema-2 reports cannot describe arbitrary user sessions. | Summary, Capture format | If the user requires literal schema-2 JSON, the plan needs a schema-2 "user-session" variant and a validator branch; more work and a weaker oracle. |
| A2 | Bytes returned by `write(2)` survive a process kill without `fsync` (machine crash durability out of scope). | Pattern 2, DIAG-02 | If wrong on this host, interrupted bundles may be empty or truncated; the interrupted test would fail and finalize would need periodic `fsync`. Verify with the `_exit` test before claiming DIAG-02. |
| A3 | Adding a `setDiagnosticsObserver:` seam to `LFHostSession` does not alter the public consumer contract. | Pattern 4 | If the header is considered public, this is an API addition; it is currently marked "Private installed-host contract", so the risk is low. |
| A4 | The bundle root is `~/Library/Application Support/libfuturo/...` as locked, even though battery saves use `~/Library/Application Support/org.libfuturo.player/...`. | Bundle location | Two roots may confuse users/support. If the user prefers one root, move diagnostics under `org.libfuturo.player` (contract change; confirm). |
| A5 | A short build hash can be added from the existing CMake git revision and is not already in the bundle. | Summary identity | UI-SPEC item 6 requires it; without plumbing, the summary would say `unknown`. |
| A6 | Product-level behavioral scripting of the menu is unavailable without accessibility permission or a product test hook. | Verification | If the user requires the product binary itself to be driven, a hidden product test seam or accessibility automation is needed; both were previously rejected by boundary controls. |
| A7 | Reveal failure must be detected without an API result. | Pitfall 6 | If Finder cannot be checked reliably, the approved reveal-failure alert may be unreachable; document the precondition check. |
| A8 | 15 seconds is the intended user capture duration because it is the locked reuse of the replay bound. | Bounds | If 15 s is too short for real diagnosis, that is a product decision to change the constant, not a bug. |

## Open Questions

1. **Diagnostics bundle schema: literal schema 2 or a diagnostics manifest?**
   - What we know: schema 2 requires a fixed scenario, release receipts, a consumer boundary, and a final advance; a user session has none of these. [VERIFIED: `tests/installed-macos-host/replay_evidence.py:992-1051`]
   - What's unclear: whether the locked "report schema 2" meant the literal validator or the versioning/envelope convention.
   - Recommendation: keep `events.json` in the Phase 14 event/frame shape and add `manifest.json` with a diagnostics schema version 1 plus a `report_schema: 2` compatibility note only if it is accurate. Do not emit a schema-2 report that the existing verifier cannot validate. Confirm this interpretation before finalizing the format.

2. **Where does the short build hash come from?**
   - What we know: both targets set `CFBundleShortVersionString 0.1.0`; no build hash is defined. [VERIFIED: `tests/installed-macos-host/CMakeLists.txt:218-223,275-280`]
   - What's unclear: whether the top-level `LIBFUTURO_GIT_REVISION` is in scope when the host is configured standalone.
   - Recommendation: have `src/macos-host/CMakeLists.txt` compute a short revision with `execute_process` and a `"unknown"` fallback, then define `LF_HOST_BUILD_REVISION` on both targets; format `unknown` rather than inventing a hash.

3. **Which frames are selected?**
   - What we know: the replay path captures exactly three fixed checkpoint pairs. [VERIFIED: `tests/installed-macos-host/replay_evidence.py:33-35`]
   - What's unclear: for a user session, which three moments matter.
   - Recommendation: capture the first presented pair and then the first pair at or after 5 s and 10 s elapsed, capped at three pairs; record the selection rule and elapsed times in the manifest.

4. **Does the diagnostics footer survive battery-warning precedence?**
   - What we know: the warning replaces the whole label. [VERIFIED: `src/macos-host/LFHostApplication.m:2660-2665`]
   - Recommendation: compose the segment with the warning text; otherwise document the menu title as the only capture indicator during the 8-second warning.

5. **Should the bundle root match the battery-save root?**
   - Recommendation: follow the locked `libfuturo` path for this phase and note the discrepancy in the docs; do not silently relocate existing battery saves.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| macOS GUI session | AppKit menu/footer, native CTest | ✓ (managed host) | 26.6.2 arm64 | Run native checks outside the restricted sandbox per project policy. |
| Apple clang / SDK | Host build | ✓ | clang 21.0.0, SDK 26.5 | — |
| CMake / CTest | Build and test | ✓ | 4.4.3 | — |
| Python 3 | Verifier and contract tests | ✓ | 3.15.2 | — |
| `codesign` | Existing bundle signing | ✓ | system | — |
| Git | Build revision plumbing (new) | ✓ | — | `unknown` fallback. |
| ImageIO / CoreGraphics / CommonCrypto | PNG + digest | ✓ | system frameworks | — |
| ScreenCaptureKit | Explicitly NOT used | ✓ but unused | — | Do not link or call; defer per CONTEXT. |

**Missing dependencies with no fallback:** None.

**Missing dependencies with fallback:** Build revision has an `unknown` fallback if Git is unavailable.

## Validation Architecture

`workflow.nyquist_validation` is absent from the workstream config, so this section is included. [VERIFIED: `.planning/workstreams/macos-player/config.json` has no `nyquist_validation` key]

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest (native) + Python `unittest` (evidence contract) |
| Config file | `tests/installed-macos-host/CMakeLists.txt`; build dir `build/macos-player-nes` for the experimental NES route |
| Quick run command | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` |
| Full suite command | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'diagnostics|replay_evidence_contract|product_bundle_boundary'` |

### Phase Requirements to Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DIAG-01 | Start/stop from the Game menu; off by default; footer reflects recording; clean bundle with summary/events/identity/frames | native integration | `ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` | ❌ Wave 0 |
| DIAG-01 | Bundle schema, bounds, frame linkage, digest, summary lines | unit | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` | ❌ Wave 0 |
| DIAG-01 | The product binary contains the controls and approved copy; no test macros | product static | `ctest -R '^product_bundle_boundary$'` after extending `check-product-boundary.py` | ✅ extend existing |
| DIAG-02 | Interrupted run leaves readable sidecar + `INCOMPLETE`; distinguishable from complete | native integration | `ctest -R '^native_diagnostics$'` (interrupt mode) | ❌ Wave 0 |
| PRIV-01 | No content filename/path/ROM sentinel in any bundle file; no credentials/machine identifiers | unit + native | `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py`; sentinel scan in the native runner | ❌ Wave 0 |
| PRIV-01 | No network listener / no screen-capture framework / no ScreenCaptureKit in product | product static | `ctest -R '^product_bundle_boundary$'` linkage and symbol assertions | ✅ extend existing |
| PRIV-01 | No background capture after stop; no events after finalize; timers canceled | native integration | `ctest -R '^native_diagnostics$'` (assert stable file size and no new events after stop) | ❌ Wave 0 |

### Sampling Rate
- **Per task commit:** `python3 -B tests/installed-macos-host/test_diagnostics_evidence.py` plus a compile of the changed target (`cmake --build build/macos-player-nes --target installed_macos_host libfuturo_player host_diagnostics`).
- **Per wave merge:** `./scripts/check-macos-player.sh --tests 'native_diagnostics|product_bundle_boundary|replay_evidence_contract'`.
- **Phase gate:** the full experimental NES canonical suite (`./scripts/check-macos-player.sh --build`, then `ctest --test-dir build/macos-player-nes --no-tests=error --output-on-failure`) green before verification.

### Wave 0 Gaps
- [ ] `src/macos-host/LFHostDiagnostics.h/.m` and CMake target wiring (new source in both targets, `LF_HOST_DIAGNOSTICS=1`).
- [ ] `tests/installed-macos-host/diagnostics_evidence.py` — bundle verifier, redaction scanner, bounds checks.
- [ ] `tests/installed-macos-host/test_diagnostics_evidence.py` — unit tests for verifier and writer contracts.
- [ ] `tests/installed-macos-host/run-native-diagnostics.sh` — supervisor-driven success/limit/write-failure/interrupt journeys.
- [ ] `tests/installed-macos-host/CMakeLists.txt` — `host_diagnostics` target and `native_diagnostics` test.
- [ ] `src/macos-host/LFHostSession.m` production observer + content digest; `LFHostSessionTesting.h` remains the test-only surface.
- [ ] `check-product-boundary.py` — new source in `PRODUCT_SOURCES`; forbidden args/selectors/markers for diagnostics test hooks; required diagnostics methods/copy; forbidden capture/network linkage.
- [ ] `docs/native-macos-host.md` and `scripts/check-macos-player.sh --docs` required-text entries for the new user-facing bundle path, limits, and privacy statement.

## Security Domain

`security_enforcement` is not disabled in the workstream config, so this section is required. The phase handles user files and writes persistent evidence, so privacy is a first-class threat surface even though there is no authentication or network.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | No accounts or identity. |
| V3 Session Management | no | No remote session; the process-local capture state is not a security boundary. |
| V4 Access Control | no | Single local user; file modes enforce same-user access. |
| V5 Input Validation | yes | Fixed event enums/ints, bounded counts, bounded strings; content bytes are read only through the existing bounded `LFContentReader` and never written to diagnostics. |
| V6 Cryptography | yes | `CC_SHA256` from CommonCrypto; never hand-roll a digest. |
| V7 Error/Logging | yes | Fixed-template summary/manifest; no raw `NSError` descriptions in diagnostics; bounded, sanitized event types only. |
| V9 Communication | yes (negative) | No network framework, no socket, no listener, no upload. Assert by linkage and symbols. |

### Known Threat Patterns for the macOS host / local evidence

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Symlink/path traversal in the bundle directory | Tampering | `mkdir` with collision retry, `lstat` owner/mode checks, `O_NOFOLLOW` on every open, reject non-regular files. |
| Partial/torn evidence on abnormal exit | Tampering / Repudiation | Single `write` per JSONL line; `INCOMPLETE` marker; manifest status written last; verifier rejects malformed lines/fields. |
| Information disclosure via content name/path | Information Disclosure | Only a SHA-256 digest and byte count leave the session; verifier scans for the test filename/path sentinel and absolute-path/home regexes. |
| Information disclosure via logs/error text | Information Disclosure | No raw log text is captured; fixed templates only; alerts name only the app-owned folder. |
| Resource exhaustion (disk/memory/CPU) | Denial of Service | 15 s duration, 2,048 events, 3 frame pairs, 1024 px, 2 MiB/PNG, 512 KiB events, 16 MiB total; write failure or cap breach stops capture. |
| Local file permission exposure | Information Disclosure | Bundle directory `0700`, every file `0600`, private parent validation. |
| Accidental network exposure | Information Disclosure / Elevation | No `Network`/`CFNetwork`/`Foundation` URL-session write path; no socket/listener symbols; product-boundary assertion. |
| Unrequested screen capture / TCC prompt | Privacy | No ScreenCaptureKit, `CGDisplayStream`, or `AVCaptureScreenInput` linkage or symbols; app-owned `LFHostView` rendering only. |

## Sources

### Primary (HIGH confidence)
- `src/macos-host/LFHostApplication.m` — menu construction (2965-3049), footer (2523-2547, 2606-2673), validation (3704-3756), replay writer (1775-1881), observer instrumentation (5928-6183), app-frame capture (3095-3186, 813-919), drain/terminate (2224-2285, 7245-7282), product entry (8717-8743). Read this session.
- `src/macos-host/LFHostSession.m` — observe macro (20-29), input publication (752-773), replay enable (795-805), content read limits and open path (1596-1620, 1785-1864). Read this session.
- `src/macos-host/LFHost.h` — private host session contract (66-102).
- `src/macos-host/CMakeLists.txt` — production source list (31-39), product target/definitions (300-330).
- `tests/installed-macos-host/CMakeLists.txt` — installed host test definitions (212-251), product target (269-311), test registration (623-687, 927-1048).
- `tests/installed-macos-host/replay_evidence.py` — constants (19-38), event validation (67-72, 188-327), report validation (992-1051), failure bundle/redaction (1380-1587), context writer (1207-1254).
- `tests/installed-macos-host/check-product-boundary.py` — test/forbidden definitions (26-139), product disassembly checks (166-245), compile-record checks (402-417).
- `scripts/check-macos-player.sh` — replay route (557-809), test route (1125-1133).
- `docs/native-macos-host.md` — replay format, bounds, privacy, no-upload statement (180-253).

### Secondary (MEDIUM confidence)
- Apple `NSWorkspace.activateFileViewerSelecting(_:)` documentation — selector and no-return behavior. https://developer.apple.com/documentation/appkit/nsworkspace/activatefileviewerselecting(_:)
- `.planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-CONTEXT.md` and `15-UI-SPEC.md` — locked decisions and approved copy/geometry contract.

### Tertiary (LOW confidence)
- None used for repository claims. No external library or package research was required; no new dependency is proposed.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — no new dependency; the SDK and in-repo toolchain are verified.
- Architecture: MEDIUM — the existing seams are verified, but the production observer seam, writer component, and test hooks are a design that must be implemented and proven.
- Pitfalls: HIGH for compile/define and boundary-control pitfalls (verified in code); MEDIUM for write-durability and reveal-failure detection (need the interrupted test and an API-limited detection strategy).

**Research date:** 2026-12-09
**Valid until:** 2027-01-08 (30 days; stable repository seams, but re-check line numbers after any `LFHostApplication.m` change).
