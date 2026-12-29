# Browser host qualification

The shipped browser player in `examples/browser-player` and its prebuilt release
folder are described under [Browser player saves](#browser-player-saves) and
[Shipped player and release folder](#shipped-player-and-release-folder) below.
The route below remains the API 8 Linux/amd64 browser host and save regression.

This guide describes one reproducible browser route through the installed
`libfuturo::web` consumer. Its evidence applies to the exact source, project-
generated Muhtari input/audio diagnostic, pinned Muhtari battery diagnostic,
Emscripten package and Chrome for Testing Headless Shell
listed below. It does not establish general browser compatibility.

## Prerequisites and canonical command

You need Git, Docker with Linux/amd64 container support, and public network
access for the pinned core source, Emscripten image, Chrome for Testing archive,
and browser runtime package indexes. The route uses a project-generated
input/audio fixture and a pinned MIT battery diagnostic; no commercial ROM or
BIOS is needed.

From the repository root, run the no-argument route:

```sh
./scripts/check-browser-package.sh
```

A clean checkout is required, including no untracked files. The script refuses
a dirty checkout, records the source commit and tree, and builds from a
read-only archive of that committed revision. This keeps the reported source
identity aligned with the files compiled by the container.

The default route builds the package and relocated consumer once, then runs the
complete eight-scenario inventory without rebuilding between scenarios:

| Scenario | Evidence focus |
| --- | --- |
| `identity` | Public package identity and refusal of a mismatched identity before content load. |
| `host-tracer` | A started session advances through the public consumer with expected frame and audio observations. |
| `host-content` | Generated-content selection, refusal and retry behavior, rendered output and local-file handling. |
| `host-input` | Trusted keyboard input and release behavior. |
| `host-input-audio` | Public PCM checks, Web Audio graph setup and interruption handling. |
| `host-lifecycle` | Hide/restore lifecycle, input and audio retirement, explicit resume and teardown behavior. |
| `host-saves` | Pinned MIT battery diagnostic, IndexedDB 1/1 save/readback, same-origin reload and reselection, pre-advance 1/1 restore, then 2/2 continuation/readback. |
| `host-ui` | User-visible status, controls, keyboard behavior and runtime-error reporting. |

The script also supports `--compile-only`, `--package-only`, `--consumer-only`,
and `--scenario=<name>` for diagnosis. These are diagnostic-only focused modes
and do not replace the no-argument route: a successful single scenario or build
stage is not a complete browser qualification.

Current package identity: Muhtari `0.18.1`, source
`a051a3b3e3da1464c92d1e8084465411cb1f228d` (API 8, ABI 1, behavior 8),
with this ordered profile/configuration set:

1. `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic`
2. `muhtari-pal-v1` / `muhtari-pal-joystick-default`

The consumer exposes a visibly labeled native profile selector with NTSC
selected by default. PAL output is a complete 320×292 INDEX8 raster at the
exact 3,546,894/71,051 frames per second cadence, with 48,000 Hz mono S16 audio
and a maximum of 962 samples per frame. The route checks the PAL raster,
cadence and bounded PCM against its independent expectations. PAL battery
saves are unsupported, and machine snapshots remain unsupported.

Package identity alone is not browser qualification. The exact source/build,
profile set, selected profiles, fixture, browser and served artifacts for a
completed run are recorded in that run's aggregate report; this guide does not
embed a self-referential source SHA. Treat local qualification as passed only
when the report records `qualification-pass` and all eight scenarios pass on
their attempt-one run. The `0.11.1` row below is historical NTSC evidence,
not a result for the current `0.18.1` source.

## Historical qualified row and build settings

The earlier qualified NTSC route fixed these inputs in its script and relocated
consumer. The current package identity is listed above; this historical row does
not qualify the v0.18.1 source or PAL browser behavior.

| Input | Qualified value |
| --- | --- |
| Core | Muhtari `0.11.1`, source `d58f125297c4d63a7a8108112a5eafff6f53a76a` |
| Contract tuple | API 8, ABI 1, behavior 6 |
| Profile and configuration | `muhtari-ntsc-v2`; `muhtari-ntsc-battery-diagnostic` |
| Generated fixture | `generated-muhtari-a78-api8-v1`, 16,512 bytes, SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e` |
| `host-saves` fixture | `muhtari-battery-diagnostic-a78-v1`: Muhtari `tests/diag/battery.a78`, 16,512 bytes, MIT, fixture commit `4642ded6d026f456acf798a43efb081b76987018`, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`; sourced from `tests/roms/manifest.txt` in the pinned core revision above |
| Emscripten SDK | `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894` |
| SDK platform | Requested and resolved as `linux/amd64` |
| Browser | Chrome for Testing Headless Shell `157.0.8103.50`, revision `1717349`; archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f` |

## Using the browser battery save

For this exact Muhtari API 8 route, a save can be restored after an orderly
reload at the same origin and in the same browser profile. After reloading,
reselect the same local content; a matching battery save is restored before the
guest advances. The selected local file is not retained by the page across the
reload, so the content must be selected again.

For an NTSC session, the host matches a saved row against the selected content
digest, core ID and build, LibFuturo build ID, API and behavior revisions,
profile and effective configuration, and battery media identity and extent.
It also validates the save envelope version and host-owned revision. The
selected content digest is used only in local IndexedDB identity metadata; the
original content bytes, filename, or path are not stored. The battery-media
payload is stored locally so the emulator can resume. PAL has no qualified
battery media, so its save controls stay unavailable and the browser host does
not perform media-copy or IndexedDB save/restore operations for PAL.

If no matching row exists, the consumer starts a fresh session. A same-content
row saved by an earlier build (Muhtari `0.11.1` or `0.12.0`, or an earlier
LibFuturo build) is valid under its historical build identity but is refused by
the current exact-build identity. Saves from the previous build are refused,
not deleted. Refusal does not import, replace, or delete the row. Choosing **Start
without saving** allows non-persistent play and does not replace the preserved
row. To save under the current build, explicitly confirm deleting the selected
row for this game; only that selected row is removed, while other content
identities remain unchanged. After deletion, a new current-build save can be
restored after an orderly reload. There is no automatic migration or
cross-build row coexistence in the current one-row-per-content schema.

Other corrupt or identity-mismatched rows are also refused rather than
imported or replaced. The consumer reports the refusal and offers a
non-persistent start, deletion for this game, or selection of another game.
Deletion requires confirmation and can delete only the saved row for the
currently selected identity.

Browser storage is best-effort and user-clearable. Browser settings or site-data
cleanup can remove it, and the browser may evict it. No encryption or
confidentiality guarantee is made: same-origin code or another user of the
browser profile may be able to read site data. This route is qualified for
orderly reload only. No promise is made about browser-crash or power-loss
behavior, eviction, private-mode retention, backup, sync, migration,
portability, another browser, or machine snapshots.
Although the NTSC core descriptor advertises snapshot capability, this
qualification consumer exposes no machine-snapshot workflow; the shipped
player's in-game menu does (see [The player page, recents and save
states](#the-player-page-recents-and-save-states)). The PAL descriptor does not
advertise that core capability.

Chrome's [Headless mode](https://developer.chrome.com/docs/automation-and-testing/headless)
runs without a visible browser window. The route uses the separately distributed
[Chrome for Testing](https://developer.chrome.com/docs/automation-and-testing/chrome-for-testing)
Headless Shell and verifies its downloaded archive digest and reported version.
This is one pinned browser row, not a claim about other Chrome releases or
browsers.

The relocated consumer's actual link command selects `-sENVIRONMENT=web`,
`-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString`, and keeps the Emscripten
runtime alive after `main` with `-sEXIT_RUNTIME=0`. The browser is launched with `--no-sandbox`,
`--disable-gpu`, and `--disable-dev-shm-usage` for this controlled test
environment. Those are route-specific launch settings: they make no production
sandbox claim and provide no GPU-rendering qualification. Do not copy them as
production deployment guidance.

The report distinguishes the outer local or GitHub Actions runner from the
Linux/amd64 SDK container and records the Docker daemon and resolved toolchain
identities. It records the browser runtime package inventory as
`installed-unpinned`: the resolved apt packages are observed, but their
versions are not independently pinned. Identity and hashes support lineage
and mismatch detection; they are not authentication or attestation.

## Browser player saves

This section describes the shipped player in `examples/browser-player`, not the
frozen API 8 qualification consumer above. The qualification route is unchanged
and still runs `muhtari-battery-v1` at 34,816 bytes in its own `host-saves`
scenario.

The shipped player stores battery saves in the IndexedDB database
`libfuturo-saves`, object store `saves`, under the compound key
`(namespace, contentSha256, kind="battery", slot="0")`. `contentSha256` is the
bare whole-file SHA-256 of the loaded cartridge. The cartridge name, its path and
its bytes are never stored; only the digest, the save payload and its metadata
are.

`saveFormat` is the core's media identity verbatim: `nesturbator-save-ram-v1` for
NES and `muhtari-battery-v1` for the 7800. A media layout change mints a new
`-vN` identity. A stored save loads only when the content hash matches, the
format is accepted for that system, the stored extent equals the live media
extent and the payload digest verifies. Core, LibFuturo and module build ids,
API and behaviour revisions, profile and configuration are recorded as
provenance; they are never compared. A save written by an older build therefore
loads under a newer one when its content, format and extent still match.

The player saves about one second after a battery byte changes, and on pause,
when the tab is hidden and when the page is left. `pagehide` writes are best
effort, so only the last moment can be lost if the page closes suddenly. Browser
storage is best effort: the browser or the player can clear it, and the player
does not request persistent storage.

History keeps the current committed copy plus the five most recent earlier copies
(six payloads per game). "Restore earlier save" lists the earlier copies with
their timestamps; restoring asks for confirmation and backs up the current copy
first. "Export save" writes the live battery bytes as a raw `.sav` file named
after the chosen game file (its basename with the extension replaced by `.sav`).
Import checks that the file size equals the live media extent, names the game,
asks for confirmation and backs up the current save before importing. An
identical import is reported without adding history.

One tab writes a given game at a time: a Web Lock per save key plus
compare-and-swap in the store. A second tab still plays, but its saves are off
with a clear notice, and a stale write is refused so the newer row survives. A
refused or damaged row is kept unchanged, saving is off for that game, and only
an explicit delete removes it.

On a new-store miss the 7800 path can read one row from the old
`libfuturo-battery-saves` database. The reader requires the exact old identity
(`muhtari`, `muhtari-battery-v1`, 34,816 bytes, matching content and payload
digests); it never creates, modifies or deletes the old database, and it writes a
new record only at the next commit. The NES path has no legacy row.

NES support: the shipped player accepts `.nes` files by the iNES or NES 2.0
header, plays them through `libfuturo-nes` (Nesturbator v0.1.55) at 256x240
RGB24 with 8:7 pixels, and maps the D-pad, A, B, Select and Start. NTSC runs at
39375000/655171 frames per second. A cartridge whose header or file name says
Europe or PAL runs as PAL. Unsupported cartridges are refused with a specific
reason. Reset is a power cycle: it reloads the same cartridge bytes and
restores the game's save before the new instance advances.

The shipped 7800 player runs Muhtari 0.18.2 through four play configurations:
`muhtari-ntsc-play`, `muhtari-pal-play`, `muhtari-ntsc-play-savekey` and
`muhtari-pal-play-savekey`. A cartridge header's TV bit picks the region; the
always-available Region selector (Auto, NTSC, PAL) can override it, and a
headerless `.bin` asks for NTSC or PAL before it loads. SaveKey is supported: a
header that declares it attaches it automatically, and the player can attach it
for a game that saves without declaring it. High-score (HSC) saving is
unsupported; an HSC-only cartridge says high scores are not saved. Pause, Reset,
Select and both difficulty switches are console-switch controls.

PAL 7800 games are drawn with the warm NTSC palette. The bridge does not ship a
PAL colour table and Muhtari does not expose one, so PAL colours are an
approximation rather than accurate output; the raster size, cadence and audio
are still the PAL profile's.

The frozen API 8 `host-saves` qualification route above is unchanged. It still
runs the pinned Muhtari battery diagnostic with `muhtari-battery-v1` at 34,816
bytes; the shipped player's store and rules do not alter that route.

## The player page, recents and save states

The launcher shows four recent games and a **More** button that opens the full
history. **Open a file…** browses remembered folders on desktop and in browsers
with directory picker support. **Browse other files…** opens the system file
picker. **My Folders** manages the folder list. A file can also arrive by drag
and drop, File > Open Game…, a desktop double-click or the command line.

The desktop shell keeps up to 50 games and passes display names, systems,
opaque IDs and available content digests to the page. Opening a recent game
uses the same file checks as a new open. Browser recents use IndexedDB and
reopen the picker for a file the page no longer holds.

The launcher uses available artwork, a locally stored pause thumbnail or a
saved-state preview, in that order. A console icon fills in when no picture is
available. Pause thumbnails are keyed by game content and stored separately
from save states. **Show FPS** in Settings and Game settings displays the rate
of newly presented game frames during play.

Start goes to the game. Home on Switch, the Xbox button or the PS button
toggles the overlay when the host exposes that button. Escape also works.

The in-game menu opens from the rail Pause button, `Escape`, or a controller's
Home button. **Resume** returns to the picture. **Game settings** holds Sharp pixels,
Reset, Select, difficulty, Region and SaveKey where they apply. **Controls**
repeats the system's key map. **Return to launcher** tears the running game down
(its final battery save is flushed) and restores the launcher.

**Save state** captures the paused machine, stores it per game and confirms with
the capture time. **Restore state** lists this game's states; a compatible row
restores and closes the menu into the captured frame, while an incompatible row
names the first mismatch (game, build, profile, extent, payload or digest) and
leaves the menu open and the machine untouched. A game keeps at most five
states; the oldest is dropped. A state is keyed by namespace, content hash,
build, profile and configuration, so a state from another game or build is
refused before the core is called. No state loads on its own, and a state never
replaces the game's own battery save or its history.

NES (Nesturbator 0.1.55) captures and restores a real state. A state belongs to
the build that captured it, so states from an earlier NES core are refused and
left as they are; battery saves carry over. Atari 7800
(Muhtari 0.18.2) returns unsupported for snapshot size in the shipped play
configurations, so the menu says "Save states aren't available for this game."
and the game keeps running. Master System and Game Gear offer no save states;
which of their battery saves are kept is in the [Master System and Game Gear
guide](cogmaster-profile.md#in-the-player). Mega Drive cartridges without a
battery capture and restore states; those with a battery offer none, so a
restore cannot roll their save back. TurboGrafx-16 / PC Engine (DuoSpool) has
neither saves nor states, and WonderSwan (AweBird) has battery saves but no
states. State storage is IndexedDB under the app origin and
is best effort: the browser can clear it, and the page does not request
persistent storage.

The frozen API 8 qualification consumer above is unchanged and still exposes no
machine-snapshot workflow; this section describes the shipped player only.

## Shipped player and release folder

The shipped player is one JavaScript interface for NES, Atari 7800, Game Boy,
Game Boy Color, Master System, Game Gear, Mega Drive / Genesis, TurboGrafx-16 /
PC Engine, WonderSwan / WonderSwan Color and Neo Geo Pocket Color. The PC
Engine module is wasm64 and needs a browser with WebAssembly memory64. The page
never displays the chosen file's name, path or bytes; it names the detected
system and keeps the export filename local to the download.

`scripts/play-web.sh --build-only` builds the cores and writes a release folder
to `build/browser-player/dist`. The folder is fixed `index.html`, fixed
`boot.mjs` and a `manifest.json` that names every other asset with its SHA-256
and the pinned core identities. `boot.mjs` fetches the manifest and dynamically
imports the page, player, recents, save rules, save-state rules and core modules
it names, so a clean copy with digest-renamed files and a rewritten manifest
runs unchanged. The two FuturoPlayer ink-only SVGs ship as entry assets. The
page carries its own strict meta content security policy; it needs no npm, no
Emscripten and no special server headers. `NOTICE.md` and the Apache-2.0
`LICENSE` ship in the folder, and the browser Settings licence link resolves to
`NOTICE.md`.

The folder also carries `hosted.html`, `hosted.css` and `hosted.mjs` for a host
application that brings its own library and menu. Open `hosted.html?hosted=1`;
it is NES only, and its commands and events are described in
[the player host contract](player-host-contract.md#hosted-mode-today-contract-version-2).

The release test checks that the manifest covers every shipped file with a
matching digest, that the core identities match the pins, and that a clean
digested copy still resolves every file. Repeated mount and destroy, including
destroy during load, are covered by the lifecycle test.

## Reports and pass interpretation

The ignored run directory is `build/browser-package/<run-id>/`. The aggregate
qualification report is
`build/browser-package/<run-id>/evidence/browser-qualification.json`; the
relocated consumer report and route log are alongside it. Per-scenario browser
reports and logs are under the `evidence/qualification/` subdirectory. These
files are local generated evidence, not source inputs.

Treat the browser route as passed only when the aggregate reports
`qualification-pass`, binds the consumer and browser reports to the same source
and run identity, and validates all eight attempt-one scenarios as passed. The
`selected_profiles` field separately records the profile/configuration each
scenario exercised; the package's declared profile set does not by itself
prove that both profiles ran. `host-tracer` must report the observed
NTSC→PAL→NTSC sequence, while every other scenario reports the NTSC pair. The
aggregate binds source/build, package/profile set, fixture, browser, served
artifacts and scenario results, and fails on missing or mismatched evidence
without retrying scenarios. The script's final `Result: PASS` is its exit
result; focused mode success, package build success or an individual scenario
report is not the aggregate result.

The report records local and hosted runner facts separately. A local run does
not establish a hosted result. Hosted execution is pending until an authorized
remote ref contains the exact tested source and selected workflow; workflow
configuration alone does not show that hosted jobs passed. Branch-protection
enforcement is unverified.

## Evidence limits

- Qualification is limited to the project-generated input/audio fixture and the
  pinned battery diagnostic listed above. The browser route does not qualify
  arbitrary games, cartridge boards, firmware or user files.
- The `host-saves` scenario uses the pinned MIT battery diagnostic to qualify a
  full-span 1/1 IndexedDB commit/readback, same-origin reload, local reselection,
  1/1 restore before guest advancement, and independent 2/2 continuation and
  readback. It does not qualify arbitrary game
  media, browser snapshots, or machine-state recovery. Native snapshot evidence
  is described separately in the [Muhtari profile](muhtari-profile.md); it does
  not transfer to this route.
- On the pinned generated fixture, the PCM digest oracle checks the first 15
  frames; later frames and other valid media use the profile's sample-count
  bounds. The report counts only frames actually checked against that digest.
- Audio assertions observe PCM and its Web Audio graph; this is graph-only audio
  evidence. The
  [Web Audio API](https://www.w3.org/TR/webaudio-1.0/) is a software audio
  processing interface; this route does not qualify physical speakers or
  device output.
- The lifecycle route records a same-origin back/forward-cache probe, but the
  pinned delegate reports `BackForwardCacheDisabledForDelegate` and records
  BFCache restoration as not qualified.
- This route provides no cross-browser qualification. It provides no mobile
  qualification, hardware qualification, broad Wasm-target qualification or
  GPU-rendering qualification. It carries no stable ABI or software-release
  promise.
- The core runs in-process in the test consumer. This route does not establish
  crash isolation or a production browser security boundary.

For the recurring workflow configuration and its recorded hosted evidence,
see [CI activation](ci-activation.md). The phase evidence remains the source of
truth for which exact committed revision completed local and hosted runs.
