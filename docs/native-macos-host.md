<!-- generated-by: gsd-doc-writer -->
# Native macOS player

The LibFuturo player is a local macOS arm64 app built from the installed
`libfuturo` package and the `muhtari-ntsc-v1` profile. The native AppKit picker
opens caller-selected local A78 files; it is the product app's only content
entry path, with no content-path command-line option. The app does not bundle,
copy, or log the selected file's contents or private path.

The window title and accessible title show **No content**, **Opening**, or
**Ready: _filename_**. Ready appears after the active content's first frame has
been presented. The host submits AppKit accessibility announcements when that
state changes. The Open button, File > Open… menu item, and Command-O shortcut
share one availability rule; they are disabled during loading, while a picker
or error sheet is open, and during shutdown.

The minimum content size keeps a 320 × 242 point display viewport and the full
controller legend plus Open button visible. Its height is 302 points; its
width is derived from the larger of the display with margins and the measured
legend width with the existing footer spacing.

## Build and launch a local development app

From the checkout root on macOS arm64, build the player bundle with the focused
helper:

```sh
./scripts/check-macos-player.sh --build
```

The helper builds the product-only app and the focused installed-consumer test
configuration. The app bundle to launch is
`build/macos-player/libfuturo_player.app`. Launch it without blocking the
terminal or taking foreground focus:

```sh
open -g "$PWD/build/macos-player/libfuturo_player.app"
```

On launch the app presents the native file picker. Select an A78 file there;
the `.a78` filter is a convenience and the selected file is still validated by
the bounded reader. Picker cancellation behaves as follows:

- canceling the initial picker leaves the app idle
- canceling a replacement picker preserves the active session

Empty, unreadable, non-regular, truncated, over-limit, or rejected inputs produce bounded
accessible feedback and allow retry through Open. The selected profile rejects
inputs over 1,048,704 bytes. Reader/load failures return to a retryable state
without echoing the private path or file contents. Replacement and shutdown
stop new guest work, drain an already reserved call, then destroy the instance
and release its buffers. A trusted in-process core call that hangs can still
prevent shutdown from finishing.

## Controls and display

The visible legend maps the two ports as follows:

| Port | Directions | Button 1 |
| --- | --- | --- |
| 0 | Arrow keys | Space |
| 1 | W / A / S / D | F |

The host recognizes W / A / S / D / F by typed letter and by the matching US
physical key position, so the letter controls work across keyboard layouts.
Other keys are consumed by the game view without reaching AppKit's text-input
handler. Repeated key events are consumed, and held input clears when the view,
window, or application loses focus. The game view regains keyboard focus after
the picker or an error sheet closes. Input is sampled immediately before each
serialized `lf_advance`; a tap shorter than one frame can be missed.

The display preserves the profile's 320 × 242 raster ratio, letterboxes when
needed, and uses nearest-neighbor scaling. Raw INDEX8 output remains separate
from the RGBA presentation surface. The warm NTSC palette is an emulator
approximation, not calibrated Atari hardware output. Its provenance and
required MIT/BSD-3-Clause notices are in
[`src/macos-host/MUHTARI-PALETTE-NOTICES.md`](../src/macos-host/MUHTARI-PALETTE-NOTICES.md).

The first partial guest interval runs immediately after load. The schedule
then targets exactly 39,375,000 / 656,711 frames per second using monotonic
deadlines, one `lf_advance` call at a time. Expired deadlines are skipped
rather than replayed in a catch-up burst; macOS scheduling does not guarantee
real-time delivery. Each positive call receives host-owned capacity for up to
801 PCM samples.

The selected `muhtari-ntsc-v1` profile has no save-media or snapshot support;
it provides no persistent game saves. The app does not claim support for named
games or broad retail-game compatibility; the generated diagnostic used by
automated checks is not a game compatibility qualification.

## Audio

The host schedules generated native-endian signed-16 mono PCM at 48 kHz through
preallocated `AVAudioPlayerNode` buffers. The generated diagnostic is the only
audio source used by the required smoke. The host does not log or persist PCM
or caller content; its fixed pool holds audio blocks only for playback. Pool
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
after `--build`. Automated checks cover the shared host
implementation and local product bundle, including the generated diagnostic,
view pixels, keyboard/focus handling, content/retry behavior, cadence, audio,
and shutdown.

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
ad-hoc signed for local launch; public distribution, Developer ID signing,
hardened runtime, notarization, and Applications installation in
`~/Applications` remain pending their release gates. Local evidence is limited
to macOS arm64, the
selected profile, and generated diagnostic content. It does not establish
audible speaker output, calibrated hardware colors, named-title
compatibility, support for another platform, browser support, or bounded
shutdown for a hung trusted in-process core.
