#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
. "$ROOT_DIR/scripts/process-tree-cleanup.sh"
SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-process-tree.XXXXXX")
READY_FILE="$SCRATCH/leader-ready"
CHILD_PID_FILE="$SCRATCH/late-child-pid"
LEADER_SCRIPT="$SCRATCH/leader.sh"
ROOT_PID=

cleanup_probe() {
  if [ -n "$ROOT_PID" ]; then
    lf_process_tree_terminate "$ROOT_PID" || true
    wait "$ROOT_PID" 2>/dev/null || true
  fi
  rm -rf "$SCRATCH"
}
trap cleanup_probe 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
LF_PROCESS_TREE_ACTIVE_PID=
LF_PROCESS_TREE_CANCEL_SIGNAL=none
LF_PROCESS_TREE_CLEANUP_ACTIVE=0
LF_PROCESS_TREE_CLEANUP_FAILED=0

cat > "$LEADER_SCRIPT" <<'SH'
#!/bin/sh
set -eu
ready_file=$1
child_pid_file=$2
on_term() {
  sh -c 'trap "" TERM; while :; do sleep 1; done' &
  printf '%s\n' "$!" > "$child_pid_file"
  exit 0
}
trap on_term TERM
printf 'ready\n' > "$ready_file"
while :; do sleep 1; done
SH
chmod 700 "$LEADER_SCRIPT"

lf_process_tree_start "$LEADER_SCRIPT" "$READY_FILE" "$CHILD_PID_FILE" \
  2>/dev/null
ROOT_PID=$LF_PROCESS_TREE_ROOT
LF_PROCESS_TREE_ACTIVE_PID=$ROOT_PID
ready_attempt=0
while [ ! -s "$READY_FILE" ] && [ "$ready_attempt" -lt 50 ]; do
  sleep 0.1
  ready_attempt=$((ready_attempt + 1))
done
if [ ! -s "$READY_FILE" ]; then
  echo 'process_tree_cleanup: group leader did not start' >&2
  exit 1
fi

trap 'lf_process_tree_cancel_handler TERM' TERM
kill -TERM "$$"
trap 'exit 143' TERM
if [ "$LF_PROCESS_TREE_CANCEL_SIGNAL" != TERM ] ||
    [ "$LF_PROCESS_TREE_CLEANUP_FAILED" -ne 0 ] || [ ! -s "$CHILD_PID_FILE" ]; then
  echo 'process_tree_cleanup: cancellation handler did not stop the group after the leader spawned a late child' >&2
  exit 1
fi
ROOT_PID=
LF_PROCESS_TREE_ACTIVE_PID=
CHILD_PID=$(cat "$CHILD_PID_FILE")
case "$CHILD_PID" in
  ''|*[!0-9]*)
    echo 'process_tree_cleanup: TERM handler did not record a child PID' >&2
    exit 1
    ;;
esac
if kill -0 -- "-$LF_PROCESS_TREE_ROOT" 2>/dev/null; then
  echo 'process_tree_cleanup: cancellation handler left the process group alive' >&2
  exit 1
fi
echo 'process_tree_cleanup: late TERM-resistant descendant stopped after leader exit; result=pass'
