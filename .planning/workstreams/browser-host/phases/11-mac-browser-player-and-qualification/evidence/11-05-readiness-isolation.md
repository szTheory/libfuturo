# Phase 11 Gap Closure: Readiness and Native Isolation Evidence

This note records the saved API 7 readiness diagnosis, the current-source build-only comparison, the browser preflight change, and the evidence needed before any later native decision. The prior timeout bundle and its reports are immutable. No native Chrome was launched, and no Keychain or browser profile was accessed.

## Commands and evidence identities

Historical Linux diagnostic:

```sh
node tests/browser/api7-headless-readiness.mjs --run \
  build/browser-host-worktree/mac-player-smoke-20261121T112121Z-15192/mac-player-build \
  build/browser-api7-readiness/11-05-timeout-bundle.json
node tests/browser/api7-headless-readiness.mjs --verify-report \
  build/browser-api7-readiness/11-05-timeout-bundle.json
```

The historical report is `build/browser-api7-readiness/11-05-timeout-bundle.json` (SHA-256 `209c2f939bc1ce115a27a09b3fbe1e2b83de5f5de08d54f34a81c448b307b39e`). It binds the preserved visible Mac smoke report `build/browser-host-worktree/mac-player-smoke-20261121T112121Z-15192/mac-player-build/evidence/mac-player-qualification.json` (SHA-256 `31a9c3af08c98f814840b10657fe365e7c1e3736ad007f9da91fb1cead9739f7`) to source revision `830c9b0f97d82482984feb06438674ca8b340c68`, tree `b39e8aef7895f6c0b2bef61369e57f2e673505a9`, and checkout HEAD `aec85b889c6a8cc6952cd3f72fbc1f6969505a31`. Its installed package is `libfuturo::web`, Muhtari 0.10.0/API 7, source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, profile `muhtari-ntsc-v1`, configuration `muhtari-ntsc-joystick-default`. The build report digest is `f179abe76cc179214a1ba52bdfc0dc7124a00a6fa88fcfd13bcd3b2749e0fe7e`; the consumer report digest is `98a34a8ecc70a9193e1757b4e80d3e374f94dec1ae12a6fc5498abc02e5689f8`.

The diagnostic used the cached digest-pinned Emscripten image `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894` as `linux/amd64`, and cached Chrome for Testing Headless Shell 157.0.8103.50, revision 1717349, archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`. The local Docker daemon is `linux/aarch64`; the container reported `x86_64`. Its installed Ubuntu runtime packages were recorded as `installed-unpinned` in the report.

The diagnostic report passed its record validator. It records a single headless launch; fixed-server preflight returned HTTP 200 for all six measured assets; browser identity was `HeadlessChrome/157.0.8103.50`; the generated `controls.a78` fixture was 16,512 bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`; and page, CDP, server, browser processes, profile, HOME, and the run-owned container were reported closed or retired. The page reached `document.readyState=complete` but showed “The emulator could not start. Reload the page and try again.”; the file picker and Start remained disabled, and fixture admission was not attempted. The report's six served asset measurements are:

| Asset | Bytes | SHA-256 |
|---|---:|---|
| `index.html` | 3,819 | `6c949c0867f310534ffda434f684e2d18936c5ee34c116e3d8bdd0206af56ac7` |
| `player.mjs` | 16,026 | `e4c382e5208068599788ad045dda3113396f1e1642790b0eb867151cdfd1e83d` |
| `player.css` | 4,693 | `9730c69c4c26b11d1949b234d73727699aef3bd9278f59dd688146fee330e220` |
| `player-wasm.mjs` | 5,982 | `15d10adae2e1b34742c2510cbe48ee4dfc01635a38850b6077d8f7b065a86333` |
| `player-wasm.wasm` | 109,816 | `acce2b0e8a7ec6176cc8c2d61d10108ed544d65c171c069fd32be5084446c74b` |
| `NOTICE-palette.md` | 4,523 | `411a664ea315120e3326142c740d6ab318deef32ab7e16a9da8a1f24c3c1790d` |

The report's measured diagnostic helper SHA-256 is `eb71ad622de30e9d446b47d4262d8f057ae9c1d24c0b3cb2c7f6502efbf8447b`; the fixed server SHA-256 is `def4a956291c73ceb1061ce0dc215127e412c0a4f40505e5731aed0c057e601f`. No historical copy of that server was recoverable from the preserved bundle, so equality with the historic server is unknown. The helper's fallback import used an added query string even though the fixed server rejects query-string routes. The fallback result `Failed to fetch dynamically imported module` therefore does not distinguish module import from Wasm load/instantiation. The report's `first_stage: wasm-loading-or-instantiation` is retained as an immutable record, but its more precise attribution is **inconclusive**. The helper now imports the exact allowlisted `/player-wasm.mjs` route and has a focused regression; the historical bundle was not rerun. A schema-valid report establishes valid diagnostic evidence structure, not a correct root-cause attribution.

Current-source build-only comparison:

```sh
PATH="/private/tmp/libfuturo-docker-guard/bin:$PATH" \
  scripts/check-browser-host-worktree.sh mac-player-build
```

The temporary Docker CLI guard added `--pull=never --network=none` to each container run and blocked `docker pull`. The wrapper retained its read-only staged source/package inputs and run-owned build outputs. The generated source snapshot was `5ba4e9f98fefb5e66681e7f6f9c2da8837a0fe0f` (checkout HEAD `fd46dd52150087648b0ca78f9bacec09fe6fb2d5`); a source tree hash was not preserved because the build stopped before the Mac player bundle report was written. The local focused contracts passed (35 Mac player build/host tests and 10 API 7 package/profile contracts). The cached SDK image resolved to `linux/amd64`; its Emscripten compiler reported 7.0.0 and CMake 3.28.3.

The build **failed** at the first package configure stage: CMake FetchContent attempted to clone `https://github.com/szTheory/muhtari.git` and failed DNS resolution (`Could not resolve host: github.com`) three times. Network remained disabled; no dependency was fetched and no retry with network access was made. Route diagnostics are preserved under `build/browser-host-worktree/mac-player-build-20261121T172106Z-10582/route-20261121T172108Z-11485/`, especially `compile-route.log` and `runner-observations.json`. The route did not emit a Mac player build report or assets, so there is no distinct current bundle. The current-bundle helper run and its `--verify-report` check are **unrun**; no API 8 or native run was substituted.

## Preflight change and checks

`scripts/check-browser-macos-player.sh` now requires the exact pinned archive entry for `Google Chrome for Testing.app/Contents/Info.plist`, checks that the extracted metadata is a regular non-symlink file confined to its run-owned bundle, and reads `CFBundleShortVersionString` with `/usr/bin/plutil` as a string. Parser failure or any value other than the literal `158.0.8127.36` stops before the runner. The archive SHA-256 and binary path confinement checks remain. The executable `--version` preflight has been removed. The visible runner remains behind its smoke/qualify mode guard; its source still has one `spawn(BINARY, ...)` carrying `--use-mock-keychain`, a fresh profile path and temporary HOME, with CDP checking the running version. These source contracts do not establish that a browser process ran or that the real Keychain is inaccessible.

The required red test first failed against the old shell at its direct `"$CHROME_BINARY" --version` execution. After the change, the metadata preflight test and exact-route fallback regression passed. `bash -n scripts/check-browser-macos-player.sh` passed. The inherited focused suite passed 397 tests, with zero failures, skips, or cancellations. A read-only parse of the cached pinned Mac archive's `Info.plist` returned `158.0.8127.36`; no native Chrome executable was started.

## Phase boundaries preserved

This evidence is local diagnostic and source-contract evidence only. Native Mac qualification and rendered UI signoff remain `not-run`. The separate API 8 eight-scenario evidence and DOC-05 guidance remain separate from this API 7 diagnostic. The hosted exact-source/ref/workflow/artifact binding is pending. Firefox v2.2 remains at one attempt and zero retries; the NES release-receipt gate and Playstead pause are unchanged. The full project regression script remains unrun because it opens a macOS window. The native browser stop remains in force.

## Saved Mac report correlation and the native stop

The saved reports place several visible CFT runs near the prompt, but they do not identify the process that produced the reported Keychain dialog. The maintainer reported the prompt at about 06:05 local time on 2026-11-21 (about 11:05Z). The screenshot itself is not present in the relevant saved evidence bundle, and none of these reports records an OS dialog observation or independently captured process arguments.

| Saved run | Recorded facts | What the report does not establish |
|---|---|---|
| `build/browser-host-worktree/mac-player-smoke-20261121T110548Z-19597/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T110656706Z-a31d3b77` | Visible Chrome for Testing `158.0.8127.36`, expected revision `1727472`; failure `CDP Page.navigate timed out after 45000ms`; no `keychain_mode` field. The run directory begins at 11:05:48Z and the report run ID at 11:06:56Z. | No saved screenshot, OS dialog state, process argv, or evidence ties the screenshot to this run. Its timing and missing mock-mode record make it a plausible candidate, but attribution remains unknown. |
| `build/browser-host-worktree/mac-player-smoke-20261121T112121Z-15192/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T112240115Z-d5b01a77` | Visible pinned CFT `158.0.8127.36`, revision `1727472`, CDP version `Chrome/158.0.8127.36`, archive SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2`; report records `keychain_mode: mock`, temporary profile/HOME cleanup, and the Wasm-readiness timeout. | No screenshot or OS dialog observation; no independently captured argv; no proof about system Keychain reads or writes. The Linux helper's fallback-stage attribution is inconclusive as described above. |
| `build/browser-host-worktree/mac-player-smoke-20261121T125348Z-86880/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T125443721Z-aff8e9e6` | Report records mock mode and the pinned version/revision, but binary version is `not-checked`; Chrome exited before CDP with a Crashpad bootstrap handshake permission error. The report records process cleanup. | No browser identity check completed, no screenshot/dialog observation, and no evidence about Keychain effects. |
| Nearby runs `20261121T125126966Z-f604f19d` and `20261121T125603425Z-af6366a5` | Both are visible smoke-pass reports with `keychain_mode: mock`; the later run reports temporary HOME/profile cleanup. | Neither records whether macOS displayed a Keychain prompt or captures subprocess argv; a smoke pass cannot prove absence of Keychain access. |
| Historical qualification `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T134341293Z-b55e9f31` | `qualified`, 10 scenarios, mock mode, and pinned CFT 158.0.8127.36. | It is bound to historical tree `f4202a07f4efe327fd9289177a4270ce1d553ca2`; current validation rejects it because it lacks `prior_foreground_process_restored`. The default screenshot was captured after the 200% zoom change. It is not current-source native or UI evidence and does not establish Keychain isolation. |

The recorded `keychain_mode: mock` is a report/configuration value, not an independently captured child-process command line. Current runner source requests exactly one `spawn(BINARY, ...)` with `--use-mock-keychain`, `--user-data-dir=${profile}`, and `HOME: browserHome`; its CDP check validates the running browser version. That check establishes the identity of the browser endpoint that answered, not that no other browser process ran or that the operating system Keychain was untouched. The earlier source route also had an executable `"$CHROME_BINARY" --version` preflight before the isolated Node runner. That probe is now replaced with plist metadata validation. It remains a plausible prompt trigger for earlier runs, but the saved reports contain no per-process argv or OS-dialog evidence that rules it in or out.

The CFT report identifies revision `1727472`; Chromium's [source refs index](https://chromium.googlesource.com/chromium/src.git/+/refs) includes tag `158.0.8127.36`. The exact-tag [`test_launcher_utils.cc`](https://chromium.googlesource.com/chromium/src/+/refs/tags/158.0.8127.36/chrome/test/base/test_launcher_utils.cc) is the matching source location. The available source lookup returned the [main-branch file](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/chrome/test/base/test_launcher_utils.cc), whose comment says the mock switch is used to prevent blocking permission dialogs. The web reader could not retrieve the exact-tag file during this pass, so this comment confirms Chromium's documented intent but is not an independent inspection of the pinned source implementation. Neither that intent nor the presence of the flag proves absence of Keychain access.

## Final disposition

| Area | Disposition |
|---|---|
| Wasm readiness | **Observed failure, precise cause inconclusive.** The historical Mac run timed out; the Linux page showed its startup refusal and served the exact measured assets. The diagnostic helper's query-string fallback could not reach the fixed route, so it did not discriminate module import from Wasm loading/instantiation. No current-source bundle was produced because offline FetchContent failed before player compilation. |
| Prompt attribution | **Unknown.** The 11:06Z visible smoke is time-adjacent and lacks a mock-mode record; the 11:22Z report records mock mode but no prompt state. No saved screenshot, OS alert observation, or independent argv/process record links the prompt to either run or rules out the earlier version probe. If a dialog is currently open, the user action remains Cancel only; never reset or change the default Keychain. |
| Native verification | **Stopped.** `HOST-12` and `HOST-13` remain partial; `VERIFY-07` remains unsatisfied. The next native decision requires a later workflow to explicitly determine, using attributable evidence, that the exact pinned launch path including preflight cannot access or change the maintainer's system Keychain. A suitably isolated native macOS arm64 environment with no route to that Keychain is only an option if that workflow independently establishes feasibility and accepts it. |
| Rendered UI | **Not signed off.** `ACCESS-01` remains partial. After the native safety gate, required evidence is one current-source unfiltered visible pinned CFT run with the strict validator and prior-foreground restoration, plus current default-before-zoom capture and measured 320 CSS-pixel / actual 200% zoom rendered interaction evidence. |
| Independent routes | **Preserved separately.** `VERIFY-08`'s API 8 eight-scenario result and `DOC-05` guidance remain separate from API 7/native acceptance. Hosted exact-source binding is pending. Firefox v2.2 remains one attempt with zero retries; the NES receipt gate and Playstead pause remain unchanged. No hardware, sibling-repository, hosted, publication, tag, or release route was run. |

Assumption-delta: `no-change`. This plan diagnoses the existing environment and hardens its preflight within the existing player contract.

Spec-less edge probe candidates remain flagged assumptions pending confirmation, without added requirements.

- HOST-12: idempotency, concurrency.
- HOST-13: concurrency.
- ACCESS-01: unclassified.
- VERIFY-07: concurrency.
- VERIFY-08: concurrency.
- DOC-05: adjacency, empty, ordering, idempotency, concurrency.

**Next actor:** the maintainer or the next Phase 11 workflow must decide whether attributable Keychain-isolation evidence satisfies the stop before any native launch is planned. No user action is needed for this plan unless a Keychain dialog is currently present; if present, cancel it only.
