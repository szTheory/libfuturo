# Current-source UI polish and readiness follow-up

**Recorded:** 2026-11-22 UTC  
**Scope:** Source-level UI contract fixes and local API 7 readiness only. This is an additive follow-up to the v2.3 audit, not Mac UI or gameplay qualification.

## Source changes

- Raised `.button-small` to the UI-SPEC minimum height of 44px.
- Aligned the profile label and selected-file status with the accepted copy.
- Ignore Shift-modified playfield shortcuts alongside Alt/Ctrl/Meta shortcuts.
- When a file is selected, neutralize the file-picker button so Start remains the single accented progression action.
- Track selected-file state through `data-content-ready`; the focused contract test covers selection and stop/reset.

The selected-state action hierarchy is covered by source and CSS assertions. No screenshot was captured after these changes, so that visual adjustment is not signed off by rendered evidence.

## Verification

- `node --test tests/browser/mac-player-host.test.mjs`: 19/19 passed after the final source edit.
- `scripts/check-browser-host-worktree.sh mac-player-build`: passed using a synthetic source snapshot. The pinned Emscripten API 7 package and relocated public consumer passed, and all six browser assets built. The build and consumer reports are preserved alongside this note.
- One pinned Linux/amd64 Headless Chrome 157.0.8103.50 run in network-disabled Docker reached API 7 runtime readiness and admitted the generated fixture. Start became enabled but was not clicked. No failed page requests or browser exceptions were reported; both containers and the browser process were confirmed retired.
- `node tests/browser/api7-headless-readiness.mjs --verify-report build/browser-api7-readiness/ui-polish-20261122T0319Z/diagnostic.json`: passed on the original report path. The evidence copy is byte-identical; its SHA-256 is `38a4a68356a03a53317e63e2481aafa31328206c63ac36447f3b671b088aa4be`.

The source snapshot is revision `f1824d3c341f2c6b1e99f940dc8b188b48c04c79`, tree `3ad0f4ec096012553cbe2bc0368dc0fe6e509bd6`; its checkout HEAD was `0aa6378f4846598826c712e55cb4ade0b821b5d1`. The browser report binds the player bundle, build report, consumer report, browser archive, generated fixture, and container cleanup.

## Limits

- Native macOS qualification: `not_run`; rendered UI signoff: `not_run`.
- Actual 200% browser zoom, keyboard journey, screen-reader behavior, playback, audio, session lifecycle, and hosted exact-source status remain unqualified.
- The Keychain prompt's source is still unknown. This Linux container run had no access to macOS Keychain and does not clear the native-launch stop.

Report SHA-256 values:

- `11-ui-polish-mac-player-build.json`: `76fc75df1dae49b969846f84db57e6aa2d3e83fd4dfa2f01efbf567169ef5853`
- `11-ui-polish-api7-consumer.json`: `382d7fef8ccfa031854c7e2ffe81e5e1a70965fdd8b2aea5f3116d440d7ce72f`
- `11-ui-polish-api7-headless-readiness.json`: `38a4a68356a03a53317e63e2481aafa31328206c63ac36447f3b671b088aa4be`
