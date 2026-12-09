# Phase 15 — UI Review

**Audited:** 2026-12-09
**Baseline:** `15-UI-SPEC.md` (status: approved; native AppKit contract)
**Screenshots:** Not captured — native macOS AppKit surface, no browser/Playwright route. Code-and-artifact audit of the implemented menu item, footer segment, alerts, and accessibility output, per the scoped objective.
**Interaction captures:** off (`workflow.ui_interaction_capture` false). Interaction findings below are code-derived and say so.

> Surface under review is deliberately two visible things: one `Game` menu item and one conditional footer segment, plus the start/write/reveal alerts and the `summary.txt` inspection surface. There is no shadcn/registry surface; registry audit not applicable.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | Every UI/alert/announcement/summary string matches the contract verbatim; `summary.txt` is not line-wrapped at the declared 80 columns, and the footer segment order contradicts the Interaction Contract. |
| 2. Visuals | 4/4 | Game display remains the focal point; recording state is one `systemRed` filled-circle glyph plus text, no animation, no new icon-only controls; reserved footer width prevents clipping. |
| 3. Color | 4/4 | Exactly one accent use — `systemRed` on the `●` glyph (LFHostApplication.m:2824); all other text uses semantic `labelColor`; no hardcoded hex/rgb in the diagnostics surface. |
| 4. Typography | 4/4 | No new size, weight, family, tracking, or casing; system 13 pt label inherited, Title Case menu titles, two declared sizes/two weights preserved. |
| 5. Spacing | 4/4 | Declared geometry preserved exactly (label x=16/y=12/h=20, buttons y=8/h=28, 8 pt gap, band 40, inset 12) and the three-space separator convention is reused (LFHostApplication.m:2692, 3075-3082). |
| 6. Experience Design | 3/4 | Full state/lifecycle coverage and accessibility announcements, but the clean-stop/limit announcement is posted before reveal success is known, and a reveal-failure alert is silently suppressed if a failure alert is already presented. |

**Overall: 22/24**

---

## Top 3 Priority Fixes

1. **`summary.txt` is not line-wrapped at 80 columns** — `LFHostDiagnostics.m:1007-1008` joins logical lines with `\n` only, so the privacy line (~180 chars), `App:`/`Content:` lines, and others exceed the declared 80-column wrap on the primary inspection surface. Long unbroken lines force horizontal scrolling / poor readability in Finder preview and editors. Fix: wrap each logical line at 80 columns when composing `summaryTextWithStatus:` (keep the logical lines intact for the verifier), or explicitly amend the UI-SPEC copy contract to "soft-wrapped by the viewer."

2. **Footer recording segment is placed on the wrong side of the `Audio:` suffix** — the Interaction Contract says "Keep the existing `Audio: On|Muted` suffix **after** the diagnostics segment," but `LFHostApplication.m:2692` and `:2815` append the segment after `Audio: On`. The full line reads `… Audio: On   ● Diagnostics: Recording`, so `Audio:` is no longer the suffix. The Copywriting Contract's "appended" wording and the Plan's "keeping the Audio suffix" are internally ambiguous, so either reconcile the contract or insert the segment before `Audio:` (one-line composition change; update the success-test expectation at `:5390-5391` accordingly).

3. **Reveal/announcement sequencing and alert suppression on failure** — `finalizeDiagnosticsWithReason:` posts "Diagnostics saved. Showing the bundle in Finder." before `revealDiagnosticsBundleURL:` runs (`LFHostApplication.m:4981-4997`), so a failed reveal yields a contradictory announcement, and `presentDiagnosticsAlert:` early-returns when `_errorAlert != nil` (`:5182-5183`), so a reveal-failure alert raised after a write-failure alert is silently dropped. Fix: reveal first (or gate the "Showing the bundle" wording on a reveal success flag), and queue/aggregate the two alerts rather than dropping the second.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

Verified verbatim against the UI-SPEC (all strings confirmed present in the shipped `libfuturo_player` binary):

- Menu titles: `Start Diagnostics` / `Stop Diagnostics` — `LFHostApplication.m:3202`, `:3952`, `:3955`.
- Footer segment: `● Diagnostics: Recording` with the three-space separator — `LFHostApplication.m:2692`, `:2815`.
- Start alert: title `Could not start diagnostics`; body matches character-for-character — `:5189-5193`.
- Write alert: `Diagnostics stopped` + exact body — `:5196-5200`.
- Reveal alert: `Diagnostics saved` + exact body including the U+2026 ellipsis and `~/Library/Application Support/libfuturo/diagnostics` — `:5202-5207`.
- Single `Dismiss Error` button on every alert — `:5209`.
- Announcements: start `Diagnostics recording started.` (`:5157`), clean stop `Diagnostics saved. Showing the bundle in Finder.` (`:4985`), limit `Diagnostics stopped at the capture limit. Saved and shown in Finder.` (`:4986`); priorities medium/medium/high match the contract (`:4987-4988`, `:5217-5218`).
- `summary.txt` lines 1–11 match the required order/copy, including the two empty-state lines and the privacy/sharing lines — `LFHostDiagnostics.m:972-1006`.

Findings:

- **WARNING — 80-column wrap missing.** UI-SPEC: "Plain UTF-8 text, 13 pt equivalent, line-wrapped at 80 columns." `LFHostDiagnostics.m:1007-1008` emits logical lines joined by `\n` with no wrapping; several lines exceed 80 columns. This is the primary user inspection surface, so it is a real copy presentation deviation.
- **WARNING — footer segment order.** The Interaction Contract requires the `Audio: On|Muted` suffix after the diagnostics segment; implementation appends the segment after `Audio:` (`:2692`, `:2815`). Contract ambiguity (Copywriting Contract says "appended"), but as written the code contradicts the Interaction Contract sentence.
- **Note — dead spec row.** UI-SPEC allows `Ended: unknown` "when incomplete," but an interrupted capture has no `summary.txt`, so that branch is unreachable. Harmless; align the contract text.

### Pillar 2: Visuals (4/4)

- Focal point preserved: the emulator display is untouched; diagnostics adds only a menu item and a footer segment.
- Recording state is conveyed by a `systemRed` filled-circle glyph plus the words `Diagnostics: Recording`; the word is not red and no background/accent is added (`:2813-2827`). This matches "accent reserved for the single filled-circle glyph."
- No icon-only buttons, no toolbar, no sheet, no pulsing dot, no timer, no animation — all out-of-scope visual additions were avoided.
- Footer width is reserved across idle-muted, idle-on, and recording variants at creation (`:2752-2764`, `:3063-3066`), and the label frame equals the reserved width (`:3075-3077`), so the segment cannot clip or wrap at the minimum width.
- Visual hierarchy is appropriate for a spartan player: the display dominates, the footer is secondary, and the red dot is a small tertiary state marker without competing with gameplay.

### Pillar 3: Color (4/4)

- Exactly one accent usage in the diagnostics path: `[NSColor systemRedColor]` applied only to the `●` range of the attributed footer (`LFHostApplication.m:2821-2826`).
- All other footer text is `[NSColor labelColor]`; idle/footer/alert colors are inherited semantic AppKit colors.
- No hardcoded hex, `rgb()`, or `redColor` (non-semantic) usage in the diagnostics surface.
- 60/30/10 is preserved: dominant black display unchanged, secondary window/footer chrome unchanged, accent (10%) reduced to a single glyph. The recording state is never color-only (the words are always present).

### Pillar 4: Typography (4/4)

- No font size, weight, family, tracking, or casing rule is introduced. The footer is `[NSTextField labelWithString:]` inheriting the system 13 pt label font (`:3031-3032`).
- Menu titles use Title Case exactly as the existing menu: `Start Diagnostics`, `Stop Diagnostics`.
- The `●` glyph is part of the existing label string, not a new type role; the accessible label omits it (`:2828-2829`).
- Declared contract (11 pt / 13 pt, weights 400 / 600) is respected: no new size, no artificial larger diagnostics state.

### Pillar 5: Spacing (4/4)

- Declared geometry preserved: footer label origin `x=16`, `y=12`, height `20` (`:3075-3077`); buttons `y=8`, height `28`; 8 pt gap (`:3078-3082`); footer band `40`; display inset `12` (`:3084-3086`).
- Diagnostics separator uses the existing three-space convention (`:2692`) rather than a divider, box, or badge.
- Minimum content width includes the longest recording footer variant, so it does not change when recording starts; the success journey asserts the reserved width is unchanged (`:5392-5393`).
- No arbitrary/undeclared spacing values were added in the UI. (The 80-column summary-format deviation is recorded under Copywriting, not spacing.)

### Pillar 6: Experience Design (3/4)

Coverage is strong:

- **Disabled/empty state:** `Start Diagnostics` is disabled until `canOperateGame` (which requires a `Ready` content state, no open panel, no error alert, and a stable generation) and while already active; `Stop Diagnostics` is enabled only while active — `:3928-3934`, `:3950-3957`. Off by default and never persisted.
- **Loading:** synchronous local directory/writer setup with immediate failure feedback; no spinner (matches contract).
- **Error states:** start/write/reveal alerts reuse the existing `NSAlert` + `beginSheetModalForWindow:` + `_errorAlert` pattern; failures are announced at high priority (`:5182-5233`, `:5217-5218`).
- **Lifecycle:** stop (`:4699-4705`), limit auto-finalize (`:4918-4952`), open-new-content finalize-before-replace (`:6651-6658`), and quit finalize-before-reply (`:8481-8487`) all clear the footer and restore the menu title; the write-failure path retains evidence and reveals it.
- **Accessibility:** footer `accessibilityLabel` includes `Diagnostics: Recording` without the glyph, `accessibilityValue` stays the audio state, and `NSAccessibilityValueChangedNotification` is posted on state change (`:2828-2834`, `:5001-5005`).

Findings:

- **WARNING — announcement precedes reveal outcome.** The clean/limit announcement ("Showing the bundle in Finder") is posted at `:4981-4989` before `revealDiagnosticsBundleURL:` at `:4990-4992`. If reveal fails, the user hears a false success followed by the reveal-failure alert.
- **WARNING — second alert suppressed.** `presentDiagnosticsAlert:` returns early when `_errorAlert != nil` (`:5183`), so when a write failure already raised an alert and the subsequent reveal also fails, the reveal-failure alert never appears. Evidence is revealed but the guidance ("Go > Go to Folder…") is lost.
- **Note — silent failure with no window.** `presentDiagnosticsAlert:` also returns early when `_window == nil` (`:5183`); a start failure with no window produces no feedback. Edge case only.
- **Note — transient state skew on auto-stop.** `diagnosticsDidReachStopReason:` clears `_diagnosticsActive` synchronously and dispatches finalize (`:4918-4951`), so the menu title can flip to `Start Diagnostics` one run-loop before the footer clears. Not user-observable at normal run-loop speed.
- **Note — attributed dot can be stripped by width re-measure.** `maximumAudioFooterWidth` restores the label via `stringValue` (`:2756-2763`), which drops the red-dot attributed styling if called while recording. In production this is only reachable on a presentation change (not mid-capture), and today's call sites that hit it while recording are test-only; flag as robustness, not a shipped defect.

---

## Files Audited

- `$HOME/projects/libfuturo/src/macos-host/LFHostApplication.m` — menu construction (`3199-3206`), `validateMenuItem:` toggle (`3950-3957`), enablement (`3928-3934`), toggle/stop (`4687-4705`), finalize/announce/reveal (`4954-4999`), footer composition (`2663-2692`, `2808-2841`), width reservation (`2752-2765`), footer geometry (`3075-3086`), alerts (`5182-5233`), reveal (`5161-5180`), lifecycle hooks (`6651-6658`, `8481-8487`), accessibility announcements (`3796-3818`, `5157-5158`), test hooks (`5238-5257`), test journeys (`5379-5700`).
- `$HOME/projects/libfuturo/src/macos-host/LFHostDiagnostics.m` — `summary.txt` composition (`966-1009`), bundle timestamp/collision (`485-508`), 0700/0600 modes (`340-373`, `540-546`, `903-906`).
- `$HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-UI-SPEC.md` — design contract.
- `$HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-CONTEXT.md` — scope/decisions.
- `$HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-01-SUMMARY.md`, `15-02-SUMMARY.md`, `15-03-SUMMARY.md`, `15-04-SUMMARY.md` — what was built.
- `$HOME/projects/libfuturo/.planning/workstreams/macos-player/phases/15-local-player-diagnostics/15-02-PLAN.md` — intended control surface.
- Shipped artifact `$HOME/projects/libfuturo/build/macos-player-nes/libfuturo_player.app/Contents/MacOS/libfuturo_player` — confirmed `Start Diagnostics`, `Stop Diagnostics`, `Diagnostics: Recording`, `Could not start diagnostics`, `Dismiss Error`, and the UTF-16 reveal path are present; `--test-diagnostics` and `LF_MACOS_HOST_TESTING` absent.
