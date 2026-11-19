# Phase 03 — UI Review

**Audited:** 2026-11-19  
**Baseline:** Approved `03-UI-SPEC.md` (native AppKit Game > Select contract)  
**Screenshots:** Not captured — native AppKit rendering was unavailable under the no-launch instruction. No browser ports were probed; browser captures do not apply to this native menu.  
**Interaction captures:** off (workflow.ui_interaction_capture is false)

This was a read-only source and recorded-evidence audit. No app was launched and no tests were run. The prior native AppKit run recorded in `03-04-SUMMARY.md` and `03-VERIFICATION.md` is used as evidence, not represented as a new capture.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 4/4 | `Select` and its Game menu path match the contract; AppKit enabled state communicates availability. |
| 2. Visuals | 3/4 | Standard native menu construction and order are verified in source; rendered appearance was not observed. |
| 3. Color | 4/4 | The menu uses AppKit rendering and has no app-specific color treatment. |
| 4. Typography | 4/4 | The menu item uses the system menu font; no custom menu typography is assigned. |
| 5. Spacing | 4/4 | The action adds a native menu row and does not set custom spacing or geometry. |
| 6. Experience Design | 3/4 | Readiness, pause, dispatch, pulse, and PAL exclusion are covered; the exact session-replacement race is not injected. |

**Overall: 22/24**

---

## Top 3 Priority Fixes

1. **Close the native visual evidence gap when an approved capture is available** — rendered row appearance, focus treatment, and placement cannot be confirmed from source alone — capture the Game menu in the native app and retain it with the phase review.
2. **Exercise menu dispatch during session replacement** — a stale action could be sensitive to validation/dispatch timing — add a bounded test barrier that replaces or stops the session between availability validation and dispatch. The current implementation rechecks session identity and capability, but the phase verification notes that this interleaving was not separately injected.
3. **Add a keyboard/VoiceOver smoke assertion for the menu path** — source checks establish the item label and role, but do not establish the spoken hierarchy or observed native keyboard navigation — verify that the action is announced as Game > Select and remains navigable without a shortcut.

These are WARNING-level evidence improvements. No BLOCKER was found in the source or recorded interaction results.

---

## Detailed Findings

### Pillar 1: Copywriting (4/4)

- **PASS:** The visible item title and explicit accessibility label are both `Select`; the native Game menu provides the `Game > Select` path. The AppKit test seam asserts the title, label, menu-item role, and position in `src/macos-host/LFHostApplication.m:2413`.
- **PASS:** No additional error, confirmation, or empty-state copy was introduced. The contract assigns availability to the item's disabled state; the player guide explains the profile, pulse behavior, and generated-fixture limits in `docs/native-macos-host.md:93`.

### Pillar 2: Visuals (3/4)

- **PASS:** The implementation uses ordinary `NSMenuItem` instances and places Select between Reset and Pause. The native test checks item order and default off state in `src/macos-host/LFHostApplication.m:1451` and `src/macos-host/LFHostApplication.m:2430`.
- **WARNING:** No native screenshot or live menu inspection was possible under the no-launch constraint. Source and prior AppKit assertions do not prove the rendered appearance, focus ring, or actual row layout. Keep this pillar at 3 until a native visual capture is available.

### Pillar 3: Color (4/4)

- **PASS:** The Select item is a standard AppKit menu item with no custom tint, background, or attributed title in `src/macos-host/LFHostApplication.m:1458`. The only explicit black background found in this source belongs to the display layer, not the Game menu. No menu color override conflicts with the system-owned color contract.

### Pillar 4: Typography (4/4)

- **PASS:** The item receives only a plain string title and accessibility label; no menu font or fixed text size is set in `src/macos-host/LFHostApplication.m:1458`. AppKit therefore retains the system menu font and scaling behavior required by the contract.

### Pillar 5: Spacing (4/4)

- **PASS:** Select is inserted as one native menu row between the existing Reset and Pause items. The implementation adds no separator, custom row height, view geometry, or spacing value in `src/macos-host/LFHostApplication.m:1451`. AppKit owns menu metrics as specified.

### Pillar 6: Experience Design (3/4)

- **PASS:** `canSelectGame` requires ready content, active steady updates, no pause or pending pause request, and a session that supports Select; `validateMenuItem:` uses the same predicate. The action checks readiness and session identity again before queueing in `src/macos-host/LFHostApplication.m:1827` and `src/macos-host/LFHostApplication.m:2096`.
- **PASS:** The session strips Select from held input, adds one pending pulse at the serialized sample boundary, and clears it only after `LF_OK` with one actual guest unit in `src/macos-host/LFHostSession.m:440`. The PAL build omits the item, and the test seam asserts that absence in `src/macos-host/LFHostApplication.m:2413`.
- **PASS (recorded):** `03-04-SUMMARY.md` records the native `native_open_retry` run passing through the actual AppKit target/action, one asserted advance, release on the next advance, disabled pause state, rejected direct dispatch while paused, and resume. `03-VERIFICATION.md` records PAL absence and session lifecycle coverage.
- **WARNING:** The recorded phase verification explicitly says the session-replacement interleaving was guarded in code but not separately injected (`03-VERIFICATION.md:154`). Add the bounded race case before treating that edge as behaviorally verified.

---

## Files Audited

- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-UI-SPEC.md`
- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-CONTEXT.md`
- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-01-PLAN.md` and `03-01-SUMMARY.md`
- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-02-PLAN.md` and `03-02-SUMMARY.md`
- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-03-PLAN.md` and `03-03-SUMMARY.md`
- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-04-PLAN.md` and `03-04-SUMMARY.md`
- `.planning/workstreams/macos-player/phases/03-a78-console-select/03-VERIFICATION.md`
- `src/macos-host/LFHostApplication.m`
- `src/macos-host/LFHostSession.m`
- `src/macos-host/LFHost.h`
- `tests/installed-macos-host/LFHostInputTests.m`
- `tests/installed-macos-host/run-native-open-retry.sh`
- `docs/native-macos-host.md`
- `scripts/check-macos-player.sh`

