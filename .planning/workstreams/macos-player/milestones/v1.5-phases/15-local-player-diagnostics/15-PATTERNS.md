# Phase 15: Local Player Diagnostics - Pattern Map

**Mapped:** 2026-12-09
**Files analyzed:** 13 (5 new, 8 modified)
**Analogs found:** 13 / 13 (all existing seams are git-tracked)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `src/macos-host/LFHostDiagnostics.h` (new) | model / header | event-driven + file-I/O | `src/macos-host/LFHost.h` | role-match |
| `src/macos-host/LFHostDiagnostics.m` (new) | service / writer | file-I/O, event-driven | `src/macos-host/LFHostApplication.m` replay writer (lines 298-397, 1775-1881) | exact (same mechanics, extracted to a component) |
| `src/macos-host/LFHostApplication.m` (modify) | controller / app delegate | request-response + file-I/O | itself (existing menu/footer/replay/capture/terminate sections) | exact |
| `src/macos-host/LFHostSession.m` (modify) | service / model | event-driven | itself (observe macro + content open) | exact |
| `src/macos-host/LFHost.h` (modify) | model / header | event-driven | itself (private host contract) | exact |
| `src/macos-host/CMakeLists.txt` (modify) | config | build | itself (source list + product definitions) | exact |
| `tests/installed-macos-host/diagnostics_evidence.py` (new) | utility / verifier | file-I/O, transform | `tests/installed-macos-host/replay_evidence.py` | exact |
| `tests/installed-macos-host/test_diagnostics_evidence.py` (new) | test | CRUD / validation | `tests/installed-macos-host/test_replay_evidence.py` | exact |
| `tests/installed-macos-host/run-native-diagnostics.sh` (new) | test harness | file-I/O, process supervision | `tests/installed-macos-host/run-native-smoke.sh` + `run-native-dmg-save-restart.sh` | role-match |
| `tests/installed-macos-host/CMakeLists.txt` (modify) | config | build/test registration | itself (`host_tracer`, `native_window_smoke`, `replay_evidence_contract`) | exact |
| `tests/installed-macos-host/check-product-boundary.py` (modify) | utility / static verifier | transform | itself | exact |
| `scripts/check-macos-player.sh` (modify) | config / CLI | request-response | itself (`check_docs`, `--tests`, `--replay`) | exact |
| `docs/native-macos-host.md` (modify) | config / docs | n/a | itself (replay/bounds/privacy sections) | exact |

No new dependency, framework, or service is involved. Every analog below is confirmed present in `git ls-files`.

## Pattern Assignments

### `src/macos-host/LFHostDiagnostics.h` (model, event-driven + file-I/O)

**Analog:** `src/macos-host/LFHost.h`

**Imports / header guard pattern** (lines 1-14):
```objc
/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOST_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOST_H

#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import "LFDisplayAdapter.h"

#include <stddef.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN
```

**Private-contract documentation style** (lines 66-102):
```objc
/* Private installed-host contract. Frames are immutable owned snapshots.
   frame handlers and completions run on the configured callback queue. */
@interface LFHostSession : NSObject
@property(nonatomic, copy) LFHostFrameHandler frameHandler;
...
@end
```
Follow this: `LFHostDiagnostics` is a private installed-host contract with an `NS_ASSUME_NONNULL_BEGIN/END` block, `@interface` only, and no public API claim. Declare the diagnostics event/stop-reason enums and the stop/append/finalize/abandon methods here (skeleton in RESEARCH "Pattern 1").

**Shared observer event declarations:** add the diagnostics observer typedef and the production event enum here (or a sibling header) so both `LFHostApplication.m` and `LFHostSession.m` can see them without importing the test-only `LFHostSessionTesting.h`.

---

### `src/macos-host/LFHostDiagnostics.m` (service/writer, file-I/O + event-driven)

**Analog:** `src/macos-host/LFHostApplication.m` (Phase 14 replay writer; currently inside the test-only `#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)` block starting near line 135).

**Private atomic file writer — copy this semantics** (lines 358-397):
```objc
static BOOL lf_nes_replay_write_private_file(NSString *directory,
                                             NSString *name,
                                             NSData *data) {
  if (directory.length == 0U || name.length == 0U || data == nil ||
      data.length == 0U || data.length > 512U * 1024U ||
      [name containsString:@"/"] || [name containsString:@"\\"]) {
    return NO;
  }
  NSString *path = [directory stringByAppendingPathComponent:name];
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                        0600);
  if (descriptor < 0) {
    return NO;
  }
  ...
  if (written && fsync(descriptor) != 0) { written = NO; }
  if (close(descriptor) != 0) { written = NO; }
  if (!written) { (void)unlink(path.fileSystemRepresentation); }
  return written;
}
```
Keep the 512 KiB per-file cap and the `O_EXCL | O_NOFOLLOW | 0600` invariants. The bundle directory must be created with `mkdir(2)` and `EEXIST` retry (`-2`, `-3`) plus an `lstat` owner/`0700` check (RESEARCH "Alternatives Considered"; do not use `NSFileManager`).

**Frame write + record pattern** (lines 298-355):
```objc
static NSDictionary *lf_nes_replay_write_frame(
    NSString *directory, NSString *boundary, NSUInteger checkpointIndex,
    NSData *rgba, size_t width, size_t height, uint64_t monotonicNS,
    NSUInteger guestAdvanceID, NSNumber *hostCallbackID) {
  NSData *png = lf_nes_replay_png_data(rgba, width, height);
  if (png == nil || monotonicNS == 0U || checkpointIndex == 0U ||
      checkpointIndex > 3U) { return nil; }
  ...
  return @{ @"artifact_id" : ..., @"file" : fileName, @"boundary" : boundary,
            @"monotonic_ns" : @(monotonicNS), @"guest_advance_id" : @(guestAdvanceID),
            @"guest_frame_sequence" : @(guestAdvanceID),
            @"host_callback_id" : ...,
            @"width" : @(width), @"height" : @(height),
            @"pixel_format" : @"rgba8", @"byte_length" : @(png.length),
            @"sha256" : lf_nes_replay_sha256(png) };
}
```
Reuse the exact frame-record keys so `diagnostics_evidence.py` can share the Phase 14 shape.

**PNG encoder** (lines 183-296): reuse `lf_nes_replay_png_data` behavior (CGImageDestination, metadata-chunk strip, ImageIO reopen, 1024 px and 2 MiB caps). Move or re-home it under `LF_HOST_DIAGNOSTICS` rather than the replay-only macro.

**SHA-256 helper** (lines 145-156):
```objc
static NSString *lf_nes_replay_sha256(NSData *bytes) {
  unsigned char digest[CC_SHA256_DIGEST_LENGTH] = {0};
  if (bytes == nil ||
      CC_SHA256(bytes.bytes, (CC_LONG)bytes.length, digest) == NULL) {
    return nil;
  }
  ...
  return [hex copy];
}
```
This helper is currently test-only. Promote it (or duplicate it in `LFHostDiagnostics.m`) so both the production observer and the replay path can use it. Requires `#import <CommonCrypto/CommonDigest.h>` (already at `LFHostApplication.m:21`).

**Bounded finalize document pattern** (lines 1864-1879):
```objc
NSDictionary *eventPayload = @{
  @"schema_version" : @1,
  @"events" : events,
  @"frames" : frames,
  @"capture_status" : captureStatus,
};
NSData *eventJSON = [NSJSONSerialization
    dataWithJSONObject:eventPayload options:NSJSONWritingSortedKeys error:nil];
if (eventJSON == nil || eventJSON.length > 512U * 1024U ||
    !lf_nes_replay_write_private_file(directory, @"replay-events.json", eventJSON)) {
  return NO;
}
```
For diagnostics, use `events.json` with `schema_version`, `events`, `frames`, `capture_status`, and add `manifest.json` with a diagnostics schema version. Do **not** call the schema-2 `validate_report` path.

**Bound constants to reuse** (`tests/installed-macos-host/replay_evidence.py:26-38`):
```python
MAX_REPORT_BYTES = 512 * 1024
MAX_REPLAY_DURATION_SECONDS = 15
MAX_EVENT_COUNT = 2048
MAX_FRAME_PAIRS = 3
MAX_IMAGE_DIMENSION = 1024
MAX_IMAGE_BYTES = 2 * 1024 * 1024
MAX_EVIDENCE_BYTES = 16 * 1024 * 1024
```
Mirror these as local Objective-C constants (the duration cap is the 15 s `durationLimitNS = UINT64_C(15000000000)` already used at `LFHostApplication.m:1800`).

---

### `src/macos-host/LFHostApplication.m` (controller/app delegate, request-response + file-I/O)

**Analog:** itself. Copy the existing chrome wiring and add the diagnostics seam beside it.

**Game-menu insertion** — append after `Pause`, preceded by a separator (lines 3004-3033):
```objc
NSMenuItem *pauseItem = [[NSMenuItem alloc]
    initWithTitle:@"Pause"
           action:@selector(toggleGamePause:)
    keyEquivalent:@""];
pauseItem.target = self;
_pauseMenuItem = pauseItem;
[_gameMenu addItem:pauseItem];
gameItem.submenu = _gameMenu;
```
Add `_gameMenu addItem:[NSMenuItem separatorItem]` then a `Start Diagnostics` item with `action:@selector(toggleDiagnostics:)`, `keyEquivalent:@""` (no shortcut), target `self`, stored in a new `_diagnosticsMenuItem`. Keep the PAL/`#if` structure intact.

**Menu validation** (lines 3742-3756):
```objc
- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
  if (menuItem.action == @selector(openContent:)) { return [self canOpenContent]; }
  if (menuItem.action == @selector(resetGame:)) { return [self canResetGame]; }
  if (menuItem.action == @selector(selectGame:)) { return [self canSelectGame]; }
  if (menuItem.action == @selector(toggleGamePause:)) { return [self canPauseGame]; }
  return YES;
}
```
Add a `toggleDiagnostics:` branch that retitles (`Start Diagnostics` / `Stop Diagnostics`) and returns the matching readiness predicate. Reuse `canOperateGame` (line ~3720-3741).

**Footer text builder** (lines 2523-2547): add a `recording:` parameter to the existing `audioFooterTextForMutedState:` and append `   ● Diagnostics: Recording` using the existing three-space separator. Keep the profile legends unchanged.

**Footer width reservation** (lines 2606-2617):
```objc
- (CGFloat)maximumAudioFooterWidth {
  if (_statusLabel == nil) { return 0.0; }
  NSString *savedText = _statusLabel.stringValue;
  _statusLabel.stringValue = [self audioFooterTextForMutedState:NO];
  const CGFloat onWidth = ceil(_statusLabel.fittingSize.width);
  _statusLabel.stringValue = [self audioFooterTextForMutedState:YES];
  const CGFloat mutedWidth = ceil(_statusLabel.fittingSize.width);
  _statusLabel.stringValue = savedText;
  return MAX(onWidth, mutedWidth);
}
```
Measure the maximum across muted on/off **and** recording on/off at window creation before `contentMinSize` is set.

**Footer update precedence** (lines 2652-2673): `_batterySaveWarningText` currently replaces the whole label. Compose the diagnostics segment with the warning text (or explicitly keep the menu title as the indicator) so `● Diagnostics: Recording` survives the 8 s warning. Set `stringValue`, `accessibilityLabel`, and `accessibilityValue` exactly as the existing code does.

**Accessibility announcement** (lines 3612-3620):
```objc
NSAccessibilityPostNotificationWithUserInfo(
    NSApp, NSAccessibilityAnnouncementRequestedNotification,
    @{NSAccessibilityAnnouncementKey : announcement,
      NSAccessibilityPriorityKey : @(priority)});
```
Use `postAccessibilityAnnouncement:priority:` with medium priority for start/stop; high only for failure alerts. Post `NSAccessibilityValueChangedNotification` on `_statusLabel` when state changes (mirror lines 2718-2725).

**Production app-frame capture** — the existing method is test-gated (lines 813-919). Compile an unconditional (or `LF_HOST_DIAGNOSTICS`-guarded) equivalent that keeps the same preconditions (`_frame == frame`, `_lastPresentedGeneration/Sequence`, visible window, valid layer, 1024 px logical cap, 64 MiB byte cap) and returns RGBA. Call it from the `presentationHandler` (lines 3095-3102) only when diagnostics is active.

**Session construction** (lines 6395-6408): the production branch currently calls the audio-only initializer. Add `setDiagnosticsObserver:` to `LFHostSession` (production-visible) and call it after construction in both branches, before open.

**Open-new-content finalize hook** (lines 5137-5164 and 6659-6681): before `previousSession stopWithCompletion:`, if diagnostics is active, finalize and reveal the current bundle, then proceed. This prevents two `content-opened` records in one bundle.

**Quit finalize hook** (lines 7245-7281, `requestDrainWithCompletion:` 2224-2284): finalize diagnostics synchronously before `[sender replyToApplicationShouldTerminate:YES]` (or at the top of the drain completion), so a normal quit never leaves `INCOMPLETE`.

**Test-route argument parsing** (lines 7963-8183): add `--test-diagnostics` (+ optional mode/value) branches following the existing `strcmp(argv[index], "--test-…")` style and the duplicate/conflict guards. Update the usage string at line 8591. Store the mode in a new test property consumed only under `LF_MACOS_HOST_TESTING`.

**Test-mode toggles for diagnostics journeys:** expose menu validation, footer text, finalize/reveal outcome, and an injected reveal recorder via test-gated properties whose names match the existing `test…` convention (the boundary checker forbids them in the product, which is the point).

---

### `src/macos-host/LFHostSession.m` (service/model, event-driven)

**Analog:** itself.

**Observer macro — extend the gate, keep one call site** (lines 20-29):
```objc
#if defined(LF_HOST_SESSION_TESTING)
#define LF_HOST_SESSION_OBSERVE(owner, ...)                                 \
  do {                                                                      \
    if ((owner)->_observer != nil) {                                        \
      (owner)->_observer(__VA_ARGS__);                                      \
    }                                                                       \
  } while (0)
#else
#define LF_HOST_SESSION_OBSERVE(owner, ...) ((void)0)
#endif
```
Change the gate to `defined(LF_HOST_SESSION_TESTING) || defined(LF_HOST_DIAGNOSTICS)` and call both `_observer` (test replay) and `_diagnosticsObserver` (production). Add a `_diagnosticsObserver` block ivar and a pre-open `setDiagnosticsObserver:` setter under the same gate. Ordinary playback leaves it `nil`/inactive, so nothing is recorded.

**Event emission sites already exist** — reuse them verbatim:
- `LFHostSessionEventInputReceived` (lines 766-770)
- `LFHostSessionEventAdvanceStarted` (line 836)
- `LFHostSessionEventInputSampled` (line 860)
- `LFHostSessionEventCoreAdvanceStarted` (lines 865-866)
- `LFHostSessionEventAdvanceFinished` + frame/audio (lines 1045-1052)
- `LFHostSessionEventInstanceCreated` / `LoadStarted` (lines 1842-1843, 1874-1875)

Keep the observer event enum in a production-visible header (not `LFHostSessionTesting.h`) or add a parallel diagnostics event type.

**Content digest from already-read bytes** (lines 1596-1620 detect-profile read, 1784-1795 explicit-profile read):
```objc
contentBytes = [self->_contentReader
    readAtPath:path
  maximumBytes:self->_profile.max_content_bytes
         error:&readerError];
```
After the bytes are bounded and before release, compute SHA-256 **only when diagnostics is active**, and publish one `content-opened` record with `content_kind: "user-selected"`, `byte_length`, and `digest`. Never pass `path` or `path.lastPathComponent` to the observer.

---

### `src/macos-host/LFHost.h` (model/header, event-driven)

**Analog:** itself (lines 66-102). Add a production diagnostics observer typedef, event enum, and `setDiagnosticsObserver:` declaration to the `LFHostSession` private-contract interface. Keep `LFHostSessionTesting.h` unchanged so the test-only construction surface (manual timer, mutations) stays out of the product.

---

### `src/macos-host/CMakeLists.txt` (config, build)

**Analog:** itself.

**Production source list** (lines 31-39):
```cmake
set(LF_MACOS_HOST_PRODUCTION_SOURCES
  "${LF_MACOS_HOST_APPLICATION_SOURCE}"
  "${LF_MACOS_HOST_SESSION_SOURCE}"
  ...
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
```
Add `set(LF_MACOS_HOST_DIAGNOSTICS_SOURCE "${CMAKE_CURRENT_LIST_DIR}/LFHostDiagnostics.m")` and include it in `LF_MACOS_HOST_PRODUCTION_SOURCES`.

**Product target definitions** (lines 323-330):
```cmake
target_compile_definitions(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
  ${LF_HOST_PROFILE_DEFINITION}
  LF_MACOS_HOST_PRODUCT_ENTRY=1)
```
Add `LF_HOST_DIAGNOSTICS=1` here (and to the installed test target in `tests/…/CMakeLists.txt`). Add a `LF_HOST_BUILD_REVISION` definition computed with the root `execute_process(git rev-parse HEAD)` pattern (`CMakeLists.txt:45-60`, fallback `"unversioned"` → format as `unknown` in the summary).

---

### `tests/installed-macos-host/diagnostics_evidence.py` (utility/verifier, file-I/O + transform)

**Analog:** `tests/installed-macos-host/replay_evidence.py`

**Module header + constants** (lines 1-38):
```python
#!/usr/bin/env python3
"""Build and verify bounded, local NES replay evidence."""

from __future__ import annotations

import argparse, hashlib, json, os, re, stat, sys, tempfile, zlib
from pathlib import Path
from typing import Any

SCHEMA_VERSION = 1
...
MAX_REPLAY_DURATION_SECONDS = 15
MAX_EVENT_COUNT = 2048
MAX_FRAME_PAIRS = 3
MAX_IMAGE_DIMENSION = 1024
MAX_IMAGE_BYTES = 2 * 1024 * 1024
MAX_EVIDENCE_BYTES = 16 * 1024 * 1024
```
Reuse the same constants and add diagnostics-specific ones (`MANIFEST_SCHEMA_VERSION`, summary line allowlist).

**Redaction regexes** (lines 39-62) — reuse/adapt, do not reinvent:
```python
_DIAGNOSTIC_LOG_PREFIX = re.compile(...)
_DIAGNOSTIC_SENSITIVE = re.compile(
    r"(?i)\b(?:password|token|secret|credential|authorization|cookie|"
    r"rom|save|cartridge|filename|hostname|serial|mac address|content bytes|"
    r"username|account[_ -]?id|machine[_ -]?id|device[_ -]?id)\b")
_DIAGNOSTIC_ABSOLUTE_PATH = re.compile(
    r"(?<![A-Za-z0-9_\[\]])\/(?:[A-Za-z0-9._ -]+\/)+[A-Za-z0-9._ -]+")
_DIAGNOSTIC_HOME_PATH = re.compile(r"(?<![A-Za-z0-9_])~(?:/|\\)")
_DIAGNOSTIC_PRIVATE_IDENTIFIER = re.compile(...)
_DIAGNOSTIC_ANSI = re.compile(...)
_SHA256 = re.compile(r"^[0-9a-f]{64}$")
```
Scan every bundle file (summary, manifest, events, sidecar) for content-filename/path sentinels, home paths, credentials, and the generic-label/digest only rule.

**Event-record shape** (lines 195-198, 208-227, 315-323): the Phase 14 per-event required fields and lifecycle order. Reuse the *shape* (`event_seq`, `event_type`, `monotonic_ns`, `guest_advance_id`, `guest_frame_sequence`, `host_callback_id`) and the `_EVENT_TYPES` set (lines 67-72). Do **not** reuse `_validate_event_stream`'s fixed `final_advance`, `lifecycle_rank`, `render-started/completed` completeness, or `scenario["steps"]` assumptions — they cannot describe an arbitrary session.

**Private, atomic publish** (lines 1119-1189):
```python
parent_info = os.lstat(parent)
if (not stat.S_ISDIR(parent_info.st_mode)
        or parent_info.st_uid != os.getuid()
        or parent_info.st_mode & 0o077):
    raise ValueError("report-parent-not-private")
...
fd, temporary = tempfile.mkstemp(prefix=".replay-report.", dir=parent)
os.fchmod(fd, 0o600)
...
os.link(temporary, destination, follow_symlinks=False)  # atomic no-replace
...
os.fsync(directory_fd)
```
Diagnostics verification should assert the same private-directory/file invariants on the bundle and sidecar.

**Bundle allowlist** (lines 1481-1502): verify a private directory, an expected-entry set (`manifest.json`, `summary.txt`, `events.json`, `frames/…`, optional `INCOMPLETE`), no unexpected files, and bounded total bytes. For an interrupted bundle, require `INCOMPLETE`, `manifest.json` with `"status":"recording"`, readable sidecar, and tolerant trailing-partial-line handling.

**Sanitizer** (lines 1433-1459): fixed prefix allowlist + sensitive/path/identifier rejects. Use this as the model for `summary.txt`/manifest template checks; diagnostics must emit fixed templates and bounded enum values, never raw `NSError` text.

---

### `tests/installed-macos-host/test_diagnostics_evidence.py` (test, validation)

**Analog:** `tests/installed-macos-host/test_replay_evidence.py`

**Structure** (lines 1-24):
```python
#!/usr/bin/env python3
"""Regression checks for the versioned installed-app replay report."""

from __future__ import annotations

from copy import deepcopy
import hashlib, json, os, re, shutil, signal, struct, subprocess, sys
import unittest
from tempfile import TemporaryDirectory
from unittest.mock import patch

import replay_evidence
```
Mirror this: plain `unittest`, `import diagnostics_evidence`, helper builders for a valid manifest/summary/events/frames, mutation tests for each bound (duration, event count, frame pairs, image dimension/bytes, bundle bytes), redaction sentinels, complete-vs-incomplete distinction, and duplicate/foreign-entry rejection.

---

### `tests/installed-macos-host/run-native-diagnostics.sh` (test harness, file-I/O + process supervision)

**Analog:** `tests/installed-macos-host/run-native-smoke.sh` (lines 1-130) plus `run-native-dmg-save-restart.sh`.

**Argument/scratch/trap pattern** (lines 1-60):
```sh
#!/bin/sh
set -eu
SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)
...
APP_BUNDLE=$1
CONTENT_PATH=$2
SUPERVISOR=$3
PROFILE=${4:-ntsc}
...
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-smoke.XXXXXX")
RESULT_FILE=$SCRATCH/result.txt
SUPERVISOR_CONTROL=$SCRATCH/supervisor-control
```
Use the same bounded waits, exact-instance supervisor control protocol, and cleanup/preserve semantics. Cover four journeys: clean stop, limit stop, write failure, abrupt `_exit` interruption. On success print a single `native_diagnostics: … result=pass` sentinel (the CMake `PASS_REGULAR_EXPRESSION` depends on it), matching `run-native-dmg-save-restart.sh`'s cleanup/trap style.

**Run outside filesystem isolation** for LaunchServices/AppKit, and declare `RESOURCE_LOCK native_app` plus a bounded `TIMEOUT` in CMake (pattern at `tests/…/CMakeLists.txt:928-939, 964-987`).

---

### `tests/installed-macos-host/CMakeLists.txt` (config, build/test registration)

**Analog:** itself.

**Unit-target shape** (lines 324-351, `host_tracer`): a non-AppKit target that includes the changed production sources and links only `Foundation`/`CoreGraphics`/`AVFAudio`/`libfuturo`. Add `host_diagnostics` compiling `LFHostDiagnosticsTests.m` + `LFHostDiagnostics.m` + `LF_MACOS_HOST_DIAGNOSTICS_SOURCE`, with `-Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG` and ARC.

**Installed/product targets get `LF_HOST_DIAGNOSTICS=1`:** lines 212-258 (`installed_macos_host`, currently defines `LF_MACOS_HOST_TESTING`, `LF_HOST_SESSION_TESTING`, `LF_AUDIO_OUTPUT_TESTING`) and 269-311 (`libfuturo_player`, currently `LF_MACOS_HOST_PRODUCT_ENTRY=1`). Add diagnostics to both; the product must compile it without any test macro.

**Test registration** (lines 623-702 and 928-1048): register `native_diagnostics` in the experimental-NES branch beside `native_nes_playback`/`native_nes_interaction`, passing `$<TARGET_BUNDLE_DIR:installed_macos_host>`, a generated fixture, `$<TARGET_FILE:native_smoke_supervisor>`, and the diagnostics mode. Register the Python contract test beside `replay_evidence_contract` (lines 689-693). Register `host_diagnostics` as a CTest with a `PASS_REGULAR_EXPRESSION`.

---

### `tests/installed-macos-host/check-product-boundary.py` (utility/static verifier, transform)

**Analog:** itself.

**Definitions to extend** (lines 25-139):
- `PRODUCT_SOURCES` (lines 134-139): add `"LFHostDiagnostics.m"` so its compile record is checked.
- `FORBIDDEN_ARGUMENTS` (lines 31-46): add every new diagnostics `--test-diagnostics…` argument, proving the product rejects it.
- `FORBIDDEN_SELECTORS` (lines 47-54): add the diagnostics test-only selectors if any; do **not** add `setDiagnosticsObserver:` (it is production).
- `FORBIDDEN_HOST_TEST_PROPERTY`/`FORBIDDEN_HOST_TEST_IVAR` (lines 64-81): the existing `test…`/`_test…` regexes already cover new diagnostics test hooks.

**Behavior assertions** (lines 166-245): add `require_call(...)` checks on `toggleDiagnostics:`, `validateMenuItem:`, the finalize/reveal path, and required approved copy (`Start Diagnostics`, `Stop Diagnostics`, `Diagnostics: Recording`, `libfuturo/diagnostics`). Assert absence of capture/network frameworks (`ScreenCaptureKit`, `AVCaptureScreenInput`, `CGDisplayStream`, CFNetwork/socket symbols) in the product binary.

**Compile-record assertions** (lines 380-448): the product `LFHostDiagnostics.m` record must contain `LF_HOST_DIAGNOSTICS` and none of `TEST_DEFINITIONS` (line 402-407). Mirror the same check for the installed test target at lines 426-448.

**Calibration** (lines 451-562): add one mutation per new rejection category so the checker proves it can fail, then keep `mutation_count`/`arguments` totals in the `result=pass` line consistent.

---

### `scripts/check-macos-player.sh` (config/CLI, request-response)

**Analog:** itself.

**Docs gate** (lines 37-161): add `require_doc_text` entries for the new bundle path, off-by-default control, reuse of the duration/event/frame/size caps, each-frame selection, SHA-256 identity, local-only/no-upload, and `INCOMPLETE` best-effort wording. Keep the docs check fast and deterministic (it is a CTest: `product_documentation`, lines 629-632).

**Test route** (lines 1125-1133 region): ensure `--tests 'diagnostics|…'` selects the new CTest names. Do not change the replay route semantics.

---

### `docs/native-macos-host.md` (docs)

**Analog:** itself — the replay/bounds/privacy sections (lines 180-253):

```markdown
The local replay command runs the same bounded generated NROM scenario ...
Capture must finish within 15 seconds and is bounded to 2,048 events, three
image pairs, 1,024 pixels per dimension, 2 MiB per PNG, 512 KiB per report, and
16 MiB for the report plus its image files. ...
Local reports are never uploaded automatically.
```

Add a "Local diagnostics" section stating: Game > Start/Stop Diagnostics, off by default; bundle under `~/Library/Application Support/libfuturo/diagnostics/<timestamp>/`; inspectable `summary.txt`, `manifest.json`, `events.json`, frames; reuse of the same bounds and auto-stop; SHA-256 generic content identity with no filename/path; no screen capture, upload, network listener, or background capture; `INCOMPLETE` best-effort evidence after abnormal exit. Every phrase must satisfy the `require_doc_text` entries added above.

## Shared Patterns

### Bounded, private, fail-closed file publication
**Source:** `src/macos-host/LFHostApplication.m:298-397` (Obj-C) and `tests/installed-macos-host/replay_evidence.py:1119-1189` (Python)
**Apply to:** `LFHostDiagnostics.m` and `diagnostics_evidence.py`
- Directory `0700`, files `0600`, `O_NOFOLLOW`/`O_EXCL`, owner check, atomic publish, unlink on failure, `fsync` at finalize and per image only.
- Reuse, do not reinvent, the 15 s / 2048 events / 3 pairs / 1024 px / 2 MiB / 512 KiB / 16 MiB bounds (`replay_evidence.py:26-38`).

### Versioned event/frame record shape
**Source:** `src/macos-host/LFHostApplication.m:168-181, 1864-1879`; `tests/installed-macos-host/replay_evidence.py:67-72, 195-198`
**Apply to:** `LFHostDiagnostics.m`, `LFHostSession.m` observer, `diagnostics_evidence.py`
- Reuse the six-field event record and the frame-record keys.
- Do **not** reuse the schema-2 report validator or its fixed scenario/final-advance assumptions.

### Production observer seam (test replay + production diagnostics side by side)
**Source:** `src/macos-host/LFHostSession.m:20-29, 1045-1052`; `src/macos-host/LFHostApplication.m:6395-6408`
**Apply to:** `LFHostSession.m`, `LFHost.h`, `LFHostApplication.m`
- Gate the macro on `LF_HOST_SESSION_TESTING || LF_HOST_DIAGNOSTICS`; call both slots.
- Keep `LFHostSessionTesting.h` test-only; put the production observer in the private `LFHost.h` contract.
- Off by default is structural: no observer/active flag means no allocation or recording.

### Fixed-template user-facing strings
**Source:** `src/macos-host/LFHostApplication.m:3612-3633` (announcement) and alert copy checks in `check-product-boundary.py:184-216`
**Apply to:** footer, menus, alerts, `summary.txt`, `manifest.json`
- Use bounded enum/status values and the approved copy from `15-UI-SPEC.md`; never interpolate raw `NSError` descriptions or content paths.
- Announce via `NSAccessibilityPostNotificationWithUserInfo`; post `NSAccessibilityValueChangedNotification` on the footer label.

### Test-route argument parsing + supervisor journey
**Source:** `src/macos-host/LFHostApplication.m:7963-8183`; `tests/installed-macos-host/run-native-smoke.sh:1-130`; `tests/…/CMakeLists.txt:928-1048`
**Apply to:** `LFHostApplication.m`, `run-native-diagnostics.sh`, `tests/…/CMakeLists.txt`
- `strcmp(argv[index], "--test-…")` branches with duplicate/conflict guards and a usage string update.
- Exact-instance supervisor control, bounded waits, cleanup-only-own-instance, `RESOURCE_LOCK native_app`.

### Product-boundary static assertions
**Source:** `tests/installed-macos-host/check-product-boundary.py:25-139, 166-245, 380-448`
**Apply to:** `check-product-boundary.py`, `src/macos-host/CMakeLists.txt`
- New production source in `PRODUCT_SOURCES`; new test arguments in `FORBIDDEN_ARGUMENTS`; approved copy and diagnostics selectors present; capture/network frameworks and symbols absent; product compile record carries `LF_HOST_DIAGNOSTICS` and no test definition.

### Docs required-text gate
**Source:** `scripts/check-macos-player.sh:37-161` and `docs/native-macos-host.md:180-253`
**Apply to:** `scripts/check-macos-player.sh`, `docs/native-macos-host.md`
- Add `require_doc_text` for every user-visible fact; keep the docs test fast.

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| (none) | — | — | Every new/modified file has a same-role/same-mechanics analog in the repo. |

Notes for the planner:
- The only genuinely new mechanics are the **append-only `events.jsonl` sidecar** and the **`INCOMPLETE` marker/finalize ordering**. Their mechanics are specified in RESEARCH "Patterns 2-3"; the writer/permissions primitives to copy are in `LFHostApplication.m:358-397`.
- `activateFileViewerSelectingURLs:` (Finder reveal) has no in-repo analog; it is a single `NSWorkspace` call with no return value. Verify the directory precondition and test the failure alert through an injected reveal recorder (Pitfall 6).

## Metadata

**Analog search scope:** `src/macos-host/`, `tests/installed-macos-host/`, `scripts/`, `docs/`, root `CMakeLists.txt`
**Files scanned (read):** 18 (`LFHostApplication.m`, `LFHostSession.m`, `LFHost.h`, `LFHostSessionTesting.h`, `src/macos-host/CMakeLists.txt`, `tests/installed-macos-host/CMakeLists.txt`, `replay_evidence.py`, `test_replay_evidence.py`, `check-product-boundary.py`, `run-native-smoke.sh`, `run-native-dmg-save-restart.sh`, `scripts/check-macos-player.sh`, `docs/native-macos-host.md`, root `CMakeLists.txt`, plus CONTEXT/RESEARCH/UI-SPEC)
**Git-tracked verification:** all named analogs confirmed via `git ls-files`
**Pattern extraction date:** 2026-12-09

**Line-number caution:** `LFHostApplication.m` is 8,746 lines and `LFHostSession.m` is 2,168 lines; line numbers above are current as of `ced4491`. Re-locate by symbol if the file changes before execution.
