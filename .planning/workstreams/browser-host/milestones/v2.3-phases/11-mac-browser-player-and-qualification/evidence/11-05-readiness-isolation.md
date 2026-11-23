# Phase 11 Gap Closure: Readiness and Native Isolation Evidence

> **Historical disposition:** This plan's native stop reflects the evidence available when it was written. On 2026-11-22, the maintainer clarified the Keychain screenshot was old and the dialog had not appeared for a long time, and that the shared Mac has a GUI. The sandboxed shell's Crashpad failure was a command-boundary issue; the final current-source Mac route subsequently passed from the host-capable context. See the current [local qualification](11-local-qualification.md). The newer report records `keychain_mode: mock` but has no field for whether an OS dialog appeared or proof of system-Keychain isolation. The dated diagnostics below remain valid records of earlier failed attempts, not current blockers.

This note records the saved API 7 readiness diagnosis, the current-source build-only comparison, and the browser preflight change. At the time of those diagnostics, no native Chrome, system Keychain, or system browser profile was accessed; the later headless run used a temporary profile inside its isolated Linux container. The subsequent successful visible Mac qualification is separate and recorded in the current local evidence.

The phase-level goal assessment and remaining acceptance gaps are summarized in the [Phase 11 verification](../11-VERIFICATION.md).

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

That first bounded comparison **failed** at the package configure stage: CMake FetchContent attempted the project's pinned Muhtari source and DNS resolution failed (`Could not resolve host: github.com`) three times. Network remained disabled for that attempt; no dependency was fetched. Route diagnostics are preserved under `build/browser-host-worktree/mac-player-build-20261121T172106Z-10582/route-20261121T172108Z-11485/`, especially `compile-route.log` and `runner-observations.json`. At that point, no player build report/assets existed and the current-bundle run was unrun. The later corrected build and current API 7 headless run are recorded in the follow-up below; the earlier failure remains historical and is not treated as the final build result.

## Preflight change and checks

`scripts/check-browser-macos-player.sh` now requires the exact pinned archive entry for `Google Chrome for Testing.app/Contents/Info.plist`, checks that the extracted metadata is a regular non-symlink file confined to its run-owned bundle, and reads `CFBundleShortVersionString` with `/usr/bin/plutil` as a string. Parser failure or any value other than the literal `158.0.8127.36` stops before the runner. The archive SHA-256 and binary path confinement checks remain. The executable `--version` preflight has been removed. The visible runner remains behind its smoke/qualify mode guard; its source still has one `spawn(BINARY, ...)` carrying `--use-mock-keychain`, a fresh profile path and temporary HOME, with CDP checking the running version. These source contracts do not establish that a browser process ran or that the real Keychain is inaccessible.

The required red test first failed against the old shell at its direct `"$CHROME_BINARY" --version` execution. After the change, the metadata preflight test and exact-route fallback regression passed. `bash -n scripts/check-browser-macos-player.sh` passed. The inherited focused suite passed 397 tests, with zero failures, skips, or cancellations. A read-only parse of the cached pinned Mac archive's `Info.plist` returned `158.0.8127.36`; no native Chrome executable was started.

## Phase boundaries preserved

At the time of this diagnostic, native Mac qualification and rendered UI signoff remained `not-run`. The final current-source Mac route later passed 10/10; current rendered signoff and the separate API 8 route are recorded in [final local qualification](11-local-qualification.md). Hosted exact-source/ref/workflow/artifact binding remains pending. Firefox v2.2 remains at one attempt and zero retries; the NES release-receipt gate and Playstead pause are unchanged. The full project regression script was not part of this phase and remains unrun.

## Saved Mac report correlation and the native stop

The shared screenshot's file metadata is 2026-11-21 06:05:14 EST (11:05:14Z). A visible CFT smoke report was written at 06:05:01 EST, with process cleanup recorded; the next visible smoke began at 06:05:48 EST, after the screenshot. The 06:03 report confirms that our runner directly launched pinned Chrome for Testing 158.0.8127.36 visibly from its app bundle. That makes this session's launch possibly the source of the Chrome window shown in the screenshot. The report does not record the OS dialog or capture child-process arguments, so it does not prove which process raised the prompt or whether Keychain state changed. The screenshot itself is not part of the saved build evidence.

| Saved run | Recorded facts | What the report does not establish |
|---|---|---|
| `build/browser-host-worktree/mac-player-smoke-20261121T110326Z-1200/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T110450967Z-eeafeb51` | The report identifies Chrome for Testing 158.0.8127.36, `visible: true`, `headless: false`, `launch_method: pinned_binary_direct`, and `Google Chrome for Testing.app`. Its run directory timestamp is 11:03:26Z (06:03:26 EST); report mtime is 06:05:01 EST, 13 seconds before the screenshot file mtime. It failed at `CDP Page.navigate timeout`; no `keychain_mode` field exists; the report records process cleanup. | It confirms that our runner visibly launched the pinned app near the screenshot time, making this session's run possibly the source of the Chrome window. It records no Keychain dialog observation or child-process argv, so it does not prove that this process raised the prompt or whether a system Keychain read/write occurred. |
| `build/browser-host-worktree/mac-player-smoke-20261121T110548Z-19597/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T110656706Z-a31d3b77` | Visible Chrome for Testing `158.0.8127.36`, expected revision `1727472`; failure `CDP Page.navigate timed out after 45000ms`; no `keychain_mode` field. The run began at 11:05:48Z (06:05:48 EST), 34 seconds after the screenshot file mtime. | This run starts after the screenshot and is not the leading candidate for the captured dialog. It also records no OS dialog or child-process argv. |
| `build/browser-host-worktree/mac-player-smoke-20261121T112121Z-15192/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T112240115Z-d5b01a77` | Visible pinned CFT `158.0.8127.36`, revision `1727472`, CDP version `Chrome/158.0.8127.36`, archive SHA-256 `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2`; report records `keychain_mode: mock`, temporary profile/HOME cleanup, and the Wasm-readiness timeout. | No screenshot or OS dialog observation; no independently captured argv; no proof about system Keychain reads or writes. The Linux helper's fallback-stage attribution is inconclusive as described above. |
| `build/browser-host-worktree/mac-player-smoke-20261121T125348Z-86880/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T125443721Z-aff8e9e6` | Report records mock mode and the pinned version/revision, but binary version is `not-checked`; Chrome exited before CDP with a Crashpad bootstrap handshake permission error. The report records process cleanup. | No browser identity check completed, no screenshot/dialog observation, and no evidence about Keychain effects. |
| Nearby runs `20261121T125126966Z-f604f19d` and `20261121T125603425Z-af6366a5` | Both are visible smoke-pass reports with `keychain_mode: mock`; the later run reports temporary HOME/profile cleanup. | Neither records whether macOS displayed a Keychain prompt or captures subprocess argv; a smoke pass cannot prove absence of Keychain access. |
| Historical qualification `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/mac-player-qualification.json`; run `20261121T134341293Z-b55e9f31` | `qualified`, 10 scenarios, mock mode, and pinned CFT 158.0.8127.36. | It is bound to historical tree `f4202a07f4efe327fd9289177a4270ce1d553ca2`; current validation rejects it because it lacks `prior_foreground_process_restored`. The default screenshot was captured after the 200% zoom change. It is not current-source native or UI evidence and does not establish Keychain isolation. |

The recorded `keychain_mode: mock` is a report/configuration value, not an independently captured child-process command line. Current runner source requests exactly one `spawn(BINARY, ...)` with `--use-mock-keychain`, `--user-data-dir=${profile}`, and `HOME: browserHome`; its CDP check validates the running browser version. That check establishes the identity of the browser endpoint that answered, not that no other browser process ran or that the operating system Keychain was untouched. The earlier source route also had an executable `"$CHROME_BINARY" --version` preflight before the isolated Node runner. That probe is now replaced with plist metadata validation. The 06:03 report confirms a visible direct launch of the pinned CFT app, and its timestamp is 13 seconds before the screenshot metadata; this session's launch is possibly the source of the window. The saved evidence still does not capture the OS dialog or child argv and cannot establish which process raised the prompt or whether Keychain state changed.

The CFT report identifies revision `1727472`; Chromium's [source refs index](https://chromium.googlesource.com/chromium/src.git/+/refs) includes tag `158.0.8127.36`. The exact-tag [`test_launcher_utils.cc`](https://chromium.googlesource.com/chromium/src/+/refs/tags/158.0.8127.36/chrome/test/base/test_launcher_utils.cc) is the matching source location. The available source lookup returned the [main-branch file](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/chrome/test/base/test_launcher_utils.cc), whose comment says the mock switch is used to prevent blocking permission dialogs. The web reader could not retrieve the exact-tag file during this pass, so this comment confirms Chromium's documented intent but is not an independent inspection of the pinned source implementation. Neither that intent nor the presence of the flag proves absence of Keychain access.

## Historical final disposition (before the final 2026-11-22 native rerun)

| Area | Disposition |
|---|---|
| Wasm readiness | **Current isolated readiness observed; historical failure attribution remains inconclusive.** The old visible Mac run timed out, and its Linux replay showed startup refusal through a query-string fallback that the fixed server rejects. The later current API 7 bundle passed the isolated headless ready-and-fixture-admission diagnostic; this does not qualify gameplay, native display/input/audio, or rendered UI. |
| Prompt cause and Keychain effects | **Unproven.** The 06:03 report confirms our runner visibly launched pinned CFT directly from its app bundle; its report was written 13 seconds before the screenshot timestamp, so this session's launch possibly opened the Chrome window. The report records no OS dialog, child argv, or Keychain activity, so it does not establish whether this process raised the prompt or whether Keychain state changed. The later 11:22Z run records mock mode but no prompt state. If a dialog is currently open, the user action remains Cancel only; never reset or change the default Keychain. |
| Native verification | **Stopped.** `HOST-12` and `HOST-13` remain partial; `VERIFY-07` remains unsatisfied. The Chrome window likely came from this session, but the prompt cause and Keychain effects remain unresolved. The next native decision requires a later workflow to establish a safe pinned launch path without access to or modification of the maintainer's system Keychain. A suitably isolated native macOS arm64 environment is only an option if that workflow independently establishes feasibility. |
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

**Historical next actor:** Before the final current-source run, the next Phase 11 workflow was expected to resolve the native-launch stop. That route is now complete. No user action is needed for the report gap: the final qualification preserves mock mode but does not record an OS-dialog observation or system-Keychain isolation proof.

## Later current-source API 7 follow-up — 2026-11-21

The preceding Plan 11-05 result records what was known when that plan finished. A later build-only comparison and isolated readiness run superseded only its “current bundle/run unrun” status; the historical timeout report and its inconclusive attribution remain unchanged.

After adding `tests/browser/docker-container-cleanup.mjs` to the worktree snapshot allowlist, `scripts/check-browser-host-worktree.sh mac-player-build` passed. The first attempt stopped before Docker because the allowlist was missing that helper; the corrected build passed 37/37 focused build/host tests, the API 7 package/profile suite, relocated consumer denial checks, package export checks, and the Wasm player build. Build run `20261121T184750Z-4699` records `browser: not-run`.

The resulting current player bundle was then tested once with the latest `tests/browser/api7-headless-readiness.mjs` through two pinned, network-disabled Linux/amd64 Docker runs. Headless Chrome 157.0.8103.50 served all six fixed assets, reached “Emulator ready,” and accepted the generated A78 fixture. The generated fixture was not started; this is readiness/admission evidence only, not gameplay, input/audio, rendered UI signoff, zoom, native macOS qualification, or physical output evidence. Both Docker CLI close events were observed and both run-owned container IDs were confirmed absent. The report validates and explicitly marks native/UI evidence `not-run`.

| Preserved artifact | SHA-256 |
|---|---|
| [Current API 7 build report](11-current-source-mac-player-build.json) | `204d4273e9076b5791309f96c2eae4d604e1cb1e1cb682e4ee366d353f4a0dcf` |
| [Current API 7 relocated consumer report](11-current-source-api7-consumer-report.json) | `f4ced32399b7a853da086987da1158cc18d4837583966e2033e7f3b7bb8ccb52` |
| [Current isolated API 7 headless readiness report](11-current-source-api7-headless-readiness.json) | `603076d68d55195b1fd14fc8279f660382ca0542bf4294b525741fdbe74fa309` |

At the time of the earlier note, the maintainer could not identify the screenshot's source. A 2026-11-22 correlation adds that the 06:03 report confirms our runner visibly launched pinned CFT directly from its app bundle; the timing makes this session's run possibly the source of the Chrome window. No report captures the OS dialog, child argv, or Keychain activity, so the prompt cause and any Keychain effects remain unproven. The final native run later qualified the current API 7 source; it does not provide OS-dialog observation or system-Keychain isolation evidence. This historical readiness result does not substitute the materially weaker API 8 one-button diagnostic or change the v2.2 Firefox one-attempt stop.

## Chromium Keychain-dialog source review (2026-11-22)

This review predates the final current-source native qualification and records the caution that applied at that time. The maintainer clarified that the screenshot was old, that the dialog had not recurred for a long time, and that this Mac has a GUI. The later approved pinned-browser route passed; this historical source review does not establish dialog state or system-Keychain isolation and is no longer a launch blocker.

The official [Chromium macOS build instructions](https://chromium.googlesource.com/chromium/src/+/refs/heads/main/docs/mac_build_instructions.md) say a developer build may display Keychain and incoming-network permission dialogs, and recommend `--use-mock-keychain --disable-features=DialMediaRouteProvider` to avoid them while warning that these switches change subsystem behavior. The current visible-player runner already supplies `--use-mock-keychain` and disables `DialMediaRouteProvider`; it also points `HOME` at a fresh temporary directory.

At the time of this source review, the screenshot metadata was correlated with the preceding 06:03 visible CFT run, whose report confirmed an app-bundle launch but did not identify the dialog. The documented example concerns Chromium developer-build permission prompts; the maintainer's screenshot says no keychain was found to store “Chromium.” A fresh temporary home may also change where macOS expects a login keychain. Those facts did not establish whether that exact CFT build, prompt, and temporary-home combination could access the system Keychain, so the recommendation then was to stop. The maintainer later clarified the screenshot was old and the dialog had not recurred for a long time; the final bounded current-source route passed from the host-capable Mac context. The route report still does not establish OS-dialog state or system-Keychain isolation. Do not infer either from this historical source review.

An additional primary-source review found Chromium's [`os_crypt_mac.mm`](https://chromium.googlesource.com/chromium/src/%2B/f1ab93849fe9436e27b27ad76d59369a6ad40ce9/components/os_crypt/os_crypt_mac.mm) checks `--use-mock-keychain` in its OSCrypt encryption-key path and uses `MockAppleKeychain` there. This is scoped to that subsystem; it is not an OS-level Keychain access boundary. The inspected source commit is not the pinned CFT 158.0.8127.36 source, so it cannot prove how every component in the pinned binary behaved. Apple's [Keychain access-control documentation](https://developer.apple.com/documentation/security/access-control-lists) explains that macOS consults item ACLs and can ask a user to deny, allow, or always allow an app; no saved report establishes which prompt action, if any, occurred here. Together, these sources support keeping the native stop: the temporary HOME/profile and mock switch reduce exposure in specific ways but do not prove that the system Keychain was untouched.


## Maintainer correction (2026-11-22)

The maintainer clarified that the supplied screenshot was old and the Keychain dialog has not recurred for a long time. The timestamp-based source attribution in this document is speculative; proximity does not establish that the runner caused the historical dialog or indicate a current issue. See [the later native executor diagnostic](11-native-cft-shell-diagnostic-2026-11-22.md).
