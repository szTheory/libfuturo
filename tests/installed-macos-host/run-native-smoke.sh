#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH='' cd "$(dirname "$0")" && pwd -P)
if [ "${1:-}" = "--test-failed-nes-fixture-cleanup" ]; then
  exec /bin/sh "$SCRIPT_DIR/test-native-smoke-cleanup.sh"
fi

if [ "$#" -lt 3 ] || [ "$#" -gt 6 ]; then
  echo "native host smoke: expected app bundle, fixture path, supervisor path, and optional mode inputs" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
SUPERVISOR=$3
PROFILE=${4:-ntsc}
case "$PROFILE" in
  ntsc|pal)
    [ "$#" -le 4 ] || { echo "native host smoke: legacy mode accepts at most four arguments" >&2; exit 2; }
    ;;
  profile-player)
    [ "$#" -eq 6 ] || { echo "native host smoke: profile-player requires DMG and CGB-only fixture paths" >&2; exit 2; }
    DMG_FIXTURE=$5
    CGB_ONLY_FIXTURE=$6
    ;;
  nes-playback|nes-interaction)
    [ "$#" -eq 4 ] || { echo "native host smoke: $PROFILE requires the build-only Nesturbator fixture emitter" >&2; exit 2; }
    NES_FIXTURE_EMITTER=$CONTENT_PATH
    [ -x "$NES_FIXTURE_EMITTER" ] || { echo 'native host smoke: Nesturbator fixture emitter is missing or not executable' >&2; exit 2; }
    if [ "$PROFILE" = nes-playback ] && [ -n "${LIBFUTURO_REPLAY_CONTEXT:-}" ]; then
      REPLAY_CONTEXT_SOURCE=$LIBFUTURO_REPLAY_CONTEXT
    elif [ -n "${LIBFUTURO_REPLAY_CONTEXT:-}" ]; then
      echo 'native host smoke: replay context is valid only for nes-playback' >&2
      exit 2
    fi
    ;;
  full-screen-a78|full-screen-dmg|full-screen-nes)
    [ "$#" -eq 4 ] || { echo "native host smoke: full-screen mode accepts exactly four arguments" >&2; exit 2; }
    if [ "$PROFILE" = full-screen-nes ]; then
      NES_FIXTURE_EMITTER=$CONTENT_PATH
      [ -x "$NES_FIXTURE_EMITTER" ] || { echo 'native host smoke: Nesturbator fixture emitter is missing or not executable' >&2; exit 2; }
    fi
    ;;
  *) echo "native host smoke: unsupported mode: $PROFILE" >&2; exit 2 ;;
esac
. "$SCRIPT_DIR/native-smoke-cleanup.sh"
if [ ! -d "$APP_BUNDLE" ]; then
  echo "native host smoke: app bundle is missing: $APP_BUNDLE" >&2
  exit 2
fi
if [ ! -x "$SUPERVISOR" ]; then
  echo "native host smoke: supervisor is missing or not executable: $SUPERVISOR" >&2
  exit 2
fi
TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-smoke.XXXXXX")
RESULT_FILE=$SCRATCH/result.txt
PROGRESS_FILE=$RESULT_FILE.progress
SUPERVISOR_CONTROL=$SCRATCH/supervisor-control
SUPERVISOR_STATUS=$SCRATCH/supervisor-status
NES_FIXTURE_DIR=$(native_smoke_nes_fixture_dir "$SCRATCH")
SUPERVISOR_PID=
SUPERVISOR_SEQUENCE=0
REPLAY_EVIDENCE_OUTPUT=
REPLAY_CONTEXT=
REPLAY_SUPERVISOR_STATUS=
test_app_is_running() {
  native_smoke_supervisor_app_is_running "$SUPERVISOR_STATUS"
}
request_test_app_termination() {
  case "$1" in
    TERMINATE) SUPERVISOR_ACTION=TERMINATE ;;
    FORCE_TERMINATE) SUPERVISOR_ACTION=FORCE_TERMINATE ;;
    *) echo 'native host smoke: invalid supervisor termination request' >&2; return 2 ;;
  esac
  if test_app_is_running; then
    :
  else
    TEST_APP_STATUS=$?
    [ "$TEST_APP_STATUS" -eq 1 ] && return 0
    return 2
  fi

  SUPERVISOR_SEQUENCE=$((SUPERVISOR_SEQUENCE + 1))
  if ! printf '%s %s\n' "$SUPERVISOR_ACTION" "$SUPERVISOR_SEQUENCE" >&3; then
    echo 'native host smoke: could not send a termination request to the supervisor' >&2
    return 2
  fi

  SIGNAL_ATTEMPT=0
  while [ "$SIGNAL_ATTEMPT" -lt 20 ]; do
    if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS" && \
        [ "$smoke_supervisor_ack" -ge "$SUPERVISOR_SEQUENCE" ]; then
      case "$smoke_supervisor_state" in
        starting|running|terminated) ;;
        *) return 2 ;;
      esac
      return 0
    fi
    /bin/sleep 0.1
    SIGNAL_ATTEMPT=$((SIGNAL_ATTEMPT + 1))
  done
  echo 'native host smoke: supervisor did not acknowledge its termination request' >&2
  return 2
}
cleanup_sleep() {
  /bin/sleep "$1"
}
preserve_smoke_scratch() {
  if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS"; then
    case "$smoke_supervisor_state" in
      starting|running)
        echo "native host smoke: preserving diagnostic scratch $1; app state=$smoke_supervisor_state" >&2
        ;;
      terminated)
        echo "native host smoke: preserving diagnostic scratch $1; exact app termination was reported" >&2
        ;;
      unknown)
        echo "native host smoke: preserving diagnostic scratch $1; app state is unknown" >&2
        ;;
    esac
  else
    echo "native host smoke: preserving diagnostic scratch $1; supervisor state could not be read" >&2
  fi
}
remove_smoke_scratch() {
  exec 3>&-
  /bin/rm -rf "$1"
}
reap_supervisor() {
  if wait "$1" 2>/dev/null; then
    REPLAY_SUPERVISOR_STATUS=0
    return 0
  else
    REAP_STATUS=$?
    echo "native host smoke: supervisor exited with status $REAP_STATUS after app termination" >&2
    return 2
  fi
}
stop_supervised_app() {
  if [ -z "$SUPERVISOR_PID" ]; then
    return 0
  fi

  if native_smoke_stop_supervised_app \
      "$SUPERVISOR_PID" request_test_app_termination test_app_is_running \
      cleanup_sleep 50 50 reap_supervisor; then
    SUPERVISOR_PID=
    return 0
  else
    return $?
  fi
}
cleanup() {
  STATUS=$?
  trap - EXIT
  if [ "$STATUS" -ne 0 ]; then
    if native_smoke_cleanup_failed_run \
        stop_supervised_app preserve_smoke_scratch "$SCRATCH"; then
      :
    else
      CLEANUP_STATUS=$?
      if [ "$CLEANUP_STATUS" -eq 2 ]; then
        echo 'native host smoke: cleanup ended with unknown process state' >&2
      fi
    fi
  else
    if native_smoke_cleanup_successful_run \
        stop_supervised_app preserve_smoke_scratch remove_smoke_scratch "$SCRATCH"; then
      :
    else
      CLEANUP_STATUS=$?
      exit "$CLEANUP_STATUS"
    fi
  fi
  exit "$STATUS"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Keep a harness marker so early app exits are distinguishable from a
# supervisor-only launch failure in hosted runner logs.
printf 'native-smoke: app-launch-requested\n' > "$PROGRESS_FILE"

if ! /bin/sh "$SCRIPT_DIR/native-app-bundle-preflight.sh" \
    "$APP_BUNDLE" "$SCRATCH/bundle-preflight.txt"; then
  echo 'native host smoke: app bundle failed its no-launch preflight' >&2
  /bin/cat "$SCRATCH/bundle-preflight.txt" >&2
  exit 1
fi

/bin/sh "$SCRIPT_DIR/test-native-smoke-cleanup.sh" --protocol-only

if [ "$PROFILE" = nes-playback ] || [ "$PROFILE" = nes-interaction ] ||
   [ "$PROFILE" = full-screen-nes ]; then
  /bin/mkdir -p "$NES_FIXTURE_DIR"
  if [ "$PROFILE" = full-screen-nes ]; then
    NES_VALID_FIXTURE=$NES_FIXTURE_DIR/generated-nesturbator-fixture-with-long-basename-for-full-screen-layout-check.nes
  else
    NES_VALID_FIXTURE=$NES_FIXTURE_DIR/nesturbator-generated-nrom-picker-fixture.nes
  fi
  NES_MALFORMED_FIXTURE=$NES_FIXTURE_DIR/malformed.nes
  NES_UNSUPPORTED_FIXTURE=$NES_FIXTURE_DIR/unsupported-mapper.nes
  NES_OVERSIZED_FIXTURE=$NES_FIXTURE_DIR/oversized.nes
  NES_PROFILE_MISMATCH_FIXTURE=$NES_FIXTURE_DIR/profile-mismatch.nes
  "$NES_FIXTURE_EMITTER" --emit-nrom-file "$NES_VALID_FIXTURE" >/dev/null
  if [ -n "${REPLAY_CONTEXT_SOURCE:-}" ]; then
    REPLAY_CONTEXT=$SCRATCH/replay-context.json
    /usr/bin/python3 - "$SCRIPT_DIR/replay_evidence.py" \
      "$REPLAY_CONTEXT_SOURCE" "$REPLAY_CONTEXT" <<'PY'
import importlib.util, os, pathlib, sys
helper, source, destination = sys.argv[1:]
spec = importlib.util.spec_from_file_location("replay_evidence", helper)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
info = os.stat(source, follow_symlinks=False)
if info.st_uid != os.getuid() or info.st_mode & 0o077:
    raise SystemExit("replay context is not private")
module.read_replay_context(source)
data = pathlib.Path(source).read_bytes()
fd = os.open(destination, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
with os.fdopen(fd, "wb") as output:
    output.write(data)
    output.flush()
    os.fsync(output.fileno())
module.read_replay_context(destination)
PY
  fi
  /usr/bin/printf 'not an NES image\n' > "$NES_MALFORMED_FIXTURE"
  /usr/bin/python3 -c 'import pathlib, sys; p=pathlib.Path(sys.argv[1]); data=bytearray(16 + 16384 + 8192); data[:4]=b"NES\x1a"; data[4]=1; data[6]=0x10; p.write_bytes(data); q=pathlib.Path(sys.argv[2]); q.write_bytes(b"NES\x1a" + bytes(12)); q.open("r+b").truncate(67108865)' "$NES_UNSUPPORTED_FIXTURE" "$NES_OVERSIZED_FIXTURE"
  /bin/cp "$NES_VALID_FIXTURE" "$NES_PROFILE_MISMATCH_FIXTURE"
fi

/usr/bin/mkfifo "$SUPERVISOR_CONTROL"
exec 3<> "$SUPERVISOR_CONTROL"
launch_app() {
  "$SUPERVISOR" "$SUPERVISOR_STATUS" "$APP_BUNDLE" -- "$@" <&3 &
  SUPERVISOR_PID=$!
}
case "$PROFILE" in
  profile-player)
    launch_app --test-profile-player "$DMG_FIXTURE" "$CGB_ONLY_FIXTURE" \
      "$CONTENT_PATH" --test-close-after-presentations 2 \
      --test-result-file "$RESULT_FILE"
    EXPECTED='installed_macos_host: profile-player=picker,cgb-retry,dmg,a78,dmg replacement-cancel=preserved controls=pass result=pass'
    PRODUCTION_VIEW_EXPECTED=
    ;;
  nes-playback)
    if [ -n "$REPLAY_CONTEXT" ]; then
      APP_EXECUTABLE_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
        "$APP_BUNDLE/Contents/Info.plist")
      APP_BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
        "$APP_BUNDLE/Contents/Info.plist")
      APP_EXECUTABLE=$APP_BUNDLE/Contents/MacOS/$APP_EXECUTABLE_NAME
      [ -x "$APP_EXECUTABLE" ] || { echo 'native host smoke: replay executable is missing' >&2; exit 1; }
      APP_EXECUTABLE_SHA256_BEFORE=$(/usr/bin/shasum -a 256 "$APP_EXECUTABLE" | /usr/bin/awk '{print $1}')
      launch_app --test-nes-playback "$NES_VALID_FIXTURE" \
        --test-nes-replay "$REPLAY_CONTEXT" \
        --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
      EXPECTED='installed_macos_host: nes-replay=checkpoints,shutdown result=pass'
      PRODUCTION_VIEW_EXPECTED='installed_macos_host: production-view=LFHostView profile=nesturbator-ntsc-v1 geometry=256:240 rgb24=public-api-oracle pcm=mono-s16-48000 audio=scheduled replay=pass controls=help,focus result=pass'
    else
      launch_app --test-nes-playback "$NES_VALID_FIXTURE" \
        --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
      EXPECTED='installed_macos_host: nes-playback=picker,experimental,oracle,pcm,neutral result=pass'
      PRODUCTION_VIEW_EXPECTED='installed_macos_host: production-view=LFHostView profile=nesturbator-ntsc-v1 geometry=256:240 rgb24=public-api-oracle pcm=mono-s16-48000 audio=scheduled neutral=ba3100 controls=help,focus result=pass'
    fi
    ;;
  nes-interaction)
    launch_app --test-nes-interaction "$NES_VALID_FIXTURE" \
      "$NES_MALFORMED_FIXTURE" "$NES_UNSUPPORTED_FIXTURE" \
      "$NES_OVERSIZED_FIXTURE" "$NES_PROFILE_MISMATCH_FIXTURE" \
      --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
    EXPECTED='installed_macos_host: nes-interaction=native-cancel,input-release,errors=4,retry,live-audio result=pass'
    PRODUCTION_VIEW_EXPECTED='installed_macos_host: production-view=LFHostView profile=nesturbator-ntsc-v1 geometry=256:240 rgb24=public-api-oracle pcm=mono-s16-48000 audio=scheduled neutral=ba3100 controls=help,focus result=pass'
    ;;
  full-screen-a78|full-screen-dmg)
    launch_app --content "$CONTENT_PATH" --test-player-full-screen \
      --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
    EXPECTED='installed_macos_host: full-screen=entered,exited session=preserved guest-advanced=pass result=pass'
    PRODUCTION_VIEW_EXPECTED=
    ;;
  full-screen-nes)
    launch_app --content "$NES_VALID_FIXTURE" --test-player-full-screen \
      --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
    EXPECTED='installed_macos_host: full-screen=entered,exited session=preserved guest-advanced=pass result=pass'
    PRODUCTION_VIEW_EXPECTED=
    ;;
  *)
    launch_app --content "$CONTENT_PATH" --test-production-view \
      --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
    ;;
esac

if [ "$PROFILE" = profile-player ] ||
   [ "$PROFILE" = nes-playback ] ||
   [ "$PROFILE" = nes-interaction ] ||
   [ "$PROFILE" = full-screen-a78 ] ||
   [ "$PROFILE" = full-screen-dmg ] ||
   [ "$PROFILE" = full-screen-nes ]; then
  :
elif [ "$PROFILE" = pal ]; then
  EXPECTED='installed_macos_host: profile=muhtari-pal-v1 native-window=pass presentation=320x292 close=pass result=pass'
  PRODUCTION_VIEW_EXPECTED='installed_macos_host: production-view=LFHostView profile=muhtari-pal-v1 geometry=320:292 input-mask=0xF1F1 sampled=0x0000 rows=0,146,291 palette=approximate controls=directions,button1 reset=absent help=present checks=rgb,geometry result=pass'
else
  EXPECTED='installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass presentation=pass close=pass result=pass'
  PRODUCTION_VIEW_EXPECTED='installed_macos_host: production-view=LFHostView input=port0-fire startup-rgb=pass geometry=320:242,fit,letterbox capture=backing-rgba controls=rgb,geometry result=pass'
fi
ATTEMPT=0
while [ ! -f "$RESULT_FILE" ] && [ "$ATTEMPT" -lt 200 ]; do
  if [ -f "$SUPERVISOR_STATUS" ]; then
    if native_smoke_read_supervisor_state "$SUPERVISOR_STATUS"; then
      case "$smoke_supervisor_state" in
        terminated)
          echo 'native host smoke: app terminated without producing a success result' >&2
          [ ! -f "$PROGRESS_FILE" ] || /bin/cat "$PROGRESS_FILE" >&2
          exit 1
          ;;
        unknown)
          echo 'native host smoke: LaunchServices app state became unknown' >&2
          /bin/cat "$SUPERVISOR_STATUS" >&2
          [ ! -f "$PROGRESS_FILE" ] || /bin/cat "$PROGRESS_FILE" >&2
          exit 1
          ;;
      esac
    else
      echo 'native host smoke: supervisor status is missing or malformed' >&2
      exit 1
    fi
  fi
  /bin/sleep 0.1
  ATTEMPT=$((ATTEMPT + 1))
done
if [ ! -f "$RESULT_FILE" ]; then
  echo 'native host smoke: app produced no result within 20 seconds' >&2
  if [ -f "$PROGRESS_FILE" ]; then
    /bin/cat "$PROGRESS_FILE" >&2
  fi
  exit 1
fi
if [ "$PROFILE" = nes-playback ] || [ "$PROFILE" = nes-interaction ] ||
   [ "$PROFILE" = full-screen-nes ]; then
  if /usr/bin/grep -Fq "$native_smoke_nes_path_marker" \
      "$RESULT_FILE" "$PROGRESS_FILE"; then
    echo 'native host smoke: private-path sentinel leaked into app evidence' >&2
    exit 1
  fi
fi
if [ -n "$PRODUCTION_VIEW_EXPECTED" ]; then
  if ! native_smoke_validate_app_result "$RESULT_FILE" "$EXPECTED" \
      "$PRODUCTION_VIEW_EXPECTED"; then
    exit 1
  fi
elif ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT_FILE"; then
  echo 'native host smoke: app produced an unexpected result' >&2
  /bin/cat "$RESULT_FILE" >&2
  [ ! -f "$PROGRESS_FILE" ] || /bin/cat "$PROGRESS_FILE" >&2
  exit 1
fi
case "$PROFILE" in
  profile-player)
    /usr/bin/grep -Fq 'profile-player: cgb-only=refused retryable-alert=exact' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'profile-replacement-cancel: result=pass' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'profile-player: final-dmg-ready controls=pass view=pass' "$PROGRESS_FILE" || exit 1
    ;;
  full-screen-a78|full-screen-dmg)
    /usr/bin/grep -Fq 'full-screen: entry-preserved-session guest-advanced=pass' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'full-screen: exit-preserved-session guest-advanced=pass result=pass' "$PROGRESS_FILE" || exit 1
    ;;
  full-screen-nes)
    /usr/bin/grep -Fq 'full-screen: nes-help=visible,accessible long-basename=complete' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'full-screen: entry-preserved-session guest-advanced=pass' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'full-screen: exit-preserved-session guest-advanced=pass result=pass' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -E -q 'full-screen-geometry: .*ratio=1\.066[0-9]' "$PROGRESS_FILE" || exit 1
    ;;
  nes-playback)
    if [ -n "$REPLAY_CONTEXT" ]; then
      REPLAY_CHECKPOINT_COUNT=$(/usr/bin/python3 - "$SCRIPT_DIR/replay_evidence.py" \
        "$REPLAY_CONTEXT" <<'PY'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("replay_evidence", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
context = module.read_replay_context(sys.argv[2])
print(len(context["scenario"]["steps"]))
PY
      )
      /usr/bin/grep -Fq "nes-replay: checkpoints=$REPLAY_CHECKPOINT_COUNT ordered-events=pass" "$PROGRESS_FILE" || exit 1
      /usr/bin/grep -Fq 'nes-replay: profile=nesturbator-ntsc-v1 core=nesturbator-939bfbed1c72586fa101959794b60039f31754e8' "$PROGRESS_FILE" || exit 1
    else
      /usr/bin/grep -Fq 'production-view: nes-public-api-oracle=matched first-pcm=mono-s16-48000 neutral=ba3100' "$PROGRESS_FILE" || exit 1
      /usr/bin/grep -Fq 'nes-playback: app-frame-neutral=ba3100 observed' "$PROGRESS_FILE" || exit 1
    fi
    ;;
  nes-interaction)
    /usr/bin/grep -Fq 'nes-interaction: initial-idle-cancel=pass' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: fixture-selection-sheet-after-turn attached=0 visible=0 result=detached' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: fixture-selection-sheet=detached-before-replacement' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: native-panel-cancel=appkit-callback' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: replacement-cancel=native-callback,session,picture,audio,focus=preserved' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: replacement-input=nes-a-held' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: replacement-input=released-at-boundary' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: dismissed=blank,open-enabled,focus-restored' "$PROGRESS_FILE" || exit 1
    /usr/bin/grep -Fq 'nes-interaction: retry=ready errors=typed,retryable audio=scheduled result=pass' "$PROGRESS_FILE" || exit 1
    NES_ALERT_COUNT=$(/usr/bin/grep -Fc 'nes-interaction: error-alert=exact,safe,retryable index=' "$PROGRESS_FILE" || true)
    [ "$NES_ALERT_COUNT" -eq 4 ] || exit 1
    for index in 0 1 2 3; do
      /usr/bin/grep -Fqx "nes-interaction: error-alert=exact,safe,retryable index=$index" "$PROGRESS_FILE" || exit 1
    done
    ;;
esac
# The exact instance can still be stopping after its result is written. Keep
# this wait bounded, with enough grace for the ordered audio teardown to finish.
if native_smoke_wait_for_app_termination test_app_is_running cleanup_sleep 200; then
  APP_TERMINATION_CONFIRMED=1
else
  APP_TERMINATION_STATUS=$?
  case "$APP_TERMINATION_STATUS" in
    1) echo 'native host smoke: app wrote success but did not terminate' >&2 ;;
    *) echo 'native host smoke: exact app termination could not be confirmed' >&2 ;;
  esac
  exit 1
fi

if [ "$PROFILE" = nes-playback ] && [ -n "$REPLAY_CONTEXT" ]; then
  APP_EXECUTABLE_SHA256_AFTER=$(/usr/bin/shasum -a 256 "$APP_EXECUTABLE" | /usr/bin/awk '{print $1}')
  [ "$APP_EXECUTABLE_SHA256_BEFORE" = "$APP_EXECUTABLE_SHA256_AFTER" ] || {
    echo 'native host smoke: replay executable changed during the run' >&2
    exit 1
  }
  if ! REPLAY_EVIDENCE_OUTPUT=$(/usr/bin/python3 - "$SCRIPT_DIR/replay_evidence.py" "$REPLAY_CONTEXT" \
      "$RESULT_FILE" "$APP_BUNDLE_ID" "$APP_EXECUTABLE_SHA256_BEFORE" \
      "$APP_EXECUTABLE_SHA256_AFTER" "$APP_TERMINATION_CONFIRMED" <<'PY'
import importlib.util, json, pathlib, sys
helper, context_path, result_path = sys.argv[1:4]
bundle_id, executable_before, executable_after = sys.argv[4:7]
terminated = sys.argv[7]
spec = importlib.util.spec_from_file_location("replay_evidence", helper)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
context = module.read_replay_context(context_path)
lines = [line.split("nes-replay-result: ", 1)[1]
         for line in pathlib.Path(result_path).read_text().splitlines()
         if line.startswith("nes-replay-result: ")]
if len(lines) != 1:
    raise SystemExit("app replay record missing or duplicated")
payload = json.loads(lines[0])
if set(payload) != {"schema_version", "scenario_sha256", "run_id", "observations"}:
    raise SystemExit("app replay record fields invalid")
if (payload["schema_version"] != 1 or
    payload["scenario_sha256"] != context["scenario_sha256"] or
    payload["run_id"] != context["run_id"]):
    raise SystemExit("app replay identity mismatch")
observations = payload["observations"]
boundary = {
    "run_id": payload["run_id"], "proof": "nes-replay", "status": "pass",
    "observations": observations,
    "artifact": {"bundle_id": bundle_id,
                 "executable_sha256_before": executable_before,
                 "executable_sha256_after": executable_after},
    "clean_exit": {"app_result": "pass", "supervisor_status": 0,
                   "termination": "confirmed" if terminated == "1" else "unknown"},
}
if not module._boundary_valid(boundary, "app", context["scenario"], {
    "profile_id": module.PROFILE_ID,
    "core_build_id": "nesturbator-939bfbed1c72586fa101959794b60039f31754e8",
}):
    raise SystemExit("app replay observations do not match the scenario")
print(json.dumps(boundary, sort_keys=True, separators=(",", ":")))
PY
  ); then
    echo 'native host smoke: replay evidence failed validation' >&2
    exit 1
  fi
fi
[ "$APP_TERMINATION_CONFIRMED" -eq 1 ] || {
  echo 'native host smoke: success requires confirmed exact-instance termination' >&2
  exit 1
}

SMOKE_RESULT_OUTPUT=$(/bin/cat "$RESULT_FILE")
if [ -n "$PRODUCTION_VIEW_EXPECTED" ]; then
  PRODUCTION_VIEW_OUTPUT=$(/usr/bin/grep '^production-view-observation ' "$PROGRESS_FILE")
else
  PRODUCTION_VIEW_OUTPUT=$(/usr/bin/grep -E '^(profile-player:|profile-replacement-cancel:|full-screen:|full-screen-geometry:)' "$PROGRESS_FILE" || true)
fi
# LaunchServices exposes no child exit code. Passing requires both exact app
# result markers above and isTerminated confirmation for its returned instance.
report_smoke_success() {
  printf '%s\n' "$SMOKE_RESULT_OUTPUT" "$PRODUCTION_VIEW_OUTPUT"
  if [ -n "$REPLAY_EVIDENCE_OUTPUT" ]; then
    printf 'native_replay_evidence: %s\n' "$REPLAY_EVIDENCE_OUTPUT"
  fi
  echo 'native_smoke: cleanup=confirmed scratch=removed result=pass'
}
if native_smoke_cleanup_successful_run \
    stop_supervised_app preserve_smoke_scratch remove_smoke_scratch \
    "$SCRATCH" report_smoke_success; then
  trap - EXIT
else
  SUCCESS_CLEANUP_STATUS=$?
  trap - EXIT
  exit "$SUCCESS_CLEANUP_STATUS"
fi
