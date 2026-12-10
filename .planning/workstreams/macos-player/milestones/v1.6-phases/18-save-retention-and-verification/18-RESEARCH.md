# Phase 18: Save, Retention, and Verification - Research

**Researched:** 2026-12-10
**Domain:** Native AppKit save surface, bounded local diagnostics retention/deletion, installed-player verification
**Confidence:** HIGH for in-repo seams and the AppKit API surface; MEDIUM for the save-panel "folder" interpretation (see Open Question 1)

## Summary

Phase 18 adds three behaviors to the existing installed macOS player: save the finalized `report.txt`/`report.json` pair to a user-chosen folder, prune old diagnostics bundles to a 10-bundle cap at new-bundle creation, and delete all local diagnostics after a two-step menu confirmation. It then proves all of it through the existing supervised installed-player journeys plus the stdlib contract verifier.

The implementation is mostly an extension of seams that already exist. The menu, diagnostics writer, bundle root override, bounded private-file reads, accessibility-announcement recorder, `--test-diagnostics` mode parser, and the `provideTestPanelResponseForPanel:` injection pattern are all present and should be copied rather than reinvented. Save, prune, and delete are AppKit host responsibilities; the writer keeps ownership of bundle bytes; a small Foundation-only store/export helper is the right place for filesystem policy so it can be unit-tested without launching AppKit.

**Primary recommendation:** Keep the approved `NSSavePanel` surface, but implement its result as a **folder path to create or reuse** (not as an AppKit directory-selection mode, which does not exist), publish the pair via a staging-directory rename for a new folder and a backup/rollback rename for an existing folder, add a Foundation-only diagnostics store for enumerate/prune/delete, and extend the existing verifier with a `verify-save` command plus unit tests.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Save surface
- Save both files as a pair into a user-chosen folder: an `NSSavePanel` in directory mode with `canCreateDirectories`, writing `report.txt` and `report.json` into the chosen folder. The two files stay directly readable, which matches the phase-17 bundle-internal pair. — **Claude's Discretion** (the maintainer delegated the save shape).
- Write atomically: stage both files in the destination and publish only when both succeed; a cancelled or failed save leaves no partial artifacts. Confirmation states exactly what was written (both filenames and the destination).

#### Delete surface
- Delete-all uses a two-step menu action (a `Delete All Local Diagnostics…` item that requires a second explicit confirm step) followed by a non-modal announcement, keeping the phase-17 pattern that support-report surfaces never present an `NSAlert`. — **Claude's Discretion** (the maintainer delegated the confirmation style).
- The announcement reports what was removed: bundle count and total bytes, and whether incomplete/recovery evidence was included.

#### Retention
- Prune at capture start so at most 10 bundles remain. Prune oldest finalized bundles first; prune incomplete/recovery bundles only after every finalized bundle is gone and the cap is still exceeded, oldest first. Never delete the bundle just created or the bundle the user is currently inspecting. — **Reversibility:** costly — the retention policy is user-visible data deletion; changing it later needs a migration note and re-verification, though the code change itself is small.

#### Decided autonomously
- [Save] Q: "Default save location and name" → Selected: "Last-used directory when available, otherwise the diagnostics root's parent; folder name `support-report-YYYYMMDD-HHMMSS`" — reversible: a default value, not a stored contract.
- [Save] Q: "How the pair is written" → Selected: "Write both to temp files in the destination, then rename into place; remove staged files on failure" — reversible: an internal write pattern.
- [Delete] Q: "What delete-all removes" → Selected: "Every bundle under the diagnostics root, finalized and incomplete, then the root itself" — reversible: scope of one action, re-created on next capture.
- [Retention] Q: "How the inspected bundle is tracked" → Selected: "The bundle currently revealed or being inspected by the menu action" — reversible: in-process state.
- [Reporting] Q: "How removal is reported" → Selected: "Non-modal accessibility announcement with bundle count and total bytes" — reversible: wording.

### Claude's Discretion
- Exact menu labels, confirmation wording, and the save-panel prompt text.

### Deferred Ideas (OUT OF SCOPE)
- Product-boundary binary linkage proof and full documentation closure — Phase 19 (in-phase docs for the new surfaces remain allowed).
- Upload, network, telemetry, crash handler, screen capture — out of scope.
- Configurable retention limits or per-bundle pinning — not needed for this milestone.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SHR-02 | Save the text and JSON report pair through a save panel with exact confirmation; cancel leaves no partial artifacts. | Save-source pair resolver, `NSSavePanel` seam, staging + rename publication, failure cleanup, `save-*` journeys, `verify-save`. |
| RET-01 | Starting a capture prunes older bundles so at most 10 remain, never the new or inspected bundle. | Store enumeration/classification, oldest-first finalized-then-incomplete ordering, protected URL, prune-before-create hook, retention journey + unit tests. |
| RET-02 | Delete all local diagnostics from the player menu with confirmation, and report what was removed. | Two-step armed state, root scan/enable rules, physical recursive delete, count/bytes/incomplete reporting, announce recorder, delete journeys + unit tests. |
| VER-01 | Canonical installed-player route proves report generation, failure capture, clipboard/save, pruning, delete-all through injectable seams; verifier accepts new shapes and rejects malformed/over-limit/foreign variants. | Extend `run-native-diagnostics.sh` modes and `diagnostics_evidence.py` with `verify-save`; unit tests for accept/reject matrix. |

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Save panel presentation and confirmation | AppKit host (`LFHostApplication`) | — | AppKit owns menu/sheet life and user intent. |
| Pair-file publication (staging, rename, cleanup) | Foundation-only export helper | AppKit host | Must be unit-testable without AppKit; writes outside the bundle. |
| Bundle byte production | Diagnostics writer (`LFHostDiagnostics`) | — | Existing one-writer rule; no app direct bundle writes. |
| Bundle enumeration, classification, pruning, deletion | Foundation-only diagnostics store | AppKit host triggers it | Pure filesystem policy, unit-testable; app owns timing/announcements. |
| Retention timing at capture start | AppKit host | Store | Host knows the inspected URL and the start event. |
| Delete-all confirmation state and announcements | AppKit host | — | In-process menu state and accessibility output. |
| Contract verification | Python stdlib verifier | Shell journey | Existing installed-player oracle and CTest registration. |

## Standard Stack

### Core

| Library / API | Version | Purpose | Why Standard |
|---------------|---------|---------|--------------|
| AppKit `NSSavePanel` | macOS SDK 26.5 (host 26.6.2) | User-selected save destination sheet | Native, already the approved UI contract; same sheet pattern as the existing `NSOpenPanel`. |
| Foundation `NSFileManager`, `NSURL`, `NSJSONSerialization` | System | Directory/file decisions, URL handling, manifest parsing | Already used throughout the host. |
| POSIX `open`, `lstat`, `rename`, `renamex_np`, `unlinkat`/`fts` | macOS libc | Bounded reads, symlink-safe checks, atomic publication, physical deletion | The existing writer already uses `O_NOFOLLOW`/`O_CLOEXEC`/`rename`. |
| Existing `LFHostDiagnostics` | In-repo | Bundle layout, private dirs/files, report pair | One writer owns bundle bytes; preserve that rule. |

### Supporting

| Library / API | Version | Purpose | When to Use |
|---------------|---------|---------|-------------|
| `NSAccessibilityPostNotificationWithUserInfo` | System | Non-modal outcome announcements | Every save/delete outcome, medium priority, matching Phase 17. |
| `NSUserDefaults` (existing suite seam) | System | Last-used save directory; existing incomplete-offer markers | Save defaults; tests use `--test-defaults-suite`. |
| Python 3 `unittest` (`test_diagnostics_evidence.py`) | System Python 3.9.6 | Verifier contract tests | New accept/reject cases for `verify-save`. |
| CTest | 4.4.3 | Native/unit test registration | Existing `host_diagnostics` and `native_diagnostics` targets. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `NSSavePanel` naming a folder | `NSOpenPanel` with `canChooseDirectories = YES` | The only true AppKit directory picker, but it has no name field for the contracted `support-report-YYYYMMDD-HHMMSS` default and would contradict the approved UI-SPEC component inventory. See Open Question 1. |
| Staging-directory rename | Two independent `rename(2)` calls | Independent renames can leave one new file and one old file if the second fails; they do not meet "no partial artifacts". |
| A new store module | Class methods on `LFHostDiagnostics` | Fewer files, but mixes byte-writing with retention/deletion policy and is harder to unit-test. A small Foundation-only helper is preferred. |

**Installation:** none — no new packages or dependencies.

**Version verification:** This phase adds no third-party package. The relevant platform versions were confirmed on the target: macOS 26.6.2, Xcode 26.6, SDK 26.5, CMake/CTest 4.4.3, Python 3.9.6, Apple clang 21.0.0.

## Package Legitimacy Audit

**No external packages are installed in this phase.** No registry, provenance, or postinstall audit applies.

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| none | — | — | — | — | — | — |

**Packages removed due to [SLOP] verdict:** none
**Packages flagged as suspicious [SUS]:** none

## Project Constraints (from AGENTS.md / WORKFLOW.md)

- Keep the dependency surface flat; no new third-party dependency for this phase.
- Never write PII, credentials, raw saves, or content filenames/paths to tracked files, logs, or fixtures; saved reports already obey the Phase 17 redaction contract.
- Automate every agent-verifiable check; target zero human UAT. Use the canonical commands locally and in CI.
- Use the installed GSD artifacts and existing test infrastructure; extend existing journeys before adding new test infrastructure.
- Run current checks after the final change; report precise scope; keep unrun/unsupported/failed distinct.
- Native window checks must wait for the test process/window to exit and clean up only run-owned state.
- Join a GSD closeout with one exact next command; record real outcomes in SUMMARY coverage.

## Architecture Patterns

### System Architecture Diagram

```text
                         Game menu
      +----------------------+----------------------+
      |                      |                      |
 Copy Support Report   Save Support Report…   Delete All Local Diagnostics…
      |                      |                      |
      v                      v                      v
 lastSupportReport     resolve report pair     two-step arm/confirm
 bundle URL            (both files, bounded)    (in-process state)
      |                      |                      |
      |                      v                      v
      |              NSSavePanel sheet       enumerate bundles under root
      |              (test seam injects      (finalized + incomplete)
      |               OK/cancel/failure)             |
      |                      |                      v
      |                      v               physical recursive delete
      |              publication helper      count / bytes / incomplete
      |              stage -> verify both           |
      |              -> publish/rollback            v
      |                      |               post announcement; clear
      v                      v               report/inspect refs
  pasteboard           save confirmation
                             |
                             v
                  <chosen folder>/report.txt
                  <chosen folder>/report.json

Capture start:
  create root -> prune store (max 9, protect inspected) -> writer creates bundle
                                                               |
                                                               v
                                                     at most 10 bundles

Installed-player journey:
  launch mode -> app drives UI seam -> result marker -> shell asserts FS truth
                                                   -> diagnostics_evidence.py verify
```

### Recommended Project Structure

```text
src/macos-host/
├── LFHostApplication.m          # menu items, save panel, arm state, announcements, test modes
├── LFHostDiagnostics.{h,m}      # unchanged byte writer; maybe expose root override only
├── LFHostDiagnosticsStore.{h,m} # NEW: enumerate/classify/prune/delete + byte totals
└── LFSupportReportExport.{h,m}  # NEW: bounded source read + atomic pair publication
tests/installed-macos-host/
├── LFHostDiagnosticsTests.m     # add store/export unit tests (no AppKit)
├── diagnostics_evidence.py      # add verify-save
├── test_diagnostics_evidence.py # accept/reject matrix for saved pairs
├── run-native-diagnostics.sh    # add save/prune/delete journeys
└── CMakeLists.txt               # add sources, keep test registration/timeout current
```

*(Names are a recommendation. The planner may instead add narrow class methods to `LFHostDiagnostics`, provided the logic stays unit-testable and the one-writer rule is preserved.)*

### Pattern 1: Resolve the Save Source as a Pair

**What:** Reuse the Phase 17 bounded private-file check for **both** files before enabling save or opening the panel.
**When to use:** `validateMenuItem:`, the save action, and the export helper.

Existing values to reuse verbatim:

> `static const off_t kLFSupportReportMaxBytes = (off_t)(512 * 1024);`
> `int descriptor = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);`
> `if (fstat(descriptor, &local) != 0 || !S_ISREG(local.st_mode) ||`
> `    local.st_uid != getuid() || (local.st_mode & (mode_t)077) != 0 ||`
> `    local.st_size < 0 || local.st_size > kLFSupportReportMaxBytes) {`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:1744-1756]`

Add a `supportReportPairURLs` helper that opens and closes both `report.txt` and `report.json` with the same check and returns both URLs only when both pass. Keep `supportReportTextURL` for the copy path; save must not be enabled on a text-only orphan.

### Pattern 2: Present the Save Panel as a Sheet, With a Test Seam

**What:** Configure `NSSavePanel`, present it on the player window, and inject responses in test builds.
**When to use:** `Save Support Report…` and every `save-*` journey.

The SDK is explicit that `NSSavePanel` returns a file URL, and that folder selection is an `NSOpenPanel` capability:

> `` `NSSavePanel`: Returns the URL to save the file at. A file may already exist at `url` if the user choose to overwrite it. ``
> — `[VERIFIED: macOS SDK 26.5 NSSavePanel.h:36]`

> `@property (nullable, readonly, copy) NSURL *URL;`
> — `[VERIFIED: macOS SDK 26.5 NSSavePanel.h:39]`

> `` `NSSavePanel`/`NSOpenPanel`: Set to `YES` to show the "New Folder" button. Default is `YES`. ``
> `@property BOOL canCreateDirectories;`
> — `[VERIFIED: macOS SDK 26.5 NSSavePanel.h:103-105]`

> `@property BOOL canChooseDirectories;`
> — `[VERIFIED: macOS SDK 26.5 NSOpenPanel.h:28]`

> `- (void)beginSheetModalForWindow:(NSWindow *)window completionHandler:(void (^)(NSModalResponse result))handler`
> — `[VERIFIED: macOS SDK 26.5 NSSavePanel.h:196]`

> `` `NSSavePanel`/`NSOpenPanel`: Sets and returns the title for the panel shown at the top of the window. - Note: The open and save panel does not currently have a titlebar. So the title is not displayed. ``
> — `[VERIFIED: macOS SDK 26.5 NSSavePanel.h:131-134]`

The UI-SPEC's "Save panel title" copy can still be set for accessibility/consistency, but on current macOS the visible text is the `message` and the name-field label; do not rely on the title being drawn.

**Recommended interpretation (see Open Question 1):** treat `panel.URL` as the destination **folder path**. The name field holds the folder name (`support-report-YYYYMMDD-HHMMSS`); `directoryURL` holds the last-used parent; `canCreateDirectories = YES`; `allowedContentTypes = @[]` and `allowsOtherFileTypes = YES` so no extension is appended; set `title`, `message`, and `prompt` to the UI-SPEC copy. On OK, create the folder if absent, or reuse it if it is an existing real directory. Reject an existing regular file and any symlink at that path.

Copy the existing test-seam shape:

> `- (void)provideTestPanelResponseForPanel:(NSOpenPanel *)panel`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:7619]`

Add a parallel `provideTestSavePanelResponseForPanel:` plus a `_savePanel` ivar, an OK/cancel response, a target path, and an optional forced write failure. Never stack two panels:

> `if (_openPanel != panel) { return; }`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:8195-8198]`

### Pattern 3: Atomic Pair Publication

**What:** Stage both files in the destination and publish only after both writes succeed; clean up on failure.
**When to use:** After the save panel returns OK.

For a **new folder** (the normal case):
1. Validate the target path does not exist, or is an existing real directory.
2. If absent, `mkdir(<target>, 0700)` and `lstat` the result; reject a symlink/non-directory.
3. Create a hidden sibling staging directory in the same parent: `.<folder>.<pid>.<counter>.tmp` with `mkdir 0700`.
4. Write `report.txt` and `report.json` into it with the existing `O_WRONLY|O_CREAT|O_EXCL|O_CLOEXEC|O_NOFOLLOW, 0600`, `fsync` each.
5. `renamex_np(staging, target, RENAME_EXCL)` to publish the pair as one directory rename. If it fails, remove the staging directory and report failure.
6. `fsync` the parent directory.

The macOS flags are available:

> `#define RENAME_EXCL 0x00000004`
> `#define RENAME_NOFOLLOW_ANY 0x00000010`
> `int renamex_np(const char *, const char *, unsigned int) __OSX_AVAILABLE(10.12)`
> — `[VERIFIED: macOS SDK 26.5 sys/stdio.h:36-52]`

For an **existing folder** (the UI-SPEC requires this case):
1. Stage two temp files inside the folder.
2. If either final name exists, rename the existing files to hidden backups.
3. Rename temp1 -> `report.txt`, temp2 -> `report.json`.
4. On any failure, remove newly published names, restore backups, remove temps, and report failure.
5. On success, unlink backups and `fsync` the folder.

Two separate filenames cannot be truly atomic as a pair; the backup/rollback sequence guarantees the end state is either the old pair or the new pair and never a partial pair. Do not create, modify, or delete any other file in the destination.

Reuse the existing atomic-write shape:

> `static BOOL lf_diag_write_atomic(NSString *directory, NSString *name, NSData *data)`
> `open(temporary, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0600);`
> `rename(temporaryPath.fileSystemRepresentation, finalPath.fileSystemRepresentation)`
> — `[VERIFIED: src/macos-host/LFHostDiagnostics.m:587-628]`

The writer's `lf_diag_write_atomic` is `static`; either factor it into the new export helper or reproduce the small pattern with provenance.

### Pattern 4: Bundle Store, Pruning, and Delete-All

**What:** One Foundation-only helper enumerates bundle directories under the root, classifies them, prunes, and deletes.
**When to use:** Capture start, failure-record creation, delete-all, and menu enablement.

Root resolution already exists:

> `appOwnedRoot = [paths.firstObject stringByAppendingPathComponent:@"libfuturo"];`
> `path = [appOwnedRoot stringByAppendingPathComponent:@"diagnostics"];`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:5392-5394]`

Enumeration should mirror the existing incomplete scan's fail-closed checks and privacy rules:

> `if (S_ISLNK(info.st_mode) || info.st_uid != getuid() || (info.st_mode & (mode_t)077) != 0) { return NO; }`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:1698-1708]`

> `return [second.lastPathComponent compare:first.lastPathComponent options:NSLiteralSearch];`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:5546-5552]`

Classification:
- Read `manifest.json` with the existing bounded private read (≤512 KiB).
- **Finalized:** `status` is `complete` or `stopped-at-limit` (`COMPLETE_STATUSES`), or `kind == "failure"` with a complete status.
- **Incomplete/recovery:** `status` is `recording` or `write-failure` (`INTERRUPTED_STATUSES`) and/or `INCOMPLETE` exists.
These are the verifier's own status sets:

> `COMPLETE_STATUSES = {"complete", "stopped-at-limit"}`
> `INTERRUPTED_STATUSES = {"recording", "write-failure"}`
> — `[VERIFIED: tests/installed-macos-host/diagnostics_evidence.py:39-40]`

Pruning:
- Enumerate real directories under the root, oldest first by bundle name (lexical), mtime tiebreak.
- Remove finalized bundles oldest-first until `count + 1 <= 10` (i.e. at most 9 remain before the new bundle is created).
- Only if still over the cap after all finalized bundles are gone, remove incomplete bundles oldest-first.
- Never remove the protected inspected URL. If protection blocks reaching 9, stop; the cap is best-effort in that rare state.
- Remove whole bundle directories only; never leave a partially removed bundle.
- Call before `LFHostDiagnostics init...` in `startDiagnosticsCapture` (and before failure-bundle creation, to keep the absolute 10-bundle cap true for failure records too).

Delete-all:
- Enumerate **all** bundle directories, finalized and incomplete.
- Delete each recursively with a physical walk (`fts` with `FTS_PHYSICAL`, or `openat`/`unlinkat`), refusing symlinks.
- Sum logical `st_size` of regular files in fully removed bundles.
- Continue past per-bundle failures; report `removed`, `failed`, `bytes`, `incompleteRemoved`.
- After bundles are gone, `rmdir` the root only if empty. Never delete unknown non-bundle files; leave the root in place if they exist.
- Clear `_lastSupportReportBundleURL`, `_lastOpenFailureBundleURL`, `_diagnosticsLastBundleURL`, `_incompleteDiagnosticsBundleURLs`, and the inspected URL on success.

Delete arm state (from the approved UI-SPEC):
- Idle title `Delete All Local Diagnostics…`; first invocation changes it to `Delete All Local Diagnostics (Confirm)` and posts the arm announcement without I/O.
- Second invocation deletes, disarms, and posts the result announcement.
- Disarm on Start/Stop, Inspect, Copy, Save invocation, or capture start. Save-panel cancel/completion has no additional effect; the arm was already dropped when Save was invoked.
- The armed state must survive the menu closing and reopening (AppKit closes a menu on click).
- `validateMenuItem:` must keep title and enabled state in sync and drop the arm when the root is empty or a capture starts.
- Confirm with no bundles posts `No local diagnostics were found to delete.` (race copy), distinct from the disabled-invocation copy `No local diagnostics are available to delete.`

### Pattern 5: Verification Seams and Oracle

**What:** Extend the existing test-driver mode switch, journey script, and verifier rather than adding a framework.
**When to use:** Every new behavior.

Existing shape to extend:

> `} else if (strcmp(argv[index], "--test-diagnostics") == 0 && index + 1 < argc) {`
> `} else if (strcmp(mode, "copy-report") == 0) {`
> `*testDiagnosticsMode = LFHostTestDiagnosticsModeCopyReport;`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:11323-11364]`

> `case LFHostTestDiagnosticsModeCopyReport: {`
> — `[VERIFIED: src/macos-host/LFHostApplication.m:7359]`

> `verdict = verify_bundle(...)` / `verify = commands.add_parser("verify", ...)`
> — `[VERIFIED: tests/installed-macos-host/diagnostics_evidence.py:1212,1352-1355]`

Journey assertions must check filesystem truth, not only announcements:
- saved `report.txt`/`report.json` bytes equal the source bundle pair byte-for-byte (`cmp`)
- no staged, backup, or temp files remain; cancel writes nothing; failure leaves no partial pair
- an existing unrelated file in the chosen folder is untouched
- the source bundle digest/mtime are unchanged by save (save must not mutate evidence)
- after pruning, exactly the expected directories remain
- after delete-all, the expected bundles and root are gone

Recommended new test-only arguments (all compiled only under `LF_MACOS_HOST_TESTING`):
- `--test-save-response ok|cancel`
- `--test-save-path <path>` (existing/new directory)
- `--test-save-failure` (force failure after staging one file, to prove cleanup)
- `--test-inspected-bundle <path>` (set the protected URL deterministically)
- `--test-delete-failure <bundle-name>` (prove partial-delete reporting)
- reuse `--test-defaults-suite` for last-used-directory isolation

Recommended new `--test-diagnostics` modes:
- `save-report-new` (target does not exist)
- `save-report-existing` (target exists; stale pair + unrelated file)
- `save-cancel`
- `save-failure`
- `retention-prune`
- `delete-all`
- `delete-all-partial`

`verify-save` reject matrix (mirror the existing verifier's strictness):
- entry set is not exactly `{report.txt, report.json}` (extra, missing, staged, or backup file)
- either file is a symlink, not a current-user regular file, has group/other bits, or exceeds `MAX_REPORT_BYTES`
- malformed/duplicate-key/NaN JSON, wrong `report_schema`, unknown key, missing required key
- bounds/timing/events not internally consistent (recompute timing from the report's events)
- `report.txt` is not exactly `_expected_report_text(report)`
- raw content sentinels, absolute/home paths, credentials, ANSI, or control characters
- `report.kind`/`status`/`app`/`profile`/`content`/`failure` shapes that do not match the documented schema

### Anti-Patterns to Avoid

- **Calling `NSSavePanel` a directory picker.** It is not; implement the folder-name convention or amend the UI-SPEC to `NSOpenPanel`.
- **Writing the pair with two independent `rename(2)` calls before both writes succeed.** Use staging + directory rename, or backups + rollback.
- **Enumerating the root with `NSFileManager contentsOfDirectoryAtPath:` and then following symlinks.** Use `lstat`/`FTS_PHYSICAL`; never `URLByResolvingSymlinksInPath` on deletions.
- **Deleting the root with a broad recursive call.** Remove only known bundle directories, then `rmdir` only if empty.
- **Disarming the delete state when the menu closes.** AppKit closes the menu on click; the armed state must survive the reopen.
- **Using an `NSAlert` for save/delete outcomes.** Phase 17 established non-modal announcements.
- **Writing saved output with default permissions.** Use `0600` files and a private app-created folder.
- **Adding a new test framework or dependency.** Extend CTest, the Python unittest module, and the shell journeys.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Bounded, private file reads | A new read helper with looser checks | The existing `O_NOFOLLOW`/`fstat` pattern | Symlink, ownership, mode, and size rules are already settled. |
| Atomic write primitive | An ad-hoc write/rename | `lf_diag_write_atomic` shape or a factored copy | Existing code already handles partial writes, `fsync`, and temp cleanup. |
| Bundle scan | A new directory walker with new privacy rules | Existing `incompleteDiagnosticsBundlesAtRoot:` checks | Same symlink/owner/mode/bound rules. |
| Test-panel injection | A new UI-test framework | `provideTestPanelResponseForPanel:` pattern | Works today in the supervised LaunchServices journeys. |
| Verifier | A second Python verifier | Extend `diagnostics_evidence.py` and its unittest module | One oracle, one set of bounds, one source of truth. |
| Accessibility output | A custom notification/toast | `postAccessibilityAnnouncement:priority:` | Phase 17 contract; the recorder already asserts exact strings. |

**Key insight:** This phase is a composition of existing seams. The only genuinely new logic is filesystem policy (save publication, prune, delete) and the verifier's standalone-pair shape.

## Common Pitfalls

### Pitfall 1: NSSavePanel Is Not a Folder Picker
**What goes wrong:** The plan says "NSSavePanel in directory mode"; AppKit has no such mode. The panel returns a file URL and cannot return an existing directory as its result.
**Why it happens:** `canChooseDirectories` belongs to `NSOpenPanel`; `NSSavePanel` inherits `canCreateDirectories` only for the "New Folder" button.
**How to avoid:** Treat the returned URL as the destination folder path and create it when absent; reject an existing regular file; or amend the approved UI-SPEC to use `NSOpenPanel` with `canChooseDirectories = YES` (loses the default folder name). See Open Question 1. Note that in normal AppKit use, typing an existing directory name in the save panel tends to navigate into that directory rather than return it; the "existing folder" branch is therefore mainly exercised by injected test destinations, but it must still be implemented for the contract. `[ASSUMED]`
**Warning signs:** The implementation looks for a `canChooseDirectories` property on `NSSavePanel`, or the chosen "folder" is a zero-byte file.

### Pitfall 2: Partial Pair After a Second Rename Fails
**What goes wrong:** `report.txt` is published, then `report.json` fails, leaving a mixed pair.
**Why it happens:** Two filenames are not one atomic unit.
**How to avoid:** Publish a new folder with a single directory rename; for an existing folder, back up old files and roll back on failure. Verify no staged/backup files remain.
**Warning signs:** A save-failure journey finds one new report and one old report, or leftover `.report.*.tmp` files.

### Pitfall 3: TCC / Permission Surprise on User Folders
**What goes wrong:** Writing to Desktop/Documents/Downloads can prompt or fail if not reached through user intent.
**Why it happens:** macOS TCC protects those locations; non-sandboxed apps may still be prompted unless access is established through the panel. `[ASSUMED]` (based on documented macOS behavior, not verified on this host).
**How to avoid:** Do the write only after the user confirms the panel; surface any failure with the exact save-failure announcement; keep test destinations under `$TMPDIR` (the existing journeys already use run-owned scratch). Do not add a broad Full Disk Access requirement.
**Warning signs:** Journeys writing into `~/Desktop` or `~/Documents`; a TCC prompt during CI.

### Pitfall 4: Save Panel Sheet Lifetime / Stacking
**What goes wrong:** A second invocation opens a second sheet, or the completion handler touches a dismissed panel.
**Why it happens:** No single-owner `_savePanel` guard; the app window closes while the sheet is open.
**How to avoid:** Mirror the `_openPanel` guard and `_closeRequested` handling; clear `_savePanel` before side effects; ignore a second invocation while one is open.
**Warning signs:** Two sheets attached; completion fires for the wrong panel.

### Pitfall 5: Destination Symlink / Race
**What goes wrong:** A planted symlink at the destination folder or final filename redirects the write or deletion.
**Why it happens:** Path checks use `stat` (follows links) or `URLByResolvingSymlinksInPath`.
**How to avoid:** `lstat` the folder and files; reject symlinks; use `O_NOFOLLOW` for sources; use `RENAME_EXCL`; for deletion use `FTS_PHYSICAL` and `unlinkat` with `AT_REMOVEDIR`.
**Warning signs:** A test that writes through a symlink succeeds; deletion touches a file outside the root.

### Pitfall 6: Pruning the Inspected or Active Bundle
**What goes wrong:** The bundle the user is inspecting disappears, or the newly created bundle is pruned.
**Why it happens:** Prune ordering ignores the in-process protected URL, or prune runs after creation without protecting it.
**How to avoid:** Prune before creation; pass the inspected URL; set it in `inspectIncompleteDiagnostics:` and in the recovery-offer reveal path; unit-test both finalized and incomplete protection.
**Warning signs:** The inspected path is gone after starting a 10th capture; the inspect menu no longer resolves.

### Pitfall 7: Delete-All Counting Bytes It Did Not Remove
**What goes wrong:** The announcement claims bytes for a bundle whose deletion partially failed.
**Why it happens:** Bytes are summed before deletion or from a failed bundle.
**How to avoid:** Sum logical `st_size` only for fully removed bundles; count partial failures separately.
**Warning signs:** `removed + failed` does not match the pre-delete bundle count; byte total includes a surviving bundle.

### Pitfall 8: Regression of Phases 16-17
**What goes wrong:** New menu items, mode parsing, or test changes break existing copy/failure/recovery journeys.
**Why it happens:** Changing shared counts, menu order, or the announcement recorder.
**How to avoid:** Keep existing journey order and assertions; append new modes; only add to the announcement recorder; update the CTest count comment and timeout; run the full `native_diagnostics` suite.
**Warning signs:** Existing result markers change; `copy-report` sees a different announcement; product-boundary test sees a test-only flag in production.

## Code Examples

### Save panel configuration (verified API shape)

```objc
// Source: macOS SDK 26.5 NSSavePanel.h:36-196 (API surface), UI-SPEC copy.
NSSavePanel *panel = [NSSavePanel savePanel];
panel.title = @"Save Support Report";
panel.message =
    @"The report is saved as report.txt and report.json in the folder you choose.";
panel.prompt = @"Save";
panel.canCreateDirectories = YES;              // "New Folder" button; default YES
panel.allowedContentTypes = @[];               // no extension appended
panel.allowsOtherFileTypes = YES;
panel.directoryURL = defaultParentDirectory;   // last-used, else diagnostics root parent
panel.nameFieldStringValue =
    [@"support-report-" stringByAppendingString:timestamp]; // yyyyMMdd-HHmmss
[panel beginSheetModalForWindow:_window
              completionHandler:^(NSModalResponse response) {
  // response == NSModalResponseOK ? panel.URL : nil
}];
```

### Atomic publication for a new folder (shape)

```c
// Source: pattern from LFHostDiagnostics.m:587-628 and macOS SDK sys/stdio.h:36-52.
mkdir(stagingPath, 0700);
writeExclusive(stagingPath, "report.txt",  textBytes); // 0600, fsync
writeExclusive(stagingPath, "report.json", jsonBytes); // 0600, fsync
if (renamex_np(stagingPath, targetPath, RENAME_EXCL) != 0) {
  removeTree(stagingPath); // no partial pair
  return error;
}
fsyncDirectory(parentPath);
```

### Prune-before-create hook

```objc
// Source: existing startDiagnosticsCapture root/writer sequence,
// LFHostApplication.m:5712-5739.
NSURL *rootURL = [self diagnosticsRootURLCreatingIfNeeded:&error];
if (rootURL == nil) { /* start-failure alert */ return; }
[LFHostDiagnosticsStore pruneRootURL:rootURL
                            maximum:10
                         protecting:_inspectedDiagnosticsBundleURL
                              error:NULL]; // silent
LFHostDiagnostics *writer = [[LFHostDiagnostics alloc] initWithRootURL:rootURL ...];
```

### Verifier standalone saved-pair check (shape)

```python
# Source: extend tests/installed-macos-host/diagnostics_evidence.py
# Reuse REPORT_KEYS_REQUIRED/OPTIONAL, MAX_REPORT_BYTES, _validate_report_text.
def verify_saved_pair(directory):
    entries = set(os.listdir(directory))
    if entries != {"report.txt", "report.json"}:
        raise ValueError("saved-entry-allowlist")
    report_bytes = _read_private_regular_file(directory / "report.json",
                                              MAX_REPORT_BYTES, "report-file")
    text_bytes = _read_private_regular_file(directory / "report.txt",
                                            MAX_REPORT_BYTES, "report-file")
    report = _load_json(report_bytes, "report-json")
    _validate_standalone_report(report)          # keys/schema/bounds/timing/events
    _validate_report_text(text_bytes.decode("utf-8"), report)
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Two independent file renames | Stage both, publish a directory (or backup/rollback) | This phase | Satisfies "no partial artifacts" for a pair. |
| Unbounded diagnostics accumulation | 10-bundle cap, oldest finalized first, protected inspected bundle | This phase | Bounds local storage without deleting active evidence. |
| Copy-only report sharing | Copy + save pair | This phase | User can attach the pair to a report; still no network. |
| Bundle-only verifier | Bundle verifier + standalone saved-pair verifier | This phase | Proves the exported artifact, not just the internal bundle. |

**Deprecated/outdated:**
- `NSSavePanel` "directory mode" as phrased in the UI-SPEC — not an AppKit capability; use the folder-name convention or `NSOpenPanel`.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Interpreting the `NSSavePanel` result as a folder path (create/reuse) satisfies the approved save contract. | Pattern 2, Open Question 1 | If the maintainer intended selecting an existing folder, the panel shape and default-name copy need a UI-SPEC amendment. |
| A2 | Non-sandboxed panel-chosen destinations grant write access by user intent without a TCC prompt. | Pitfall 3 | A user folder could fail to write; the failure announcement is correct but the journey should use `$TMPDIR`. |
| A3 | Logical `st_size` is the intended "total bytes" for the delete announcement. | Pattern 4 | Allocated/on-disk size could differ; wording remains "bytes" either way. |
| A4 | Pruning before failure-record creation is acceptable in addition to capture start. | Pattern 4 | If retention is defined strictly as capture-start only, failure bundles could exceed 10; deleting them is still the stated escape hatch. |
| A5 | In normal AppKit use, a save-panel name matching an existing directory navigates into it rather than returning it, so the existing-folder save branch is mostly test-injected. | Pitfall 1, Open Question 1 | If AppKit returns the existing directory instead, the normal save flow may overwrite a user's existing pair where a new subfolder was expected. |

## Open Questions (RESOLVED)

1. **NSSavePanel cannot select a directory. Which save shape should the plan implement?**
   - **RESOLVED:** Implement the folder-name convention (Panel URL = destination folder; create if absent; reuse if an existing real directory), recorded in `18-CONTEXT.md` "Decided autonomously" ("How NSSavePanel provides the destination folder"). This preserves every copy string, the default name, and the component inventory.
   - What we know: The approved UI-SPEC mandates `NSSavePanel` with a default folder name and folder-selection wording; the SDK says `NSSavePanel` returns a file URL and folder selection is `NSOpenPanel`'s `canChooseDirectories`.
   - What's unclear: Whether "the folder you choose" means a newly named folder or an existing folder selected in place.
   - Recommendation: Implement the folder-name convention (Panel URL = destination folder; create if absent; reuse if an existing real directory). This preserves every copy string, the default name, and the component inventory. If the maintainer intended literal existing-folder selection, amend the UI-SPEC to `NSOpenPanel` and drop the default folder name.

2. **Should prune run for failure bundles as well as capture start?**
   - **RESOLVED:** Prune before both creation paths so "at most 10 bundles are retained" is true; recorded in `18-CONTEXT.md` "Decided autonomously" ("When pruning runs").
   - What we know: RET-01 says "Starting a capture prunes"; failure bundles are a second bundle-creation path.
   - What's unclear: Whether the absolute 10-bundle cap is intended to include failure records.
   - Recommendation: Prune before both creation paths so "at most 10 bundles are retained" is true; the operation is silent and protects the inspected bundle either way.

3. **How should the journey prove the inspected-bundle protection?**
   - **RESOLVED:** Use a test-only protected-path injection plus one real action-state assertion; recorded in `18-CONTEXT.md` "Decided autonomously" ("How the inspected bundle is protected deterministically").
   - What we know: `inspectIncompleteDiagnostics:` reveals the first incomplete bundle; launch-time recovery offers can complicate a deterministic journey.
   - What's unclear: Whether the real inspect action is stable enough under the supervised launch, or a test-only protected-path injection is preferable.
   - Recommendation: Add `--test-inspected-bundle` for the journey and unit-test the store's protection for both finalized and incomplete bundles; optionally add one assertion that `inspectIncompleteDiagnostics:` sets the reference.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS / AppKit SDK | Save panel, host | ✓ | 26.6.2 host / SDK 26.5 | — |
| Xcode command-line tools / clang | Build | ✓ | Xcode 26.6 / clang 21.0.0 | — |
| CMake / CTest | Build + tests | ✓ | 4.4.3 | — |
| Python 3 | Verifier + unit tests | ✓ | 3.9.6 (`/usr/bin/python3`) | — |
| `native_smoke_supervisor` | Installed-player journeys | ✓ (built target) | — | — |
| Nesturbator fixture emitter | Journeys | ✓ (built target) | — | — |

**Missing dependencies with no fallback:** none.
**Missing dependencies with fallback:** none.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest 4.4.3; Objective-C `host_diagnostics` unit harness; Python 3.9 `unittest` |
| Config file | `tests/installed-macos-host/CMakeLists.txt` |
| Quick run command | `ctest --test-dir <build> -R "diagnostics_evidence_contract|host_diagnostics" --output-on-failure` |
| Full suite command | `./scripts/check-macos-player.sh --build` (canonical), or `ctest --test-dir <build> --output-on-failure` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| SHR-02 | Save new folder, save over existing folder, cancel, forced failure; exact announcements; no partial/staged files | native journey + unit | `ctest -R native_diagnostics`; `host_diagnostics` for export helper | ❌ Wave 0 (new modes/helper tests) |
| RET-01 | Prune to 9 before create; finalized before incomplete; protect inspected; whole-bundle removal | unit + native journey | `host_diagnostics`; `ctest -R native_diagnostics` (`retention-prune`) | ❌ Wave 0 |
| RET-02 | Arm/confirm; delete all; count/bytes/incomplete; partial failure; clear state | unit + native journey | `host_diagnostics`; `ctest -R native_diagnostics` (`delete-all`, `delete-all-partial`) | ❌ Wave 0 |
| VER-01 | Verifier accepts saved pairs and rejects malformed/over-limit/foreign; journeys prove FS truth | Python unittest + shell | `ctest -R diagnostics_evidence_contract`; `ctest -R native_diagnostics` | ❌ Wave 0 (`verify-save`) |

### Sampling Rate
- **Per task commit:** `ctest --test-dir <build> -R "diagnostics_evidence_contract|host_diagnostics" --output-on-failure`
- **Per wave merge:** `ctest --test-dir <build> -R native_diagnostics --output-on-failure`
- **Phase gate:** full canonical `./scripts/check-macos-player.sh --build` green before `/gsd-verify-work`.

VER-01 is satisfied by the whole `native_diagnostics` suite: the existing `success`, `failure-content-read`/`failure-profile-rejection`/`failure-session-create`, and `copy-report` journeys continue to prove report generation, failure capture, and clipboard output unchanged; the new save/prune/delete journeys prove the added surfaces. Do not remove or reorder existing journeys.

### Wave 0 Gaps
- [ ] `LFHostDiagnosticsStore.{h,m}` (or equivalent class methods) + `host_diagnostics` unit tests for enumerate/classify/prune/delete/bytes; add any new source files to `LF_MACOS_HOST_PRODUCTION_SOURCES` and the `host_diagnostics` target in the two CMake files.
- [ ] `LFSupportReportExport.{h,m}` (or equivalent) + unit tests for new-folder, existing-folder, and failure cleanup.
- [ ] `provideTestSavePanelResponseForPanel:` and `_savePanel` guard; announcement count getter for the arm/result sequence.
- [ ] `--test-diagnostics` modes and test-only flags for save/prune/delete; production build must not parse them.
- [ ] `run-native-diagnostics.sh` journeys for save-new, save-existing, save-cancel, save-failure, retention-prune, delete-all, delete-all-partial.
- [ ] `diagnostics_evidence.py` `verify-save` command and `test_diagnostics_evidence.py` accept/reject matrix.
- [ ] Update the `native_diagnostics` CTest journey-count comment and re-measure the timeout headroom.

## Security Domain

`security_enforcement` is not explicitly disabled; this section applies.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | No account or login surface. |
| V3 Session Management | no | No remote session. |
| V4 Access Control | yes | `lstat` + current-user ownership + no group/other permission bits; private app-created folders (`0700`) and files (`0600`); never follow symlinks. |
| V5 Input Validation | yes | Bounded private reads (≤512 KiB), strict manifest/report schemas, save destination path validation (real directory, no symlinks, no arbitrary files touched), exact entry allowlists in the verifier. |
| V6 Cryptography | yes (reuse only) | Existing SHA-256 report/content digests; do not add crypto. |

### Known Threat Patterns for {AppKit + local filesystem}

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Symlink race at save destination | Tampering | `lstat` folder/files, `O_NOFOLLOW`, `RENAME_EXCL`; never resolve symlinks. |
| Symlink traversal during recursive delete | Tampering / Information Disclosure | `FTS_PHYSICAL`; `unlinkat(AT_REMOVEDIR)`; only real bundle directories. |
| Path/control-character injection into announcements | Spoofing / Information Disclosure | Announce only the folder display name; strip control characters; never a full path. |
| Partial pair left on failure | Tampering | Staging directory rename or backup/rollback; remove temps. |
| Staged report bytes readable by others | Information Disclosure | `0600` temps/finals; private app-created folder. |
| Deleting user files outside the root | Tampering | Only bundle directories; `rmdir` root only if empty; never broad prune. |
| Test-only seams reaching production | Elevation of Privilege | Keep new flags/modes under `LF_MACOS_HOST_TESTING`; Phase 19 extends the boundary checker. |

## Sources

### Primary (HIGH confidence)
- `macOS SDK 26.5 NSSavePanel.h` — `URL`, `canCreateDirectories`, `nameFieldStringValue`, `beginSheetModalForWindow:completionHandler:`, title/message/prompt, extension behavior.
- `macOS SDK 26.5 NSOpenPanel.h` — `canChooseDirectories`, `canChooseFiles`, `allowsMultipleSelection`.
- `macOS SDK 26.5 sys/stdio.h` — `renamex_np`, `RENAME_EXCL`, `RENAME_NOFOLLOW_ANY`.
- `src/macos-host/LFHostApplication.m` — menu, root resolution, bounded read, incomplete scan, announcements, test modes, copy journey.
- `src/macos-host/LFHostDiagnostics.{h,m}` — bundle layout, atomic write, report pair, root override.
- `tests/installed-macos-host/diagnostics_evidence.py` — status sets, report schema/bounds, verifier entrypoint.
- `tests/installed-macos-host/run-native-diagnostics.sh` — journey structure and filesystem assertions.
- `tests/installed-macos-host/CMakeLists.txt` — test registration, timeout, build definitions.

### Secondary (MEDIUM confidence)
- Apple documentation, `NSSavePanel` / `NSOpenPanel` — panel is a save-destination chooser; directory selection is `NSOpenPanel` (`https://developer.apple.com/documentation/appkit/nssavepanel`, `https://developer.apple.com/documentation/appkit/nsopenpanel/canchoosedirectories`).

### Tertiary (LOW confidence)
- Web search summaries on macOS TCC "access by intent" for panel-chosen files. Used only to justify keeping test destinations under `$TMPDIR`; marked `[ASSUMED]`.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — no new dependencies; all APIs verified against the installed SDK and existing source.
- Architecture: HIGH — follows established in-repo seams; the only uncertainty is the save-panel folder interpretation (Open Question 1).
- Pitfalls: HIGH for symlink/atomicity/regression; MEDIUM for TCC behavior (A2).

**Research date:** 2026-12-10
**Valid until:** 2027-01-09 (stable platform APIs; re-check if the UI-SPEC save shape is amended)
