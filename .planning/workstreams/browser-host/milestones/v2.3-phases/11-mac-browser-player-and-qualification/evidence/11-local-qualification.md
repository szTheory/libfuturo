# Phase 11 Local Qualification

**Current status:** The latest native Mac API 7 run passed 10/10 on source tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340`; the separate API 8 Linux/amd64 run passed 8/8 on source tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`. These are separate, preserved route rows and are not presented as a same-tree paired run. The run-owned browser, temporary HOME/profile, generated fixtures and extraction were removed; the prior foreground process was restored. The saved 320px image confirms the French picker button fits, while Chrome abbreviates the browser-owned status to “Aucun fi...er choisi”; narrow localized picker legibility remains open. Hosted exact-source binding remains pending. The native report records mock-Keychain configuration but neither OS-dialog state nor system-Keychain isolation; no reset or permission change was made.

## Latest independent route results — 2026-11-22

The API 7/API 8 workflow completed first, followed by the native Mac route after test-harness/validation-only changes. The package/player source did not change between those runs; their full worktree snapshots differ, so the reports remain separate.

| Property | API 7 native Mac | Separate API 7 consumer + API 8 Linux/amd64 |
|---|---|---|
| Result | `qualified`, 10/10 scenarios | API 7 consumer pass; API 8 `qualification-pass`, 8/8 scenarios |
| Source identity | Revision `1842f3195d2508b355a774c590791adc6872c9f7`; tree `af6ebd4b07c7640c7f90c28cab513d9e38d2b340` | Tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a` |
| Preserved evidence | [Mac route directory](11-current-source-mac-player-20261122T211657Z-46833/) | [API 7/API 8 route directory](11-current-source-api7-api8-20261122T202927Z-70627/) |
| Timing | Mac route approximately 69 seconds from wrapper/report timestamps | API 8 elapsed 75.18 seconds; pinned SDK image was reused from cache |
| Cleanup | Browser, temporary profile/HOME, fixtures, and extraction retired; prior foreground process restored | Route-owned containers and volumes absent after completion; pre-existing digest-pinned SDK image retained |

The four Mac screenshots and their report digests match. They show the action grouping and profile hint; the 320px capture also confirms the localized browser-owned file status is clipped. The separate API 8 route ran all eight scenarios. Focused browser-host tests passed 44/44 and the full workflow-contract file passed 13/13 after reconciling its expected digest with the current protected shared script. No CI dispatch occurred. The configured `scripts/check.sh` suite remains failed at 89/90 CTests on the installed macOS bundle license-notice boundary, outside this browser-host workstream.

## Earlier paired qualification — 2026-11-22 (superseded by the latest independent runs)

The earlier ordinary sandbox launch failed before the player because Chromium Crashpad startup was denied. The maintainer clarified that the shared Mac has a GUI and asked us to resolve the execution blocker. Running the existing wrapper from the available host-capable context completed both approved routes; the sandbox failure was a command-boundary issue, not an absent Mac desktop.

Commands:

```sh
scripts/check-browser-host-worktree.sh mac-player
scripts/check-browser-host-worktree.sh all
```

| Property | API 7 native Mac | API 7 consumer + API 8 Linux/amd64 |
|---|---|---|
| Result | `qualified`, 10/10 scenarios | API 7 relocated consumer pass; API 8 `qualification-pass`, 8/8 scenarios at attempt 1 |
| Tested tree | `96ba1b2d8618c70778843ea40b7f11a321663fe2`; synthetic commit `415bef0ccaec4b51b50d3f501e811997ddf8d978` | Same tree `96ba1b2d8618c70778843ea40b7f11a321663fe2`; synthetic commit `626198a500dd95a7eadd88f95c853acbee6c2407` |
| Checkout | `0aa6378f4846598826c712e55cb4ade0b821b5d1` | Same checkout HEAD |
| Run IDs | Build `20261122T150807Z-37419`; browser `20261122T150939309Z-c721553d` | API 8 `1795360415092-1952-98ab558adc`; canonical route completed with the required scenario order and no retries |
| Package | Muhtari 0.10.0 / API 7, `muhtari-ntsc-v1`, `muhtari-ntsc-joystick-default` | API 7 relocated consumer plus Muhtari 0.12.0 / API 8 with NTSC battery-diagnostic and PAL default profile configurations |
| Browser | Visible pinned Chrome for Testing 158.0.8127.36, mac-arm64, archive SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2` | Pinned headless Chrome for Testing 157.0.8103.50 in Ubuntu 24.04.5 x86_64, requested linux/amd64 |
| Cleanup | Browser process, temporary profile/HOME, fixtures, and extraction retired; prior foreground process restored | Canonical route passed; Firefox remains at the prior single attempt with zero retries |

The Mac report records all ten acceptance scenarios, including generated-file refusal/retry and valid admission, frame/audio oracles, keyboard/console input, pause/hide/resume/stop/reopen, network/storage privacy, accessible controls, and actual browser zoom. The browser zoom reached 2× while the viewport was 320 CSS px; measured document width remained 320 CSS px. Current screenshot evidence is preserved as [default](11-final-mac-player-default.png), [320 px](11-final-mac-player-320.png), and [200% zoom](11-final-mac-player-200-percent.png). Their SHA-256 values are `bf2b14a196eaefc3d5abf8eba76a756d1540380956d1175431c7991e39d8e9d1`, `0550ff871cef62a538ef2456e293af014a82ec18c5276cc1cbe97cf38ce93cc9`, and `bee2503764c3e12229bb8b8a82eb4a5bcbefb7f331eac5f69ff950701bf29974` respectively. At 320 px the native picker’s French text is truncated, but the document has no horizontal overflow. The screenshots show the empty state; gameplay and lifecycle observations come from the route report.

The pinned Emscripten image was reused from cache. API 8's eight scenarios completed in 76.7 seconds; the route records 34.9 seconds of package compilation and 26.2 seconds of browser setup. The logs show no failed stages or retry loop. The API 7 consumer denied checkout/build/staging access and linked the relocated archives successfully.

The reports are preserved in this directory as `11-final-source-mac-player-qualification.json`, `11-final-source-mac-player-build.json`, `11-final-source-api7-consumer-report.json`, `11-final-source-api7-combined-consumer-report.json`, `11-final-source-api8-browser-qualification.json`, `11-final-source-api8-consumer-report.json`, and `11-final-source-api7-api8-canonical-route.json`. The final Mac report's SHA-256 is `5ec42457d9b7c05d6386bd2904955b8a8897d6d8e7b0976d83bc78a2a858dc0d`; the canonical API 7/API 8 report's SHA-256 is `d1274e462c025aa971c3b577fb97e16a93331713f5223f50bd3fe51a4ef4b604`.

Hosted exact-source binding remains pending; the full project `scripts/check.sh`, hardware, and release were not part of this phase route. The report's `keychain_mode: mock` describes configuration only. It does not establish whether an OS dialog appeared or prove system-Keychain isolation.

## Earlier paired run source identity (historical)

The following identifiers describe the initial 2026-11-22 paired run, not the current-source rerun summarized below.

Commands run against the same dirty checkout contents:

```sh
scripts/check-browser-host-worktree.sh mac-player
scripts/check-browser-host-worktree.sh all
```

The checkout HEAD was `45e160833d6f4dce14959c27e135ebf7f222a17d`. The wrappers produced separate synthetic commits (`c532b36932727e1311b37bd18e91b0d92ee745c0` for Mac and `2db178d42fdbb44789b3046ba4a7011ba3769d77` for `all`) with the same source tree `f4202a07f4efe327fd9289177a4270ce1d553ca2`. The synthetic commit IDs differ because each route materializes its own source snapshot; the tree identity confirms the tested contents match.

## Earlier 2026-11-22 qualification run (superseded by the final current-source run above)

The maintainer clarified that the screenshot was old and asked us to work through the native Mac blocker. The earlier restricted shell attempt failed before the player because Chromium's Crashpad startup was denied. The final current-source rerun and its separate execution-context clarification are recorded at the start of this note. The runner keeps the pinned archive, temporary HOME/profile, mock-Keychain mode, local generated fixtures, loopback server, exact foreground-process checks, and cleanup assertions.

The exact Mac and API 8 commands ran from the same dirty checkout contents:

```sh
scripts/check-browser-host-worktree.sh mac-player
scripts/check-browser-host-worktree.sh all
```

| Property | API 7 Mac | API 8 Linux/amd64 |
|---|---|---|
| Status | `qualified`, 10/10 scenarios | `qualification-pass`, 8/8 scenarios, attempt 1 |
| Snapshot | commit `cd3b8e6cab65aa103efa2ca93dcc4fc7bce5eed8`; tree `485de25f59024d217b2541d832be2bd2f65f9b43` | commit `f17c0217bd74b59e86fb854459f095d469b3b555`; same tree `485de25f59024d217b2541d832be2bd2f65f9b43` |
| Checkout HEAD | `0aa6378f4846598826c712e55cb4ade0b821b5d1` | `0aa6378f4846598826c712e55cb4ade0b821b5d1` |
| Host | macOS arm64 | macOS arm64 outer host; Docker daemon `linux/aarch64`, container Ubuntu 24.04.5 x86_64 |
| Core/package | Muhtari `0.10.0`, API 7, `muhtari-ntsc-v1`, `muhtari-ntsc-joystick-default` | Muhtari `0.12.0`, API 8, NTSC battery-diagnostic and PAL default profiles |
| Browser | Visible Chrome for Testing `158.0.8127.36`, mac-arm64, SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2` | Chrome for Testing Headless Shell `157.0.8103.50`, linux/amd64, SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f` |
| Run | browser `20261122T134649749Z-4fa49abc`; build `20261122T134541Z-77206` | `1795355464205-1954-1a3ae6680d`; canonical route completed in 79.4 seconds |
| Reports | [qualification](../../../../../../../build/browser-host-worktree/mac-player-20261122T134538Z-76191/mac-player-build/evidence/mac-player-qualification.json), [build](../../../../../../../build/browser-host-worktree/mac-player-20261122T134538Z-76191/mac-player-build/evidence/mac-player-build.json) | [qualification](../../../../../../../build/browser-host-worktree/all-20261122T134833Z-82309/api8-browser/browser-qualification.json), [canonical route](../../../../../../../build/browser-host-worktree/all-20261122T134833Z-82309/api8-browser/canonical-route-report.json) |

The Mac report binds the generated API 7 fixture, package, served asset digests, browser version, loopback origin, and all ten required scenarios. Its actual browser zoom reached 2× while the viewport was 320 CSS pixels wide; measured document scroll width was also 320px. The screenshots are `mac-player-default.png` (SHA-256 `bb4a5844bad657473bc004f89eb409acddfab5f8d9b3f237981e4ff578e85f6c`), `mac-player-320.png` (`303e3f23cdd111fda4e9fc999beedc650def0d6d33863c5deaeac88eb9e2e0d3`), and `mac-player-200-percent.png` (`e7910ff311052ab4874ea7c3d857f445097ecc537b6c910cbe556b1a310156f9`). The initial-width screenshot was taken after the interaction journey and its page title is clipped at the top; use the 320px and actual-zoom captures for layout review. The native file-picker button text is localized by macOS/Chrome and appears in French in these captures; the player label and accessible name remain present.

The report records `keychain_mode: mock` and successful cleanup, but has no field for whether an OS Keychain dialog appeared. Treat the run as qualification of the recorded browser test configuration; do not infer the cause or effect of the old screenshot from it. The generated fixtures and extracted browser were removed, as were the temporary profile and HOME; the prior foreground process was restored. No hosted run was dispatched.

API 8 passed `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, `host-saves`, and `host-ui` once each. Its browser qualification and canonical route reports bind the API 8 consumer, exact NTSC/PAL profiles, package, browser artifact and all eight scenarios. The route preserved Firefox at one historical attempt with zero retries; hardware and release remained not run.

## Current-source API 7 build and isolated headless readiness

On 2026-11-21, `scripts/check-browser-host-worktree.sh mac-player-build` passed after the snapshot wrapper was taught to include the new Docker cleanup helper. The first wrapper attempt stopped in a source-contract test before Docker because that helper was missing from the temporary snapshot; no browser was launched in either build-only attempt. The corrected route passed its 37 focused build/host tests, rebuilt the API 7 package, passed the relocated consumer and denial checks, and built all six browser assets. Its report records `browser: not-run`.

The resulting bundle was then run once through `tests/browser/api7-headless-readiness.mjs` inside pinned, network-disabled Docker containers. The API 7 player served HTML, CSS, JavaScript, and Wasm with no failed requests or browser exceptions; pinned Headless Chrome 157.0.8103.50 reached “Emulator ready” and admitted the generated A78 fixture. The bounded run used two containers (SDK preflight and worker); both Docker CLI close events were observed and both returned container IDs were confirmed absent. The report explicitly records `native_mac_qualification: not-run` and `rendered_ui_signoff: not-run`. This is a local Linux/amd64 headless readiness diagnostic, not the native Mac acceptance route or a full gameplay/audio/input/UI qualification.

| Property | Result |
|---|---|
| Current source | Worktree snapshot commit `5e264e2d45b1e6bd7de940486670143a8e153d91`, tree `f5d735957d5f359f783dca4eb60b4df1bdc62b65`; checkout HEAD `3610323b2e7648a3cc5240e6a7f0b1b5b4a3e602`. |
| Installed consumer | Muhtari 0.10.0/API 7, `muhtari-ntsc-v1`, relocated consumer pass with checkout/build/staging denial. |
| Build run | `20261121T184750Z-4699`; browser was not run in this step. |
| Diagnostic | `ready`; pinned `HeadlessChrome/157.0.8103.50`; one browser launch; readiness observed; generated fixture accepted; all diagnostic cleanup confirmed. |
| Container | Pinned Emscripten 7.0.0 image on requested `linux/amd64`; Docker daemon `linux/aarch64`; worker had `--network none`, read-only inputs, private HOME/profile, and run-owned output. |
| Local report | `evidence/11-current-source-api7-headless-readiness.json`, SHA-256 `603076d68d55195b1fd14fc8279f660382ca0542bf4294b525741fdbe74fa309`. |
| Build report | `evidence/11-current-source-mac-player-build.json`, SHA-256 `204d4273e9076b5791309f96c2eae4d604e1cb1e1cb682e4ee366d353f4a0dcf`. |
| Consumer report | `evidence/11-current-source-api7-consumer-report.json`, SHA-256 `f4ced32399b7a853da086987da1158cc18d4837583966e2033e7f3b7bb8ccb52`. |

At the time of this 2026-11-21 diagnostic note, the focused suite passed 54/54, with shell/Node syntax and `git diff --check` clean. Native Mac launch and rendered UI signoff were still stopped/pending then; the final current-source Mac run recorded above supersedes that status.

## Later local API 7 package and API 8 Linux route

The canonical `scripts/check-browser-host-worktree.sh all` route completed successfully on 2026-11-21. It rebuilt and relocated the API 7 package/consumer, then ran the separate API 8 Linux/amd64 browser qualification. This route used headless Linux Chrome inside the pinned Linux/amd64 container; it did not launch native macOS Chrome and did not touch the macOS Keychain.

| Property | Result |
|---|---|
| Status | API 7 relocated consumer pass; API 8 qualification pass, 8/8 scenarios at attempt 1. |
| Source | Synthetic commit `f161f4fda2c54040544c76b60e6a9735d2763f2a`, tree `359e406b3d76b51bf5e6b99e035d5a25a51ed374`; checkout HEAD `fd46dd52150087648b0ca78f9bacec09fe6fb2d5`. |
| API 7 | Muhtari 0.10.0/API 7, `muhtari-ntsc-v1`, relocated consumer; checkout/build/staging denied. |
| API 8 | Muhtari 0.12.0/API 8, exact NTSC and PAL profile configurations, eight independent original scenarios. Run `1795273782478-1952-eb7db0909b`. |
| Environment | macOS arm64 outer host; Docker daemon linux/aarch64; pinned Emscripten linux/amd64 and headless Chrome 157.0.8103.50 in Ubuntu 24.04.5 x86_64. |
| Boundaries | Local only. Hosted pending; Firefox remains stopped after its one v2.2 attempt (zero retries); hardware and release not run. |

This exact route is bound to tree `359e…`, which predates the final macOS browser focus-restoration guard and its evidence-validator requirement. Those later changes are limited to the macOS qualification harness/report contract; focused checks pass on the later source. The Linux/package result does not qualify the native Mac browser path.

## Historical API 7 Mac native qualification

| Property | Result |
|---|---|
| Status | `qualified`, 10/10 scenarios pass |
| Host | macOS 26.6.2, arm64 |
| SDK | `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, linux/amd64; Docker daemon linux/aarch64, container x86_64 |
| Package | Muhtari 0.10.0, API 7, `muhtari-ntsc-v1`, `muhtari-ntsc-joystick-default`, source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` |
| Browser | Visible pinned Chrome for Testing 158.0.8127.36, mac-arm64, archive SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2` |
| Isolation | Direct pinned app bundle `com.google.chrome.for.testing`; `--use-mock-keychain`, temporary HOME/profile, generated fixtures, and loopback-only HTTP. Foreground zoom automation verified the pinned bundle was frontmost. Browser, HOME, profile, fixture, and extracted-app cleanup all passed. |
| Local run | Browser run ID `20261121T134341293Z-b55e9f31`; no hosted run was dispatched. |

The browser report is bound to the build report at source tree `f420…`. The saved `mac-player-default.png` was actually captured after the 200% zoom change: the route restored window bounds but did not reset zoom before taking that image. The 320px and zoom captures are also historical. The harness now captures its default image before zoom, but no current image was created because the native-launch stop remains active.

| Scenario | Result and observation |
|---|---|
| `server_assets_identity` | Pass; six exact assets, five browser GETs plus direct notice read, fixed asset set and correct server identity. |
| `runtime_ready` | Pass; Wasm readiness observed and browser audio remained inactive before Start. |
| `picker_admission_retry` | Pass; wrong, empty, malformed and oversized inputs were refused, then a valid generated fixture was accepted without custom filename disclosure. |
| `frame_audio_oracle` | Pass; first 320×242 frame and the expected PCM sample/hash oracles matched; browser audio ran after the explicit gesture. Physical speaker output was not observed. |
| `keyboard_console_input` | Pass; focused arrows, Z/Space, X, Reset and Select behaved as specified; Tab, Escape and modified shortcuts remained available to the browser. |
| `pause_visibility_resume_stop` | Pass; explicit pause/resume, hidden-page pause, stop cleanup and same-fixture reopen succeeded. Audio contexts closed on Stop. |
| `privacy_network_storage` | Pass; no local/session storage writes and only fixed player assets were requested. |
| `accessibility_layout` | Pass; accessible names and polite status were present, keyboard focus was visible, and 320 CSS px had no horizontal overflow (320/320). |
| `browser_zoom_200` | Pass; real browser zoom reached 2× and a 320 CSS px viewport retained no horizontal overflow (320/320). |
| `cleanup` | Pass; browser process, temporary profile/HOME, generated fixtures, and extracted browser were removed. |

The Mac browser harness does not emit per-scenario durations. Run-directory and preserved-report timestamps put the whole Mac route at approximately 69 seconds; this is timestamp-derived and is not presented as a measured scenario duration.

## Historical API 8 Linux/amd64 report from the initial paired run

| Property | Result |
|---|---|
| Status | `qualification-pass`; all eight scenarios passed once, in order, with attempt 1 and no retry. |
| Source | Synthetic commit `2db178d42fdbb44789b3046ba4a7011ba3769d77`, tree `f4202a07f4efe327fd9289177a4270ce1d553ca2` (same exact tree as the Mac row). |
| Package | Muhtari 0.12.0, API 8, NTSC battery-diagnostic profile plus PAL default profile, exact consumer and archive identities bound in the report. |
| Environment | Local macOS/arm64 outer host; Docker daemon linux/aarch64; pinned Emscripten 7.0.0 linux/amd64 container on Ubuntu 24.04.5 x86_64; pinned Chrome for Testing Headless Shell 157.0.8103.50. |
| Run | `1795268803744-1954-8855dbd88e`, 2026-11-21 13:46:43–13:48:20 UTC. |

| Scenario | Status | Duration (s) |
|---|---:|---:|
| `identity` | pass | 8.589 |
| `host-tracer` | pass | 12.304 |
| `host-content` | pass | 10.822 |
| `host-input` | pass | 10.226 |
| `host-input-audio` | pass | 13.655 |
| `host-lifecycle` | pass | 13.343 |
| `host-saves` | pass | 15.266 |
| `host-ui` | pass | 12.048 |

The full local `all` route measured 251.736 seconds total, including its API 7 preflight, compilation, relocation, pinned browser setup and API 8 execution. The timing artifact records 96.254 seconds for the eight serial API 8 scenarios, 20.941 seconds for browser setup, 25.129 seconds for package build, and 6.526 seconds for consumer build; its stage intervals are nested within the Docker run and must not be added to the total. Queue time is unavailable locally and was not estimated. One setup-versus-execution comparison is recorded; no timing-only optimization was made from this single run.

## Preserved reports

| Evidence | Local path | SHA-256 |
|---|---|---|
| Mac player build and API 7 package identity | `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/mac-player-build.json` | `64e786ed2194b8f63193d815992362ab0c58e76b0eff5c97581b6f583e0e9a36` |
| Mac native qualification | `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/mac-player-qualification.json` | `f442410af7f76b59b58b1ed46e2135e05ee23e697755c63222cf06841fd78606` |
| API 7 relocated consumer report | `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/api7-consumer-report.json` | `e8f67f39aecee5956fdb22e582862bc7b8913060d55e4732c5c52832bbb13f61` |
| API 8 browser qualification | `build/browser-host-worktree/all-20261121T134406Z-54540/api8-browser/browser-qualification.json` | `a9f56f69e41c8c263fa7344b5d1f89fa0bfc90c2e87657e1ca02caf5878f9f90` |
| API 8 canonical route report | `build/browser-host-worktree/all-20261121T134406Z-54540/api8-browser/canonical-route-report.json` | `99cf7cced004c113945fe8d7b6ca72351503c0242e5da2708d039a8fd6f0f813` |
| API 8 relocated consumer report | `build/browser-host-worktree/all-20261121T134406Z-54540/api8-browser/consumer-report.json` | `6769d04f5a3d472f6e7dd5d980b5cf45e0a68d044aae3b7bbd67be7c907d5878` |
| Later API 7 relocated consumer report | `build/browser-host-worktree/all-20261121T150725Z-89599/api7-package/consumer-report.json` | `69780d823c91abf894284659f279038fe4967cb5f68fcfc616092712e46daa77` |
| Later API 8 browser qualification | `build/browser-host-worktree/all-20261121T150725Z-89599/api8-browser/browser-qualification.json` | `29f72385c0348fff90f37ecb75532f1f7540c6fa9803d3d05b99aff5ecd33860` |
| Later API 7/API 8 canonical route report | `build/browser-host-worktree/all-20261121T150725Z-89599/api8-browser/canonical-route-report.json` | `3162fd8281950e421f7f9ba1754b22bebcc4100fe135099dc357e6c00183886c` |
| Recovered historical Mac build report (browser-bound bytes) | `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/mac-player-build-browser-bound.json` | `5328f5372aa63c4f0e574e7d793d872ed2904c52de2dd29a91107b746d050471` |

The `build/` reports are local ignored artifacts. The recovered Mac build report restores the exact old bytes bound by the browser report; it is rejected by the current validator because it predates the newly required pre-launch foreground restoration result. These reports do not establish current-source Mac qualification or hosted CI status. No hosted workflow was dispatched.

## Preserved boundaries

- Firefox feasibility remains stopped after the single authorized v2.2 attempt, with zero retries. No API 8 one-button diagnostic substitution was made.
- Playstead remains paused; the NES release-receipt gate remains in force.
- Hosted exact-source binding remains pending. No hosted run, hardware run, sibling-repository operation, publication, tag, or release occurred.
- Historical note: the 06:03 report confirms that our pinned visible Chrome for Testing app-bundle launch was possibly the Chrome window in the old screenshot. Later user clarification established that the screenshot was old and the dialog had not recurred for a long time. The old report did not record dialog or Keychain activity, and the final report still does not record OS-dialog state or prove system-Keychain isolation. The final native route passed; the current issue is evidence scope, not a pending launch decision.
- PAL in the API 7 Mac player, other browsers/platforms, arbitrary commercial titles, public hosting, durable saves, hardware, and physical speaker output remain unqualified by this route.


## Maintainer correction (2026-11-22)

The maintainer clarified that the supplied screenshot was old and the Keychain dialog has not recurred for a long time. The timestamp-based source attribution in this document is speculative; proximity does not establish that the runner caused the historical dialog or indicate a current issue. See [the later native executor diagnostic](11-native-cft-shell-diagnostic-2026-11-22.md).
