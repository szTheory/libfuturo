#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
  echo "native host open retry: expected app bundle and valid fixture path" >&2
  exit 2
fi

APP_BUNDLE=$1
CONTENT_PATH=$2
TEMP_ROOT=${TMPDIR:-/tmp}
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-open-retry.XXXXXX")
UNREADABLE_PATH=$SCRATCH/unreadable.a78
EMPTY_PATH=$SCRATCH/empty.a78
DIRECTORY_PATH=$SCRATCH/directory.a78
FIFO_PATH=$SCRATCH/fifo.a78
OVERSIZED_PATH=$SCRATCH/oversized.a78
MALFORMED_PATH=$SCRATCH/malformed.a78
UNSUPPORTED_PATH=$SCRATCH/unsupported.a78
RESULT_FILE=$SCRATCH/result.txt
CLI_RESULT_FILE=$SCRATCH/cli-result.txt
cleanup() {
  STATUS=$?
  /bin/rm -rf "$SCRATCH"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

/usr/bin/printf 'x' > "$UNREADABLE_PATH"
/bin/chmod 000 "$UNREADABLE_PATH"
: > "$EMPTY_PATH"
/bin/mkdir "$DIRECTORY_PATH"
/usr/bin/mkfifo "$FIFO_PATH"
/usr/bin/truncate -s 1048705 "$OVERSIZED_PATH"
/usr/bin/printf 'x' > "$MALFORMED_PATH"
/bin/dd if=/dev/zero of="$UNSUPPORTED_PATH" bs=2048 count=1 2>/dev/null
/usr/bin/open -W -n -a "$APP_BUNDLE" --args \
  --test-panel-flow \
  --test-panel-failure "$SCRATCH/absent.a78" \
  --test-panel-failure "$UNREADABLE_PATH" \
  --test-panel-failure "$EMPTY_PATH" \
  --test-panel-failure "$DIRECTORY_PATH" \
  --test-panel-failure "$FIFO_PATH" \
  --test-panel-failure "$OVERSIZED_PATH" \
  --test-panel-failure "$MALFORMED_PATH" \
  --test-panel-failure "$UNSUPPORTED_PATH" \
  --test-panel-failure "$CONTENT_PATH" \
  --test-retry "$CONTENT_PATH" \
  --test-close-after-presentations 2 \
  --test-result-file "$RESULT_FILE"

EXPECTED='installed_macos_host: picker=present cancel=idle reader=6 load=2 allocation=1 retry=presented result=pass'
if [ ! -f "$RESULT_FILE" ] || ! /usr/bin/grep -Fqx "$EXPECTED" "$RESULT_FILE"; then
  echo "native host open retry: app exited without its success result" >&2
  exit 1
fi

/usr/bin/open -W -n -a "$APP_BUNDLE" --args \
  --content "$MALFORMED_PATH" \
  --test-cli-retry "$CONTENT_PATH" \
  --test-close-after-presentations 2 \
  --test-result-file "$CLI_RESULT_FILE"

CLI_EXPECTED='installed_macos_host: cli=invalid-load error=after-cleanup retry=presented result=pass'
if [ ! -f "$CLI_RESULT_FILE" ] || ! /usr/bin/grep -Fqx "$CLI_EXPECTED" "$CLI_RESULT_FILE"; then
  echo "native host CLI retry: app exited without its success result" >&2
  exit 1
fi

/bin/cat "$RESULT_FILE"
/bin/cat "$CLI_RESULT_FILE"
