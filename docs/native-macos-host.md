<!-- generated-by: gsd-doc-writer -->
# Native macOS player

The LibFuturo player is a local macOS arm64 app built from the installed
`libfuturo` package. It opens caller-selected local A78 files and DMG cartridges
through the `muhtari-ntsc-v1` and `gabbaboy-dmg-v1` profiles. The ordinary app
also opens Master System, Game Gear, and Genesis cartridges through three
additional profiles. Its AppKit picker and optional command-line file request
use the same bounded reader. CGB-only content is not supported. The app keeps
selected ROM contents and private paths out of the bundle and diagnostics.

| System | File suffix | Profile |
| --- | --- | --- |
| Atari 7800 | `.a78` | `muhtari-ntsc-v1` |
| Game Boy | `.gb`, `.gbc` | `gabbaboy-dmg-v1` |
| Master System | `.sms` | `cogmaster-sms-ntsc-v1` |
| Game Gear | `.gg` | `cogmaster-gg-ntsc-v1` |
| Genesis | `.md`, `.gen`, `.bin` | `genewhip-ntsc-v1` |

Suffix matching is case-insensitive. The chosen profile checks the file before
playback. You can try your own ROMs locally. Qualification uses generated
fixtures on macOS arm64 and makes no claim about commercial game compatibility.

[The Core Wave 2 build](macos-wave2.md) adds independent opt-ins for Atari
2600 and ColecoVision, with separate firmware selection for ColecoVision.

An explicit macOS arm64 opt-in build also carries the experimental NES profile
from the receipt-bound Nesturbator v0.1.33 package. LibFuturo's exact public consumer and windowless player
checks pass for this package; native playback and local install were not run on
it. The route remains explicitly experimental because this covers only the
generated test cartridge, not broad title or board compatibility; a
formal support decision and wider game coverage are separate work.

The window title and accessible title show **No content**, **Opening**, or
**Ready: _filename_**. Ready appears after the active content's first frame has
been presented. The host submits AppKit accessibility announcements when that
state changes. The Open button, File > Open… menu item, and Command-O shortcut
share one availability rule; they are disabled during loading, while a picker
or error sheet is open, and during shutdown.

The resizable viewport preserves the selected profile's raster ratio. The
minimum content size keeps the active display, full controller legend, and
Open button visible, with width derived from the measured footer legend.

## Build and launch a local development app

From the checkout root on macOS arm64, build the player bundle with the focused
helper:

```sh
./scripts/check-macos-player.sh --build
```

The helper builds the product-only app and the focused installed-consumer test
configuration. A successful local `--build` auto-updates the local development
app at `~/Applications/LibFuturo.app` after all build and bundle checks pass. It
stages and checks the product-only bundle before replacing the previous copy.
CI skips this side effect. If the player is running, the install is deferred to avoid
replacing files under an active app; quit it and rerun `--build` to apply the
update. Set `LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1` to skip the local install.
The installer's home directory is resolved at runtime; account names and
absolute home paths are not stored in the repository.

To build and verify the experimental NES candidate, set
`LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1` for `--build`. Add
`LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1` to run the complete preinstall checks
without replacing the local app. The NES path pins the v0.1.33 macOS arm64
library archive and provider receipt by SHA-256 and source commit; it never
follows a floating latest release. A successful experimental build can update the same local app
only after its package, consumer, product-boundary, native playback, recovery,
and A78/DMG regression checks pass.

With the same NES selector, `--build-only` checks the signed experimental
bundle and its pinned SDK without opening a window or installing the app. Use
`--tests` afterward to select the relevant windowless checks.

This local install is an ad-hoc development build for dogfooding, not a public
release or release-gate evidence. The release workflow still installs only the
exact gated, signed and notarized artifact. Launch the local app without
blocking the terminal or taking foreground focus:

```sh
open -g "$HOME/Applications/LibFuturo.app"
```

On launch without arguments, the app presents the native file picker. Select one
local file of an eligible type. CGB-only content shows **Content not
supported** with the message, “This app supports the selected Atari 7800 and
DMG profiles. CGB-only content is not supported.” Dismiss it to return to the
picker and retry. Picker cancellation behaves as follows:

- canceling the initial picker leaves the app idle
- canceling a replacement picker preserves the active session

To start a file directly in a new instance of the ordinary app, pass `--content`
to the same bounded open path:

```sh
open -g -n "$HOME/Applications/LibFuturo.app" --args --content "/path/to/game.sms"
```

Genesis uses its linear configuration by default. Choose **Game > Use Genesis
8 KiB SRAM for Next Open** or add `--genesis-sram` alongside a Genesis content
argument to select the explicit SRAM configuration. The Game menu shows the
active Genesis configuration. The menu choice clears after a successful
Genesis open and survives cancellation, refusal, and opening a different system.

Empty, unreadable, non-regular, truncated, over-limit, or rejected inputs produce bounded
accessible feedback and allow retry through Open. The reader caps Atari 7800
and Game Boy inputs at 1,048,704 bytes, Master System and Game Gear at
1,049,088 bytes, and Genesis at 4 MiB. Reader/load failures return to a retryable state
without echoing the private path or file contents. Replacement and shutdown
stop new guest work, drain an already reserved call, then destroy the instance
and release its buffers. A trusted in-process core call that hangs can still
prevent shutdown from finishing.

## Controls and display

When an A78 profile is active, the visible legend maps the two ports as follows:

| Player | Directions | Right fire (Button 1) | Left fire (Button 2) |
| --- | --- | --- | --- |
| 1 | Arrow keys | Z (Space alias) | X |
| 2 | W / A / S / D | F | G |

The visible legend and accessible help identify both fire actions for each
player. Z is Player 1's primary right-fire key.

A78 keyboard controls are available only while an A78 session is active.
Space remains an equivalent alias for Button 1. Z, X, G, W / A / S / D, and F
work by typed letter and by the matching US physical key position. If one key
event matches different controls by those two interpretations, the typed letter
takes priority. This keeps letter controls usable across keyboard layouts, while
the US physical positions remain available when the typed character is unmapped.
The API 7 default maps Button 1 to right fire
and Button 2 to left fire on both ProLine ports. Other keys are consumed by the game view
without reaching AppKit's text-input handler. Repeated key events are
consumed, and held input clears when the view, window, or application loses
focus. The game view regains keyboard focus after the picker or an error sheet
closes. Input is sampled immediately before each serialized `lf_advance`; a tap
shorter than one frame can be missed.

Hold **R** for the console Reset switch. **Game > Reset (⌘R)** sends Reset for
one normal frame and releases it automatically. The menu command is enabled
only after content reaches Ready.

**Game > Select** is an accessible native menu item with no keyboard shortcut.
It is available only while a normal API 7 NTSC session is ready and actively
advancing; it is disabled while idle, loading, in error, paused, or stopping,
and is absent from the PAL companion. Selecting it queues one console Select
pulse for the next successful guest advance. That advance releases Select on
the following successful advance, and repeated activation while the pulse is
pending coalesces into the same pulse. Generated-fixture checks confirm the
guest-visible high/low/high signal; this does not qualify named retail titles
or physical hardware.

**Game > Pause** stops guest frame scheduling and pauses host audio while
retaining audio already queued for playback. **Game > Resume** starts from a
fresh monotonic deadline, so time spent paused is not replayed as a frame burst.
The menu title and enabled state expose the current host action to assistive
technology; the command has no keyboard shortcut. This host control is separate
from the Atari console's guest-visible Pause switch, which this player does not
currently expose.

The game manuals describe examples for these bindings: in
[Commando](https://atariage.com/manual_html_page.php?SoftwareID=2166), X fires
and Z throws a grenade; in
[Double Dragon](https://atariage.com/manual_html_page.php?SoftwareID=2167), X punches and Z kicks. Space remains an equivalent alias for Player 1 right fire. These are documented actions, not a completed retail-title compatibility test.

The standard LibFuturo application menu provides **Quit LibFuturo (⌘Q)** for a
normal application exit.

### Master System, Game Gear, and Genesis

| System | Player 1 | Player 2 | Picture and audio |
| --- | --- | --- | --- |
| Master System | Arrows, Z or Space for Button 1, X for Button 2, Return for guest Pause | W / A / S / D and F / G for Buttons 1 / 2 | 256 × 192, 48 kHz mono |
| Game Gear | Arrows, Z or Space for Button 1, X for Button 2, Return for guest Start | Single port | 160 × 144, 48 kHz stereo |
| Genesis | Arrows, Z or Space for B, X for C, C for A, Return for Start | W / A / S / D, F / G / H for B / C / A, T for Start | 320 × 224, 48 kHz stereo |

The Genesis viewport centers 256-pixel-wide frames between 32 black columns
on each side. **Game > Pause** suspends the host scheduler and audio for all
three profiles. **Game > Reset (⌘R)** sends one Master System console Reset
pulse. Game Gear and Genesis restart the same cartridge and active
configuration. If the cartridge file has changed, Reset shows the normal
retryable open error. The pending Genesis choice applies to a future open,
independently of the active configuration reused by Reset.

## Experimental NES local route

The opt-in local route uses the exact Nesturbator v0.1.33 macOS arm64 library
archive, SHA-256
`cca9cef4a904ffeef43a6558dff3fa4ecd5704fa91ca0f150bef91f1dff6dfb3`, pinned
to source commit `08333b81439d586cb9ca24863fcd955123831d1f`, together with
`provider-ntsc-release.json`, SHA-256
`9c6cbd5d0dcf6d166a3884e6ed1c29a47b255c8719d955d18ab90c81dd78d80a`, and
profile `nesturbator-ntsc-v1`. The release-bound provider receipt binds the published archive and
source identity. The embedded provider profile still reports
`candidate-only` and `release_binding=pending`; the receipt does not establish
LibFuturo host behavior, formal NES support, or broad title compatibility.

The published release-source workflow run `50034970773` completed successfully
and reported both asset attestations verified. A local `gh attestation verify`
separately verified both files against that workflow and source commit. Upstream and local attestation results are recorded separately
in the private planning package-consumer record.
For v0.1.33, LibFuturo's exact public consumer and windowless player
checks pass locally. Native playback was not run locally and the app was not
installed. The player remains explicitly experimental: this proves the generated test cartridge through the exact
package, not broad title or board compatibility. Formal support and broader
game coverage remain a separate project decision.

The profile accepts up to 64 MiB. Its player controls are Arrow keys for
directions, Z for A, X for B, Return for Start, and Shift for Select. The host
uses nominal 60/1-Hz presentation pacing; this is a host policy, not cadence
reported by Nesturbator. NES battery RAM and machine snapshots are not
persisted by the player, so game-written progress can be lost when the
session closes. The visible footer identifies the exact experimental profile
and package and shows `Arrows Move · Z A · X B · Return Start · Shift Select`;
the complete map is also available to assistive technology. An unreadable file
gets a read-access message. A cartridge refusal uses generic copy because the
public status cannot distinguish every malformed image from an unsupported
board. Resource exhaustion and internal session failures are reported as
player failures, not unsupported cartridges.
The app bundles the required upstream notices and no game content. Tests use
private generated fixtures and do not retain ROM bytes.

### Deterministic generated NES replay

The local replay command runs the same bounded generated NROM scenario through
two separate checks: a public consumer linked to the exact v0.1.33 package
after its prefix has been moved, and the test app bundle built by the host
checks. The consumer run is isolated from the checkout, package build tree,
and original install location. The app report records its bundle and unchanged
executable digest, plus confirmed shutdown. This does not launch or replace the
app in `~/Applications`.

Build the experimental test app without updating the local development app,
then create a private directory for reports:

```sh
LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 \
LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 \
  ./scripts/check-macos-player.sh --build
report_dir=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-replay.XXXXXX")
chmod 700 "$report_dir"
LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 \
  ./scripts/check-macos-player.sh --replay "$report_dir/replay.json"
python3 -B tests/installed-macos-host/replay_evidence.py verify \
  "$report_dir/replay.json" --expect-app-checkpoints 3 --require-fixed-consumer
```

The default version-1 scenario is `nes-generated-nrom-a-button` for profile
`nesturbator-ntsc-v1` and fixture `generated-project-nrom` (24,592 bytes,
SHA-256 `e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235`).
It checks neutral input at guest advance 8, A pressed at 16, and A released at
24. Expected full-frame RGB values are `186,49,0`, `105,10,0`, and `186,49,0`;
each frame has capacity 799, 798 or 799 produced silent PCM samples.

The emitted report uses schema version 2 and records event and frame times in
monotonic nanoseconds (`monotonic_time_unit: "ns"`). Its `events` records carry
an ordered `event_seq`, `event_type`, timestamp, guest advance and frame
identities, and a separate host callback identity. The `frames` array has one
core-output PNG and one production `LFHostView` app-render PNG at each of the
three selected advances. Filenames are fixed and relative:
`core-frame-01.png` through `core-frame-03.png` and
`app-frame-01.png` through `app-frame-03.png`. Each frame record includes its
boundary, linked guest identities, callback identity when applicable, pixel
dimensions and format, byte length, and SHA-256 digest; it contains no local
filesystem path. The PNGs are lossless, metadata-free, reopened by ImageIO,
and checked again for dimensions, length, and digest by the verifier.

Capture must finish within 15 seconds and is bounded to 2,048 events, three
image pairs, 1,024 pixels per dimension, 2 MiB per PNG, 512 KiB per report, and
16 MiB for the report plus its image files. A missing record, pair, or cap
failure sets `capture_status` to `incomplete` and fails the report. An
incomplete capture that exceeds the 15-second bound is published as its
in-limit event prefix with only the frames linked to those retained events; a
retained stream that still exceeds the bound is rejected. Replay success also
requires independent passes from the relocated consumer and the installed
player, each tied to its own run identity and generated-fixture expectations. A
passing image capture cannot change either oracle's result.

The capture directory and files are private to the current user. Successful
runs remove their local staging scratch while leaving the published report and
PNG files in the chosen report directory. These software frames are diagnostic
evidence only: they do not measure the compositor, physical display, or
input-to-photon latency, and they do not use an external capture API.

When a replay fails after publishing its report, the command validates a
sibling `replay.diagnostics` directory containing only `report.json`, the
selected core/app PNGs, and compact `consumer.log` or `app.log` files when
available. It replaces checkout, build, and home path prefixes with stable
labels, omits unrecognized or sensitive log lines, caps each log at 128 KiB,
and caps the complete bundle at 16 MiB. Fixture bytes, scenario snapshots,
replay contexts, and raw logs are removed with the run scratch. A successful
replay leaves no diagnostics directory. The native GitHub workflow invokes
this same command and uploads the validated bundle only when that replay step
fails; the artifact expires after three days. Local reports are never uploaded
automatically.

You can supply a JSON scenario with the same schema and fixture identity:

```json
{
  "schema_version": 1,
  "scenario_id": "nes-generated-nrom-a-button",
  "profile_id": "nesturbator-ntsc-v1",
  "fixture": {
    "id": "generated-project-nrom",
    "bytes": 24592,
    "sha256": "e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"
  },
  "steps": [
    {"through_advance": 8, "buttons": 0,
     "expected": {"rgb": [186,49,0], "pcm_capacity": 799,
                  "pcm_produced": [798,799], "pcm_signal": "silence"}},
    {"through_advance": 16, "buttons": 1,
     "expected": {"rgb": [105,10,0], "pcm_capacity": 799,
                  "pcm_produced": [798,799], "pcm_signal": "silence"}},
    {"through_advance": 24, "buttons": 0,
     "expected": {"rgb": [186,49,0], "pcm_capacity": 799,
                  "pcm_produced": [798,799], "pcm_signal": "silence"}}
  ]
}
```

Scenarios are limited to 16 KiB, strictly increasing guest advances from 1
through 120, integer A-button masks 0 or 1, and integer RGB components from 0
through 255. The canonical replay command requires exactly 3 checkpoints,
matching the installed app's 3 checkpoint pairs; a definition with any other
count is refused before launch (`replay_scenario: status=refused`). The
expected PCM facts are fixed to the
supported Nesturbator output. The command validates the file and takes one
canonical snapshot before package or app work. Invalid definitions stop with
`replay_scenario: status=refused`; a well-formed but incorrect expected output
fails at the consumer checkpoint and skips the app run.

Each passing report binds the canonical scenario and its digest to distinct
consumer and app run IDs. `consumer.proof` must be `fixed-guest-replay` and
includes observed checkpoints plus package isolation; the app has separate
checkpoints, its test bundle identity, executable digest, and clean-exit
record. Reports contain facts and hashes only, not ROM or PCM bytes. To repeat
the same scenario twice and compare guest outcomes:

```sh
LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 \
  ./scripts/check-macos-player.sh --replay "$report_dir/first.json" \
  --scenario ./scenario.json
LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 \
  ./scripts/check-macos-player.sh --replay "$report_dir/second.json" \
  --scenario ./scenario.json
python3 -B tests/installed-macos-host/replay_evidence.py compare \
  "$report_dir/first.json" "$report_dir/second.json"
```

The comparison requires both reports to pass, the same scenario and guest
observations, and fresh IDs for both proof boundaries. It ignores app
generation counters and transport-specific evidence digests. The package
qualification builds use only the project-generated fixture; they do not
install or distribute it.

When a DMG profile is active, the fixed keys are Arrow keys to move, Z for A,
X for B, Return for Start, and Shift for Select. The footer shows
`Arrows Move · Z A · X B · Return Start · Shift Select`; the complete mapping
is also available to assistive technology. The Atari console Reset and Select
commands remain available for A78 sessions and are disabled for DMG sessions.

The View menu and standard macOS full-screen action enter and exit full-screen.
Both profiles keep their current session, controls, audio state, and guest
progress through those window transitions.

The A78 display preserves its 320 × 242 raster ratio, letterboxes when needed,
and uses nearest-neighbor scaling. Raw INDEX8 output remains separate from the
RGBA presentation surface. The warm NTSC palette is an emulator approximation,
not calibrated Atari hardware output. Its provenance and required
MIT/BSD-3-Clause notices are in
[`src/macos-host/MUHTARI-PALETTE-NOTICES.md`](../src/macos-host/MUHTARI-PALETTE-NOTICES.md).

The DMG display preserves its 160 × 144 raster ratio with nearest-neighbor
scaling and black letterboxing. The player maps raw shade indices 0–3 to its
fixed host palette `#E0F8D0`, `#88C070`, `#346856`, and `#081820`. Those colors
are player presentation choices; the SDK reports shade indices rather than
RGB metadata.

The first partial guest interval runs immediately after load. The schedule
then targets exactly 39,375,000 / 656,711 frames per second using monotonic
deadlines, one `lf_advance` call at a time. Expired deadlines are skipped
rather than replayed in a catch-up burst; macOS scheduling does not guarantee
real-time delivery. Each positive call receives host-owned capacity for up to
801 PCM samples.

The A78 route provides no persistent game saves.

The selected DMG route uses the `gabbaboy-dmg-v1` profile and the
`gabbaboy-dmg-default` configuration. It stores the cartridge's 8 KiB MBC1
battery-backed RAM in the user's Application Support folder. Reopening the same
profile, configuration, and cartridge bytes restores that RAM. The player
saves it on orderly window close, application quit, or cartridge replacement.
If another player session has already saved newer progress for the same
cartridge, a stale session cannot replace that record and is reported as not
saved.
Battery RAM is separate from machine snapshots; machine snapshots remain
unsupported.

Only the generated 8 KiB MBC1 battery fixture is qualified for this save path.
Generated fixture checks do not establish named-game compatibility or support
for another platform. A staged same-directory replacement preserves the prior
save on the tested ordinary write failures; this is not a power-loss durability
guarantee.

The Sega profiles save the exact media the loaded cartridge qualifies for:
32 KiB Sega SRAM on Master System, 128-byte Sega EEPROM on Game Gear, and
8 KiB SRAM for the explicit Genesis configuration. Unknown geometry and
linear Genesis have no battery save. The app restores the matching record
before guest work and exports it on orderly close, quit, or replacement.
Reset on Game Gear and Genesis uses the same save path during restart.
Records include the exact cartridge, profile, configuration and media extent.
Existing saves remain intact after a failed update. Machine snapshots are
outside these cartridge-save paths.

## Local diagnostics

**Game > Start Diagnostics** begins a bounded capture for the current
playback session, and **Game > Stop Diagnostics** ends it early. Capture is
off by default: ordinary playback never records, and the footer shows
`● Diagnostics: Recording` only while a capture is active.

A capture writes a private bundle under
`~/Library/Application Support/libfuturo/diagnostics/<timestamp>/` and
reveals it in Finder. The bundle holds a readable `summary.txt`, a versioned
`manifest.json`, `events.json`, and the selected core-output and app-rendered
frame PNGs. It reuses the same bounds as generated replay: 15 seconds, 2,048
events, three image pairs, 1,024 pixels per dimension, 2 MiB per PNG, 512 KiB
per report, and 16 MiB in total. Capture stops automatically at any limit, and
the summary and manifest name the limit that ended it.

Every finalized capture and a completed failure record now carries a versioned
support-report pair beside those files: a machine `report.json` with
`report_schema` 1 and a one-page human `report.txt`. The human report names
player/build identity, core and profile identity, the content SHA-256 digest
and bounded byte length, the failure stage and error chain when applicable, a
timing summary, and the last 20 events. A zero-event report is still a valid,
complete report.

The timing summary reports frame interval, advance duration, render latency,
and input-to-sample delay with mean, p95, and max in milliseconds, plus
dropped-audio intervals and the frame total. All values are measured from
host monotonic timestamps and exclude physical-display and input-to-photon
latency. The input-to-sample delay is the interval from input receipt to the
next host sample, not to display.

**Game > Copy Support Report** copies `report.txt` verbatim to the clipboard
and confirms with a non-modal status or VoiceOver announcement. It is
disabled only when no completed report exists; an incomplete bundle stays
reveal-only and has no report pair to copy. A zero-event report remains a
valid copy source. The action performs no upload or network action.

**Game > Save Support Report…** writes `report.txt` and `report.json` into
the folder you choose and confirms with a non-modal announcement naming the
folder. Cancelling writes nothing and creates no folder. When the folder does
not exist yet, the pair is staged in a temporary directory and published with a
single atomic rename. When the chosen folder already holds a pair, the prior
pair is backed up, the new files are staged, and the two files are then renamed
into place one at a time; a handled failure rolls back to the prior pair, but a
crash between the renames can briefly leave a mixed pair or hidden
staging/backup files. The saved pair carries the same digest and bounded byte
length as the bundle pair, and the action performs no upload or network action.

At most 10 diagnostics bundles are retained. Pruning runs after the new bundle
is created and its writer is known to have initialized, so a failed start never
removes older evidence without a replacement.
Oldest finalized bundles are pruned first, and incomplete bundles are pruned
only after every finalized bundle is gone. The inspected bundle is never
pruned, and pruning is silent: it posts no announcement and changes no footer
text.

**Game > Delete All Local Diagnostics…** requires a second confirmation step:
the first invocation changes the menu title to `(Confirm)` and announces the
confirmation prompt, and the second invocation deletes every bundle under the
diagnostics root and then removes the root itself when nothing else remains in
it; unrelated files keep the root in place. The result announcement reports the
bundle count, the total bytes removed, and whether incomplete evidence was
included. A per-bundle failure does not abort the rest and is reported for
retry. Delete-all does not reveal anything in Finder, and the next Start
Diagnostics recreates the root normally.

User-selected content is identified only by a SHA-256 digest; the bundle
contains no filename or path for that content. The bundle contains no ROM or save bytes,
content filenames or paths, credentials, or unrelated machine identifiers.
It stays on the Mac until the user chooses to share it. There is
no screen capture, no system screen-recording permission, no upload,
no network listener, and no background capture after the session ends.

Support reports are local-only and user-triggered. There is no upload path,
no network listener or server, and no telemetry.
There is no automatic background reporting, no analytics, and no logging dependency.
There is no crash handler and no crash-reporting SDK; the player produces no crash dump
and performs no postmortem attach.
There is no screen capture, no system screen-recording permission, and no WindowServer recording.
Starting the app does not start a capture or write a bundle;
the only capture start is the user's Game > Start Diagnostics action.
A failed open may still write its bounded failure record as already described.

If the player exits abnormally during a capture, the bundle remains marked
`INCOMPLETE` with the manifest status `recording` and the bounded
`events.jsonl` sidecar that already reached disk. Recovery is local and best effort:
it retains the available evidence and distinguishes a partial capture from a
completed one.

When content fails to open, the player writes a bounded failure record before
the alert appears, so the evidence survives even if the alert is dismissed. The
record names the stage as `content-read`, `profile-rejection`, or
`session-create` plus the raw session error code, and carries the player/build
identity and the attempted profile. It includes the content SHA-256 digest and
bounded byte length only when the read reached that point, contains no
filename or path, and keeps the last 32 events before the failure. The failure
alert offers **Show Diagnostics** to reveal it.

On the next launch the player detects an `INCOMPLETE` bundle and labels it
`incomplete in-app evidence`: it shows an alert with **Show in Finder** and
makes exactly `one offer per bundle`, tracked in app preferences rather than by
changing the evidence. While incomplete evidence exists, the
**Game > Inspect Incomplete Diagnostics** menu item stays enabled and reveals
the newest bundle. This is `not a crash report`; it does not capture the crash
itself. Recovery only reads the bundle, so its bytes and modification times are
unchanged.

## Screenshots

**Game > Take Screenshot…** (Command-Shift-S) saves the frame currently
presented by the player as a PNG in `~/Pictures/LibFuturo`, and
**Game > Copy Screenshot** copies that same frame as PNG pasteboard data and
writes no file. Both actions stay disabled until a frame has been presented,
and both work while the guest is paused.

The saved image is the player's own presented profile raster at its native
dimensions, for example 320 by 242: it is not the scaled or letterboxed window
and not a Retina-scaled copy. The PNG is sRGB-tagged with alpha 255 and carries
no text chunk (`tEXt`, `iTXt`, or `zTXt`). ImageIO adds an `eXIf` chunk that holds
the color space and pixel dimensions.

The destination folder is created on demand with mode `0700`, and every file is
written with mode `0600`. Names take the form
`LibFuturo-<profile>-YYYYMMDD-HHMMSS.png`; a same-second collision adds `-2`,
`-3`, and later suffixes without overwriting an existing file. A filename
contains no content name, source path, home path, or account identifier, and
neither does the PNG. Each save is staged as a private `.<basename>.partial`
file and published with an exclusive rename, so a failed save leaves no
partial, zero-byte, or staging file behind.

On success the footer shows a transient `Screenshot saved as <basename>` status
naming only the saved file, a **Reveal** button that selects the file in
Finder, and an accessibility announcement; the status clears after about five
seconds and is never a modal alert. If the folder cannot be written, the PNG
cannot be encoded, or the disk is full, the failure is reported with a
non-modal footer message while gameplay continues and no destination file is
left behind.

Automated checks reopen published PNG files with ImageIO and require exact
pixels, sRGB, alpha 255, and four distinct corner blocks in their corners; a
mirrored image must fail that check. The native journeys scan each published
PNG for path, home-directory, content-name, and text-chunk markers, and scan
app result files for those markers and the account name.

The host uses AVFoundation's offline AVAssetWriter only to encode the player's
own presented raster and generated audio; it uses no AVFoundation capture input,
no ScreenCaptureKit, no WindowServer capture, no system-audio loopback, and
no Screen Recording permission. When active, video recording encodes only those
same player-owned pixels and samples. This section covers still-image capture.

## Video recording

**Game > Start Video Recording** toggles to **Stop Video Recording** and records
the presented profile raster with the profile's generated audio into one MP4
file. The control is menu-only with no keyboard shortcut. Start is disabled
until content is Ready, at least one frame has been presented, steady updates
are running, the emulator is not paused, and no diagnostics capture, recording,
or finalize is in progress; Stop stays enabled while a recording is paused.
After Stop or a limit the item reverts to Start Video Recording and stays
disabled until finalization completes, so a second stop cannot finalize twice.
The item has no checkmark state and opens no dialog, sheet, or alert.

Each recording is written to `~/Movies/LibFuturo` and named
`LibFuturo-<profile>-YYYYMMDD-HHMMSS.mp4`: unique, neutral, and independent of
the content. The destination folder is created on demand with mode `0700`, and
the file is written with mode `0600`. The file is staged as a private
`.<basename>.partial` file and published with an exclusive rename, so a failed
or cancelled recording leaves no partial, zero-byte, or destination file
behind. The name contains no content name, source path, home path, or account
identifier, and neither does the MP4.

One recording is bounded at 10 minutes of recorded media time or 2 GiB
(2,147,483,648 bytes, displayed as `2 GB`). When either bound is reached the
recording stops automatically, finalizes the file, and names the limit in the
status. The duration test runs with a reduced duration bound, the size bound is
injectable in tests, and a recording never auto-splits.

An active recording keeps the same file across a Pause: Pause suspends frame
and audio submission, and Resume continues the same file with no timeline gap.
While running the footer shows `● Recording MM:SS`; while paused it shows
`● Recording Paused MM:SS`, frozen at the recorded media time and never the
wall clock. A screenshot result shown during a recording sits beside this
indicator instead of replacing it. The elapsed value is derived from recorded
media time, so it never moves while media time is frozen.
Assistive technology reads the footer label as `Video recording` or
`Video recording paused` while a recording is live, with the elapsed time as its
value (`MM:SS elapsed`). Outside a recording the value is the footer text.

Timing uses the audio sample clock. Audio presentation timestamps are
cumulative 48 kHz sample frames, and a video frame's timestamp is the cumulative
sample-frame position at the start of that frame. NES records the post-resample
800 output frames per video frame, so its video timestamp is n/60. A profile
that produces no audio records video only from its rational cadence and never
synthesizes a silent audio track. The recorded audio is the pre-mute generated
PCM in the profile's mono or stereo layout, so muting the speaker does not
silence the recording; that is a deliberate divergence from "record what you
hear". If the encoder refuses audio long enough for a packet to be dropped, the
recorder writes silence in its place so later sound stays aligned with the
picture.

On Stop or a limit the footer shows `Saving recording…` and claims no success
until `finishWriting` reports completed with no error. Success then reads
`Recording saved as <basename>` with a **Reveal** button and a five-second
non-modal status, and the limit variants append `(10-minute limit reached)` or
`(2 GB limit reached)`. Failures read exactly
`Recording unavailable: folder could not be written` for an unwritable
destination, `Recording could not be saved: not enough space` for a disk that
fills during a recording or its save, and `Recording could not be saved` for a
writer failure, a writer that cannot start (even when a full disk is the cause),
or a finalize timeout.
Every outcome is a non-modal footer status with an accessibility announcement;
there is no modal alert, HUD, notification, or permission, and a Reveal failure
is not a save failure.

Opening other content, closing the window, and an orderly quit finalize an
active recording silently within about ten seconds and offer no Reveal; on
timeout the writer is cancelled, the partial is deleted, and teardown proceeds.
If playback stops because of an error, the recording is finalized and reports
saved or failed as after Stop. A recording that is still starting is cancelled
with no status.
Reveal is offered only for an interactive Stop, a limit, or a playback error.

Video recording and diagnostics capture are mutually exclusive. Each Game menu
item is dimmed, not hidden, while the other capture is active, with help text
`Stop diagnostics before recording video` on the disabled video item and
`Stop video recording before starting diagnostics` on the disabled diagnostics
item. Neither action stops the other.

The file is local-only. There is no upload, no network listener or server, and
the file carries no content name, source path, home path, or account
identifier. Recording uses AVFoundation's offline AVAssetWriter only to encode
the player's own presented frames and generated PCM: it uses no ScreenCaptureKit,
no window or display capture, no AVCapture input, no system-audio loopback, no
WindowServer recording, no Screen Recording permission (and no TCC prompt), and
no third-party encoder. It is no screen capture and encodes no pixels the
player did not render. This is the
encoder-versus-capture boundary: the encoder accepts only app-owned buffers and
has no capture input.

Automated verification covers these endings and checks:

- negative controls for quit, window close, content replacement, write failure,
  disk-full, and finalize timeout, each ending with one valid file or none;
- independent decode of published MP4 files with AVAssetReader, and of PNG
  files with ImageIO;
- non-silent asymmetric fixtures with a stereo tone and corner-block
  orientation;
- mutation controls for dropped audio, swapped channels, wrong rate,
  mistagged color, flipped images, exceeded bounds, and failed writes.

The privacy facts checked for capture are these. Capture puts no content name,
source path, home path, or account identifier into its files, logs, or
metadata. Files are written `0600` inside `0700` directories under neutral
`LibFuturo-` names. The video writer adds no metadata, and the native journeys
scan the bytes of published artifacts.

The remaining limits are these:

- unsandboxed native subset: the native capture checks run outside a restricted
  sandbox, because that sandbox breaks AudioToolbox and AppKit;
- native raster only, with no scaled or window-sized output;
- pre-mute audio;
- no screen or system capture, and no TCC permission;
- no network, no upload, and no telemetry;
- in-process encoder;
- no crash recovery of a recording that is in progress.

Other limits are deliberate. Control is menu-only with no shortcut, each
start produces exactly one file, encoding runs in-process so a core failure can
affect the host, and there is no HUD, no Save Video As…, no integer upscale, no
replay buffer, and no lossless engineering export.

## PAL companion

The API 8 `muhtari-pal-v1` companion is a separate local development app under
`build/macos-player-pal/host/`. It is not installed into Applications. Its
320 × 292 display keeps the complete PAL raster visible and uses nearest-neighbor
scaling.

The supported controls are directional input and Button 1: Arrow keys and Z or
Space for Player 1; W / A / S / D and F for Player 2. Button 2 and console Reset
are unsupported; the PAL Game menu has no Reset or Select command, and X, G, and
R do not send those inputs. **Help > PAL Capabilities…** repeats the companion's limits.

External media import, persistent game saves, and machine snapshots are
unsupported. The display palette is approximate and uncalibrated; it is not a
measurement of PAL hardware or CRT output. Automated content evidence is limited
to the generated diagnostic. It does not establish hardware calibration or
retail-game compatibility.

## Audio

The host schedules generated native-endian signed-16 PCM at 48 kHz through
preallocated `AVAudioPlayerNode` buffers. A78 output is mono and DMG output is
stereo; the selected profile determines the channel layout. The NES provider
emits 798 or 799 mono samples per frame. To match the host's nominal 60/1-Hz
presentation cadence, the NES output linearly resamples each packet to 800 sink
frames. This keeps the queue from drifting and changes pitch by at most 0.25%
relative to the provider packet. The generated diagnostics are the only audio
sources used by the required smoke. The host does not log or persist PCM or
caller content; its fixed pool holds audio blocks only for playback. Pool
exhaustion drops a whole newest packet and records the count. Pool size, startup
prime delay, and observed drop count are measurements rather than latency or
quality targets.

The window has a Mute/Unmute button beside Open and a concise `Audio: On` or
`Audio: Muted` footer status. The button is available before content opens, and
its accessible action name, current value, help, and the footer text follow the
same state. Muting changes only the engine mixer's output gain: guest advances,
PCM generation, buffer scheduling, and retirement continue. The choice belongs
to the current window/process and carries into newly opened or replacement
content; a fresh process starts with audio on.

Host Pause suspends the player node's sample-time progression and the audio
engine without clearing queued PCM. Resume preserves that queue and the current
mute setting. If the native audio engine or player cannot resume, the session
stops guest updates and reports a retryable error.

The automated native-output smoke succeeds only after a `.dataPlayedBack`
completion, a nonzero active system output-node format, and separate checks that
`AVAudioPlayerNode.isPlaying` and `AVAudioEngine.isRunning` are both false after
stop. This establishes that AVFAudio reported playback through the configured
system output path for that run. It does not establish audible speaker output,
loopback capture, or that anyone listened to the generated sound. Offline
manual rendering verifies sample format, ordering, and completion accounting;
it is device-independent and does not qualify live output by itself.

Audio is generated diagnostic output, not a sandbox boundary. Shutdown closes
audio schedule admission and waits for any submission already admitted to
finish before the session owner drains, stops the player and engine, then waits
for completion handlers before releasing their state. A trusted in-process
`lf_advance` that hangs can still delay close without a bounded shutdown
promise.

## Development status and limits

`./scripts/check.sh` is the canonical full project check for project
qualification. The focused player helper also supports
`./scripts/check-macos-player.sh --docs` for the user guide contract and
`./scripts/check-macos-player.sh --tests '<CTest regex>'` for selected checks
after `--build`; adding `--repeat N` (1 to 500) reruns the selected checks with
`ctest --repeat until-fail:N` and is for windowless `host_*` tests, never `native_*`
window journeys. Automated checks cover the shared host
implementation and local product bundle, including the generated diagnostic,
view pixels, keyboard/focus handling, content/retry behavior, cadence, audio,
and shutdown.

The shipped support boundary is checked statically on the signed product-only build.
The product binary must contain the four support controls:
Inspect Incomplete Diagnostics, Copy Support Report, Save Support Report, and Delete All Local Diagnostics.
It must link no upload, network, screen-capture, or crash-handler surface.
It must reference `startDiagnosticsCapture` only from the user's `toggleDiagnostics:` action,
so an ordinary launch starts no capture.
The `--test-diagnostics` route and every `LF_MACOS_HOST_TESTING` seam are excluded from the product build.
Capture verification and privacy are checked the same way: the boundary checker scans the capture sources and the signed product binary,
and the native journeys scan published MP4 and PNG files for path, home-directory, and content-name markers.
The product bundle smoke checks that it opens its picker and terminates cleanly. The local
Sega player install smoke opens a generated cartridge through `--content`,
waits for Ready, and checks that the test process exits.

After `--build`, create and launch a local ZIP through isolated staging with:

```sh
./scripts/check-macos-player.sh --package
```

Record local source, profile, bundle, notice, and archive identities with
`python3 scripts/record-macos-player-release-evidence.py`. The evidence stays
under `build/macos-player-artifacts/` and is labeled local-only. Run
`./scripts/check-macos-player-source-gate.sh` to check an authorized exact
repository/ref/workflow mapping and its matching successful native run; when
that mapping is unavailable, the result remains pending and no hosted run is
started. `./scripts/release-macos-player.sh --preflight` reports source,
signing, and notarization readiness without signing, publishing, tagging, or
installing the app.

This is a local development bundle, not a public release. The bundle is
ad-hoc signed for local launch; successful local builds update the maintainer's
`~/Applications/LibFuturo.app` copy for dogfooding. Public distribution,
Developer ID signing, hardened runtime, notarization, and installation of the
exact gated release remain pending their release gates. Local evidence is
limited to macOS arm64, the
selected profile, and generated diagnostic content. It does not establish
audible speaker output, calibrated hardware colors, named-title
compatibility, support for another platform, browser support, or bounded
shutdown for a hung trusted in-process core.
