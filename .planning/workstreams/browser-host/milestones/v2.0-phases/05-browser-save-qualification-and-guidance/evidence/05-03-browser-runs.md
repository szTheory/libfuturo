# Phase 05-03 browser route history

All commands used the existing clean-snapshot worktree wrapper so the route rebuilt the public package and relocated consumer from the recorded source. Each scenario was attempted once per aggregate; there were no in-route retries and no timeouts were lengthened.

## Final accepted full route

- Command: `./scripts/check-browser-host-worktree.sh all`
- Aggregate: `build/browser-host-worktree/all-20261111T073902Z-88561/browser-qualification.json`
- Snapshot: `build/browser-host-worktree/all-20261111T073902Z-88561/snapshot.txt`
- Aggregate status: `qualification-pass`; all 8 scenarios passed on attempt 1: `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, `host-saves`, and `host-ui`.
- Snapshot checkout HEAD: `e9da15d518ef9cd1586537adb17e9a19e8080f27`; exact source snapshot commit: `607d814b81f9fdfa881488e742d71cb7d5ec6a58`; tree: `744e9099a96ad0cea72d787cb7660c2db189f17c`.
- Package: Muhtari v0.11.1, source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`; package build ID `sha256:86bea34f5afe28d346a2022f76c3d1ad863da5ca9026de17653d8465f7bcf11d`.
- Save fixture: MIT `tests/diag/battery.a78`, source commit `4642ded6d026f456acf798a43efb081b76987018`, manifest-verified, 16,512 bytes, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`.
- Browser/toolchain: Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64, verified archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`; pinned Emscripten 7.0.0 image `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`.
- Runner: local Darwin/arm64 host with a Linux/aarch64 Docker daemon and linux/amd64 x86_64 container. This is not a hosted Linux measurement.
- Final timings: outer image/setup 0.873 s; package configure/build/install-relocation 8.349/19.413/7.363 s; consumer configure/build 1.542/5.143 s; browser setup 16.499 s; serial scenarios 77.620 s; nested Docker run 153.706 s; outer total 154.579 s. These intervals are nested as described in the JSON timing section and must not be summed twice.
- Per-scenario elapsed time: identity 7.664 s; host-tracer 9.231 s; host-content 8.703 s; host-input 9.506 s; host-input-audio 10.653 s; host-lifecycle 11.065 s; host-saves 11.054 s; host-ui 9.743 s.
- Cache observations: SDK image `verified-hit`, browser archive `verified-hit`, apt packages `not-claimed-unverified`.

## Preserved failed attempts and source-backed corrections

| Attempt | Evidence | Observed failure | Correction used in the final route |
|---|---|---|---|
| First all-scenario route | `build/browser-host-worktree/all-20261111T070441Z-54858/browser-qualification.json` | Identity and host-tracer passed; host-content timed out waiting for retry Start and its second public frame. | Wait for valid content selection to finish asynchronous battery restore/read settlement before checking or clicking Start; assert visible/enabled and scroll into view. |
| Focused host-content | `build/browser-host-worktree/host-content-20261111T071544Z-41286/browser-report.json` | `#start-session` was visible and connected but disabled when inspected, so no click was sent. `last_selection=loaded` preceded restore lookup completion and `file_read_pending` clearing. | Valid selection completion now requires `!file_read_pending`; failure diagnostics remain sanitized and structured. |
| Focused host-content | `build/browser-host-worktree/host-content-20261111T072316Z-74963/browser-report.json` | Content behavior passed, but privacy contract rejected the one IndexedDB database created for save lookup. | Permit exactly `libfuturo-battery-saves`; continue requiring empty local/session storage, cookies, and caches and retain request/privacy scans. |
| Full route | `build/browser-host-worktree/all-20261111T072901Z-23281/qualification/scenarios/host-input/browser-report.json` | Earlier scenarios, including host-content, passed; host-input timed out before its first frame because it also started before restore settled. | Apply the settlement predicate to every valid-load-before-Start path, including host-tracer, host-input, host-input-audio, lifecycle restart, and host-saves. |
| Full route | `build/browser-host-worktree/all-20261111T073405Z-87509/qualification/scenarios/host-ui/browser-report.json` | Earlier scenarios passed; host-ui failed its exact assertions on stale v1.9 copy/status strings. Current UI truthfully includes the persisted-save status and revised browser-storage wording. | Sync the contract with current `consumer.html` and `consumer-host.js` text; the final aggregate passes host-ui. |

The reports above are retained unchanged. They show harness wait/privacy-contract/documentation drift; no evidence indicates a product save/restore failure. The single final route passed all eight scenarios with their existing bounds.

## Existing hosted Linux evidence and limits

- The existing v1.9 hosted Linux evidence is recorded in `milestones/v1.9-phases/03-browser-qualification-and-linux-ci/03-HOSTED-EVIDENCE.md`: run `42910520359`, job `130159658394`, source candidate `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, successful. The observed hosted step was about 134 s and the job about 139 s.
- That v1.9 route measured 132.68 s total, 88.42 s inside Docker, 44.25 s outer setup/image interval, 20.49 s browser setup, and 46.86 s serial scenarios across seven rows, with SDK image miss and browser archive download. Its exact source, scenarios, and hosted runner differ from this v2.0 local emulated run.
- The current route took 154.58 s locally, about 21.90 s (16.5%) longer than that prior hosted total, and includes the new `host-saves` scenario. One local run compared with one different hosted route does not establish a recurring bottleneck; no optimization was justified or introduced.
- `.github/workflows/browser.yml` still has the existing single `ubuntu-24.04` Linux browser job and invokes `./scripts/check-browser-package.sh`; no new job, matrix row, dependency, retry, or workflow infrastructure was added. The latest available hosted run evidence is the older v1.9 run above; there is no hosted v2.0 run for this current source. Workflow presence does not prove branch-protection enforcement, which remains unverified.

## Earlier phase-review route before the final metadata correction

- Command: `./scripts/check-browser-host-worktree.sh all`
- Aggregate: `build/browser-host-worktree/all-20261111T085644Z-23010/browser-qualification.json`
- Browser scenario reports and desktop/mobile control crops: `build/browser-host-worktree/all-20261111T085644Z-23010/qualification/scenarios/`.
- Aggregate status: `qualification-pass`; all 8 scenarios passed on attempt 1. The route preflight passed 267/267 checks.
- Source identity: checkout commit `fe75908521b7210f65dcd086184972c131bf36ad`; worktree source tree `f18b8c6b96d0fb80b0730394a585739fcf957b6b`; snapshot kind `worktree-snapshot`.
- Package: Muhtari v0.11.1/API 8, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`; build ID `sha256:15dcaebb0fed00bdaeecd67654514d8834a2e4defdfd17e6b1870df6a2f752a7`.
- Review regression checks: save-fixture metadata is explicitly `loaded_by_consumer_build: false`, while `host-saves` proves the fixture was reselected. The lifecycle scenario reports `stop_diagnostics_cleared: true` after observing nonzero audio and the generated-fixture identity before Stop.
- UI follow-up: the strict host-ui result passed its Stop-warning semantic check and status/playfield surface check. The final mobile and desktop crops were inspected.
- Final timings: outer total 160.902 s; nested Docker run 160.245 s; package configure/build/install-relocation 11.143/20.713/11.150 s; consumer configure/build 1.737/5.372 s; browser setup 17.339 s; serial scenarios 74.943 s.
- Per-scenario elapsed time: identity 7.666 s; host-tracer 8.446 s; host-content 10.142 s; host-input 9.941 s; host-input-audio 9.291 s; host-lifecycle 10.125 s; host-saves 10.021 s; host-ui 9.310 s.
- Runner remains local Darwin/arm64 with Linux/amd64 emulation. There is still no hosted v2.0 result or branch-protection proof; those remain unverified. This route measured no actionable recurring bottleneck and did not justify CI changes.

The first focused host-saves attempt during review follow-up stopped before build/browser execution because one test asserted the mock IndexedDB hold event before that event had fired. The test now waits for the event directly; the focused contracts and this final full route passed. Preserved attempt: `build/browser-host-worktree/host-saves-20261111T084028Z-48103/compile-route.log`.


## Final current-source route after all review fixes

- Command: `./scripts/check-browser-host-worktree.sh all`
- Aggregate: `build/browser-host-worktree/all-20261111T094854Z-77595/browser-qualification.json`
- Snapshot: `build/browser-host-worktree/all-20261111T094854Z-77595/snapshot.txt`
- Status: `qualification-pass`; all eight ordered scenarios passed on attempt 1 without retries. Four wrapper contract suites passed 274/274.
- Exact source snapshot: commit `8ac8f7baf1497b554f64101b4d6af80c69127bd3`, tree `9eaef8ff90f85440687f5417b260b35e6ab8b789`.
- Package: Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, `muhtari-ntsc-battery-diagnostic`, LibFuturo build ID `sha256:7eaad509365cff5b42103ea7338b156e577f6d8ffc38f7410e069f6f8328d607`.
- Generated and save fixture records explicitly mean `loaded_by_consumer_build: false`. The browser route separately confirms scenario use; `host-saves` passed fixture reselection and reload.
- Audio evidence reports exactly 15 expected and 15 digest-verified frozen frames. Generic media remains validated by profile sample bounds and is not counted as digest-verified. Stop diagnostic reset and UI surface contracts also pass.
- Runner: local Darwin/arm64, Docker linux/aarch64 daemon, pinned linux/amd64 Ubuntu container, Chrome for Testing 157.0.8103.50. This is local emulated evidence, not hosted Linux evidence.
- Timings: outer total 154.326 s; nested Docker 153.567 s; package configure/build/install-relocation 10.442/21.343/7.941 s; relocated consumer configure/build 1.562/5.461 s; browser setup 15.966 s; serial scenarios 71.199 s. Scenario times: identity 7.566 s, host-tracer 8.350 s, host-content 8.800 s, host-input 9.557 s, host-input-audio 8.565 s, host-lifecycle 9.500 s, host-saves 9.665 s, host-ui 9.196 s.
- No actionable CI optimization is established by this local run. The workflow remains one Ubuntu job invoking the canonical package command; no current-source hosted v2.0 run or branch-protection proof is available.
