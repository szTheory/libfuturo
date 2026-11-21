# Phase 11 Local Qualification

**Outcome:** The local API 7 Mac player qualified, and the separate API 8 Linux/amd64 browser regression passed all eight original scenarios. Hosted qualification remains pending because this local snapshot is not bound to an authorized hosted source/ref/workflow/artifact run.

## Commands and source identity

Commands run against the same dirty checkout contents:

```sh
scripts/check-browser-host-worktree.sh mac-player
scripts/check-browser-host-worktree.sh all
```

The checkout HEAD was `45e160833d6f4dce14959c27e135ebf7f222a17d`. The wrappers produced separate synthetic commits (`c532b36932727e1311b37bd18e91b0d92ee745c0` for Mac and `2db178d42fdbb44789b3046ba4a7011ba3769d77` for `all`) with the same source tree `f4202a07f4efe327fd9289177a4270ce1d553ca2`. The synthetic commit IDs differ because each route materializes its own source snapshot; the tree identity confirms the tested contents match.

## API 7 Mac native qualification

| Property | Result |
|---|---|
| Status | `qualified`, 10/10 scenarios pass |
| Host | macOS 26.6.2, arm64 |
| SDK | `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, linux/amd64; Docker daemon linux/aarch64, container x86_64 |
| Package | Muhtari 0.10.0, API 7, `muhtari-ntsc-v1`, `muhtari-ntsc-joystick-default`, source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` |
| Browser | Visible pinned Chrome for Testing 158.0.8127.36, mac-arm64, archive SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2` |
| Isolation | Direct pinned app bundle `com.google.chrome.for.testing`; `--use-mock-keychain`, temporary HOME/profile, generated fixtures, and loopback-only HTTP. Foreground zoom automation verified the pinned bundle was frontmost. Browser, HOME, profile, fixture, and extracted-app cleanup all passed. |
| Local run | Browser run ID `20261121T134341293Z-b55e9f31`; no hosted run was dispatched. |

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

## Separate API 8 Linux/amd64 regression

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

The `build/` reports are local ignored artifacts. They do not establish hosted CI status. The exact tested source/ref/workflow/artifact binding required for hosted evidence is still absent, so hosted qualification remains pending and no workflow was dispatched.

## Preserved boundaries

- Firefox feasibility remains stopped after the single authorized v2.2 attempt, with zero retries. No API 8 one-button diagnostic substitution was made.
- Playstead remains paused; the NES release-receipt gate remains in force.
- Hosted exact-source binding remains pending. No hosted run, hardware run, sibling-repository operation, publication, tag, or release occurred.
- PAL in the API 7 Mac player, other browsers/platforms, arbitrary commercial titles, public hosting, durable saves, hardware, and physical speaker output remain unqualified by this route.
