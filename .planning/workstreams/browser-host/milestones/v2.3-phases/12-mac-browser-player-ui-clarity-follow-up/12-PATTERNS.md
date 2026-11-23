# Phase 12: Mac Browser Player UI Clarity Follow-up - Pattern Map

**Mapped:** 2026-11-22  
**Files analyzed:** 7 existing files expected to change  
**Analogs found:** 7 / 7

Phase 12 extends existing static page markup, CSS, browser state rendering, Node tests, and the installed-player evidence route. No new product module or dependency is needed. All named source analogs below were verified as git-tracked.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| examples/web-player/index.html | component / page markup | request-response | Same page, current picker and action groups | exact |
| examples/web-player/player.css | component / presentation | transform (DOM state to layout) | Same stylesheet, current action/picker rules | exact |
| examples/web-player/player.mjs | controller | event-driven | Same controller, updateControls() | exact |
| tests/browser/mac-player-host.test.mjs | test | event-driven | Same Node DOM harness and state assertions | exact |
| tests/browser/mac-player.mjs | test / browser qualification harness | event-driven, file-I/O | Same installed-player route and viewport screenshots | exact |
| tests/browser/mac-player-build.test.mjs | test | file-I/O / source-contract checks | Same static route and preservation assertions | exact |
| scripts/check-browser-host-worktree.sh | utility / evidence wrapper | batch, file-I/O | Same evidence preservation allowlist | exact |

## Pattern Assignments

### examples/web-player/index.html (page markup, request-response)

**Analog:** examples/web-player/index.html (same page; tracked)

The supported-profile text currently lives in the page header, separate from the picker. The picker has a native label and an initial aria-describedby list. Place the fixed profile hint next to that picker and reference its unique ID in the input's initial description:

~~~html
<header class="page-header">
  <h1>Atari 7800</h1>
  <p class="profile">Atari 7800 · NTSC</p>
</header>
...
<p id="file-help" class="body-copy">
  Choose a local .a78 file to begin. Its bytes stay in memory for this tab and are not uploaded or saved.
</p>
<label class="file-label" for="content-file">Choose local .a78 file</label>
<input
  id="content-file"
  class="file-input"
  type="file"
  accept=".a78"
  data-content-ready="false"
  aria-describedby="file-help file-error"
  disabled
/>
<p id="file-replacement-help" class="fine-print" hidden>
  Choosing another file ends this session and discards gameplay progress.
</p>
<p id="file-error" class="error" hidden></p>
~~~

Source: examples/web-player/index.html:14-16,26-42.

The existing session, console, and audio regions already express the required semantic grouping. Reuse them and preserve their IDs and button handlers:

~~~html
<div class="session-actions" aria-label="Session actions">
  <button id="start-session" class="button button-primary" type="button" disabled>Start session</button>
  <button id="resume-session" class="button" type="button" hidden>Resume session</button>
  <button id="pause-session" class="button" type="button" hidden>Pause session</button>
  <button id="stop-session" class="button button-stop" type="button" hidden>Stop session</button>
</div>
...
<div id="console-actions" class="console-actions" aria-label="Atari 7800 controls" hidden>
  <button id="reset-console" class="button" type="button">Reset</button>
  <button id="select-console" class="button" type="button">Select</button>
</div>
<div class="audio-status">
  <p id="audio-copy">Audio starts when you start a session.</p>
  <button id="resume-audio" class="button button-small" type="button" hidden>Resume audio</button>
</div>
~~~

Source: examples/web-player/index.html:44-72. The static primary class on Start is the markup precedent; Pause/Resume emphasis must follow session state in the controller.

### examples/web-player/player.css (presentation, DOM state to layout)

**Analog:** examples/web-player/player.css (same stylesheet; tracked)

Native picker and selector-button rules already preserve a 44px minimum height and selected-file styling. Keep those base rules and add only the approved compact spacing inside the existing narrow breakpoint:

~~~css
.file-input { display: block; width: 100%; min-width: 0; min-height: 44px; color: var(--text); }
.file-input::file-selector-button {
  min-height: 44px;
  margin-right: var(--gap-sm);
  padding: 8px 12px;
  ...
}
...
@media (max-width: 360px) {
  .page { padding: var(--gap-sm); }
  .controls-panel { padding: var(--gap-sm); }
  .session-actions, .console-actions { gap: var(--gap-sm); }
  .button { max-width: 100%; }
  .screen-frame { padding: var(--gap-xs); }
}
~~~

Source: examples/web-player/player.css:69-80,156-162. At the narrow breakpoint, the approved adjustment is selector-button padding of 8px on each side and a 4px right margin, retaining the 44px minimum. Existing text rules do not impose no-wrap behavior, so helper, status, and profile copy can wrap naturally.

The two action families already wrap as flex rows; Stop uses the secondary base style, while .button-primary is the established emphasized treatment:

~~~css
.session-actions, .console-actions {
  display: flex;
  flex-wrap: wrap;
  gap: var(--gap-sm);
  margin-top: var(--gap-md);
}
.console-actions[hidden] { display: none; }
...
.button-primary { border-color: var(--accent); background: var(--accent); color: #101820; }
.button-stop { border-color: #8797a3; }
~~~

Source: examples/web-player/player.css:90-96,108-113. Keep the explicit hidden override: default flex display must not reveal a hidden console group.

### examples/web-player/player.mjs (controller, event-driven)

**Analog:** examples/web-player/player.mjs (same controller; tracked)

updateControls() is the single state-derived visibility and description update point. Add the new fixed hint ID to the rebuilt description base list, and derive the Pause/Resume primary emphasis here alongside their existing visibility. Do not move this presentation state into lifecycle handlers.

~~~js
function updateControls() {
  const running = sessionState === "running";
  const resumable = sessionState === "paused" || sessionState === "hidden";
  const hasContent = hasLoadedContent;
  const selectedFile = elements.file.files?.[0];
  ...
  elements.fileReplacementHelp.hidden = !(hasContent && (running || resumable));
  const fileDescriptions = ["file-help", "file-error"];
  if (!elements.fileReplacementHelp.hidden) fileDescriptions.push("file-replacement-help");
  elements.file.setAttribute("aria-describedby", fileDescriptions.join(" "));
  ...
  elements.pause.hidden = !running;
  elements.resume.hidden = !resumable;
  elements.stop.hidden = !hasContent;
  elements.stopHelp.hidden = !hasContent;
  elements.consoleActions.hidden = !running;
}
~~~

Source: examples/web-player/player.mjs:78-101. The current function toggles hidden from session state and rebuilds aria-describedby; it does not yet toggle action classes. Keep the class update colocated with these state calculations and retain Stop as secondary.

### tests/browser/mac-player-host.test.mjs (DOM/state tests, event-driven)

**Analog:** tests/browser/mac-player-host.test.mjs (same Node harness; tracked)

Tests use Node built-ins, read the shipped HTML/CSS/controller as strings, and boot a minimal fake DOM. The existing state test checks empty/ready/running/paused visibility and description changes:

~~~js
test("console actions remain hidden until the guest is running", async () => {
  const harness = await readyHarness();
  ...
  assert.equal(harness.elements.get("#content-file").getAttribute("aria-describedby"), "file-help file-error");
  assert.equal(harness.elements.get("#console-actions").hidden, true);
  ...
  assert.equal(harness.elements.get("#content-file").getAttribute("aria-describedby"),
    "file-help file-error file-replacement-help");
  assert.equal(harness.elements.get("#console-actions").hidden, false);
  ...
  assert.equal(harness.elements.get("#console-actions").hidden, true);
});
~~~

Source: tests/browser/mac-player-host.test.mjs:301-329. Extend expected description strings with the fixed profile-hint ID in every state, including replacement-help state. The active replacement test at lines 331-348 verifies replacement help drops back out after a new selection.

For markup/CSS contracts, current tests assert page copy, class markup, native selector styles, and selected-file state directly:

~~~js
assert.match(PLAYER_HTML, /<p class="profile">Atari 7800 · NTSC<\/p>/);
assert.match(PLAYER_HTML, /id="start-session" class="button button-primary"/);
assert.match(PLAYER_CSS, /\.file-input::file-selector-button\s*\{[^}]*background:\s*var\(--accent\)/s);
...
assert.equal(fileInput.dataset.contentReady, "true");
~~~

Source: tests/browser/mac-player-host.test.mjs:435-456. Reuse these assertions for the fixed profile hint, compact selector rule, and state-specific primary emphasis. Existing FakeElement models attributes and hidden; it has no classList implementation, so a runtime class assertion would require a small fake-DOM extension or an equivalent source/style contract assertion.

### tests/browser/mac-player.mjs (browser qualification harness, event-driven and file-I/O)

**Analog:** tests/browser/mac-player.mjs (same installed-player route; tracked)

The route already exercises a live running session and console input before pausing, stopping, and reopening. That running window is the safe point for the added action capture: insert it before the Pause click at the current line 653, while Pause, Stop, Reset, and Select are visible. The selected fixture remains in the native picker then, so capture only the lower action region and exclude the picker row.

~~~js
await click(pageCdp, "#pause-session");
const paused = await evaluate(pageCdp,
  "({status:document.querySelector('#player-status').textContent, resume:!document.querySelector('#resume-session').hidden, pauseHidden:document.querySelector('#pause-session').hidden})");
assert(paused.status.includes("paused") && paused.resume && paused.pauseHidden, "Pause did not expose an explicit Resume action");
~~~

Source: tests/browser/mac-player.mjs:653-657. Capture before this transition, after confirming the player is running.

Current viewport captures reset scroll, save PNGs with mode 0600, and record a filename plus SHA-256 in the report:

~~~js
await scrollPageToTop(pageCdp);
const narrowShot = await pageCdp.send("Page.captureScreenshot", {
  format: "png", fromSurface: true, captureBeyondViewport: false
});
const narrowShotPath = path.join(path.dirname(REPORT_PATH), "mac-player-320.png");
await writeFile(narrowShotPath, Buffer.from(narrowShot.data, "base64"), { mode: 0o600 });
report.screenshots.at_320_css_pixels = { file: path.basename(narrowShotPath),
  sha256: sha256(Buffer.from(narrowShot.data, "base64")) };
~~~

Source: tests/browser/mac-player.mjs:714-721; the default and actual-zoom captures follow the same report pattern at lines 733-737 and 789-796.

For a clipped capture, the closest concrete helper is tracked tests/browser/cdp.mjs:1865-1885: it derives a clip rectangle from getBoundingClientRect(), passes clip to Page.captureScreenshot, rejects empty bytes, writes the image, and records its filename. Reuse this method for the running-action region: after scrolling to top, start the clip at #session-actions and end after .audio-status (or the last desired action group). That rectangle excludes the native picker and its browser-controlled filename while showing the session, console, and separate audio groups. Do not copy selected filenames into the screenshot label, report, or custom text.

### tests/browser/mac-player-build.test.mjs (static route/evidence tests, file-I/O)

**Analog:** tests/browser/mac-player-build.test.mjs (same source-contract test file; tracked)

The existing route contract test counts captures and checks that each viewport image has a preceding page-top reset:

~~~js
test("each native viewport screenshot first resets browser scroll to the page top", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const captures = [...route.matchAll(/Page\.captureScreenshot/g)].map(match => match.index);
  assert.equal(captures.length, 3, "the native route captures the narrow, default, and actual-zoom viewports");
  ...
});
~~~

Source: tests/browser/mac-player-build.test.mjs:315-327. Update the current exact-three expectation for the extra crop, and distinguish the three viewport captures from the action crop so viewport-reset assertions remain scoped to viewport screenshots. Add a route assertion that the crop is derived from the action groups and excludes the picker row; add a wrapper assertion that the new screenshot is preserved.

The same file already verifies hidden-state CSS and evidence-copy behavior using source strings and regular expressions (lines 273-276 and 339-345). Keep the new checks in this Node built-in test file.

### scripts/check-browser-host-worktree.sh (evidence wrapper, batch/file-I/O)

**Analog:** scripts/check-browser-host-worktree.sh (same preservation loop; tracked)

The wrapper copies only explicitly listed Mac route evidence into the checkout's evidence directory:

~~~bash
for report in mac-player-build.json mac-player-qualification.json api7-consumer-report.json \
              api7-package-route.log player-build.log artifact-sha256.txt mac-player-fixtures \
              chrome.log mac-player-default.png mac-player-320.png mac-player-200-percent.png; do
  if [[ -f "$player_evidence/$report" ]]; then
    cp -p "$player_evidence/$report" "$destination/evidence/$report"
  fi
done
~~~

Source: scripts/check-browser-host-worktree.sh:99-105. Add the fixed running-controls crop filename to this allowlist and add a corresponding static preservation assertion in mac-player-build.test.mjs; otherwise the route may generate the screenshot but discard it during wrapper cleanup.

## Shared Patterns

### State and emphasis

**Sources:** examples/web-player/player.mjs:78-101, examples/web-player/player.css:90-113, examples/web-player/index.html:44-72  
**Apply to:** action markup, controller rendering, and host tests.

Use updateControls() as the one place that derives Pause/Resume visibility and primary emphasis from sessionState. Keep Stop available and secondary, preserve the distinct console container, and keep the audio separator/group. Retain native hidden semantics and the explicit .console-actions[hidden] { display: none; } rule.

### Accessible picker description

**Sources:** examples/web-player/index.html:26-42, examples/web-player/player.mjs:88-91, tests/browser/mac-player-host.test.mjs:301-348  
**Apply to:** picker markup, state refresh, and tests.

The input has both a static aria-describedby and a controller-rebuilt base list. Add the fixed hint ID to both locations; keep replacement help conditional. Assert the resulting ordered description in empty, ready, running, paused, and replacement-warning states. Keep hint text fixed and never echo a basename or path.

### Narrow native picker

**Sources:** examples/web-player/player.css:69-88,156-162, tests/browser/mac-player-host.test.mjs:435-456  
**Apply to:** picker CSS and source-level layout assertions.

Keep the native file input full-width with min-width: 0, retain the selector button's 44px minimum, and make the 360px rule adjust horizontal padding/margin only. Let adjacent explanatory copy wrap. Preserve the 320 CSS-pixel and actual 200% no-overflow checks in the visible route.

### Screenshot custody

**Sources:** tests/browser/mac-player.mjs:714-737,789-796, tests/browser/cdp.mjs:1865-1885, tests/browser/mac-player-build.test.mjs:315-327,339-345, scripts/check-browser-host-worktree.sh:99-105  
**Apply to:** running-state evidence capture, route contract test, and wrapper preservation.

Derive the crop from visible action elements and exclude the native input row; save a fixed-name, mode-0600 image and record only its fixed filename/hash. Update the exact screenshot-count contract and evidence allowlist together. Existing empty/320/200% page captures remain the layout evidence.

## No Analog Found

None. The source page, controller, focused tests, browser route, static route tests, and evidence wrapper all have direct tracked analogs in the existing implementation.

## Metadata

**Analog search scope:** examples/web-player/, tests/browser/, scripts/check-browser-host-worktree.sh  
**Files scanned for direct patterns:** 8, including the supporting clipped-capture helper tests/browser/cdp.mjs.  
**Tracked-source check:** all analog paths named above returned non-empty output from git ls-files -- <path>.  
**Project skill directories:** .codex/skills/ and .agents/skills/ are absent.  
**Pattern extraction date:** 2026-11-22
