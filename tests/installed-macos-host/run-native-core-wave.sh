#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)
if [ "$#" -ne 4 ]; then
  echo 'native core-wave admission: expected app bundle, host tracer, supervisor, and evidence directory' >&2
  exit 2
fi

APP_BUNDLE=$1
HOST_TRACER=$2
SUPERVISOR=$3
EVIDENCE_DIR=$4
case "$EVIDENCE_DIR" in
  /*) ;;
  *) echo 'native core-wave admission: evidence directory must be absolute' >&2; exit 2 ;;
esac
[ "$EVIDENCE_DIR" != / ] || {
  echo 'native core-wave admission: evidence directory cannot be filesystem root' >&2
  exit 2
}
if [ -L "$EVIDENCE_DIR" ]; then
  echo 'native core-wave admission: evidence directory cannot be a symlink' >&2
  exit 2
fi
/bin/mkdir -p "$EVIDENCE_DIR"

for artifact in summary.txt .summary.txt.tmp sms.png gg.png genesis-linear.png genesis-sram.png; do
  artifact_path=$EVIDENCE_DIR/$artifact
  if [ -L "$artifact_path" ]; then
    echo 'native core-wave admission: an evidence artifact path is a symlink' >&2
    exit 2
  fi
  /bin/rm -f "$artifact_path"
done

if [ ! -d "$APP_BUNDLE" ]; then
  echo 'native core-wave admission: app bundle is missing' >&2
  exit 2
fi
if [ ! -x "$HOST_TRACER" ] || [ ! -x "$SUPERVISOR" ]; then
  echo 'native core-wave admission: host tracer or supervisor is missing' >&2
  exit 2
fi

. "$SCRIPT_DIR/native-smoke-cleanup.sh"

TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-core-wave.XXXXXX")
[ -d "$SCRATCH" ] && [ ! -L "$SCRATCH" ] || {
  echo 'native core-wave admission: private scratch creation failed' >&2
  exit 2
}
/bin/chmod 700 "$SCRATCH"
RESULT_FILE=$SCRATCH/result.txt
PROGRESS_FILE=$RESULT_FILE.progress
SUPERVISOR_CONTROL=$SCRATCH/supervisor-control
SUPERVISOR_STATUS=$SCRATCH/supervisor-status
FIXTURE_DIR=$SCRATCH/generated-fixtures
SAVE_ROOT=$SCRATCH/isolated-battery-saves
CAPTURE_ACK_ROOT=$SCRATCH/capture-acknowledgements
SUPERVISOR_PID=
SUPERVISOR_SEQUENCE=0
WATCHDOG_PID=

remove_scratch() {
  scratch_path=$1
  [ -d "$scratch_path" ] && [ ! -L "$scratch_path" ] || return 1
  /bin/rm -rf -- "$scratch_path"
  [ ! -e "$scratch_path" ]
}

preserve_scratch() {
  if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS"; then
    echo "native core-wave admission: retained private diagnostic scratch; app state=$smoke_supervisor_state" >&2
  else
    echo 'native core-wave admission: retained private diagnostic scratch; app state is unknown' >&2
  fi
}

test_app_is_running() {
  native_smoke_supervisor_app_is_running "$SUPERVISOR_STATUS"
}

request_test_app_termination() {
  case "$1" in
    TERMINATE) supervisor_action=TERMINATE ;;
    FORCE_TERMINATE) supervisor_action=FORCE_TERMINATE ;;
    *) echo 'native core-wave admission: invalid supervisor request' >&2; return 2 ;;
  esac
  if test_app_is_running; then
    :
  else
    app_state_status=$?
    [ "$app_state_status" -eq 1 ] && return 0
    return 2
  fi
  SUPERVISOR_SEQUENCE=$((SUPERVISOR_SEQUENCE + 1))
  if ! printf '%s %s\n' "$supervisor_action" "$SUPERVISOR_SEQUENCE" >&3; then
    echo 'native core-wave admission: supervisor control write failed' >&2
    return 2
  fi
  ack_attempt=0
  while [ "$ack_attempt" -lt 20 ]; do
    if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS" && \
        [ "$smoke_supervisor_ack" -ge "$SUPERVISOR_SEQUENCE" ]; then
      case "$smoke_supervisor_state" in
        starting|running|terminated) return 0 ;;
        *) return 2 ;;
      esac
    fi
    /bin/sleep 0.1
    ack_attempt=$((ack_attempt + 1))
  done
  echo 'native core-wave admission: supervisor did not acknowledge termination' >&2
  return 2
}

cleanup_sleep() {
  /bin/sleep "$1"
}

reap_supervisor() {
  if wait "$1" 2>/dev/null; then
    return 0
  fi
  echo 'native core-wave admission: supervisor did not exit cleanly' >&2
  return 2
}

stop_supervised_app() {
  [ -n "$SUPERVISOR_PID" ] || return 0
  if native_smoke_stop_supervised_app \
      "$SUPERVISOR_PID" request_test_app_termination test_app_is_running \
      cleanup_sleep 50 50 reap_supervisor; then
    SUPERVISOR_PID=
    return 0
  else
    stop_status=$?
    return "$stop_status"
  fi
}

cleanup() {
  status=$?
  trap - EXIT
  if [ -n "$WATCHDOG_PID" ]; then
    kill -TERM "$WATCHDOG_PID" 2>/dev/null || true
    wait "$WATCHDOG_PID" 2>/dev/null || true
  fi
  if [ -z "$SUPERVISOR_PID" ]; then
    if [ -d "$SCRATCH" ]; then
      if ! remove_scratch "$SCRATCH"; then
        echo 'native core-wave admission: private scratch cleanup failed' >&2
        [ "$status" -ne 0 ] || status=1
      fi
    fi
  elif stop_supervised_app; then
    if ! remove_scratch "$SCRATCH"; then
      echo 'native core-wave admission: private scratch cleanup failed' >&2
      [ "$status" -ne 0 ] || status=1
    fi
  else
    cleanup_status=$?
    preserve_scratch
    [ "$status" -ne 0 ] || status=$cleanup_status
  fi
  exec 3>&- 2>/dev/null || true
  exit "$status"
}
report_progress() {
  if [ -f "$PROGRESS_FILE" ]; then
    /usr/bin/awk '/^(app-start:|core-wave-admission:)/ && !seen[$0]++' \
      "$PROGRESS_FILE" >&2
  fi
}
journey_deadline() {
  echo 'native core-wave admission: journey exceeded the 110-second harness deadline' >&2
  report_progress
  exit 1
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
trap journey_deadline ALRM

/bin/mkdir -m 700 -p "$FIXTURE_DIR" "$SAVE_ROOT" "$CAPTURE_ACK_ROOT"
INVALID_FIXTURE=$FIXTURE_DIR/invalid-content.sms
SMS_FIXTURE=$FIXTURE_DIR/diagnostic.sms
GG_FIXTURE=$FIXTURE_DIR/diagnostic.gg
GENESIS_FIXTURE=$FIXTURE_DIR/diagnostic.md
/usr/bin/printf 'not a Sega Master System image\n' > "$INVALID_FIXTURE"
"$HOST_TRACER" --emit-core-wave-fixture sms "$SMS_FIXTURE" >/dev/null
"$HOST_TRACER" --emit-core-wave-fixture gg "$GG_FIXTURE" >/dev/null
"$HOST_TRACER" --emit-core-wave-fixture genesis "$GENESIS_FIXTURE" >/dev/null
for fixture in "$INVALID_FIXTURE" "$SMS_FIXTURE" "$GG_FIXTURE" \
    "$GENESIS_FIXTURE"; do
  [ -s "$fixture" ] || {
    echo 'native core-wave admission: generated fixture is empty' >&2
    exit 1
  }
done

if ! /bin/sh "$SCRIPT_DIR/native-app-bundle-preflight.sh" \
    "$APP_BUNDLE" "$SCRATCH/bundle-preflight.txt"; then
  echo 'native core-wave admission: app bundle failed its no-launch preflight' >&2
  /usr/bin/sed -n 's/^reason=/bundle-preflight-reason=/p' \
    "$SCRATCH/bundle-preflight.txt" >&2
  exit 1
fi
/bin/sh "$SCRIPT_DIR/test-native-smoke-cleanup.sh" --protocol-only

/usr/bin/mkfifo "$SUPERVISOR_CONTROL"
exec 3<> "$SUPERVISOR_CONTROL"
# Bound elapsed time independently of capture and supervisor polling work,
# so the exit trap stops the exact app before CTest's outer timeout.
/usr/bin/perl -e 'sleep 110; kill "ALRM", $ARGV[0] if getppid() == $ARGV[0]' \
  "$$" 3>&- &
WATCHDOG_PID=$!
"$SUPERVISOR" "$SUPERVISOR_STATUS" "$APP_BUNDLE" -- \
  --test-core-wave-admission "$INVALID_FIXTURE" "$SMS_FIXTURE" \
  "$GG_FIXTURE" "$GENESIS_FIXTURE" "$SAVE_ROOT" "$CAPTURE_ACK_ROOT" \
  --test-result-file "$RESULT_FILE" <&3 &
SUPERVISOR_PID=$!

capture_requested_window() {
  capture_label=$1
  case "$capture_label" in
    sms|gg|genesis-linear|genesis-sram) ;;
    *) echo 'native core-wave admission: invalid capture request' >&2; return 1 ;;
  esac
  capture_ack=$CAPTURE_ACK_ROOT/$capture_label.captured
  [ ! -e "$capture_ack" ] || return 0
  /usr/bin/grep -Fq "core-wave-capture-request: label=$capture_label source=app-rgba" \
      "$PROGRESS_FILE" 2>/dev/null || return 0
  capture_source=$CAPTURE_ACK_ROOT/$capture_label.png
  [ -s "$capture_source" ] || {
    echo 'native core-wave admission: app requested a capture before publishing it' >&2
    return 1
  }
  capture_output=$EVIDENCE_DIR/$capture_label.png
  image_dimensions=$(/usr/bin/sips -g pixelWidth -g pixelHeight \
      "$capture_source" 2>/dev/null) || {
    echo 'native core-wave admission: app capture could not be inspected' >&2
    return 1
  }
  image_width=$(printf '%s\n' "$image_dimensions" | \
      /usr/bin/awk '/pixelWidth:/ {print $2; exit}')
  image_height=$(printf '%s\n' "$image_dimensions" | \
      /usr/bin/awk '/pixelHeight:/ {print $2; exit}')
  case "$image_width" in
    ''|*[!0-9]*|0) echo 'native core-wave admission: app capture width is invalid' >&2; return 1 ;;
  esac
  case "$image_height" in
    ''|*[!0-9]*|0) echo 'native core-wave admission: app capture height is invalid' >&2; return 1 ;;
  esac
  /bin/cp "$capture_source" "$capture_output"
  if ! /usr/bin/cmp -s "$capture_source" "$capture_output"; then
    echo 'native core-wave admission: copied capture did not match app output' >&2
    return 1
  fi
  /usr/bin/printf 'captured\n' > "$capture_ack"
}

while [ ! -f "$RESULT_FILE" ]; do
  for capture_label in sms gg genesis-linear genesis-sram; do
    capture_requested_window "$capture_label"
  done
  if [ -f "$SUPERVISOR_STATUS" ]; then
    if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS"; then
      case "$smoke_supervisor_state" in
        terminated)
          echo 'native core-wave admission: app terminated without its result marker' >&2
          report_progress
          exit 1
          ;;
        unknown)
          echo 'native core-wave admission: exact app state became unknown' >&2
          exit 1
          ;;
      esac
    else
      echo 'native core-wave admission: supervisor status is malformed' >&2
      exit 1
    fi
  fi
  /bin/sleep 0.1
done

EXPECTED_RESULT='installed_macos_host: native_core_wave_admission=picker,cancel,retry,sms,gg,genesis-linear,genesis-sram,keyboard,focus,pause,reset,audio,geometry,cleanup result=pass'
if [ "$(/usr/bin/grep -Fxc "$EXPECTED_RESULT" "$RESULT_FILE" || true)" -ne 1 ]; then
  echo 'native core-wave admission: app result marker is missing or duplicated' >&2
  exit 1
fi
for marker in \
    'core-wave-admission: journey=complete result=pass' \
    'core-wave-admission: initial-cancel=idle,focus,open-enabled' \
    'core-wave-admission: invalid-alert=exact,safe,retryable' \
    'core-wave-admission: invalid-alert=dismissed,retry-enabled result=pass' \
    'core-wave-admission: replacement-cancel=session,frame,focus=preserved' \
    'core-wave-admission: focus=real-key-window-loss,input-cleared,responder-restored result=pass' \
    'core-wave-admission: app-pause=stopped-advances,resume=continued result=pass' \
    'core-wave-admission: sms-reset=one-sampled-guest-pulse result=pass' \
    'core-wave-admission: close-oracle=picker,presentations,input,focus,pause,reset,lifecycle pass'; do
  if ! /usr/bin/grep -Fqx "$marker" "$PROGRESS_FILE"; then
    echo 'native core-wave admission: an AppKit journey checkpoint is missing' >&2
    exit 1
  fi
done
for label in sms gg genesis-linear genesis-sram; do
  [ -s "$EVIDENCE_DIR/$label.png" ] || {
    echo 'native core-wave admission: one generated-fixture capture is missing' >&2
    exit 1
  }
  if ! /usr/bin/grep -Fq "core-wave-capture-request: label=$label source=app-rgba" \
      "$PROGRESS_FILE" ||
      [ ! -f "$CAPTURE_ACK_ROOT/$label.captured" ]; then
    echo 'native core-wave admission: a capture request was not acknowledged' >&2
    exit 1
  fi
done
if [ "$(/usr/bin/grep -Fxc \
      'core-wave-admission: input=sampled,key-up=sampled result=pass' \
      "$PROGRESS_FILE" || true)" -ne 4 ]; then
  echo 'native core-wave admission: profile-specific input samples are incomplete' >&2
  exit 1
fi
if [ "$(/usr/bin/grep -Fxc \
      'core-wave-admission: hard-reset=profile,configuration,content,presentation-preserved result=pass' \
      "$PROGRESS_FILE" || true)" -ne 3 ]; then
  echo 'native core-wave admission: reset route preservation checks are incomplete' >&2
  exit 1
fi
if /usr/bin/grep -Fq "$SCRATCH" "$RESULT_FILE" "$PROGRESS_FILE"; then
  echo 'native core-wave admission: private scratch path leaked into app evidence' >&2
  exit 1
fi

if native_smoke_wait_for_app_termination test_app_is_running cleanup_sleep 200; then
  APP_TERMINATION_CONFIRMED=1
else
  termination_status=$?
  case "$termination_status" in
    1) echo 'native core-wave admission: app wrote success but did not terminate' >&2 ;;
    *) echo 'native core-wave admission: exact app termination could not be confirmed' >&2 ;;
  esac
  exit 1
fi

umask 077
summary_temp=$EVIDENCE_DIR/.summary.txt.tmp
cat > "$summary_temp" <<'EOF'
format=libfuturo-native-core-wave-evidence-v1
journey=pass
picker=7 requests,5 selections,2 cancellations,1 retryable-invalid
presentation=sms:256x192,gg:160x144,genesis-linear:320x224,genesis-sram:320x224
audio=played-for-all-four
input=profile-specific-sampled-and-released
focus=real-window-loss-cleared-input-and-restored-responder
pause=stopped-advances-and-resumed
reset=sms-single-pulse,gg-reopen,genesis-linear-reopen,genesis-sram-reopen
genesis=explicit-sram-choice-and-active-route-verified
footer=audio-only-without-atari-labels
lifecycle=all-sessions-released-and-destroyed
cleanup=exact-app-termination-confirmed
result=pass
EOF
/bin/mv "$summary_temp" "$EVIDENCE_DIR/summary.txt"

if stop_supervised_app; then
  :
else
  echo 'native core-wave admission: supervisor cleanup failed after exact app termination' >&2
  exit 1
fi
if ! remove_scratch "$SCRATCH"; then
  echo 'native core-wave admission: private scratch cleanup failed' >&2
  exit 1
fi

# Publish only the capture provenance and success facts already verified above.
# The relocated SDK checks CTest output after the private progress file is gone.
for label in sms gg genesis-linear genesis-sram; do
  printf 'core-wave-capture-request: label=%s source=app-rgba\n' "$label"
done
printf '%s\n' 'core-wave-admission: journey=complete result=pass'
echo 'native_core_wave_admission: screenshots=4 fixtures=generated scratch=removed termination=confirmed result=pass'
