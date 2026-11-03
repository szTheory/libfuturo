#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
  echo "native host smoke: expected app bundle and fixture path" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-smoke.XXXXXX")
RESULT_FILE=$SCRATCH/result.txt
cleanup() {
  STATUS=$?
  /bin/rm -rf "$SCRATCH"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

/usr/bin/open -W -n -a "$APP_BUNDLE" --args \
  --content "$CONTENT_PATH" \
  --test-close-after-presentations 2 \
  --test-result-file "$RESULT_FILE"

EXPECTED='installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass presentation=pass close=pass result=pass'
if [ ! -f "$RESULT_FILE" ] || ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT_FILE"; then
  echo "native host smoke: app exited without its success result" >&2
  exit 1
fi

/bin/cat "$RESULT_FILE"
