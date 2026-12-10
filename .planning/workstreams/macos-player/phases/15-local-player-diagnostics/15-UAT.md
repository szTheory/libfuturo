---
status: testing
phase: 15-local-player-diagnostics
source: [15-VERIFICATION.md]
started: 2026-12-10T00:35:00Z
updated: 2026-12-10T00:35:00Z
---

## Current Test

number: 1
name: Game menu and footer state through a capture
expected: |
  The Game menu shows Start Diagnostics when idle and Stop Diagnostics while recording; the footer reads `● Diagnostics: Recording` only while active, placed before the trailing `Audio: On|Muted` suffix, with no clipping at the minimum window size; the battery-save warning still shows the indicator when present.
awaiting: user response

## Tests

### 1. Game menu and footer state through a capture
expected: The Game menu shows Start Diagnostics when idle and Stop Diagnostics while recording; the footer reads `● Diagnostics: Recording` only while active, placed before the trailing `Audio: On|Muted` suffix, with no clipping at the minimum window size; the battery-save warning still shows the indicator when present.
result: [pending]

### 2. Red-button window close finalizes and reveals
expected: Start a capture, then close the main window with the red close button (not Cmd-Q). The capture finalizes to status `complete`, INCOMPLETE and events.jsonl are gone, and Finder opens the bundle.
result: [pending]

### 3. Reveal-failure alert is not dropped behind another alert
expected: Force a reveal failure (or inspect the code path) and confirm the `Diagnostics saved` reveal-failure alert appears with a single Dismiss Error button after an active sheet dismisses, rather than being silently dropped.
result: [pending]

## Summary

total: 3
passed: 0
issues: 0
pending: 3
skipped: 0
blocked: 0

## Gaps
