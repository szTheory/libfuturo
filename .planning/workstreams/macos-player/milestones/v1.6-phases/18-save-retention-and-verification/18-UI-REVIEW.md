# Phase 18 — UI Review

**Audited:** 2026-12-10
**Baseline:** `18-UI-SPEC.md` (approved 2026-12-10), native AppKit contract
**Screenshots:** Not captured — this phase has no browser surface (native macOS AppKit player). The rendered-behavior evidence is the installed-player journey assertions in `tests/installed-macos-host/run-native-diagnostics.sh` plus the app-level assertions in `LFHostApplication.m`. (A port probe found an unrelated listener on `:8080`; it is not this phase's UI and was not captured.)
**Interaction captures:** off (`workflow.ui_interaction_capture` is false; `interaction_capture: false` in the phase config)

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | All 18 declared strings match verbatim; the unhandled all-bundles-fail delete path emits a success-shaped "Deleted 0 diagnostics bundles (0 bytes)." |
| 2. Visuals | 4/4 | Menu order, mandatory separator, plain untinted items, and the standard save sheet all match; no custom chrome, icon, or extra surface was added. |
| 3. Color | 4/4 | No color added or changed; destructive item is not tinted; accent stays on the existing footer recording dot only. |
| 4. Typography | 4/4 | No new size, weight, family, tracking, or casing; system menu and AppKit panel defaults only. |
| 5. Spacing | 4/4 | No app-owned spacing or hand positioning; menu/panel metrics are AppKit-owned as the contract allows. |
| 6. Experience Design | 3/4 | State coverage, disable rules, arm lifecycle, and no-NSAlert discipline are proven, but the armed accessible name goes stale and the save panel's exact copy/defaults have no assertion. |

**Overall: 22/24**

---

## Top 3 Priority Fixes

1. **The armed delete item's accessible name goes stale** — `src/macos-host/LFHostApplication.m:3480` sets `_deleteAllMenuItem.accessibilityLabel = @"Delete All Local Diagnostics"` once; the arm path (`:6639-6645`) retitles only `title`, and `disarmDeleteAll` (`:6585-6590`) likewise retitles only `title`. A VoiceOver user who reopens the Game menu hears the idle label while sighted users see `Delete All Local Diagnostics (Confirm)`, weakening the dual-channel confirmation the contract requires ("conveyed twice: visually by the `(Confirm)` title and audibly by the arm announcement"). Concrete fix: remove the explicit label so `NSMenuItem` derives its accessible name from the title, or update both `title` and `accessibilityLabel` together in the arm branch and in `disarmDeleteAll`. Add one manual VoiceOver check for the armed state, since no automation covers AXLabel.

2. **An all-failed delete announces "Deleted 0 diagnostics bundles (0 bytes)."** — `deleteResultAnnouncementForResult:` (`:6592-6615`) always leads with the success template. When every bundle fails (`removed == 0`, `failed > 0`), the user hears a success-shaped sentence before the retry clause; the contract's zero-one-many row explicitly rejects a misleading "Deleted 0" for the analogous race. No journey or unit test exercises this case (`delete-all-partial` fails exactly 1 of 2). Concrete fix: branch on `removed == 0` to lead with a failure-shaped sentence (for example, "No diagnostic bundles could be deleted. M bundles could not be deleted; choose Delete All Local Diagnostics again to retry."), add the copy to `18-UI-SPEC.md`, and add a driver/unit case that forces every bundle to fail.

3. **The save sheet is not a directory chooser, and its exact copy is unverified** — `presentSavePanel` (`:6474-6519`) configures title, message, prompt, `canCreateDirectories`, and the `support-report-yyyyMMdd-HHmmss` default name, but no journey or unit test asserts any of them; a regression in the panel strings or default name would pass all 27 journeys. Separately, `NSSavePanel` returns a file URL (`:6500-6511`), so browsing into an existing folder and clicking Save produces `<viewed folder>/<name>` and creates a subfolder; the UI-SPEC's "directory-selection save panel" is not something AppKit provides. The message "in the folder you choose" therefore describes a nonstandard "name a new folder" interaction, and the standard Replace prompt can imply the browsed folder is being replaced when it is not. Concrete fix: expose test-only getters for the configured panel values and assert them in the `save-report-new` driver; reconcile the contract/copy so it states that the name field names the destination folder (and document how to target an existing folder — type its name in the parent directory).

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

Every declared string is present verbatim:

- `Save Support Report…` and `Delete All Local Diagnostics…` — `LFHostApplication.m:3468`, `:3476`; armed title `Delete All Local Diagnostics (Confirm)` — `:4270`, `:6641`, no ellipsis, correct.
- Panel title `Save Support Report`, message `The report is saved as report.txt and report.json in the folder you choose.`, prompt `Save` — `:6479-6483`.
- Default folder name `support-report-yyyyMMdd-HHmmss`, local time, `en_US_POSIX`, hyphens and no colons — `:6433-6441`.
- `Saved report.txt and report.json in <folder name>.` — `:6570-6574`; `<folder name>` is `lastPathComponent` with a `displayNameAtPath:` fallback and control-character stripping — `:6456-6472`.
- Failure and disabled copy — `:6419-6421`, `:6558-6561`, `:6621-6623`, `:6633-6635`, `:6643-6645`, `:6654-6656`.
- Delete results — `:6600-6614`: `bundle`/`bundles` singular–plural rule, exact bytes with `%llu` and no thousands separators, `, including M incomplete`, and the partial-retry clause all match the contract.
- Ellipses are U+2026; no exclamation marks, emoji, or control characters in announcements.

**WARNING — all-failed delete copy:** `deleteResultAnnouncementForResult:` has no `removed == 0` branch, so total failure leads with `Deleted 0 diagnostics bundles (0 bytes).` This is the same misleading-success pattern the contract rejects for the root-emptied race. The recovery clause follows, but the first spoken sentence contradicts the outcome. Uncovered by tests.

**Contract-level copy risk (not a code deviation):** the panel message promises "the folder you choose", while the panel's chosen *viewed* folder is not the destination when a name is present — the destination is `<viewed folder>/<name>`. The string is exactly as specified, so this is a gap in the contract's mental model rather than a string mismatch; see Pillar 6 fix 3.

### Pillar 2: Visuals (4/4)

- Menu order is exact: existing `Start Diagnostics`, `Inspect Incomplete Diagnostics`, `Copy Support Report`, then new `Save Support Report…`, then `[NSMenuItem separatorItem]`, then `Delete All Local Diagnostics…` last — `:3446-3482`. The destructive item is never adjacent to a routine action.
- Both new items are plain `NSMenuItem`s with no icon, no key equivalent, and no modifier — `:3467-3481`. A destructive action is therefore not reachable by accidental keystroke.
- No custom window, sheet, toolbar, footer segment, progress indicator, or toast. The only new visual surface is the standard `NSSavePanel` sheet — `:6494`.
- Arm state is conveyed by an explicit text suffix in the title, not by a color or icon; there is no icon-only control and no custom drawing.
- No visual-hierarchy regression: the emulator display remains the focal point; the additions sit in the existing Game menu.

**WARNING (inherited interaction affordance):** the standard save sheet's file-save grammar is reused as a folder-name grammar. This is the approved interpretation recorded in `18-CONTEXT.md` ("Treat the panel's returned file URL as the destination folder path"), so it is not scored as a visual deviation, but it is the source of the interaction risk in Pillar 6.

### Pillar 3: Color (4/4)

- No `NSColor`, `NSFont`, hex literal, tint, or attributed title exists in the new code; a grep of the menu block (`:3400-3500`) and the save/delete block (`:6400-6700`) found none.
- `Delete All Local Diagnostics…` is not tinted red and has no custom drawing, satisfying "destructiveness is conveyed by wording, the `(Confirm)` title, and the arm announcement — never by color alone" (`:3475-3481`).
- The accent remains the existing `●` recording indicator only; this phase introduces no accent use.
- Semantic colors only; nothing in the save/delete paths sets a color.

### Pillar 4: Typography (4/4)

- No new font family, size, weight, tracking, or casing is introduced. Menu titles render at the system menu default; the save panel uses the system panel title/message/name-field typography — `:6479-6488`.
- The declared 13 pt / 400 / 600 table is satisfied by AppKit defaults; the phase does not override them.
- Menu titles use macOS Title Case: `Save Support Report…`, `Delete All Local Diagnostics…`, `Delete All Local Diagnostics (Confirm)`.

### Pillar 5: Spacing (4/4)

- No app-owned spacing is added or changed. The phase adds no constraints, frames, insets, or padding — menu metrics and panel controls are AppKit-owned, which the contract explicitly exempts from the 4-point scale.
- No arbitrary pixel or point literals appear in the new UI code; the only timing literal (`250 ms` at `:6682-6683`) is the existing test-panel seam delay, not layout.

### Pillar 6: Experience Design (3/4)

**What is proven (positive findings):**

- **Disabled states:** Save is enabled only when both files pass the bounded private read (`supportReportPairIsReadable` → `LFSupportReportExport`, `:6402-6408`, `:4259-4261`), independent of recording state; the `save-report-new` driver proves Save stays enabled for an earlier report while a new capture records (`:8097-8105`). Delete is enabled only with at least one bundle and no active capture; the arm is dropped in `validateMenuItem:` when that stops holding (`:4262-4273`).
- **Arm/confirm lifecycle:** first invocation arms and announces without file I/O; second deletes and disarms (`:6631-6676`). Disarm is wired into Start/Stop (`:5017`), Inspect (`:5796`), Copy (`:6382`), Save invocation (`:6412`), and capture start (`:5807`); save-panel completion does not add an effect (`:6521-6575`). The partial journey proves the arm drops on Copy, Save, and Inspect (`:8619-8637`).
- **Empty/error/partial/race/active-capture states:** exact copies asserted at medium priority — `:6621-6623`, `:6633-6635`, `:6654-6656`; partial failure reports removed and failed counts and excludes failed bytes (`:8638-8675`); root-emptied race and empty-root copies are exercised (`:8713-8775`).
- **No `NSAlert`:** every save outcome asserts `_errorAlert == nil` (`:8036`, `:8155`, `:8234`, `:8297`, `:8366`), and delete never presents one. No save/delete path calls `NSWorkspace`; the delete window's `reveal-delta=0` is asserted (`:8545`, journey `:934-938`).
- **Loading/in-flight:** the save panel is the only in-flight state; a second invocation is ignored (`:6424-6428`) and the driver asserts exactly one presentation (`:8148`).
- **Clearing cached sources after delete:** all six references are cleared and asserted (`:6664-6671`, `:8538-8544`), so Copy, Save, and Inspect reflect the deletion immediately.
- **Accessibility priority:** every new outcome uses `NSAccessibilityPriorityMedium` (`:6421`, `:6561`, `:6574`, `:6623`, `:6635`, `:6645`, `:6656`, `:6675`); no high-priority announcement or alert sound is added.

**WARNING — stale accessible name when armed:** `_deleteAllMenuItem.accessibilityLabel` is set once (`:3480`) and never updated alongside the `(Confirm)` title. The visual channel and the one-time announcement are correct, but the persistent accessible name for the armed item is not. See fix 1.

**WARNING — panel copy/defaults unverified:** no test asserts `panel.title`, `panel.message`, `panel.prompt`, `canCreateDirectories`, `directoryURL`, or `nameFieldStringValue`. The test seam replaces `panel.URL` and ends the sheet, so the rendered panel strings are only code-reviewed. The default `support-report-YYYYMMDD-HHMMSS` format is likewise unverified. See fix 3.

**WARNING — save-folder display edge case:** `saveFolderDisplayName:` (`:6456-6461`) falls back to `displayNameAtPath:` only when `lastPathComponent.length == 0`. For the filesystem root, `NSURL.lastPathComponent` is `/`, so the contract's "empty or root last component falls back to the folder's display name" is not fully implemented. Low likelihood (the panel must return `/`), but the case is specified.

**Minor — "disabled invocation performs no I/O":** the contract says a disabled invocation performs no I/O. The save path performs a bounded read to decide the unavailable copy (`:6417-6418`), and the delete path enumerates the root (`:6626-6630`). These are read-only derivations, and AppKit normally prevents invoking a disabled item at all, but a strict reading of the contract is not met. Recommend amending the sentence to "no write or destructive I/O" rather than changing the code.

**Minor — arm survival across a menu update is implicit, not asserted:** `validateMenuItem:` re-derives the armed title from `_deleteAllArmed` (`:4269-4272`), and the driver arms and confirms back-to-back without an intervening validation/menu update. The plan's must-have "arm survives menu close and reopening" is satisfied by inspection but not directly exercised. Add an explicit `[self validateMenuItem:_deleteAllMenuItem]` between arm and confirm in the delete-all driver.

---

## Registry Safety

Not applicable. `shadcn_initialized: false`, there is no `components.json`, the UI-SPEC declares `Tool: none`, and the phase adds no third-party registry blocks or external UI dependency. Registry audit skipped by design.

---

## Open Question for the Maintainer

The save sheet's "file URL treated as a folder" model is an accepted research correction recorded in `18-CONTEXT.md`, but the UI-SPEC still says "directory-selection save panel," which AppKit does not offer. Decide whether to (a) keep the current model and amend the contract/copy to describe naming a destination folder, or (b) redesign the flow (for example, an `NSOpenPanel` in `canChooseDirectories` mode followed by a name prompt). The current implementation is internally correct; the contract wording is what is out of step.

---

## Files Audited

- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-UI-SPEC.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-CONTEXT.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-01-PLAN.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-02-PLAN.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-03-PLAN.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-01-SUMMARY.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-02-SUMMARY.md`
- `.planning/workstreams/macos-player/phases/18-save-retention-and-verification/18-03-SUMMARY.md`
- `src/macos-host/LFHostApplication.m` (menu construction, `validateMenuItem:`, save action/panel/completion, delete action, announcement helper, save/delete test drivers)
- `src/macos-host/LFSupportReportExport.h` / `.m` (bounded read and pair publication, inspected via grep)
- `src/macos-host/LFHostDiagnosticsStore.h` / `.m` (enumerate/prune/delete enumeration, inspected via grep)
- `tests/installed-macos-host/run-native-diagnostics.sh` (save, retention, delete, and save-failure-record journeys; 27-journey count)
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` (store/export unit matrix, inspected via grep)
- `tests/installed-macos-host/diagnostics_evidence.py` (verify-save surface, inspected via grep)
