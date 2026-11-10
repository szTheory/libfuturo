---
phase: 02-real-browser-host
reviewed: 2026-11-10T09:19:21Z
depth: deep
files_reviewed: 4
files_reviewed_list:
  - scripts/check-browser-host-worktree.sh
  - tests/browser/cdp.mjs
  - tests/web-consumer/consumer-host.js
  - tests/web-consumer/consumer.html
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 02-real-browser-host: Code Review Report

**Reviewed:** 2026-11-10T09:19:21Z

**Depth:** deep

**Files Reviewed:** 4
**Status:** clean

## Summary

Reviewed the browser-host source changes from `19023ec` through `7c6198e` in `tests/web-consumer/consumer-host.js` and `tests/browser/cdp.mjs`. No actionable source findings remain. The earlier WR-01 is addressed: recognized gameplay keydowns prevent defaults before repeat filtering (`consumer-host.js:842-847`), and the browser route checks repeated ArrowDown does not scroll (`cdp.mjs:556-561`) while the scenario gate requires that result (`cdp.mjs:207-219`).

The earlier WR-02 is addressed: the Start failure path retires queued audio, suspends a running context, reports the Start-specific retry status, and updates controls (`consumer-host.js:768-80`). Its route checks drained queue state, suspension, exact status, and successful retry (`cdp.mjs:698-730, 817-821`). The earlier WR-03 is addressed: the handler snapshots whether a session already exists, preserves that session in the paused state after Resume failure, reports Resume-specific status, and leaves controls retryable (`consumer-host.js:729, 772-80`). The route checks unchanged progress/advance counts, exact status, and successful retry (`cdp.mjs:753-826`), and the scenario gate requires those results (`cdp.mjs:223-238`).

The current uncommitted responsive-layout, browser-assertion, and evidence-preservation changes were also reviewed in `tests/web-consumer/consumer.html`, `tests/browser/cdp.mjs`, and `scripts/check-browser-host-worktree.sh`. The mobile route checks a 320px viewport, no document overflow, and the warning inside the main content; the 672px route checks the warning beside Stop and the intended 8px spacing. Screenshot capture clips to `#session-controls`, uses fixed internal filenames, rejects empty images, and the wrapper preserves only the two named PNGs with `cp -p`. The preserved screenshots show only those controls: mobile is 320×208 and desktop is 672×80; both files are mode 0600.

The latest preserved pinned-browser UI route is `build/browser-host-worktree/host-ui-20261110T091201Z-52080/browser-report.json` with `status: browser-pass` on Chrome for Testing 157.0.8103.50. Its snapshot records checkout `7c6198e` plus synthetic tree `f84c847edbc7027e965d160300008e1df6b6e194`, which includes the dirty worktree snapshot. All three new assertions (`narrow_warning_no_overflow`, `stop_warning_beside_stop`, `spacing_contract`) pass, and the report names both screenshots. The served HTML SHA-256 matches the current `consumer.html`; the reported host-controller SHA-256 matches the current `consumer-host.js`. I visually inspected both images. Earlier same-day UI evidence at `host-ui-20261110T090146Z-42239` failed the beside-Stop and spacing assertions; the later passing snapshots reflect the current responsive CSS. No tests were run during this review; these are preserved execution results inspected as evidence.

The older preserved browser reports predate the earlier fixes: the input report from `f6c0f844` has `repeat_ignored` but no `repeat_default_prevented`, and the older audio report also predates those fixes. A final `host-input-audio` route passed with the failed-Start cleanup, failed-Resume preservation, exact retry status and successful trusted retry assertions enabled. Its snapshot tree (`e84f0c508b86e9b6e5b74a3a757c50b90474c4f7`) exactly matches commit `7c6198e`; the report is preserved at `build/browser-host-worktree/host-input-audio-20261110T083841Z-6162/browser-report.json`. These are execution results, separate from this source review.

## Narrative Findings (AI reviewer)

All prior findings in this focused scope are resolved. No new actionable issues were found.

---

_Reviewed: 2026-11-10T09:19:21Z_

_Reviewer: the agent (gsd-code-reviewer)_

_Depth: deep_
