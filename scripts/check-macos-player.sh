#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT_DIR/scripts/nesturbator-package-acquisition.sh"
SDK_BUILD="$ROOT_DIR/build/macos-player-sdk"
PRODUCT_PREFIX="$ROOT_DIR/build/macos-player-prefix"
PRODUCT_ONLY_BUILD="$ROOT_DIR/build/macos-player-product-only"
HOST_BUILD="$ROOT_DIR/build/macos-player"
NES_SDK_BUILD="$ROOT_DIR/build/macos-player-nes-sdk"
NES_PRODUCT_PREFIX="$ROOT_DIR/build/macos-player-nes-prefix"
NES_PRODUCT_ONLY_BUILD="$ROOT_DIR/build/macos-player-product-only-nes"
NES_HOST_BUILD="$ROOT_DIR/build/macos-player-nes"
DOC_PATH="$ROOT_DIR/docs/native-macos-host.md"
FIXTURE_SHA256=783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256
DMG_FIXTURE_SHA256=6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a
NES_PACKAGE_SCRATCH_DIR=''
INSTALLER_STAGING_ROOT=''

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/check-macos-player.sh --build
  LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --build-only
  ./scripts/check-macos-player.sh --package [--skip-launch]
  ./scripts/check-macos-player.sh --tests REGEX [--repeat N]
  ./scripts/check-macos-player.sh --replay REPORT_PATH [--scenario PATH]
  ./scripts/check-macos-player.sh --docs
USAGE
}

fail() {
  printf 'macOS player check: %s\n' "$1" >&2
  exit 1
}

require_doc_text() {
  local text="$1"
  grep -Fq -- "$text" "$DOC_PATH" ||
    fail "product documentation is missing a required instruction: $text"
}

require_dmg_save_text() {
  local paragraph="$1"
  local text="$2"
  grep -Fq -- "$text" <<< "$paragraph" ||
    fail "selected DMG save paragraph is missing a required instruction: $text"
}

require_local_diagnostics_text() {
  local text="$1"
  local section
  section="$(awk '/^## Local diagnostics$/{f=1;next} f&&/^## /{exit} f' \
    "$DOC_PATH")"
  grep -Fq -- "$text" <<< "$section" ||
    fail "Local diagnostics section is missing a required fact: $text"
}

require_screenshots_text() {
  local text="$1"
  local section
  section="$(awk '/^## Screenshots$/{f=1;next} f&&/^## /{exit} f' \
    "$DOC_PATH" | tr '\n' ' ' | tr -s ' ')"
  grep -Fq -- "$text" <<< "$section" ||
    fail "Screenshots section is missing a required fact: $text"
}

require_video_recording_text() {
  local text="$1"
  local section
  section="$(awk '/^## Video recording$/{f=1;next} f&&/^## /{exit} f' \
    "$DOC_PATH" | tr '\n' ' ' | tr -s ' ')"
  grep -Fq -- "$text" <<< "$section" ||
    fail "Video recording section is missing a required fact: $text"
}

require_status_limits_text() {
  local text="$1"
  local section
  section="$(awk '/^## Development status and limits$/{f=1;next} f&&/^## /{exit} f' \
    "$DOC_PATH" | tr '\n' ' ' | tr -s ' ')"
  grep -Fq -- "$text" <<< "$section" ||
    fail "Development status and limits section is missing a required fact: $text"
}

check_docs() {
  [[ -f "$DOC_PATH" ]] || fail "product documentation is missing"
  require_doc_text './scripts/check-macos-player.sh --build'
  require_doc_text 'LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1'
  require_doc_text 'LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1'
  require_doc_text 'Nesturbator v0.1.20'
  require_doc_text 'a9d148778738d3946b03d9bfbfa3942ec456df709e4ce5c0607d87216994194f'
  require_doc_text '939bfbed1c72586fa101959794b60039f31754e8'
  require_doc_text '1cc746f36378156af9a089072b8bf90c4846c04b8f77ac19dea926f0bedd8a66'
  require_doc_text 'nesturbator-ntsc-v1'
  require_doc_text 'up to 64 MiB'
  require_doc_text 'nominal 60/1-Hz presentation pacing'
  require_doc_text 'NES battery RAM and machine snapshots are not'
  require_doc_text 'release-bound provider receipt'
  require_doc_text 'Upstream and local attestation results are recorded separately'
  require_doc_text 'formal NES support'
  require_doc_text 'private generated fixtures and do not retain ROM bytes'
  require_doc_text '~/Applications/LibFuturo.app'
  require_doc_text 'caller-selected local A78'
  require_doc_text 'caller-selected local A78 files and DMG cartridges'
  require_doc_text 'cogmaster-sms-ntsc-v1'
  require_doc_text 'cogmaster-gg-ntsc-v1'
  require_doc_text 'genewhip-ntsc-v1'
  require_doc_text '--args --content'
  require_doc_text '--genesis-sram'
  require_doc_text '128-byte Sega EEPROM'
  require_doc_text 'You can try your own ROMs locally'
  require_doc_text 'commercial game compatibility'
  require_doc_text 'CGB-only content is not supported'
  require_doc_text 'canceling the initial picker leaves the app idle'
  require_doc_text 'canceling a replacement picker preserves the active session'
  require_doc_text 'The A78 route provides no persistent game saves.'
  local dmg_save_paragraph
  dmg_save_paragraph="$(awk '
    /^The (selected )?DMG route/ { capture = 1 }
    capture && NF == 0 { exit }
    capture { print }
  ' "$DOC_PATH" | tr '\n' ' ')"
  [[ -n "$dmg_save_paragraph" ]] ||
    fail "product documentation is missing its selected DMG save paragraph"
  require_dmg_save_text "$dmg_save_paragraph" '`gabbaboy-dmg-v1` profile'
  require_dmg_save_text "$dmg_save_paragraph" '`gabbaboy-dmg-default` configuration'
  require_dmg_save_text "$dmg_save_paragraph" '8 KiB MBC1'
  require_dmg_save_text "$dmg_save_paragraph" 'Application Support folder'
  require_dmg_save_text "$dmg_save_paragraph" 'same profile, configuration, and cartridge bytes'
  require_dmg_save_text "$dmg_save_paragraph" \
    'orderly window close, application quit, or cartridge replacement'
  require_dmg_save_text "$dmg_save_paragraph" \
    'a stale session cannot replace that record'
  require_dmg_save_text "$dmg_save_paragraph" \
    'reported as not saved'
  require_dmg_save_text "$dmg_save_paragraph" 'machine snapshots remain unsupported'
  if grep -Eiq 'has no battery save|no battery-save workflow|no battery save workflow|battery save.*unsupported' \
      <<< "$dmg_save_paragraph"; then
    fail "selected DMG save paragraph contains an obsolete no-save claim"
  fi
  require_doc_text 'Only the generated 8 KiB MBC1 battery fixture is qualified'
  require_doc_text 'Generated fixture checks do not establish named-game compatibility'
  require_doc_text 'power-loss durability'
  require_doc_text 'Arrow keys'
  require_doc_text 'Space'
  require_doc_text '| 1 | Arrow keys | Z (Space alias) | X |'
  require_doc_text "Z is Player 1's primary right-fire key"
  require_doc_text 'A78 keyboard controls are available only while an A78 session is active'
  require_doc_text 'Space remains an equivalent alias for Button 1'
  require_doc_text '| 2 | W / A / S / D | F | G |'
  require_doc_text 'Arrows Move · Z A · X B · Return Start · Shift Select'
  require_doc_text '160 × 144'
  require_doc_text '#E0F8D0'
  require_doc_text 'View menu and standard macOS full-screen action'
  require_doc_text 'Both profiles keep their current session, controls, audio state, and guest'
  require_doc_text 'A78 output is mono and DMG output is'
  require_doc_text 'Right fire (Button 1)'
  require_doc_text 'Left fire (Button 2)'
  require_doc_text 'default maps Button 1 to right fire'
  require_doc_text 'Button 2 to left fire on both ProLine'
  require_doc_text 'X fires'
  require_doc_text 'Z throws a grenade'
  require_doc_text 'X punches'
  require_doc_text 'Z kicks'
  require_doc_text 'Space remains an equivalent alias for Player 1 right fire'
  require_doc_text 'retail-title compatibility test'
  require_doc_text 'Quit LibFuturo (⌘Q)'
  require_doc_text '**Game > Pause**'
  require_doc_text '**Game > Resume**'
  require_doc_text '**Game > Select**'
  require_doc_text 'normal API 7 NTSC session is ready and actively'
  require_doc_text 'disabled while idle, loading, in error, paused, or stopping'
  require_doc_text 'Selecting it queues one console Select'
  require_doc_text 'pulse for the next successful guest advance.'
  require_doc_text 'Generated-fixture checks confirm'
  require_doc_text 'sibling `replay.diagnostics` directory'
  require_doc_text 'caps each log at 128 KiB'
  require_doc_text 'uploads the validated bundle only when that replay step'
  require_doc_text 'artifact expires after three days'
  require_doc_text 'Local reports are never uploaded'
  require_doc_text 'high/low/high signal'
  require_doc_text 'does not qualify named retail titles'
  require_doc_text 'PAL Game menu has no Reset or Select command'
  require_doc_text 'fresh monotonic deadline'
  require_doc_text 'command has no keyboard shortcut'
  require_doc_text "guest-visible Pause switch"
  require_doc_text 'stops guest updates and reports a retryable error'
  require_doc_text 'W / A / S / D'
  require_doc_text 'Mute'
  require_doc_text 'Unmute'
  require_doc_text 'MUHTARI-PALETTE-NOTICES.md'
  require_doc_text 'macOS arm64'
  require_doc_text 'trusted in-process core'
  require_doc_text 'local development bundle'
  require_doc_text 'Public distribution'
  require_doc_text 'signing'
  require_doc_text 'notarization'
  # shellcheck disable=SC2088 # Check the literal documentation path.
  require_doc_text '~/Applications'
  require_doc_text 'A successful local `--build` auto-updates'
  require_doc_text 'CI skips this side effect'
  require_doc_text 'If the player is running, the install is deferred'
  require_doc_text 'home directory is resolved at runtime'
  require_doc_text 'pending'
  # Local diagnostics: off-by-default control, local bundle, reused bounds,
  # generic content identity, local-only privacy, and partial-evidence wording.
  require_doc_text '## Local diagnostics'
  require_doc_text 'Game > Start Diagnostics'
  require_doc_text 'Game > Stop Diagnostics'
  require_doc_text 'off by default'
  require_doc_text 'ordinary playback never records'
  require_doc_text '~/Library/Application Support/libfuturo/diagnostics'
  require_doc_text 'summary.txt'
  require_doc_text 'manifest.json'
  require_doc_text 'events.json'
  require_doc_text 'events.jsonl'
  require_doc_text '15 seconds'
  require_doc_text '2,048'
  require_doc_text 'three image pairs'
  require_doc_text '1,024 pixels per dimension'
  require_doc_text '2 MiB per PNG'
  require_doc_text '512 KiB'
  require_doc_text '16 MiB in total'
  require_doc_text 'stops automatically at any limit'
  require_doc_text 'SHA-256 digest'
  require_doc_text 'no filename or path'
  require_doc_text 'no ROM or save bytes'
  require_doc_text 'stays on the Mac until the user chooses to share it'
  require_doc_text 'no screen capture'
  require_doc_text 'no network listener'
  require_doc_text 'no background capture'
  require_doc_text 'INCOMPLETE'
  require_doc_text 'best effort'
  # Support report and copy contract. These pins are scoped to the Local
  # diagnostics section: some words (for example "no upload" and
  # "input-to-photon") also appear elsewhere in the file, so a whole-file grep
  # would pass without the new paragraphs.
  local_diagnostics_pins=(
    'report.json'
    'report.txt'
    'report_schema'
    'Copy Support Report'
    'host monotonic timestamps'
    'input-to-photon'
    'last 20 events'
    'input-to-sample'
    'no upload or network'
    'Save Support Report'
    'the folder you choose'
    'Cancelling writes nothing'
    'rolls back to the prior pair'
    'At most 10 diagnostics bundles are retained'
    'Pruning runs after the new bundle'
    'Oldest finalized bundles are pruned first'
    'only after every finalized bundle is gone'
    'inspected bundle is never'
    'pruning is silent'
    'Delete All Local Diagnostics'
    'second confirmation step'
    'the total bytes removed'
    'does not reveal anything in Finder'
    'local-only and user-triggered'
    'no upload path'
    'no network listener or server'
    'no telemetry'
    'no automatic background reporting'
    'no analytics'
    'no logging dependency'
    'no crash handler'
    'no crash-reporting SDK'
    'no crash dump'
    'no postmortem attach'
    'no screen capture, no system screen-recording permission'
    'no WindowServer recording'
    'Starting the app does not start a capture'
    'the only capture start is the'
    'Inspect Incomplete Diagnostics'
  )
  for local_pin in "${local_diagnostics_pins[@]}"; do
    require_local_diagnostics_text "$local_pin"
  done
  # Screenshots and video recording: every sentence and list item is pinned
  # whole, scoped to its section, so removing or rewording a documented capture
  # fact fails here. A guide edit to these sections must update the pin.
  require_doc_text '## Screenshots'
  screenshot_pins=(
    '**Game > Take Screenshot…** (Command-Shift-S) saves the frame currently presented by the player as a PNG in `~/Pictures/LibFuturo`, and **Game > Copy Screenshot** copies that same frame as PNG pasteboard data and writes no file.'
    'Both actions stay disabled until a frame has been presented, and both work while the guest is paused.'
    'The saved image is the player'\''s own presented profile raster at its native dimensions, for example 320 by 242: it is not the scaled or letterboxed window and not a Retina-scaled copy.'
    'The PNG is sRGB-tagged with alpha 255 and carries no text chunk (`tEXt`, `iTXt`, or `zTXt`).'
    'ImageIO adds an `eXIf` chunk that holds the color space and pixel dimensions.'
    'The destination folder is created on demand with mode `0700`, and every file is written with mode `0600`.'
    'Names take the form `LibFuturo-<profile>-YYYYMMDD-HHMMSS.png`; a same-second collision adds `-2`, `-3`, and later suffixes without overwriting an existing file.'
    'A filename contains no content name, source path, home path, or account identifier, and neither does the PNG.'
    'Each save is staged as a private `.<basename>.partial` file and published with an exclusive rename, so a failed save leaves no partial, zero-byte, or staging file behind.'
    'On success the footer shows a transient `Screenshot saved as <basename>` status naming only the saved file, a **Reveal** button that selects the file in Finder, and an accessibility announcement; the status clears after about five seconds and is never a modal alert.'
    'If the folder cannot be written, the PNG cannot be encoded, or the disk is full, the failure is reported with a non-modal footer message while gameplay continues and no destination file is left behind.'
    'Automated checks reopen published PNG files with ImageIO and require exact pixels, sRGB, alpha 255, and four distinct corner blocks in their corners; a mirrored image must fail that check.'
    'The native journeys scan each published PNG for path, home-directory, content-name, and text-chunk markers, and scan app result files for those markers and the account name.'
    'The host uses AVFoundation'\''s offline AVAssetWriter only to encode the player'\''s own presented raster and generated audio; it uses no AVFoundation capture input, no ScreenCaptureKit, no WindowServer capture, no system-audio loopback, and no Screen Recording permission.'
    'When active, video recording encodes only those same player-owned pixels and samples.'
    'This section covers still-image capture.'
  )
  for screenshot_pin in "${screenshot_pins[@]}"; do
    require_screenshots_text "$screenshot_pin"
  done
  require_doc_text '## Video recording'
  video_recording_pins=(
    '**Game > Start Video Recording** toggles to **Stop Video Recording** and records the presented profile raster with the profile'\''s generated audio into one MP4 file.'
    'The control is menu-only with no keyboard shortcut.'
    'Start is disabled until content is Ready, at least one frame has been presented, steady updates are running, the emulator is not paused, and no diagnostics capture, recording, or finalize is in progress; Stop stays enabled while a recording is paused.'
    'After Stop or a limit the item reverts to Start Video Recording and stays disabled until finalization completes, so a second stop cannot finalize twice.'
    'The item has no checkmark state and opens no dialog, sheet, or alert.'
    'Each recording is written to `~/Movies/LibFuturo` and named `LibFuturo-<profile>-YYYYMMDD-HHMMSS.mp4`: unique, neutral, and independent of the content.'
    'The destination folder is created on demand with mode `0700`, and the file is written with mode `0600`.'
    'The file is staged as a private `.<basename>.partial` file and published with an exclusive rename, so a failed or cancelled recording leaves no partial, zero-byte, or destination file behind.'
    'The name contains no content name, source path, home path, or account identifier, and neither does the MP4.'
    'One recording is bounded at 10 minutes of recorded media time or 2 GiB (2,147,483,648 bytes, displayed as `2 GB`).'
    'When either bound is reached the recording stops automatically, finalizes the file, and names the limit in the status.'
    'The duration test runs with a reduced duration bound, the size bound is injectable in tests, and a recording never auto-splits.'
    'An active recording keeps the same file across a Pause: Pause suspends frame and audio submission, and Resume continues the same file with no timeline gap.'
    'While running the footer shows `● Recording MM:SS`; while paused it shows `● Recording Paused MM:SS`, frozen at the recorded media time and never the wall clock.'
    'A screenshot result shown during a recording sits beside this indicator instead of replacing it.'
    'The elapsed value is derived from recorded media time, so it never moves while media time is frozen.'
    'Assistive technology reads the footer label as `Video recording` or `Video recording paused` while a recording is live, with the elapsed time as its value (`MM:SS elapsed`).'
    'Outside a recording the value is the footer text.'
    'Timing uses the audio sample clock.'
    'Audio presentation timestamps are cumulative 48 kHz sample frames, and a video frame'\''s timestamp is the cumulative sample-frame position at the start of that frame.'
    'NES records the post-resample 800 output frames per video frame, so its video timestamp is n/60.'
    'A profile that produces no audio records video only from its rational cadence and never synthesizes a silent audio track.'
    'The recorded audio is the pre-mute generated PCM in the profile'\''s mono or stereo layout, so muting the speaker does not silence the recording; that is a deliberate divergence from "record what you hear".'
    'If the encoder refuses audio long enough for a packet to be dropped, the recorder writes silence in its place so later sound stays aligned with the picture.'
    'On Stop or a limit the footer shows `Saving recording…` and claims no success until `finishWriting` reports completed with no error.'
    'Success then reads `Recording saved as <basename>` with a **Reveal** button and a five-second non-modal status, and the limit variants append `(10-minute limit reached)` or `(2 GB limit reached)`.'
    'Failures read exactly `Recording unavailable: folder could not be written` for an unwritable destination, `Recording could not be saved: not enough space` for a disk that fills during a recording or its save, and `Recording could not be saved` for a writer failure, a writer that cannot start (even when a full disk is the cause), or a finalize timeout.'
    'Every outcome is a non-modal footer status with an accessibility announcement; there is no modal alert, HUD, notification, or permission, and a Reveal failure is not a save failure.'
    'Opening other content, closing the window, and an orderly quit finalize an active recording silently within about ten seconds and offer no Reveal; on timeout the writer is cancelled, the partial is deleted, and teardown proceeds.'
    'If playback stops because of an error, the recording is finalized and reports saved or failed as after Stop.'
    'A recording that is still starting is cancelled with no status.'
    'Reveal is offered only for an interactive Stop, a limit, or a playback error.'
    'Video recording and diagnostics capture are mutually exclusive.'
    'Each Game menu item is dimmed, not hidden, while the other capture is active, with help text `Stop diagnostics before recording video` on the disabled video item and `Stop video recording before starting diagnostics` on the disabled diagnostics item.'
    'Neither action stops the other.'
    'The file is local-only.'
    'There is no upload, no network listener or server, and the file carries no content name, source path, home path, or account identifier.'
    'Recording uses AVFoundation'\''s offline AVAssetWriter only to encode the player'\''s own presented frames and generated PCM: it uses no ScreenCaptureKit, no window or display capture, no AVCapture input, no system-audio loopback, no WindowServer recording, no Screen Recording permission (and no TCC prompt), and no third-party encoder.'
    'It is no screen capture and encodes no pixels the player did not render.'
    'This is the encoder-versus-capture boundary: the encoder accepts only app-owned buffers and has no capture input.'
    'Automated verification covers these endings and checks:'
    '- negative controls for quit, window close, content replacement, write failure, disk-full, and finalize timeout, each ending with one valid file or none;'
    '- independent decode of published MP4 files with AVAssetReader, and of PNG files with ImageIO;'
    '- non-silent asymmetric fixtures with a stereo tone and corner-block orientation;'
    '- mutation controls for dropped audio, swapped channels, wrong rate, mistagged color, flipped images, exceeded bounds, and failed writes.'
    'The privacy facts checked for capture are these.'
    'Capture puts no content name, source path, home path, or account identifier into its files, logs, or metadata.'
    'Files are written `0600` inside `0700` directories under neutral `LibFuturo-` names.'
    'The video writer adds no metadata, and the native journeys scan the bytes of published artifacts.'
    'The remaining limits are these:'
    '- unsandboxed native subset: the native capture checks run outside a restricted sandbox, because that sandbox breaks AudioToolbox and AppKit;'
    '- native raster only, with no scaled or window-sized output;'
    '- pre-mute audio;'
    '- no screen or system capture, and no TCC permission;'
    '- no network, no upload, and no telemetry;'
    '- in-process encoder;'
    '- no crash recovery of a recording that is in progress.'
    'Other limits are deliberate.'
    'Control is menu-only with no shortcut, each start produces exactly one file, encoding runs in-process so a core failure can affect the host, and there is no HUD, no Save Video As…, no integer upscale, no replay buffer, and no lossless engineering export.'
  )
  for video_recording_pin in "${video_recording_pins[@]}"; do
    require_video_recording_text "$video_recording_pin"
  done
  local status_limits_pins=(
    'checked statically on the signed product-only'
    'four support controls'
    'link no upload, network, screen-capture, or crash-handler surface'
    '`startDiagnosticsCapture` only from the'
    '`--test-diagnostics` route'
    'LF_MACOS_HOST_TESTING` seam are excluded'
    'opens its picker and terminates cleanly'
    'Capture verification and privacy are checked the same way: the boundary checker scans the capture sources and the signed product binary, and the native journeys scan published MP4 and PNG files for path, home-directory, and content-name markers.'
  )
  for status_pin in "${status_limits_pins[@]}"; do
    require_status_limits_text "$status_pin"
  done
  # Failure-record and abnormal-exit recovery surfaces.
  require_doc_text 'content-read'
  require_doc_text 'profile-rejection'
  require_doc_text 'session-create'
  require_doc_text 'incomplete in-app evidence'
  require_doc_text 'not a crash report'
  require_doc_text 'one offer per bundle'
  require_doc_text 'Inspect Incomplete Diagnostics'
  if grep -Eq '^open .*--args .*--test-' \
      "$DOC_PATH"; then
    fail "product documentation uses a test-only flag to launch the shipped app"
  fi
  printf '%s\n' 'product_documentation: result=pass'
}

cmake_cache_value() {
  local cache_path="$1"
  local key="$2"
  sed -n "s/^${key}:[^=]*=//p" "$cache_path" | tail -n 1
}

verify_experimental_staged_install() {
  local candidate="$1"
  local target="$2"
  local candidate_id target_id candidate_executable target_executable
  local candidate_hash target_hash notice
  [[ -d "$target" && ! -L "$target" ]] ||
    fail "isolated installer did not leave a real app bundle"
  candidate_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
    "$candidate/Contents/Info.plist" 2>/dev/null)" ||
    fail "isolated installer candidate identity is unreadable"
  target_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
    "$target/Contents/Info.plist" 2>/dev/null)" ||
    fail "isolated installed bundle identity is unreadable"
  [[ "$candidate_id" = org.libfuturo.player && "$target_id" = "$candidate_id" ]] ||
    fail "isolated installed bundle identity differs from the candidate"
  candidate_executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
    "$candidate/Contents/Info.plist" 2>/dev/null)" ||
    fail "isolated candidate executable identity is unreadable"
  target_executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
    "$target/Contents/Info.plist" 2>/dev/null)" ||
    fail "isolated installed executable identity is unreadable"
  [[ "$target_executable" = "$candidate_executable" &&
      -x "$candidate/Contents/MacOS/$candidate_executable" &&
      -x "$target/Contents/MacOS/$target_executable" ]] ||
    fail "isolated installed executable is missing or differs by identity"
  candidate_hash="$(shasum -a 256 \
    "$candidate/Contents/MacOS/$candidate_executable" | awk '{print $1}')"
  target_hash="$(shasum -a 256 \
    "$target/Contents/MacOS/$target_executable" | awk '{print $1}')"
  [[ "$target_hash" = "$candidate_hash" ]] ||
    fail "isolated installed executable digest differs from the candidate"
  for notice in \
    Nesturbator/LICENSE \
    Nesturbator/THIRD-PARTY-NOTICES.md \
    Nesturbator/DABG-ZLIB-LICENSE.txt; do
    cmp -s "$candidate/Contents/Resources/Notices/$notice" \
      "$target/Contents/Resources/Notices/$notice" ||
      fail "isolated installed notice differs from the candidate"
  done
  /usr/bin/codesign --verify --deep --strict "$target" >/dev/null 2>&1 ||
    fail "isolated installed app signature verification failed"
}

prepare_dedicated_build() {
  local build_path="$1"
  local requires_objc="$2"
  local cache_path="$build_path/CMakeCache.txt"
  [[ -f "$cache_path" ]] || return 0
  local cached_c cached_objc cached_sdk cached_arch
  cached_c="$(cmake_cache_value "$cache_path" CMAKE_C_COMPILER)"
  cached_objc="$(cmake_cache_value "$cache_path" CMAKE_OBJC_COMPILER)"
  cached_sdk="$(cmake_cache_value "$cache_path" CMAKE_OSX_SYSROOT)"
  cached_arch="$(cmake_cache_value "$cache_path" CMAKE_OSX_ARCHITECTURES)"
  if [[ "$cached_c" != "$clang_path" ||
        "$cached_sdk" != "$sdk_path" ||
        "$cached_arch" != arm64 ||
        ( "$requires_objc" = yes && "$cached_objc" != "$clang_path" ) ]]; then
    case "$build_path" in
      "$ROOT_DIR"/build/macos-player|"$ROOT_DIR"/build/macos-player-*) ;;
      *) fail "refusing to reset a build directory outside the player build tree" ;;
    esac
    rm -rf "$build_path"
  fi
}

verify_experimental_installer_staging() {
  local candidate="$1"
  local source_installer="$ROOT_DIR/scripts/install-macos-player-local.sh"
  INSTALLER_STAGING_ROOT="$NES_PACKAGE_SCRATCH_DIR/installer-stage"
  local staged_installer="$INSTALLER_STAGING_ROOT/scripts/install-macos-player-local.sh"
  local staged_candidate="$INSTALLER_STAGING_ROOT/build/macos-player-product-only/libfuturo_player.app"
  local fake_home="$NES_PACKAGE_SCRATCH_DIR/installer-test-home"
  local fail_root="$NES_PACKAGE_SCRATCH_DIR/installer-failure-stage"
  local fail_installer="$fail_root/scripts/install-macos-player-local.sh"
  local fail_candidate="$fail_root/build/macos-player-product-only/libfuturo_player.app"
  local fail_home="$fake_home"
  local fail_target="$fail_home/Applications/LibFuturo.app"
  local sentinel="$fail_home/Applications/.libfuturo-staging-sentinel"
  local sentinel_before sentinel_after executable_before executable_after
  local app_id executable_name

  mkdir -p "$(dirname "$staged_installer")" "$(dirname "$staged_candidate")"
  cp "$source_installer" "$staged_installer"
  chmod u+x "$staged_installer"
  ditto "$candidate" "$staged_candidate"
  cmp -s "$source_installer" "$staged_installer" ||
    fail "the task-local installer copy differs from the pre-existing installer"

  mkdir -p "$fake_home"
  env -u CI -u LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL HOME="$fake_home" \
    "$staged_installer" > "$NES_PACKAGE_SCRATCH_DIR/installer-first.log" 2>&1 ||
    fail "isolated first installer staging run failed"
  grep -Fq 'macos_player_install: result=pass location=~/Applications/LibFuturo.app' \
    "$NES_PACKAGE_SCRATCH_DIR/installer-first.log" ||
    fail "isolated first installer staging result is missing"
  verify_experimental_staged_install "$staged_candidate" \
    "$fake_home/Applications/LibFuturo.app"
  env -u CI -u LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL HOME="$fake_home" \
    "$staged_installer" > "$NES_PACKAGE_SCRATCH_DIR/installer-repeat.log" 2>&1 ||
    fail "isolated repeated installer staging run failed"
  grep -Fq 'macos_player_install: result=pass location=~/Applications/LibFuturo.app' \
    "$NES_PACKAGE_SCRATCH_DIR/installer-repeat.log" ||
    fail "isolated repeated installer staging result is missing"
  verify_experimental_staged_install "$staged_candidate" \
    "$fake_home/Applications/LibFuturo.app"

  mkdir -p "$(dirname "$fail_installer")" "$(dirname "$fail_candidate")" \
    "$(dirname "$sentinel")"
  cp "$source_installer" "$fail_installer"
  chmod u+x "$fail_installer"
  ditto "$candidate" "$fail_candidate"
  printf '%s\n' 'preserve-existing-app' > "$sentinel"
  sentinel_before="$(shasum -a 256 "$sentinel" | awk '{print $1}')"
  app_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
    "$fail_target/Contents/Info.plist" 2>/dev/null)"
  executable_name="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
    "$fail_target/Contents/Info.plist" 2>/dev/null)"
  [[ "$app_id" = org.libfuturo.player && -x \
      "$fail_target/Contents/MacOS/$executable_name" ]] ||
    fail "isolated failed-candidate control lacks a valid existing app"
  executable_before="$(shasum -a 256 \
    "$fail_target/Contents/MacOS/$executable_name" | awk '{print $1}')"
  printf 'x' >> "$fail_candidate/Contents/MacOS/libfuturo_player"
  if env -u CI -u LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL HOME="$fail_home" \
      "$fail_installer" > "$NES_PACKAGE_SCRATCH_DIR/installer-failure.log" 2>&1; then
    fail "isolated invalid-candidate install was unexpectedly accepted"
  fi
  grep -Fq 'macos_player_install: built app identity or signature is invalid result=fail' \
    "$NES_PACKAGE_SCRATCH_DIR/installer-failure.log" ||
    fail "invalid candidate did not fail at source identity/signature preflight"
  sentinel_after="$(shasum -a 256 "$sentinel" | awk '{print $1}')"
  executable_after="$(shasum -a 256 \
    "$fail_target/Contents/MacOS/$executable_name" | awk '{print $1}')"
  [[ -d "$fail_target" && "$sentinel_before" = "$sentinel_after" &&
      "$executable_before" = "$executable_after" ]] ||
    fail "failed isolated staging changed the existing app"
  verify_experimental_staged_install "$candidate" "$fail_target"
  [[ -z "$(find "$fail_home/Applications" -maxdepth 1 \
      -name '.libfuturo-player-update.*' -print -quit)" ]] ||
    fail "preflight-refused install left an update directory behind"

  [[ "$(id -u)" != 0 ]] ||
    fail "staging-permission failure injection requires a non-root test user"
  local applications_dir="$fake_home/Applications"
  chmod a-w "$applications_dir"
  if env -u CI -u LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL HOME="$fake_home" \
      "$staged_installer" > "$NES_PACKAGE_SCRATCH_DIR/installer-stage-failure.log" 2>&1; then
    chmod u+w "$applications_dir"
    fail "isolated read-only staging directory was unexpectedly accepted"
  fi
  chmod u+w "$applications_dir"
  grep -Fq 'macos_player_install: user Applications directory is not writable result=fail' \
    "$NES_PACKAGE_SCRATCH_DIR/installer-stage-failure.log" ||
    fail "the installer did not refuse read-only Applications before staging"
  sentinel_after="$(shasum -a 256 "$sentinel" | awk '{print $1}')"
  [[ "$sentinel_before" = "$sentinel_after" ]] ||
    fail "staging-directory failure changed the existing-app sentinel"
  verify_experimental_staged_install "$candidate" "$fail_target"
  [[ -z "$(find "$applications_dir" -maxdepth 1 \
      -name '.libfuturo-player-update.*' -print -quit)" ]] ||
    fail "staging-directory failure left an update directory behind"
  printf '%s\n' 'experimental_installer_staging: repeat=readback-pass failed-candidate=preflight-preserved read-only-applications-refusal=existing-preserved cleanup=pass result=pass'
}

run_experimental_local_install() {
  local staged_installer="$INSTALLER_STAGING_ROOT/scripts/install-macos-player-local.sh"
  local target="${HOME:?HOME must be set for the local Applications install}/Applications/LibFuturo.app"
  local candidate="$INSTALLER_STAGING_ROOT/build/macos-player-product-only/libfuturo_player.app"
  local source_executable="$candidate/Contents/MacOS/libfuturo_player"
  local installed_executable="$target/Contents/MacOS/libfuturo_player"
  local notice
  local before after
  local installer_output

  [[ -x "$staged_installer" && -d "$candidate" ]] ||
    fail "the verified task-local installer source is missing"
  case "${LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL:-}" in
    1|true|yes)
      "$staged_installer"
      return 0
      ;;
  esac
  case "${CI:-}" in
    1|true|TRUE|yes|YES)
      "$staged_installer"
      return 0
      ;;
  esac
  if [[ -e "$target" || -L "$target" ]]; then
    [[ -d "$target" && ! -L "$target" ]] ||
      fail "existing Applications item is not a LibFuturo app bundle"
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
        "$target/Contents/Info.plist" 2>/dev/null)" = "org.libfuturo.player" ]] ||
      fail "existing Applications bundle identity is not LibFuturo"
    if [[ -n "$(lsof -nP -t "$installed_executable" 2>/dev/null || true)" ]]; then
      printf '%s\n' 'experimental_install_preflight: existing-player=running installer=will-defer'
    fi
  fi
  installer_output="$(env -u CI HOME="$HOME" "$staged_installer")" ||
    fail "the unchanged local installer failed"
  printf '%s\n' "$installer_output"
  if grep -Fq 'macos_player_install: result=deferred reason=player-running' \
      <<< "$installer_output"; then
    return 0
  fi
  [[ -d "$target" && ! -L "$target" ]] ||
    fail "local installer returned success without a real app bundle"
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
      "$target/Contents/Info.plist" 2>/dev/null)" = "org.libfuturo.player" ]] ||
    fail "installed Applications bundle identity is not LibFuturo"
  [[ -f "$installed_executable" && -x "$installed_executable" ]] ||
    fail "local installer returned success without an executable player"
  before="$(shasum -a 256 "$source_executable" | awk '{print $1}')"
  after="$(shasum -a 256 "$installed_executable" | awk '{print $1}')"
  [[ "$before" = "$after" ]] ||
    fail "installed product executable differs from the verified candidate"
  for notice in \
    Nesturbator/LICENSE \
    Nesturbator/THIRD-PARTY-NOTICES.md \
    Nesturbator/DABG-ZLIB-LICENSE.txt; do
    cmp -s "$candidate/Contents/Resources/Notices/$notice" \
      "$target/Contents/Resources/Notices/$notice" ||
      fail "installed upstream notice differs from the verified candidate"
  done
  /usr/bin/codesign --verify --deep --strict "$target" >/dev/null 2>&1 ||
    fail "installed app signature verification failed"
  printf '%s\n' 'experimental_install_identity: executable=match notices=match signature=pass result=pass'
}

build_player() {
  if [[ "${LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES:-}" = 1 ]]; then
    build_experimental_nes_player
    return
  fi
  [[ "$(uname -s)" = Darwin && "$(uname -m)" = arm64 ]] ||
    fail "the canonical native player build requires macOS arm64"
  command -v cmake >/dev/null 2>&1 || fail "cmake is unavailable"
  command -v ctest >/dev/null 2>&1 || fail "ctest is unavailable"
  command -v xcrun >/dev/null 2>&1 || fail "xcrun is unavailable"
  local clang_path sdk_path
  clang_path="$(xcrun --find clang)"
  sdk_path="$(xcrun --show-sdk-path)"
  [[ -x "$clang_path" && -d "$sdk_path" ]] ||
    fail "the selected Apple clang or macOS SDK is unavailable"
  prepare_dedicated_build "$SDK_BUILD" no
  prepare_dedicated_build "$PRODUCT_ONLY_BUILD" yes
  prepare_dedicated_build "$HOST_BUILD" yes
  case "$PRODUCT_PREFIX" in
    "$ROOT_DIR"/build/macos-player-prefix) rm -rf "$PRODUCT_PREFIX" ;;
    *) fail "refusing to reset a package prefix outside the player build tree" ;;
  esac
  cmake -S "$ROOT_DIR" -B "$SDK_BUILD" \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DBUILD_TESTING=ON \
    -DLIBFUTURO_ENABLE_MUHTARI=ON \
    -DLIBFUTURO_MUHTARI_API_REVISION=7 \
    -DLIBFUTURO_ENABLE_GABBABOY=ON \
    -DLIBFUTURO_ENABLE_COGMASTER=ON \
    -DLIBFUTURO_ENABLE_GENEWHIP=ON
  grep -Fqx 'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not enable the Muhtari profile"
  grep -Fqx 'LIBFUTURO_MUHTARI_API_REVISION:STRING=7' \
    "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not select Muhtari API 7"
  grep -Fqx 'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON' \
    "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not enable the selected GabbaBoy profile"
  grep -Fqx 'LIBFUTURO_ENABLE_COGMASTER:BOOL=ON' \
    "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not enable the pinned Cogmaster provider"
  grep -Fqx 'LIBFUTURO_ENABLE_GENEWHIP:BOOL=ON' \
    "$SDK_BUILD/CMakeCache.txt" ||
    fail "the SDK build did not enable the pinned Genewhip provider"
  cmake --build "$SDK_BUILD" --target libfuturo muhtari_session \
    gabbaboy_source_consumer cogmaster_sms_source_consumer --parallel 2
  cmake --install "$SDK_BUILD" --prefix "$PRODUCT_PREFIX"

  local fixture fixture_log fixture_bytes fixture_digest dmg_fixture
  local dmg_fixture_log dmg_fixture_digest cgb_fixture stop_fixture
  local dmg_audio_fixture
  fixture="$HOST_BUILD/muhtari-diagnostic.a78"
  fixture_log="$HOST_BUILD/muhtari-fixture-generation.log"
  mkdir -p "$HOST_BUILD"
  "$SDK_BUILD/muhtari_session" --emit-fixture "$fixture" > "$fixture_log"
  grep -Fqx \
    'muhtari_fixture: bytes=16512 source=project-authored-C-generator license=Apache-2.0 output=build-only result=pass' \
    "$fixture_log" || fail "generated diagnostic provenance is invalid"
  fixture_bytes="$(wc -c < "$fixture" | tr -d '[:space:]')"
  fixture_digest="$(shasum -a 256 "$fixture" | awk '{print $1}')"
  [[ "$fixture_bytes" = 16512 ]] || fail "generated diagnostic size is invalid"
  [[ "$fixture_digest" = "$FIXTURE_SHA256" ]] ||
    fail "generated diagnostic digest does not match the checked source fixture"

  dmg_fixture="$HOST_BUILD/dmg-mbc1-battery.gb"
  dmg_fixture_log="$HOST_BUILD/dmg-fixture-generation.log"
  cgb_fixture="$HOST_BUILD/dmg-cgb-only-negative.gb"
  stop_fixture="$HOST_BUILD/dmg-stop-wake.gb"
  dmg_audio_fixture="$HOST_BUILD/dmg-audio-diagnostic.gb"
  "$SDK_BUILD/gabbaboy_source_consumer" --emit-battery-fixture \
    "$dmg_fixture" > "$dmg_fixture_log"
  grep -Fqx \
    'gabbaboy_source_battery_fixture: bytes=32768 result=pass' \
    "$dmg_fixture_log" || fail "generated DMG fixture provenance is invalid"
  dmg_fixture_bytes="$(wc -c < "$dmg_fixture" | tr -d '[:space:]')"
  dmg_fixture_digest="$(shasum -a 256 "$dmg_fixture" | awk '{print $1}')"
  [[ "$dmg_fixture_bytes" = 32768 &&
     "$dmg_fixture_digest" = "$DMG_FIXTURE_SHA256" ]] ||
    fail "generated DMG fixture differs from the selected Phase 4 evidence"
  python3 -c 'import pathlib, sys; source = bytearray(pathlib.Path(sys.argv[1]).read_bytes()); assert len(source) == 32768; source[0x143] = 0xC0; checksum = 0
for value in source[0x134:0x14D]: checksum = (checksum - value - 1) & 0xFF
source[0x14D] = checksum; pathlib.Path(sys.argv[2]).write_bytes(source)' \
    "$dmg_fixture" "$cgb_fixture"
  python3 -c 'import pathlib, sys; data = pathlib.Path(sys.argv[1]).read_bytes(); assert len(data) == 32768 and data[0x143] == 0xC0; checksum = 0
for value in data[0x134:0x14D]: checksum = (checksum - value - 1) & 0xFF
assert data[0x14D] == checksum' "$cgb_fixture" ||
    fail "generated CGB-only negative fixture is invalid"

  cmake -S "$ROOT_DIR/src/macos-host" -B "$PRODUCT_ONLY_BUILD" \
    -DLF_MACOS_HOST_INSTALL_PREFIX="$PRODUCT_PREFIX" \
    -DCMAKE_PREFIX_PATH="$PRODUCT_PREFIX" \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OBJC_COMPILER="$clang_path" \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DBUILD_TESTING=OFF \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
    -DLF_HOST_DUAL_PROFILE=ON \
    -DLF_HOST_CORE_WAVE=ON \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_OSX_ARCHITECTURES=arm64
  cmake --build "$PRODUCT_ONLY_BUILD" --target sign_libfuturo_player --parallel 2
  if grep -Eq '^(MUHTARI_FIXTURE_PATH|MUHTARI_ORACLE_INCLUDE_DIR):' \
      "$PRODUCT_ONLY_BUILD/CMakeCache.txt"; then
    fail "product-only configuration unexpectedly depends on test fixture inputs"
  fi

  cmake -S "$ROOT_DIR/tests/installed-macos-host" -B "$HOST_BUILD" \
    -DLF_MACOS_HOST_SOURCE_ROOT="$ROOT_DIR/src/macos-host" \
    -DLF_MACOS_HOST_PROJECT_ROOT="$ROOT_DIR" \
    -DEXPECTED_INSTALL_PREFIX="$PRODUCT_PREFIX" \
    -DMUHTARI_FIXTURE_PATH="$fixture" \
    -DDMG_FIXTURE_PATH="$dmg_fixture" \
    -DDMG_STOP_FIXTURE_PATH="$stop_fixture" \
    -DDMG_CGB_ONLY_FIXTURE_PATH="$cgb_fixture" \
    -DDMG_AUDIO_FIXTURE_PATH="$dmg_audio_fixture" \
    -DLF_HOST_DUAL_PROFILE=ON \
    -DLF_HOST_CORE_WAVE=ON \
    -DMUHTARI_ORACLE_INCLUDE_DIR="$ROOT_DIR/tests/installed-consumer" \
    -DCMAKE_PREFIX_PATH="$PRODUCT_PREFIX" \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OBJC_COMPILER="$clang_path" \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_OSX_ARCHITECTURES=arm64
  cmake --build "$HOST_BUILD" --parallel 2

  "$HOST_BUILD/host_tracer" --emit-dmg-stop-fixture "$stop_fixture" \
    > "$HOST_BUILD/dmg-stop-fixture-generation.log"
  grep -Fqx \
    'host_dmg_fixture: kind=stop-wake bytes=32768 output=build-only result=pass' \
    "$HOST_BUILD/dmg-stop-fixture-generation.log" ||
    fail "generated STOP/wake fixture provenance is invalid"
  "$HOST_BUILD/host_tracer" --emit-dmg-audio-fixture "$dmg_audio_fixture" \
    > "$HOST_BUILD/dmg-audio-fixture-generation.log"
  grep -Fqx \
    'host_dmg_fixture: kind=audio bytes=32768 output=build-only result=pass' \
    "$HOST_BUILD/dmg-audio-fixture-generation.log" ||
    fail "generated DMG audio fixture provenance is invalid"

  python3 -B "$ROOT_DIR/tests/installed-macos-host/check-product-boundary.py" \
    --profile core-wave --bundle "$PRODUCT_ONLY_BUILD/libfuturo_player.app" \
    --compile-commands "$PRODUCT_ONLY_BUILD/compile_commands.json" --product-only
  "$ROOT_DIR/scripts/install-macos-player-local.sh"
  printf '%s\n' 'macos_player_build: product-only=pass installed-consumer=pass notices=pass content-free=pass'
}

run_replay() {
  local report_path=$1 scenario_path=${2:-}
  local report_helper="$ROOT_DIR/tests/installed-macos-host/replay_evidence.py"
  local replay_scratch consumer_evidence app_context consumer_context app_log frame_dir
  local consumer_status app_status app_skipped=0 report_status=0
  [[ "${LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES:-}" = 1 ]] ||
    fail "--replay requires LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1"
  [[ -n "$report_path" ]] || fail "--replay requires a report path"

  python3 - "$report_helper" "$report_path" <<'PY' || exit 1
import importlib.util, sys
spec = importlib.util.spec_from_file_location("replay_evidence", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
module.validate_report_destination(sys.argv[2])
PY

  replay_scratch=$(mktemp -d "$NES_HOST_BUILD/replay-evidence.XXXXXX") ||
    fail "could not create private replay scratch under the ignored build directory"
  chmod 700 "$replay_scratch"
  umask 077
  frame_dir="$replay_scratch/frames"
  mkdir -m 700 "$frame_dir"
  local definition_path="$replay_scratch/scenario.json"
  app_context="$replay_scratch/app-context.json"
  consumer_context="$replay_scratch/consumer-context.json"
  consumer_evidence="$replay_scratch/consumer.json"
  app_log="$replay_scratch/app.log"
  local consumer_log="$replay_scratch/consumer.log"
  local scenario_info scenario_id scenario_digest checkpoint_count
  if ! scenario_info=$(python3 - "$report_helper" "$scenario_path" "$definition_path" \
      2>"$replay_scratch/scenario-validation.err" <<'PY'
import importlib.util, json, os, sys
helper_path, supplied_path, destination = sys.argv[1:]
spec = importlib.util.spec_from_file_location("replay_evidence", helper_path)
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)
definition = helper.load_definition(supplied_path) if supplied_path else helper.default_definition()
helper.validate_definition(definition)
if len(definition["steps"]) != helper.MAX_FRAME_PAIRS:
    raise ValueError("scenario-step-count")
fd = os.open(destination, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
with os.fdopen(fd, "wb") as output:
    output.write(helper.canonical_json_bytes(definition) + b"\n")
    output.flush()
    os.fsync(output.fileno())
snapshot = helper.load_definition(destination)
print(" ".join((snapshot["scenario_id"], helper.scenario_sha256(snapshot),
                str(len(snapshot["steps"])))))
PY
  ); then
    /bin/rm -rf -- "$replay_scratch"
    printf 'replay_scenario: status=refused stage=definition\n' >&2
    return 2
  fi
  read -r scenario_id scenario_digest checkpoint_count <<< "$scenario_info"
  local app_bundle="$NES_HOST_BUILD/installed_macos_host.app"
  local app_executable="$app_bundle/Contents/MacOS/installed_macos_host"
  local fixture_emitter="$NES_HOST_BUILD/nesturbator-fixture-emitter/nesturbator_package_consumer"
  local supervisor="$NES_HOST_BUILD/native_smoke_supervisor"
  if [[ ! -d "$app_bundle" || ! -x "$app_executable" ||
        ! -x "$fixture_emitter" || ! -x "$supervisor" ||
        ! -f "$NES_HOST_BUILD/CTestTestfile.cmake" ]]; then
    /bin/rm -rf -- "$replay_scratch"
    fail "replay requires the prebuilt experimental test app, fixture emitter, supervisor, and CTest configuration"
  fi

  local consumer_run_id app_run_id
  consumer_run_id=$(python3 -c 'import uuid; print("consumer:" + uuid.uuid4().hex)')
  app_run_id=$(python3 -c 'import uuid; print("app:" + uuid.uuid4().hex)')

  if ! python3 - "$report_helper" "$definition_path" "$app_context" \
      "$app_run_id" "$consumer_context" "$consumer_run_id" \
      "$scenario_digest" "$checkpoint_count" "$frame_dir" <<'PY'
import importlib.util, sys
helper_path, definition_path, app_path, app_run_id, consumer_path, consumer_run_id, digest, count, frame_dir = sys.argv[1:]
spec = importlib.util.spec_from_file_location("replay_evidence", helper_path)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
definition = module.load_definition(definition_path)
module.write_replay_context_for_definition(app_path, app_run_id, definition, frame_dir)
module.write_replay_context_for_definition(consumer_path, consumer_run_id, definition)
for path, run_id in ((app_path, app_run_id), (consumer_path, consumer_run_id)):
    context = module.read_replay_context(path)
    if context["scenario_sha256"] != digest or context["run_id"] != run_id or \
       len(context["scenario"]["steps"]) != int(count):
        raise SystemExit("derived replay contexts do not match the canonical scenario")
PY
  then
    rm -rf -- "$replay_scratch"
    fail "could not create validated replay contexts"
  fi

  local fixture="$replay_scratch/generated-nrom.nes"
  "$fixture_emitter" --emit-nrom-file "$fixture" > "$replay_scratch/fixture.log" || {
    rm -rf -- "$replay_scratch"
    fail "the project fixture emitter failed"
  }
  local fixture_digest fixture_bytes
  fixture_digest=$(shasum -a 256 "$fixture" | awk '{print $1}')
  fixture_bytes=$(stat -f '%z' "$fixture")
  [[ "$fixture_digest" = e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235 &&
     "$fixture_bytes" = 24592 ]] || {
    rm -rf -- "$replay_scratch"
    fail "the generated NROM fixture differs from the pinned scenario"
  }

  consumer_status=0
  "$ROOT_DIR/scripts/check-nesturbator-package.sh" --verify \
    --replay-context "$consumer_context" --evidence "$consumer_evidence" \
    > "$consumer_log" 2>&1 || consumer_status=$?

  app_status=125
  if [[ "$consumer_status" -eq 0 ]]; then
    app_status=0
    LIBFUTURO_REPLAY_CONTEXT="$app_context" \
      ctest --test-dir "$NES_HOST_BUILD" --no-tests=error --verbose \
        --output-on-failure -R '^native_nes_playback$' > "$app_log" 2>&1 ||
      app_status=$?
  else
    app_skipped=1
  fi

  local report_status=0
  python3 - "$report_helper" "$report_path" "$consumer_evidence" \
    "$consumer_status" "$app_log" "$app_status" "$consumer_run_id" \
    "$app_run_id" "$definition_path" "$frame_dir" <<'PY' || report_status=$?
import hashlib, importlib.util, json, os, pathlib, stat, sys
helper, report_path, consumer_path = sys.argv[1:4]
consumer_status, ctest_path, app_status = int(sys.argv[4]), sys.argv[5], int(sys.argv[6])
consumer_run_id, app_run_id, definition_path, frame_dir = sys.argv[7:11]
spec = importlib.util.spec_from_file_location("replay_evidence", helper)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
definition = module.load_definition(definition_path)
consumer = None
release = {
    "package_asset_sha256": "a9d148778738d3946b03d9bfbfa3942ec456df709e4ce5c0607d87216994194f",
    "receipt_sha256": "1cc746f36378156af9a089072b8bf90c4846c04b8f77ac19dea926f0bedd8a66",
    "release_tag": "v0.1.20",
    "core_build_id": "nesturbator-939bfbed1c72586fa101959794b60039f31754e8",
    "profile_id": "nesturbator-ntsc-v1",
}
try:
    info = os.lstat(consumer_path)
    if consumer_status == 0 and stat.S_ISREG(info.st_mode) and info.st_size <= module.MAX_CONSUMER_EVIDENCE_BYTES:
        raw = pathlib.Path(consumer_path).read_bytes()
        if len(raw) <= module.MAX_CONSUMER_EVIDENCE_BYTES:
            item = json.loads(raw, object_pairs_hook=module.unique_json_object)
            projected = module.consumer_boundary_from_evidence(
                item, hashlib.sha256(raw).hexdigest(), consumer_run_id, release,
                definition)
            if projected is not None:
                release, consumer = projected
except (OSError, ValueError, UnicodeError):
    consumer = None
app = None
events, frames, capture_status = [], [], "incomplete"
if pathlib.Path(ctest_path).is_file():
    text = pathlib.Path(ctest_path).read_text(errors="replace")
    lines = [line.split("native_replay_evidence: ", 1)[1]
             for line in text.splitlines() if "native_replay_evidence: " in line]
    result_lines = [line.split("nes-replay-result: ", 1)[1]
                    for line in text.splitlines()
                    if "nes-replay-result: " in line]
    if len(lines) == 1 and len(result_lines) == 1:
        try:
            app = json.loads(lines[0], object_pairs_hook=module.unique_json_object)
            app_result = json.loads(
                result_lines[0], object_pairs_hook=module.unique_json_object
            )
            if (set(app_result) != {
                    "schema_version", "scenario_sha256", "run_id", "observations"
                } or type(app_result.get("schema_version")) is not int or
                app_result.get("schema_version") != 1 or
                app.get("run_id") != app_run_id or
                app_result.get("run_id") != app_run_id or
                app_result.get("scenario_sha256") != module.scenario_sha256(definition) or
                app_result.get("observations") != app.get("observations")):
                app = None
        except (ValueError, TypeError):
            app = None
event_path = pathlib.Path(frame_dir) / "replay-events.json"
try:
    event_info = os.lstat(event_path)
    if (not stat.S_ISREG(event_info.st_mode) or
        event_info.st_uid != os.getuid() or event_info.st_mode & 0o077 or
        event_info.st_size <= 0 or event_info.st_size > module.MAX_REPORT_BYTES):
        raise ValueError("event-report-file")
    event_bundle = json.loads(
        event_path.read_text(), object_pairs_hook=module.unique_json_object
    )
    module.validate_capture_evidence(event_bundle, definition)
    module.validate_capture_artifacts(frame_dir, event_bundle["frames"])
    events = event_bundle["events"]
    frames = event_bundle["frames"]
    capture_status = event_bundle["capture_status"]
except (OSError, ValueError, TypeError, UnicodeError) as error:
    reason = (error.args[0] if isinstance(error, ValueError) and
              len(error.args) == 1 and isinstance(error.args[0], str) and
              error.args[0].replace("-", "").replace("_", "").isalnum()
              else type(error).__name__.lower())
    detail = (f" {error.diagnostic}"
              if isinstance(error, module.ReplayAdvanceOutOfRange) else "")
    print(f"replay_capture: status=invalid reason={reason}{detail}", file=sys.stderr)
    events, frames, capture_status = [], [], "incomplete"
consumer_ok = consumer is not None and module._boundary_valid(
    consumer, "consumer", definition, release
)
app_ok = app is not None and module._boundary_valid(
    app, "app", definition, release
)
failure = None if consumer_ok and app_ok and app_status == 0 else (
    "consumer" if not consumer_ok else "app-check")
if capture_status != "complete" and failure is None:
    failure = "capture"
report = module.prepare_replay(definition=definition, release=release,
                               consumer=consumer, app=app,
                               expected_consumer_run_id=consumer_run_id,
                               expected_app_run_id=app_run_id,
                               failure_stage=failure, events=events,
                               frames=frames, capture_status=capture_status)
module.write_replay_report(report_path, report, frame_dir)
if report["outcome"] != "pass":
    print("replay_report: status=fail stage=" + (report["failure_stage"] or "evidence"),
          file=sys.stderr)
    raise SystemExit(1)
print("replay_report: status=pass consumer=fixed-guest-replay app=nes-replay "
      f"checkpoints={len(definition['steps'])} scenario={definition['scenario_id']}")
PY

  if [[ "$report_status" -eq 0 && "$consumer_status" -eq 0 && "$app_status" -eq 0 ]]; then
    rm -rf -- "$replay_scratch"
    printf '%s\n' 'replay_scratch: removed'
  else
    if [[ "$app_skipped" -eq 1 ]]; then
      local mismatch_index
      mismatch_index=$(sed -n 's/.*replay_checkpoint=\([0-9][0-9]*\).*/\1/p' \
        "$consumer_log" | head -1)
      if [[ -n "$mismatch_index" ]]; then
        printf 'replay_report: status=fail stage=consumer checkpoint=%s app=skipped\n' \
          "$mismatch_index" >&2
      else
        printf 'replay_report: status=fail stage=consumer app=skipped\n' >&2
      fi
    fi
    if [[ "$consumer_status" -ne 0 && -f "$consumer_log" ]]; then
      # Bounded, redacted tail so a hosted failure explains itself in the job log.
      printf 'replay_consumer: status=%s tail=40\n' "$consumer_status" >&2
      tail -n 40 "$consumer_log" | cut -c1-300 |
        grep -Evi 'authorization|token|secret|password|cookie' |
        sed -e "s|$ROOT_DIR|<checkout>|g" -e "s|${HOME:-/nonexistent-home}|<home>|g" \
            -e "s|${RUNNER_TEMP:-/nonexistent-temp}|<runner-temp>|g" \
            -e 's|/Users/[^/ ]*|<home>|g' -e 's|/private/tmp/[^ ]*|<tmp>|g' \
            -e 's|^|replay_consumer: |' >&2 || true
    fi
    python3 "$report_helper" retain-failure "$report_path" "$replay_scratch" || true
    rm -rf -- "$replay_scratch"
    [[ "$report_status" -eq 0 ]] || return "$report_status"
    [[ "$consumer_status" -eq 0 ]] || return "$consumer_status"
    [[ "$app_status" -eq 0 ]] || return "$app_status"
    return 1
  fi
  return 0
}

configure_experimental_nes_product() {
  local build_dir=$1 prefix=$2 clang_path=$3 sdk_path=$4
  cmake -S "$ROOT_DIR/src/macos-host" -B "$build_dir" \
    -DLF_MACOS_HOST_INSTALL_PREFIX="$prefix" \
    -DCMAKE_PREFIX_PATH="$prefix" \
    -DCMAKE_C_COMPILER="$clang_path" -DCMAKE_OBJC_COMPILER="$clang_path" \
    -DCMAKE_OSX_SYSROOT="$sdk_path" -DBUILD_TESTING=OFF \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
    -DLF_HOST_DUAL_PROFILE=ON -DLF_HOST_EXPERIMENTAL_NES=ON \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64
}

verify_experimental_notice_rebuild() {
  local clang_path=$1 sdk_path=$2
  local prefix="$NES_PACKAGE_SCRATCH_DIR/notice-signing-prefix"
  local build_dir="$NES_PACKAGE_SCRATCH_DIR/notice-signing-build"
  local notice_directory="$prefix/share/licenses/nesturbator"
  local app="$build_dir/libfuturo_player.app"
  local bundled_notices="$app/Contents/Resources/Notices/Nesturbator"
  local log="$NES_PACKAGE_SCRATCH_DIR/notice-signing.log"
  local notice
  cp -R "$NES_PRODUCT_PREFIX" "$prefix"
  configure_experimental_nes_product "$build_dir" "$prefix" "$clang_path" "$sdk_path"
  cmake --build "$build_dir" --target sign_libfuturo_player --parallel 2
  /usr/bin/codesign --verify --deep --strict "$app"
  for notice in LICENSE THIRD-PARTY-NOTICES.md DABG-ZLIB-LICENSE.txt; do
    # Ensure the edit is newer even with build tools using whole-second times.
    touch -t 200001010000 "$bundled_notices/$notice"
    printf '\nmutation control\n' >> "$notice_directory/$notice"
    if cmake --build "$build_dir" --target sign_libfuturo_player --parallel 2 > "$log" 2>&1; then
      fail "the signing target accepted the altered Nesturbator $notice"
    fi
    tr '\r\n' '  ' < "$log" | tr -s ' ' | \
      grep -F "Nesturbator bundled notice does not match receipt-bound hash: $notice" >/dev/null || {
      cat "$log" >&2
      fail "the signing target failed before checking the altered Nesturbator $notice"
    }
    cmp -s "$notice_directory/$notice" "$bundled_notices/$notice" ||
      fail "the control did not copy the changed Nesturbator $notice into the bundle"
    if /usr/bin/codesign --verify --deep --strict "$app" > /dev/null 2>&1; then
      fail "the changed Nesturbator $notice has a valid bundle signature"
    fi
    cp "$NES_PRODUCT_PREFIX/share/licenses/nesturbator/$notice" "$notice_directory/$notice"
    # Force the next build to copy the restored resource even if the original
    # source timestamp is older than the destination in the bundle.
    rm "$bundled_notices/$notice"
  done
  cmake --build "$build_dir" --target sign_libfuturo_player --parallel 2
  /usr/bin/codesign --verify --deep --strict "$app"
  printf '%s\n' 'experimental_notice_rebuild: mutated=three-refused restored=signature-valid result=pass'
}

build_experimental_nes_player() {
  local build_mode="${1:-full}"
  [[ "$(uname -s)" = Darwin && "$(uname -m)" = arm64 ]] ||
    fail "the experimental player build requires native macOS arm64"
  command -v cmake >/dev/null 2>&1 || fail "cmake is unavailable"
  command -v ctest >/dev/null 2>&1 || fail "ctest is unavailable"
  command -v xcrun >/dev/null 2>&1 || fail "xcrun is unavailable"
  command -v curl >/dev/null 2>&1 || fail "curl is unavailable"
  local clang_path sdk_path archive_name archive_sha archive_url archive
  local receipt_name receipt_sha receipt_url receipt archive_source receipt_source
  local archive_bytes=126686 receipt_bytes=77596
  local fixture fixture_log fixture_digest dmg_fixture dmg_log cgb_fixture
  local stop_fixture audio_fixture consumer_build app_bundle product_only_app resolved
  local consumer_log package_smoke_log boundary_log product_launch_log
  clang_path="$(xcrun --find clang)"
  sdk_path="$(xcrun --show-sdk-path)"
  [[ -x "$clang_path" && -d "$sdk_path" ]] ||
    fail "the selected Apple clang or macOS SDK is unavailable"
  archive_name='nesturbator-0.1.20-library-macos-arm64.zip'
  archive_sha='a9d148778738d3946b03d9bfbfa3942ec456df709e4ce5c0607d87216994194f'
  archive_url="https://github.com/szTheory/nesturbator/releases/download/v0.1.20/${archive_name}"
  receipt_name='provider-ntsc-release.json'
  receipt_sha='1cc746f36378156af9a089072b8bf90c4846c04b8f77ac19dea926f0bedd8a66'
  receipt_url='https://github.com/szTheory/nesturbator/releases/download/v0.1.20/provider-ntsc-release.json'
  NES_PACKAGE_SCRATCH_DIR="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-nes.XXXXXX")" ||
    fail "could not create task-owned package scratch"
  trap 'if [[ -n "${NES_PACKAGE_SCRATCH_DIR:-}" ]]; then rm -rf -- "$NES_PACKAGE_SCRATCH_DIR"; fi' EXIT
  bash -n "$ROOT_DIR/scripts/check-macos-player.sh" ||
    fail "the canonical player build script does not parse"
  PYTHONPYCACHEPREFIX="$NES_PACKAGE_SCRATCH_DIR/python-cache" \
    python3 -m py_compile "$ROOT_DIR/tests/installed-macos-host/check-product-boundary.py" ||
    fail "the product-boundary checker does not parse"
  check_docs
  printf '%s\n' 'experimental_preflight: syntax=pass product-documentation=pass'
  archive="$NES_PACKAGE_SCRATCH_DIR/$archive_name"
  receipt="$NES_PACKAGE_SCRATCH_DIR/$receipt_name"
  archive_source="${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE:-}"
  receipt_source="${LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT:-}"
  if [[ -n "$archive_source" || -n "$receipt_source" ]]; then
    [[ -n "$archive_source" && -n "$receipt_source" ]] ||
      fail "both exact Nesturbator package inputs must be supplied together"
    lf_acquire_nesturbator_asset local "$archive_source" "$archive" "$archive_bytes" archive ||
      fail "could not copy the exact Nesturbator archive into task scratch"
    lf_acquire_nesturbator_asset local "$receipt_source" "$receipt" "$receipt_bytes" receipt ||
      fail "could not copy the exact Nesturbator receipt into task scratch"
  else
    lf_acquire_nesturbator_asset download "$archive_url" "$archive" "$archive_bytes" archive
    lf_acquire_nesturbator_asset download "$receipt_url" "$receipt" "$receipt_bytes" receipt
  fi
  [[ "$(wc -c < "$archive" | tr -d '[:space:]')" = "$archive_bytes" &&
     "$(shasum -a 256 "$archive" | awk '{print $1}')" = "$archive_sha" ]] ||
    fail "the Nesturbator archive size or digest differs from the approved pin"
  [[ "$(wc -c < "$receipt" | tr -d '[:space:]')" = "$receipt_bytes" &&
     "$(shasum -a 256 "$receipt" | awk '{print $1}')" = "$receipt_sha" ]] ||
    fail "the Nesturbator receipt size or digest differs from the approved pin"

  prepare_dedicated_build "$NES_SDK_BUILD" no
  prepare_dedicated_build "$NES_PRODUCT_ONLY_BUILD" yes
  prepare_dedicated_build "$NES_HOST_BUILD" yes
  case "$NES_SDK_BUILD" in
    "$ROOT_DIR"/build/macos-player-nes-sdk) ;;
    *) fail "refusing to clear package scratch outside the experimental SDK build directory" ;;
  esac
  if [[ -L "$NES_SDK_BUILD/_libfuturo_nesturbator_v0.1.20" ||
        -L "$NES_SDK_BUILD/$archive_name" ]]; then
    fail "refusing to clear symlinked experimental package scratch"
  fi
  rm -rf -- "$NES_SDK_BUILD/_libfuturo_nesturbator_v0.1.20"
  rm -f -- "$NES_SDK_BUILD/$archive_name" \
    "$NES_SDK_BUILD/provider-ntsc-release.json"
  case "$NES_PRODUCT_PREFIX" in
    "$ROOT_DIR"/build/macos-player-nes-prefix) rm -rf "$NES_PRODUCT_PREFIX" ;;
    *) fail "refusing to reset a prefix outside the experimental player build tree" ;;
  esac
  cmake -S "$ROOT_DIR" -B "$NES_SDK_BUILD" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER="$clang_path" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DBUILD_TESTING=OFF \
    -DLIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON \
    -DLIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE="$archive" \
    -DLIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT="$receipt" \
    -DLIBFUTURO_ENABLE_MUHTARI=ON \
    -DLIBFUTURO_MUHTARI_API_REVISION=7 \
    -DLIBFUTURO_ENABLE_GABBABOY=ON
  grep -Fqx 'LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE:BOOL=ON' "$NES_SDK_BUILD/CMakeCache.txt" ||
    fail "the combined SDK did not enable the exact experimental package mode"
  cmake --build "$NES_SDK_BUILD" --target libfuturo muhtari_session \
    gabbaboy_source_consumer --parallel 2
  cmake --install "$NES_SDK_BUILD" --prefix "$NES_PRODUCT_PREFIX"
  for notice in LICENSE THIRD-PARTY-NOTICES.md DABG-ZLIB-LICENSE.txt; do
    installed_notice="$NES_PRODUCT_PREFIX/share/licenses/nesturbator/$notice"
    [[ -f "$installed_notice" && ! -L "$installed_notice" ]] ||
      fail "a required Nesturbator package notice is missing or symlinked"
    # Archive timestamps can predate an older app bundle. Make CMake refresh
    # those exact package resources before the product is re-signed.
    touch "$installed_notice"
  done

  mkdir -p "$NES_HOST_BUILD"
  fixture="$NES_HOST_BUILD/muhtari-diagnostic.a78"
  fixture_log="$NES_HOST_BUILD/muhtari-fixture-generation.log"
  "$NES_SDK_BUILD/muhtari_session" --emit-fixture "$fixture" > "$fixture_log"
  grep -Fqx \
    'muhtari_fixture: bytes=16512 source=project-authored-C-generator license=Apache-2.0 output=build-only result=pass' \
    "$fixture_log" || fail "generated A78 fixture provenance is invalid"
  fixture_digest="$(shasum -a 256 "$fixture" | awk '{print $1}')"
  [[ "$fixture_digest" = "$FIXTURE_SHA256" ]] ||
    fail "generated A78 fixture differs from the selected player evidence"
  dmg_fixture="$NES_HOST_BUILD/dmg-mbc1-battery.gb"
  dmg_log="$NES_HOST_BUILD/dmg-fixture-generation.log"
  cgb_fixture="$NES_HOST_BUILD/dmg-cgb-only-negative.gb"
  stop_fixture="$NES_HOST_BUILD/dmg-stop-wake.gb"
  audio_fixture="$NES_HOST_BUILD/dmg-audio-diagnostic.gb"
  "$NES_SDK_BUILD/gabbaboy_source_consumer" --emit-battery-fixture \
    "$dmg_fixture" > "$dmg_log"
  grep -Fqx \
    'gabbaboy_source_battery_fixture: bytes=32768 result=pass' "$dmg_log" ||
    fail "generated DMG fixture provenance is invalid"
  python3 -c 'import pathlib,sys; p=pathlib.Path(sys.argv[1]); b=bytearray(p.read_bytes()); assert len(b)==32768; b[0x143]=0xC0; c=0
for x in b[0x134:0x14D]: c=(c-x-1)&255
b[0x14D]=c; pathlib.Path(sys.argv[2]).write_bytes(b)' "$dmg_fixture" "$cgb_fixture"

  consumer_build="$NES_HOST_BUILD/nesturbator-fixture-emitter"
  cmake -S "$ROOT_DIR/tests/installed-consumer/nesturbator-package" \
    -B "$consumer_build" -DCMAKE_BUILD_TYPE=Release \
    -Dlibfuturo_DIR="$NES_PRODUCT_PREFIX/lib/cmake/libfuturo" \
    -DCMAKE_PREFIX_PATH="$NES_PRODUCT_PREFIX" \
    -DCMAKE_C_COMPILER="$clang_path" -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DCMAKE_OSX_ARCHITECTURES=arm64
  cmake --build "$consumer_build" --target nesturbator_package_consumer --parallel 2
  resolved="$consumer_build/resolved-targets.txt"
  grep -Fqx 'nesturbator_archive=lib/libnesturbator.a' "$resolved" ||
    fail "the installed public consumer did not resolve the colocated provider archive"
  consumer_log="$NES_PACKAGE_SCRATCH_DIR/consumer-run.log"
  "$consumer_build/nesturbator_package_consumer" > "$consumer_log" ||
    fail "the installed public Nesturbator consumer failed"
  grep -Fq 'nesturbator_public_consumer: route=installed-prefix result=pass' \
    "$consumer_log" || fail "the installed consumer success result is missing"
  configure_experimental_nes_product "$NES_PRODUCT_ONLY_BUILD" "$NES_PRODUCT_PREFIX" \
    "$clang_path" "$sdk_path"
  cmake --build "$NES_PRODUCT_ONLY_BUILD" --target sign_libfuturo_player --parallel 2
  verify_experimental_notice_rebuild "$clang_path" "$sdk_path"
  if grep -Eq '^(MUHTARI_FIXTURE_PATH|MUHTARI_ORACLE_INCLUDE_DIR):' \
      "$NES_PRODUCT_ONLY_BUILD/CMakeCache.txt"; then
    fail "product-only configuration unexpectedly depends on test fixtures"
  fi

  cmake -S "$ROOT_DIR/tests/installed-macos-host" -B "$NES_HOST_BUILD" \
    -DLF_MACOS_HOST_SOURCE_ROOT="$ROOT_DIR/src/macos-host" \
    -DLF_MACOS_HOST_PROJECT_ROOT="$ROOT_DIR" \
    -DEXPECTED_INSTALL_PREFIX="$NES_PRODUCT_PREFIX" \
    -DMUHTARI_FIXTURE_PATH="$fixture" -DDMG_FIXTURE_PATH="$dmg_fixture" \
    -DDMG_STOP_FIXTURE_PATH="$stop_fixture" \
    -DDMG_CGB_ONLY_FIXTURE_PATH="$cgb_fixture" \
    -DDMG_AUDIO_FIXTURE_PATH="$audio_fixture" \
    -DMUHTARI_ORACLE_INCLUDE_DIR="$ROOT_DIR/tests/installed-consumer" \
    -DLF_HOST_DUAL_PROFILE=ON -DLF_HOST_EXPERIMENTAL_NES=ON \
    -DCMAKE_PREFIX_PATH="$NES_PRODUCT_PREFIX" \
    -DCMAKE_C_COMPILER="$clang_path" -DCMAKE_OBJC_COMPILER="$clang_path" \
    -DCMAKE_OSX_SYSROOT="$sdk_path" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_OSX_ARCHITECTURES=arm64
  cmake --build "$NES_HOST_BUILD" --parallel 2
  "$NES_HOST_BUILD/host_tracer" --emit-dmg-stop-fixture "$stop_fixture" \
    > "$NES_HOST_BUILD/dmg-stop-fixture-generation.log"
  "$NES_HOST_BUILD/host_tracer" --emit-dmg-audio-fixture "$audio_fixture" \
    > "$NES_HOST_BUILD/dmg-audio-fixture-generation.log"

  app_bundle="$NES_HOST_BUILD/libfuturo_player.app"
  [[ -d "$app_bundle" ]] || fail "experimental player bundle was not built"
  product_only_app="$NES_PRODUCT_ONLY_BUILD/libfuturo_player.app"
  [[ -d "$product_only_app" ]] || fail "the product-only experimental bundle is missing"
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
      "$product_only_app/Contents/Info.plist" 2>/dev/null)" = \
      "org.libfuturo.player" ]] || fail "the experimental product bundle identity is invalid"
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
      "$product_only_app/Contents/Info.plist" 2>/dev/null)" = \
      "libfuturo_player" ]] || fail "the experimental product executable identity is invalid"
  /usr/bin/codesign --verify --deep --strict "$product_only_app" >/dev/null 2>&1 ||
    fail "the experimental product-only signature is invalid"
  for notice in \
    LICENSE \
    THIRD-PARTY-NOTICES.md \
    DABG-ZLIB-LICENSE.txt; do
    source_notice="$NES_PRODUCT_PREFIX/share/licenses/nesturbator/$notice"
    [[ -s "$source_notice" ]] || fail "a required Nesturbator package notice is missing"
    cmp -s "$source_notice" \
      "$product_only_app/Contents/Resources/Notices/Nesturbator/$notice" ||
      fail "a Nesturbator product notice differs byte-for-byte from the package"
  done
  if find "$product_only_app" -type f \( -name '*.nes' -o -name '*.a78' \
      -o -name '*.gb' -o -name '*.gbc' -o -name '*.rom' \) -print -quit | grep -q .; then
    fail "generated or user game content entered the experimental product bundle"
  fi
  boundary_log="$NES_PACKAGE_SCRATCH_DIR/product-only-boundary.log"
  python3 "$ROOT_DIR/tests/installed-macos-host/check-product-boundary.py" \
    --profile nes-experimental --bundle "$product_only_app" \
    --compile-commands "$NES_PRODUCT_ONLY_BUILD/compile_commands.json" \
    --product-only > "$boundary_log" || {
      /bin/cat "$boundary_log" >&2
      fail "the product-only experimental bundle failed its boundary review"
    }
  grep -Fq 'product_bundle_boundary: profile=nes-experimental identity=org.libfuturo.player notices=complete test-surface=absent controls=copy,save,delete,inspect exclusions=upload,network,capture,crash-handler launch-capture=idle compile-boundary=pass result=pass' \
    "$boundary_log" || fail "the product-only boundary success marker is missing"
  python3 "$ROOT_DIR/tests/installed-macos-host/check-product-boundary.py" \
    --profile nes-experimental --bundle "$product_only_app" \
    --compile-commands "$NES_PRODUCT_ONLY_BUILD/compile_commands.json" \
    --product-only --controls --supervisor "$NES_HOST_BUILD/product_app_supervisor" \
    --product-executable "$product_only_app/Contents/MacOS/libfuturo_player" \
    > "$NES_PACKAGE_SCRATCH_DIR/product-only-controls.log" 2>&1 || {
      /bin/cat "$NES_PACKAGE_SCRATCH_DIR/product-only-controls.log" >&2
      fail "the product-only argument and contamination controls failed"
    }
  if [[ "$build_mode" = build-only ]]; then
    printf '%s\n' 'macos_player_experimental_nes_build_only: receipt=verified installed-prefix-consumer=pass product-only=pass controls=pass notices=exact launch=skipped install=skipped result=pass'
    return
  fi
  "$NES_HOST_BUILD/product_app_supervisor" "$product_only_app" \
    > "$NES_PACKAGE_SCRATCH_DIR/product-only-launch.log" 2>&1 ||
    fail "the signed product-only player failed its bounded picker launch and clean termination"
  grep -Fq 'product_app_supervisor: profile=api7 identity=org.libfuturo.player picker=visible termination=clean result=pass' \
    "$NES_PACKAGE_SCRATCH_DIR/product-only-launch.log" ||
    fail "the exact product-only launch success marker is missing"
  printf '%s\n' 'shipped_support_boundary: controls=copy,save,delete,inspect exclusions=upload,network,capture,crash-handler launch=idle product-only=pass result=pass'

  ctest --test-dir "$NES_HOST_BUILD" --no-tests=error --output-on-failure
  verify_experimental_installer_staging "$product_only_app"
  # The separate package verifier moves the prefix and denies access to the original paths.
  printf '%s\n' 'macos_player_nes_relocation_evidence: .planning/workstreams/macos-player/phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer.json'
  printf '%s\n' 'macos_player_experimental_nes: package=v0.1.20 source=939bfbed1c72586fa101959794b60039f31754e8 profile=nesturbator-ntsc-v1 receipt=verified installed-prefix-consumer=pass product-only=pass controls=pass notices=exact content-free=pass tests=pass installer-staging=pass'
  run_experimental_local_install
}

if [[ $# -lt 1 ]]; then
  usage >&2
  exit 2
fi

mode="$1"
shift
case "$mode" in
  --replay)
    [[ $# -ge 1 ]] || { usage >&2; exit 2; }
    replay_report_path=$1
    shift
    replay_scenario_path=
    if [[ $# -eq 2 && "$1" == --scenario ]]; then
      replay_scenario_path=$2
      shift 2
    fi
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    run_replay "$replay_report_path" "$replay_scenario_path"
    ;;
  --build)
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    build_player
    ;;
  --build-only)
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    [[ "${LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES:-}" = 1 ]] ||
      fail '--build-only requires the experimental NES build selector'
    build_experimental_nes_player build-only
    ;;
  --package)
    [[ "${LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES:-}" != 1 ]] ||
      fail "release packaging is unavailable in experimental NES mode"
    [[ $# -eq 0 || ( $# -eq 1 && "$1" = --skip-launch ) ]] || { usage >&2; exit 2; }
    [[ -d "$PRODUCT_ONLY_BUILD/libfuturo_player.app" ]] ||
      fail "product app is unavailable; run --build first"
    [[ -x "$HOST_BUILD/product_app_supervisor" ]] ||
      fail "product app supervisor is unavailable; run --build first"
    "$ROOT_DIR/scripts/package-macos-player.sh" "$@"
    ;;
  --tests)
    [[ ( $# -eq 1 || $# -eq 3 ) && -n "$1" ]] || { usage >&2; exit 2; }
    tests_regex="$1"
    repeat_count=''
    if [[ $# -eq 3 ]]; then
      [[ "$2" = --repeat && "$3" =~ ^[1-9][0-9]{0,2}$ && "$3" -le 500 ]] ||
        { usage >&2; exit 2; }
      repeat_count="$3"
    fi
    selected_host_build="$HOST_BUILD"
    if [[ "${LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES:-}" = 1 ]]; then
      selected_host_build="$NES_HOST_BUILD"
    fi
    [[ -d "$selected_host_build" ]] || fail "build output is unavailable; run --build first"
    if [[ -n "$repeat_count" ]]; then
      ctest --test-dir "$selected_host_build" --no-tests=error \
        -R "$tests_regex" --output-on-failure --repeat "until-fail:$repeat_count"
      printf 'host repeat: regex=%s iterations=%s result=pass\n' \
        "$tests_regex" "$repeat_count"
    else
      ctest --test-dir "$selected_host_build" --no-tests=error \
        -R "$tests_regex" --output-on-failure
    fi
    ;;
  --docs)
    [[ $# -eq 0 ]] || { usage >&2; exit 2; }
    check_docs
    ;;
  -h|--help)
    usage
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
