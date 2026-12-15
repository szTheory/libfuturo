#!/bin/sh
# Supervised native video-recording journeys for the installed macOS host.
#
# Each mode launches one installed_macos_host instance through the exact
# native_smoke_supervisor LaunchServices protocol. The app drives the journey
# itself (Game menu start/stop, live media-time indicator, pause, limits,
# failures, exclusivity, and teardown) and reports a per-mode result marker.
# This script validates the observable filesystem and evidence shape and runs
# the independent decoder probe against every published MP4.
set -eu

SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)

if [ "$#" -ne 5 ]; then
  echo "native video: expected app bundle, A78 fixture, DMG audio fixture, supervisor, and probe" >&2
  exit 2
fi

APP_BUNDLE=$1
A78_FIXTURE=$2
DMG_AUDIO_FIXTURE=$3
SUPERVISOR=$4
PROBE=$5

if [ ! -d "$APP_BUNDLE" ]; then
  echo "native video: app bundle is missing: $APP_BUNDLE" >&2
  exit 2
fi
if [ ! -f "$A78_FIXTURE" ]; then
  echo "native video: A78 fixture is missing: $A78_FIXTURE" >&2
  exit 2
fi
if [ ! -f "$DMG_AUDIO_FIXTURE" ]; then
  echo "native video: DMG audio fixture is missing: $DMG_AUDIO_FIXTURE" >&2
  exit 2
fi
if [ ! -x "$SUPERVISOR" ]; then
  echo "native video: supervisor is missing or not executable: $SUPERVISOR" >&2
  exit 2
fi
if [ ! -x "$PROBE" ]; then
  echo "native video: probe is missing or not executable: $PROBE" >&2
  exit 2
fi

. "$SCRIPT_DIR/native-smoke-cleanup.sh"

TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-native-video.XXXXXX")
FIFO=$SCRATCH/supervisor-control
STATUS=$SCRATCH/supervisor-status
SUPERVISOR_PID=
SUPERVISOR_SEQUENCE=0
CURRENT_MODE=
JOURNEYS_RUN=0

fail_mode() {
  printf 'native_video: fail mode=%s detail=%s\n' "$CURRENT_MODE" "$1" >&2
  exit 1
}

count_journey() {
  JOURNEYS_RUN=$((JOURNEYS_RUN + 1))
}

test_app_is_running() {
  native_smoke_supervisor_app_is_running "$STATUS"
}

cleanup_sleep() {
  /bin/sleep "$1"
}

reap_supervisor() {
  if wait "$1" 2>/dev/null; then
    return 0
  fi
  echo "native video: supervisor exited with status $?" >&2
  return 2
}

request_test_app_termination() {
  case "${1:-}" in
    TERMINATE) ACTION=TERMINATE ;;
    FORCE_TERMINATE) ACTION=FORCE_TERMINATE ;;
    *) echo 'native video: invalid termination request' >&2; return 2 ;;
  esac
  if test_app_is_running; then
    :
  else
    TEST_APP_STATUS=$?
    [ "$TEST_APP_STATUS" -eq 1 ] && return 0
    return 2
  fi
  SUPERVISOR_SEQUENCE=$((SUPERVISOR_SEQUENCE + 1))
  if ! printf '%s %s\n' "$ACTION" "$SUPERVISOR_SEQUENCE" >&3; then
    echo 'native video: could not send a termination request' >&2
    return 2
  fi
  ATTEMPT=0
  while [ "$ATTEMPT" -lt 20 ]; do
    if native_smoke_read_supervisor_state "$STATUS" && \
        [ "$smoke_supervisor_ack" -ge "$SUPERVISOR_SEQUENCE" ]; then
      return 0
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  echo 'native video: supervisor did not acknowledge termination' >&2
  return 2
}

stop_current_app() {
  if [ -z "$SUPERVISOR_PID" ]; then
    return 0
  fi
  if native_smoke_stop_supervised_app \
      "$SUPERVISOR_PID" request_test_app_termination test_app_is_running \
      cleanup_sleep 50 50 reap_supervisor; then
    SUPERVISOR_PID=
    return 0
  fi
  return $?
}

cleanup() {
  STATUS_CODE=$?
  trap - EXIT
  if [ "$STATUS_CODE" -ne 0 ]; then
    if ! stop_current_app; then
      echo "native video: preserving scratch after cleanup uncertainty: $SCRATCH" >&2
      exit "$STATUS_CODE"
    fi
    echo "native video: preserving scratch for diagnosis: $SCRATCH" >&2
  else
    if ! stop_current_app; then
      echo "native video: preserving scratch after cleanup uncertainty: $SCRATCH" >&2
      exit 1
    fi
    /bin/chmod -R u+rwX "$SCRATCH" 2>/dev/null || true
    case "$SCRATCH" in
      "${TEMP_ROOT%/}"/libfuturo-native-video.*)
        /bin/rm -rf "$SCRATCH"
        ;;
      *)
        echo "native video: refusing to remove unexpected scratch path: $SCRATCH" >&2
        exit 1
        ;;
    esac
  fi
  exec 3>&- || true
  exit "$STATUS_CODE"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

/usr/bin/mkfifo "$FIFO"
exec 3<> "$FIFO"

launch_mode() {
  MODE=$1
  CONTENT=$2
  ROOT=$3
  RESULT=$4
  shift 4
  EXTRA_ARGS="$*"
  CURRENT_MODE=$MODE
  SUPERVISOR_PID=
  : > "$STATUS"
  set -- --content "$CONTENT" \
    --test-video "$MODE" \
    --test-video-root "$ROOT" \
    --test-result-file "$RESULT"
  if [ -n "$EXTRA_ARGS" ]; then
    # Remaining mode-specific flags are numeric or scratch paths without spaces.
    # shellcheck disable=SC2086
    set -- "$@" $EXTRA_ARGS
  fi
  "$SUPERVISOR" "$STATUS" "$APP_BUNDLE" -- "$@" <&3 &
  SUPERVISOR_PID=$!
}

wait_for_result() {
  RESULT=$1
  ATTEMPT=0
  while [ ! -f "$RESULT" ] && [ "$ATTEMPT" -lt 300 ]; do
    if [ -f "$STATUS" ] && native_smoke_read_supervisor_state "$STATUS"; then
      case "$smoke_supervisor_state" in
        terminated)
          [ -f "$RESULT" ] || fail_mode 'app terminated before writing its result'
          ;;
        unknown) fail_mode 'supervisor reported an unknown app state' ;;
      esac
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  [ -f "$RESULT" ] || fail_mode 'app produced no result within 30 seconds'
}

wait_for_termination() {
  ATTEMPT=0
  while [ "$ATTEMPT" -lt 300 ]; do
    if native_smoke_read_supervisor_state "$STATUS"; then
      case "$smoke_supervisor_state" in
        terminated) return 0 ;;
        unknown) fail_mode 'supervisor reported an unknown app state' ;;
      esac
    fi
    /bin/sleep 0.1
    ATTEMPT=$((ATTEMPT + 1))
  done
  fail_mode 'exact app termination was not confirmed'
}

reap_mode() {
  if ! reap_supervisor "$SUPERVISOR_PID"; then
    fail_mode 'supervisor did not exit successfully after termination'
  fi
  SUPERVISOR_PID=
}

entry_count() {
  /usr/bin/find "$1" -mindepth 1 -maxdepth 1 | /usr/bin/grep -c . || true
}

mp4_names() {
  /usr/bin/find "$1" -mindepth 1 -maxdepth 1 -type f -name '*.mp4' | LC_ALL=C sort
}

mp4_count() {
  mp4_names "$1" | /usr/bin/grep -c . || true
}

# Leak needles. An empty pattern matches every line, so none may be empty.
ACCOUNT_NAME=$(/usr/bin/id -un)
A78_NAME=$(/usr/bin/basename "$A78_FIXTURE")
DMG_NAME=$(/usr/bin/basename "$DMG_AUDIO_FIXTURE")
for NEEDLE in "$SCRATCH" "${HOME:-}" "$ACCOUNT_NAME" \
    "$A78_NAME" "${A78_NAME%.*}" "$DMG_NAME" "${DMG_NAME%.*}"; do
  if [ -z "$NEEDLE" ]; then
    echo 'native video: refusing to scan with an empty leak needle' >&2
    exit 2
  fi
done
LEAK_CATEGORY=

# file_holds FILE NEEDLE [word]
file_holds() {
  HOLDS_STATUS=0
  if [ "${3:-}" = word ]; then
    LC_ALL=C /usr/bin/grep -a -F -w -q -e "$2" "$1" || HOLDS_STATUS=$?
  else
    LC_ALL=C /usr/bin/grep -a -F -q -e "$2" "$1" || HOLDS_STATUS=$?
  fi
  [ "$HOLDS_STATUS" -le 1 ] || fail_mode "could not scan $(/usr/bin/basename "$1")"
  return "$HOLDS_STATUS"
}

# Published bytes. The account name is left out: a short user name can occur by
# chance in compressed media.
scan_artifact() {
  LEAK_CATEGORY=
  if file_holds "$1" "$SCRATCH"; then
    LEAK_CATEGORY=leak-scratch
  elif file_holds "$1" "$HOME"; then
    LEAK_CATEGORY=leak-home
  elif file_holds "$1" '/Users/'; then
    LEAK_CATEGORY=leak-users-path
  elif file_holds "$1" "$A78_NAME" || file_holds "$1" "${A78_NAME%.*}" ||
      file_holds "$1" "$DMG_NAME" || file_holds "$1" "${DMG_NAME%.*}"; then
    LEAK_CATEGORY=leak-content
  fi
  [ -z "$LEAK_CATEGORY" ]
}

# Result and progress evidence.
scan_evidence() {
  scan_artifact "$1" || return 1
  if file_holds "$1" "$ACCOUNT_NAME" word; then
    LEAK_CATEGORY=leak-account
  fi
  [ -z "$LEAK_CATEGORY" ]
}

assert_artifact_clean() {
  scan_artifact "$1" ||
    fail_mode "$(/usr/bin/basename "$1"): $LEAK_CATEGORY"
}

assert_no_path_leak() {
  for EVIDENCE in "$1" "$1.progress"; do
    scan_evidence "$EVIDENCE" ||
      fail_mode "$(/usr/bin/basename "$EVIDENCE"): $LEAK_CATEGORY"
  done
}

assert_video_name() {
  VN_NAME=$1
  if ! printf '%s\n' "$VN_NAME" | /usr/bin/grep -E -q \
      '^LibFuturo-[A-Za-z0-9._-]+-[0-9]{8}-[0-9]{6}(-[0-9]+)?\.mp4$'; then
    fail_mode "saved basename is not neutral: $VN_NAME"
  fi
}

assert_file_mode() {
  AF_PATH=$1
  AF_EXPECTED=$2
  AF_ACTUAL=$(/usr/bin/stat -f '%Lp' "$AF_PATH")
  [ "$AF_ACTUAL" = "$AF_EXPECTED" ] ||
    fail_mode "mode for $(basename "$AF_PATH") is $AF_ACTUAL, expected $AF_EXPECTED"
}

assert_no_partial() {
  [ -z "$(/usr/bin/find "$1" -name '*.partial')" ] ||
    fail_mode 'journey left a staging file'
}

assert_progress() {
  MARKER=$1
  /usr/bin/grep -Fq "$MARKER" "$RESULT.progress" ||
    fail_mode "missing progress evidence: $MARKER"
}

probe_value() {
  PV_LINE=$1
  PV_KEY=$2
  printf '%s\n' "$PV_LINE" | /usr/bin/sed -n "s/.*[ ]$PV_KEY=\([^ ]*\).*/\1/p"
}

probe_line_reports_no_metadata() {
  LEAK_CATEGORY=
  [ "$(probe_value "$1" metadata)" = none ] || LEAK_CATEGORY=probe-metadata
  [ -z "$LEAK_CATEGORY" ]
}

assert_probe_metadata_none() {
  probe_line_reports_no_metadata "$1" ||
    fail_mode "$(/usr/bin/basename "$PR_FILE"): $LEAK_CATEGORY"
}

# Audio and video must end within one frame of each other.
probe_line_reports_parity() {
  LEAK_CATEGORY=
  PL_PARITY=$(probe_value "$1" parity_ms)
  PL_PARITY=${PL_PARITY#-}
  [ -n "$PL_PARITY" ] && [ "$PL_PARITY" -le 20 ] || LEAK_CATEGORY=probe-parity
  [ -z "$LEAK_CATEGORY" ]
}

assert_probe_parity() {
  probe_line_reports_parity "$1" ||
    fail_mode "$(/usr/bin/basename "$PR_FILE"): audio/video parity $(probe_value "$1" parity_ms)ms exceeds one frame"
}

probe_dmg() {
  PR_FILE=$1
  PR_LINE=$("$PROBE" --probe "$PR_FILE") ||
    fail_mode "probe rejected $PR_FILE"
  case "$PR_LINE" in
    *"result=pass"*) ;;
    *) fail_mode "probe did not pass for $PR_FILE" ;;
  esac
  assert_probe_metadata_none "$PR_LINE"
  assert_probe_parity "$PR_LINE"
  assert_artifact_clean "$PR_FILE"
  [ "$(probe_value "$PR_LINE" video_tracks)" = 1 ] ||
    fail_mode 'probe video track count is not one'
  [ "$(probe_value "$PR_LINE" audio_tracks)" = 1 ] ||
    fail_mode 'probe audio track count is not one'
  PV_FRAMES=$(probe_value "$PR_LINE" frames)
  PV_SAMPLES=$(probe_value "$PR_LINE" samples)
  PV_CHANNELS=$(probe_value "$PR_LINE" channels)
  PV_PEAK_L=$(probe_value "$PR_LINE" peak_l)
  PV_PEAK_R=$(probe_value "$PR_LINE" peak_r)
  [ "$PV_FRAMES" -gt 0 ] || fail_mode 'probe decoded no frames'
  [ "$PV_SAMPLES" -gt 0 ] || fail_mode 'probe decoded no samples'
  [ "$PV_CHANNELS" = 2 ] || fail_mode "DMG audio channels are $PV_CHANNELS, expected 2"
  [ "$PV_PEAK_L" -gt 0 ] || fail_mode 'DMG left channel is silent'
  [ $((PV_PEAK_R * 10)) -lt "$PV_PEAK_L" ] ||
    fail_mode 'DMG right channel is not quieter than the left'
  printf '%s\n' "$PR_LINE" | /usr/bin/grep -Fq 'primaries=ITU_R_709_2' ||
    fail_mode 'probe did not observe BT.709 primaries'
}

probe_a78() {
  PR_FILE=$1
  PR_LINE=$("$PROBE" --probe "$PR_FILE") ||
    fail_mode "probe rejected $PR_FILE"
  case "$PR_LINE" in
    *"result=pass"*) ;;
    *) fail_mode "probe did not pass for $PR_FILE" ;;
  esac
  assert_probe_metadata_none "$PR_LINE"
  assert_probe_parity "$PR_LINE"
  assert_artifact_clean "$PR_FILE"
  PV_FRAMES=$(probe_value "$PR_LINE" frames)
  PV_SAMPLES=$(probe_value "$PR_LINE" samples)
  PV_CHANNELS=$(probe_value "$PR_LINE" channels)
  PV_PEAK_L=$(probe_value "$PR_LINE" peak_l)
  [ "$PV_FRAMES" -gt 0 ] || fail_mode 'probe decoded no A78 frames'
  [ "$PV_SAMPLES" -gt 0 ] || fail_mode 'probe decoded no A78 samples'
  [ "$PV_CHANNELS" = 1 ] || fail_mode "A78 audio channels are $PV_CHANNELS, expected 1"
  [ "$PV_PEAK_L" -gt 0 ] || fail_mode 'A78 audio is silent'
}

finish_mode() {
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-video-recording mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
  assert_no_path_leak "$RESULT"
}

begin_mode() {
  MODE=$1
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
}

run_paused() {
  count_journey
  begin_mode paused
  launch_mode paused "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "paused wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: paused elapsed-before='
  assert_progress 'video-test: paused elapsed-after='
  assert_progress 'frozen=1'
  assert_progress 'video-test: paused saved name='
  assert_progress 'video-test: a11y state=paused label=Video recording paused value='
  assert_progress 'menu=Stop Video Recording announcement=paused priority=medium'
  assert_progress 'video-test: stale-saved-status=cleared'
  assert_progress 'video-test: saving-status reveal-hidden=1 survived=1 restored=1'
  assert_progress 'video-test: transient-with-indicator state=recording'
  assert_progress 'video-test: transient-with-indicator state=paused'
  BEFORE=$(/usr/bin/sed -n 's/.*paused elapsed-before=\([0-9]*\).*/\1/p' "$RESULT.progress")
  AFTER=$(/usr/bin/sed -n 's/.*paused elapsed-after=\([0-9]*\).*/\1/p' "$RESULT.progress")
  [ "$BEFORE" = "$AFTER" ] || fail_mode 'elapsed advanced while paused'
}

run_duration_limit() {
  count_journey
  begin_mode duration-limit
  launch_mode duration-limit "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-duration-seconds 2
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "duration-limit wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: interim=saving'
  assert_progress 'video-test: interim-menu=start-disabled'
  assert_progress '(test duration limit reached)'
  assert_progress 'video-test: final-menu=start-enabled elapsed-frozen=1'
}

run_size_limit() {
  count_journey
  begin_mode size-limit
  launch_mode size-limit "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-size-bytes 300000
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "size-limit wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: interim=saving'
  assert_progress 'video-test: interim-menu=start-disabled'
  assert_progress '(test size limit reached)'
  assert_progress 'video-test: final-menu=start-enabled elapsed-frozen=1'
}

run_failure_mode() {
  MODE=$1
  count_journey
  begin_mode "$MODE"
  if [ "$MODE" = unwritable ]; then
    /bin/chmod 500 "$ROOT"
  fi
  launch_mode "$MODE" "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 0 ] ||
    fail_mode "$MODE published an MP4 despite the failure"
  case "$MODE" in
    unwritable)
      assert_progress 'video-test: unwritable announcement=high'
      assert_progress 'message=Recording unavailable: folder could not be written'
      ;;
    disk-full)
      assert_progress 'video-test: disk-full announcement=high'
      assert_progress 'message=Recording could not be saved: not enough space'
      ;;
    write-failure)
      assert_progress 'video-test: write-failure announcement=high'
      assert_progress 'message=Recording could not be saved'
      ;;
  esac
  assert_progress 'reveal=hidden'
  assert_progress 'partial=none'
  assert_progress 'video-test: a11y state=failure priority=high'
}

run_exclusivity() {
  count_journey
  begin_mode exclusivity
  launch_mode exclusivity "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "exclusivity wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: exclusivity diagnostics-active video-disabled=1'
  assert_progress 'help=Stop diagnostics before recording video'
  assert_progress 'video-test: exclusivity diagnostics-auto-stopped=0'
  assert_progress 'video-test: exclusivity pending-start diagnostics-disabled=1'
  assert_progress 'help=Stop video recording before starting diagnostics'
  assert_progress 'video-test: exclusivity saved name='
}

run_quit() {
  count_journey
  begin_mode quit
  launch_mode quit "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "quit wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: quit-footer=none'
  assert_progress 'video-test: quit-finalized files=1'
}

run_quit_starting() {
  count_journey
  begin_mode quit-starting
  launch_mode quit-starting "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 0 ] ||
    fail_mode 'quit-starting published a file'
  assert_progress 'video-test: quit-starting pending=1'
  assert_progress 'video-test: quit-starting finalized files=0'
}

run_close() {
  count_journey
  begin_mode close
  launch_mode close "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "close wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: close-request'
  assert_progress 'video-test: close-finalized files=1 announcement=none reveal=none'
}

run_finalize_timeout() {
  count_journey
  begin_mode finalize-timeout
  launch_mode finalize-timeout "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 0 ] ||
    fail_mode 'finalize-timeout published an MP4 despite the failure'
  assert_progress \
    'video-test: finalize-timeout announcement=high reveal=hidden partial=none message=Recording could not be saved'
}

run_replacement() {
  count_journey
  begin_mode replacement
  launch_mode replacement "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-replacement-content "$A78_FIXTURE"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "replacement wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: replacement-footer=none'
  assert_progress 'video-test: replacement-second-open=refused'
  assert_progress 'video-test: replacement-menu pending=1 disabled=1'
  assert_progress 'video-test: replacement ready=1 menu=start saved name='
}

run_replacement_starting() {
  count_journey
  begin_mode replacement-starting
  launch_mode replacement-starting "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-replacement-content "$A78_FIXTURE"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 0 ] ||
    fail_mode 'replacement-starting published a file'
  assert_progress 'video-test: replacement-starting pending=1'
  assert_progress 'video-test: replacement-starting complete=1 files=0'
}

run_replacement_failure() {
  count_journey
  begin_mode replacement-failure
  launch_mode replacement-failure "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-replacement-content "$A78_FIXTURE"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 0 ] ||
    fail_mode 'replacement-failure published a file'
  assert_progress 'video-test: replacement-footer=none'
  assert_progress \
    'video-test: replacement-failure presented=high after-opening=1'
  OPEN_LINE=$(/usr/bin/grep -n 'announcement: .*text=Opening content.' \
    "$RESULT.progress" | /usr/bin/tail -n 1 | /usr/bin/cut -d: -f1)
  FAIL_LINE=$(/usr/bin/grep -n 'video-test: replacement-failure presented' \
    "$RESULT.progress" | /usr/bin/cut -d: -f1)
  [ -n "$OPEN_LINE" ] && [ -n "$FAIL_LINE" ] && [ "$OPEN_LINE" -lt "$FAIL_LINE" ] ||
    fail_mode 'replacement failure was presented before the Opening status'
}

run_replacement_superseded() {
  count_journey
  begin_mode replacement-superseded
  launch_mode replacement-superseded "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-replacement-content "$A78_FIXTURE"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 0 ] ||
    fail_mode 'replacement-superseded published a file'
  assert_progress 'video-test: replacement-superseded newer-status=1'
  assert_progress 'video-test: replacement-superseded suppressed=1'
  if /usr/bin/grep -Fq 'replacement-failure presented' "$RESULT.progress"; then
    fail_mode 'superseded replacement still presented the failure'
  fi
}

run_stop_replace() {
  count_journey
  begin_mode stop-replace
  launch_mode stop-replace "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT" \
    --test-video-replacement-content "$A78_FIXTURE"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "stop-replace wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress 'video-test: stop-replace ready=1 saving=cleared files=1'
}

run_playback_end() {
  count_journey
  begin_mode playback-end
  launch_mode playback-end "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "playback-end wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress \
    'video-test: playback-end saved=1 indicator=cleared reveal=shown partial=none'
  assert_progress 'video-test: playback-end reopen=ready'
}

run_pause_failure() {
  count_journey
  begin_mode pause-failure
  launch_mode pause-failure "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  finish_mode
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "pause-failure wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_dmg "$NAME"
  assert_progress \
    'video-test: pause-failure saved=1 indicator=cleared reveal=shown partial=none'
}

run_start_stop() {
  count_journey
  MODE=start-stop
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
  launch_mode "$MODE" "$DMG_AUDIO_FIXTURE" "$ROOT" "$RESULT"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-video-recording mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
  assert_no_path_leak "$RESULT"
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 2 ] ||
    fail_mode "start-stop wrote $(mp4_count "$ROOT") MP4(s), expected 2"
  assert_file_mode "$ROOT" 700
  for NAME in $(mp4_names "$ROOT"); do
    assert_video_name "$(basename "$NAME")"
    assert_file_mode "$NAME" 600
    probe_dmg "$NAME"
  done
  assert_progress 'video-test: indicator=pending'
  assert_progress 'video-test: indicator=recording'
  assert_progress 'menu=stop'
  assert_progress 'video-test: frames-advanced='
  assert_progress 'input-sampled='
  assert_progress 'audio-submitted='
  assert_progress 'video-test: repeated-stop=ignored'
  assert_progress 'saved name='
  assert_progress 'video-test: reveal=recorded'
  assert_progress 'video-test: status-cleared'
  assert_progress 'video-test: cycle=2 saved name='
  assert_progress 'video-test: a11y state=recording label=Video recording value='
  assert_progress \
    'menu=Stop Video Recording announcement=started priority=medium'
  assert_progress 'video-test: a11y state=saved priority=medium'
  INPUT_DELTA=$(/usr/bin/sed -n 's/.*input-sampled=\([0-9]*\) .*/\1/p' "$RESULT.progress" | /usr/bin/head -n 1)
  AUDIO_DELTA=$(/usr/bin/sed -n 's/.*audio-submitted=\([0-9]*\).*/\1/p' "$RESULT.progress" | /usr/bin/head -n 1)
  [ "${INPUT_DELTA:-0}" -gt 0 ] || fail_mode 'input was not sampled while recording'
  [ "${AUDIO_DELTA:-0}" -gt 0 ] || fail_mode 'audio was not submitted while recording'
}

run_a78_cadence() {
  count_journey
  MODE=a78-cadence
  ROOT=$SCRATCH/root-$MODE
  RESULT=$SCRATCH/result-$MODE.txt
  /bin/mkdir -p "$ROOT"
  /bin/chmod 700 "$ROOT"
  launch_mode "$MODE" "$A78_FIXTURE" "$ROOT" "$RESULT"
  wait_for_result "$RESULT"
  EXPECTED="installed_macos_host: native-video-recording mode=$MODE result=pass"
  if ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT"; then
    [ ! -f "$RESULT.progress" ] || /bin/cat "$RESULT.progress" >&2
    fail_mode 'app result marker is missing or unexpected'
  fi
  wait_for_termination
  reap_mode
  assert_no_path_leak "$RESULT"
  assert_no_partial "$ROOT"
  [ "$(mp4_count "$ROOT")" -eq 1 ] ||
    fail_mode "a78-cadence wrote $(mp4_count "$ROOT") MP4(s), expected 1"
  NAME=$(mp4_names "$ROOT")
  assert_video_name "$(basename "$NAME")"
  assert_file_mode "$NAME" 600
  probe_a78 "$NAME"
  assert_progress 'video-test: indicator=pending'
  assert_progress 'video-test: indicator=recording'
  assert_progress 'video-test: cadence saved name='
}

# Each scan must reject a deliberate violation and accept the unmodified copy.
expect_leak() {
  if "$1" "$2"; then
    fail_mode "injected violation was accepted, expected $3"
  fi
  [ "$LEAK_CATEGORY" = "$3" ] ||
    fail_mode "injected violation reported $LEAK_CATEGORY, expected $3"
}

run_leak_controls() {
  CURRENT_MODE=leak-controls
  CONTROLS=$SCRATCH/controls
  /bin/mkdir -p "$CONTROLS"
  PUBLISHED=$(mp4_names "$SCRATCH/root-paused")

  /bin/cp "$PUBLISHED" "$CONTROLS/artifact.mp4"
  assert_artifact_clean "$CONTROLS/artifact.mp4"
  printf '%s' "$HOME" >> "$CONTROLS/artifact.mp4"
  expect_leak scan_artifact "$CONTROLS/artifact.mp4" leak-home

  /bin/cp "$SCRATCH/result-paused.txt" "$CONTROLS/result.txt"
  scan_evidence "$CONTROLS/result.txt" ||
    fail_mode "clean result copy was rejected: $LEAK_CATEGORY"
  printf '%s\n' "$DMG_NAME" >> "$CONTROLS/result.txt"
  expect_leak scan_evidence "$CONTROLS/result.txt" leak-content

  PR_LINE=$("$PROBE" --probe "$PUBLISHED") || fail_mode 'probe rejected the control'
  probe_line_reports_no_metadata "$PR_LINE" ||
    fail_mode "clean probe line was rejected: $LEAK_CATEGORY"
  TAGGED=$(printf '%s\n' "$PR_LINE" |
    /usr/bin/sed 's/ metadata=none/ metadata=com.apple.quicktime.title/')
  [ "$TAGGED" != "$PR_LINE" ] || fail_mode 'probe control was not modified'
  expect_leak probe_line_reports_no_metadata "$TAGGED" probe-metadata
  probe_line_reports_parity "$PR_LINE" ||
    fail_mode "clean probe line was rejected: $LEAK_CATEGORY"
  SKEWED=$(printf '%s\n' "$PR_LINE" |
    /usr/bin/sed 's/ parity_ms=[0-9]* / parity_ms=2000 /')
  [ "$SKEWED" != "$PR_LINE" ] || fail_mode 'parity control was not modified'
  expect_leak probe_line_reports_parity "$SKEWED" probe-parity
  printf 'native_video: leak-controls=pass\n'
}

run_start_stop
run_a78_cadence
run_paused
run_duration_limit
run_size_limit
run_failure_mode unwritable
run_failure_mode disk-full
run_failure_mode write-failure
run_exclusivity
run_quit
run_quit_starting
run_close
run_finalize_timeout
run_replacement
run_replacement_starting
run_replacement_failure
run_replacement_superseded
run_stop_replace
run_playback_end
run_pause_failure
run_leak_controls

[ "$JOURNEYS_RUN" -eq 20 ] ||
  fail_mode "executed $JOURNEYS_RUN journeys, expected 20"
printf 'native_video: journeys=%s expected=20\n' "$JOURNEYS_RUN"
printf 'native_video: result=pass\n'
