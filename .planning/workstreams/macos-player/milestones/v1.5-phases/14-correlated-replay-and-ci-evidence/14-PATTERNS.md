# Phase 14: Correlated Replay and CI Evidence - Pattern Map

**Mapped:** 2026-12-08
**Files analyzed:** 8 likely modified files
**Analogs found:** 8 / 8

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `tests/installed-macos-host/LFHostSessionTesting.h` | test | event-driven | Same header's observer contract | exact |
| `src/macos-host/LFHostSession.m` | service | event-driven | `LFHostSession` observer emission and frame publication | exact |
| `src/macos-host/LFHostApplication.m` | controller | event-driven | Existing NES replay observer and production-view capture | exact |
| `tests/installed-macos-host/replay_evidence.py` | utility | file-I/O | Existing versioned replay schema, validation, and atomic report writer | exact |
| `tests/installed-macos-host/test_replay_evidence.py` | test | file-I/O | Existing replay contract unit and integration tests | exact |
| `tests/installed-macos-host/test_replay_app_context.py` | test | request-response | Existing bounded app-context probe | exact |
| `scripts/check-macos-player.sh` | utility | file-I/O | Existing canonical `--replay` flow | exact |
| `.github/workflows/native.yml` | config | event-driven | Current native macOS job ordering | role-match; no current failure-artifact step |

All named source and workflow analogs were confirmed tracked with `git ls-files -- <path>`. No project-local `.codex/skills/` or `.agents/skills/` directory exists.

## Pattern Assignments

### `tests/installed-macos-host/LFHostSessionTesting.h` (test seam, event-driven)

**Analog:** The existing test-only event enum and observer callback in this header.

**Guard and event contract** (lines 5-7, 28-50):

```objc
#if !defined(LF_HOST_SESSION_TESTING)
#error "LFHostSessionTesting.h is available only to host test targets"
#endif

typedef NS_ENUM(NSUInteger, LFHostSessionEvent) {
  LFHostSessionEventAdvanceStarted = 1,
  LFHostSessionEventAdvanceFinished = 2,
  LFHostSessionEventInputSampled = 10,
  LFHostSessionEventCoreAdvanceStarted = 11,
  LFHostSessionEventFrameInvalidationScheduled = 13,
};

typedef void (^LFHostSessionObserver)(LFHostSessionEvent event,
                                      LFHostFrame *_Nullable frame,
                                      NSData *_Nullable audioSamples,
                                      NSUInteger audioCapacitySamples,
                                      uint32_t inputButtons);
```

Keep timestamp/correlation fields in this test-only contract and preserve the compile-time guard. Do not expose replay instrumentation through production headers or the public SDK/ABI.

### `src/macos-host/LFHostSession.m` (service, event-driven)

**Analog:** `advanceOneWithResult:` and `publishFrame:`.

**Test-only observer guard** (lines 20-29):

```objc
#if defined(LF_HOST_SESSION_TESTING)
#define LF_HOST_SESSION_OBSERVE(owner, ...) \
  do { \
    if ((owner)->_observer != nil) { \
      (owner)->_observer(__VA_ARGS__); \
    } \
  } while (0)
#else
#define LF_HOST_SESSION_OBSERVE(owner, ...) ((void)0)
#endif
```

**Source event order** (lines 807-848, 986-1013, 1079-1109):

```objc
LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceStarted, nil, nil,
                        _audioCapacity, 0U);
...
LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventInputSampled, nil, nil,
                        _audioCapacity, latestButtons);
const lf_status inputStatus = lf_set_input(_instance, &input);
if (inputStatus == LF_OK) {
  LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventCoreAdvanceStarted, nil,
                          nil, _audioCapacity, latestButtons);
  advanceStatus = lf_advance(_instance, &request, &result);
}
...
if (_audioOutput != nil && result.audio_produced_samples > 0U) {
  const BOOL scheduled = isNES
      ? [_audioOutput scheduleNESFrameSamples:_audio count:result.audio_produced_samples]
      : [_audioOutput scheduleSamples:_audio count:result.audio_produced_samples];
  if (!scheduled) return LFHostAdvanceRejected;
}
LFHostFrame *frame = [[LFHostFrame alloc]
    initWithGeneration:_generation
              sequence:++_sequence
   audioProducedSamples:result.audio_produced_samples
             rawIndices:raw
        displaySurface:displaySurface];
...
LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventFrameInvalidationScheduled,
                        frame, nil, 0U, 0U);
```

Timestamp at each source event, especially at the actual audio scheduling call. Reuse the frame `generation` and `sequence` identity; do not infer guest progress from invalidation or render callback counts. Observer events already preserve the separation between input sampling, core advance, output, and potentially coalesced invalidation.

### `src/macos-host/LFHostApplication.m` (controller, event-driven)

**Analog:** Existing replay stage validation and `LFHostView` production-layer capture.

**Replay ordering and sequence checks** (lines 5325-5414):

```objc
case LFHostSessionEventAdvanceStarted:
  ordinal = ++observedSelf->_testNESReplayAdvanceOrdinal;
  ...
  observedSelf->_testNESReplayEventStage = 1U;
  [replaySession setInputButtons:expectedButtons];
  break;
case LFHostSessionEventInputSampled:
  if (observedSelf->_testNESReplayEventStage != 1U ||
      inputButtons != observedSelf->_testNESReplayExpectedButtons) {
    observedSelf->_testNESReplayFailed = YES;
  }
  observedSelf->_testNESReplayEventStage = 2U;
  break;
case LFHostSessionEventCoreAdvanceStarted:
  ...
  observedSelf->_testNESReplayEventStage = 3U;
  break;
case LFHostSessionEventAdvanceFinished:
  if (observedSelf->_testNESReplayEventStage != 3U || frame == nil ||
      frame.sequence != ordinal || frame.generation == 0U) {
    observedSelf->_testNESReplayFailed = YES;
  }
```

**App-owned in-memory capture** (lines 559-629):

```objc
- (BOOL)captureProductionViewForFrame:(LFHostFrame *)frame
                               result:(LFProductionViewCapture *)capture {
  if (![NSThread isMainThread] || frame == nil || capture == NULL ||
      self.window == nil || !self.window.isVisible || self.hidden ||
      _frame != frame || frame.generation == 0U || frame.sequence == 0U ||
      _lastPresentedGeneration != frame.generation ||
      _lastPresentedSequence != frame.sequence) {
    return NO;
  }
  ...
  if (pixelWidth > SIZE_MAX / 4U ||
      pixelHeight > SIZE_MAX / (pixelWidth * 4U)) return NO;
  const size_t bytesPerRow = pixelWidth * 4U;
  const size_t byteCount = bytesPerRow * pixelHeight;
  if (byteCount > 64U * 1024U * 1024U) return NO;
  NSMutableData *pixels = [NSMutableData dataWithLength:byteCount];
  ...
  [self.layer renderInContext:context];
```

Add app-render and render-completion events at the app-owned seam and keep its frame identity tied to the presented guest frame. Reuse the dimension/byte overflow checks. This captures LibFuturo's layer only; it does not establish compositor or physical-display timing.

### `tests/installed-macos-host/replay_evidence.py` (utility, file-I/O)

**Analog:** The existing versioned scenario/report contract and private report writer.

**Imports and report identity** (lines 6-15, 18-32): the helper uses only Python's standard library (`argparse`, `hashlib`, `json`, `os`, `stat`, `tempfile`, `pathlib`, and typing). Keep evidence encoding and validation dependency-free.

**Schema, limits, and canonical identity** (lines 18-32, 81-100, 477-525):

```python
SCHEMA_VERSION = 1
MAX_REPORT_BYTES = 64 * 1024
MAX_CONTEXT_BYTES = 16 * 1024
MAX_SCENARIO_BYTES = 16 * 1024
MAX_SCENARIO_STEPS = 16
MAX_SCENARIO_ADVANCE = 120

def canonical_json_bytes(value: Any) -> bytes:
    return json.dumps(
        value, sort_keys=True, separators=(",", ":"), ensure_ascii=False
    ).encode("utf-8")

def scenario_sha256(definition: dict[str, Any]) -> str:
    return hashlib.sha256(canonical_json_bytes(definition)).hexdigest()
```

**Fail-closed output and report publication** (lines 503-525, 577-618):

```python
expected_outcome = "pass" if consumer_ok and app_ok and report["failure_stage"] is None else "fail"
if report["outcome"] != expected_outcome:
    raise ValueError("report-outcome")
...
validate_report(report)
destination = Path(path)
parent_info = os.lstat(parent)
if not stat.S_ISDIR(parent_info.st_mode) or parent_info.st_uid != os.getuid() \
        or parent_info.st_mode & 0o077:
    raise ValueError("report-parent-not-private")
if destination.exists() or destination.is_symlink():
    raise FileExistsError("report-destination-exists")
payload = canonical_json_bytes(report) + b"\n"
if len(payload) > MAX_REPORT_BYTES:
    raise ValueError("report-too-large")
```

The `verify` CLI catches expected parse, I/O, and schema failures, prints only a sanitized stage, and returns nonzero (lines 834-849); preserve that behavior for new frame/evidence validation. Extend this report contract and reader/writer for monotonic event sequence, event/frame cross-references, exact artifact allowlists, image digest, and aggregate/per-frame caps. Keep schema versioning and reject missing or contradictory required evidence. Keep saved image files within the same validated, task-owned evidence bundle.

### `tests/installed-macos-host/test_replay_evidence.py` (test, file-I/O)

**Analog:** `ReplayEvidenceContractTests` and `run_integration()`.

**Contract and boundary controls** (lines 203-215, 562-606):

```python
class ReplayEvidenceContractTests(unittest.TestCase):
    def test_default_report_passes_with_both_distinct_boundaries(self):
        report = make_report()
        self.assertEqual("pass", report["outcome"])
        self.assertIsNone(report["failure_stage"])
        replay_evidence.validate_report(report, expect_app_checkpoints=3)

    def test_writer_publishes_a_private_verifiable_report_once(self):
        report = make_report()
        with TemporaryDirectory() as directory:
            destination = Path(directory) / "replay.json"
            replay_evidence.write_replay_report(destination, report)
            self.assertEqual(0o600, destination.stat().st_mode & 0o777)
            loaded = replay_evidence.verify_report(destination, 3)
            self.assertEqual("pass", loaded["outcome"])
```

Add pure tests for timestamp monotonicity/order, guest-versus-host sequence identity, event links, valid image metadata/digests, boundary and over-limit cases, missing events/frames, and unexpected files. Follow the existing malformed-input controls and temporary-directory pattern. The integration already exercises two fresh-ID passing runs and a wrong-checkpoint failure; extend that canonical route for failure bundle contents instead of starting a second replay command.

### `tests/installed-macos-host/test_replay_app_context.py` (test, request-response)

**Analog:** Its bounded validation subprocess and temporary context fixture (lines 15-47, 50-85):

```python
def _probe(executable: str, path: Path, valid: bool) -> None:
    result = subprocess.run(
        [executable, "--test-validate-nes-replay-context", str(path)],
        capture_output=True,
        text=True,
        timeout=5,
        check=False,
    )
    expected_code = 0 if valid else 1
    ...

with TemporaryDirectory(prefix="libfuturo-replay-app-context-") as directory:
    path = Path(directory) / "context.json"
    _write_context(path, deepcopy(scenario))
    _probe(executable, path, valid=True)
```

The imports are standard-library (`subprocess`, `TemporaryDirectory`, `Path`) plus the adjacent `replay_evidence` module (lines 4-12). Extend this probe only for app-side context/capture metadata validation; use a fresh temporary directory, bounded subprocess timeout, and explicit pass/refusal checks. Keep image/event report validation in the pure Python contract suite where it does not need to launch the app.

### `scripts/check-macos-player.sh` (utility, file-I/O)

**Analog:** `run_replay()` (lines 552-763).

**Single replay path, independent boundaries, owned cleanup** (lines 569-571, 654-668, 744-760):

```bash
replay_scratch=$(mktemp -d "$NES_HOST_BUILD/replay-evidence.XXXXXX") ||
  fail "could not create private replay scratch under the ignored build directory"
chmod 700 "$replay_scratch"
...
"$ROOT_DIR/scripts/check-nesturbator-package.sh" --verify \
  --replay-context "$consumer_context" --evidence "$consumer_evidence" \
  > "$consumer_log" 2>&1 || consumer_status=$?
if [[ "$consumer_status" -eq 0 ]]; then
  ... ctest ... -R '^native_nes_playback$' ... || app_status=$?
else
  app_skipped=1
fi
...
if [[ "$report_status" -eq 0 && "$consumer_status" -eq 0 && "$app_status" -eq 0 ]]; then
  rm -rf -- "$replay_scratch"
else
  printf 'replay_diagnostics: preserved=%s\n' "$replay_scratch" >&2
  [[ "$report_status" -eq 0 ]] || return "$report_status"
  return 1
fi
```

Keep this command as the local/CI entry point, preserve consumer-before-app gating, and retain test-owned process cleanup. Add a dedicated compact allowlisted failure directory: the current scratch also contains scenario/context/fixture/log intermediates, so do not upload the entire scratch directory. Continue to delete run scratch after success and keep the command failed after evidence collection.

### `.github/workflows/native.yml` (config, event-driven)

**Analog:** The tracked native macOS job (lines 15-53).

**Cheap checks before native qualification** (lines 23-47):

```yaml
      - name: Preflight PAL checks
        run: |
          bash -n scripts/check-macos-player-pal.sh scripts/check-macos-player.sh
          ./scripts/check-macos-player-pal.sh --docs
          ./scripts/check-macos-player.sh --docs
      - name: Run canonical checks
        run: ./scripts/check.sh
      - name: Build and verify the macOS player package
        run: |
          ./scripts/check-macos-player.sh --build
          ./scripts/check-macos-player.sh --package --skip-launch
```

Insert one bounded Phase 14 replay after required build/preflight steps and invoke `scripts/check-macos-player.sh --replay`; do not reimplement replay in YAML. Upload only the validated diagnostic allowlist, only on failure, with short retention; upload success must not mask the replay failure. Existing checkout and job setup provide placement/order guidance, but this workflow currently has no replay or failure-only diagnostic artifact step.

## Shared Patterns

### Identity and access boundary

There is no application authentication or authorization path in this local test replay. Correlate evidence with its validated scenario digest, generated consumer/app run IDs, package/profile identity, and `LF_HOST_SESSION_TESTING` compile guard; do not add an account or network identity layer.

### Test-only host instrumentation

**Sources:** `tests/installed-macos-host/LFHostSessionTesting.h:5-7,28-50`; `src/macos-host/LFHostSession.m:20-29,807-848,986-1013,1094-1108`.

Keep new observer fields and emissions under `LF_HOST_SESSION_TESTING`. Capture timestamps where the source event occurs; correlate guest advance/frame identity separately from invalidation/render callback identity. The current `LFHostFrame.sequence` already ties core output to a guest advance.

### Bounded, validated evidence

**Sources:** `tests/installed-macos-host/replay_evidence.py:18-32,477-525,577-618,764-793`; `scripts/check-macos-player.sh:569-602,744-760`.

Reuse exact schemas, duplicate-key refusal, integer/digest validation, private output locations, and task-owned scratch. Before writing or uploading artifacts, verify file names, sizes, image dimensions, digests, and total bundle cap. Success scratch is removed; failure evidence is deliberately preserved.

### Independent correctness boundaries

**Sources:** `scripts/check-macos-player.sh:654-668,728-742`; `tests/installed-macos-host/replay_evidence.py:505-512`.

The relocated public consumer remains the independent fixture oracle and runs before the installed app. Keep separate run IDs and boundary outcomes; selected frames aid triage and cannot change a failed fixture assertion into a pass.

### Existing test registrations

**Source:** `tests/installed-macos-host/CMakeLists.txt:689-694,955-970`.

`replay_evidence_contract`, `native_nes_replay_context_validation`, and `native_nes_playback` are already registered. Extending their current Python modules does not require a parallel test command or new CTest registration. If planning adds a new executable/test, copy the existing `add_test` plus bounded `TIMEOUT` pattern at lines 689-694 and 955-970.

## No Analog Found

| Capability | Role | Data Flow | Gap |
|---|---|---|---|
| Correlated monotonic event timeline with distinct guest and host callback identities | utility / transform | event-driven | The session observer has event types and frame identity, and replay checks order, but current evidence has no timestamped event stream or cross-callback identity schema. Extend the existing report contract. |
| Persistent selected core/app frame encoding with metadata and digest | utility / file-I/O | file-I/O | Core RGBA and app-render RGBA are available in memory; no tracked code currently serializes a selected image/frame bundle. Set format and caps during planning; no new codec dependency is indicated. |
| Failure-only macOS CI artifact upload for replay evidence | config | event-driven | The tracked `native.yml` has no replay upload step or allowlisted artifact directory. Define that directory in the canonical script and upload it from the same run. |

## Metadata

**Analog search scope:** `src/macos-host/`, `tests/installed-macos-host/`, `scripts/`, `.github/workflows/`
**Tracked source analogs checked:** 9
**Pattern extraction date:** 2026-12-08
