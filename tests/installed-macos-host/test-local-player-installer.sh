#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -u

if [[ $# -ne 1 || ! -d "$1" ]]; then
  printf '%s\n' 'TAP version 13' '1..1' \
    'not ok 1 - candidate app bundle argument is required' >&2
  exit 2
fi

CANDIDATE="$(cd "$1" && pwd -P)"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
WORK_DIR="$(mktemp -d /private/tmp/libfuturo-installer-test.XXXXXX)" || exit 2
CONTROL_PID=""
INSTALLER_PID=""
FAILURES=0
TEST_NUMBER=0
CANDIDATE_MANIFEST_BEFORE=""

cleanup() {
  local status=$?
  trap - EXIT HUP INT TERM
  if [[ -n "$INSTALLER_PID" ]]; then
    kill -TERM "$INSTALLER_PID" 2>/dev/null || true
    wait "$INSTALLER_PID" 2>/dev/null || true
    if kill -0 "$INSTALLER_PID" 2>/dev/null; then
      printf '%s\n' 'installer_test: installer-process-cleanup=failed' >&2
      status=1
    fi
    INSTALLER_PID=""
  fi
  if [[ -n "$CONTROL_PID" ]]; then
    kill -TERM "$CONTROL_PID" 2>/dev/null || true
    wait "$CONTROL_PID" 2>/dev/null || true
    if kill -0 "$CONTROL_PID" 2>/dev/null; then
      printf '%s\n' 'installer_test: control-process-cleanup=failed' >&2
      status=1
    fi
    CONTROL_PID=""
  fi
  if [[ -d "$WORK_DIR" ]]; then
    /bin/rm -rf -- "$WORK_DIR" || status=1
  fi
  exit "$status"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

sleep 600 &
CONTROL_PID=$!
sleep 0.05
if ! kill -0 "$CONTROL_PID" 2>/dev/null; then
  printf '%s\n' 'TAP version 13' '1..1' \
    'not ok 1 - test-owned control process did not start' >&2
  exit 2
fi

tap_result() {
  local description="$1"
  shift
  TEST_NUMBER=$((TEST_NUMBER + 1))
  if "$@"; then
    printf 'ok %s - %s\n' "$TEST_NUMBER" "$description"
  else
    printf 'not ok %s - %s\n' "$TEST_NUMBER" "$description"
    FAILURES=$((FAILURES + 1))
  fi
}

test_failure() {
  printf '# installer-test-detail: %s\n' "$1"
  return 1
}

new_case() {
  local name="$1"
  local root="$WORK_DIR/$name/repo"
  local fixture_home="$WORK_DIR/$name/home"
  local fake_bin="$WORK_DIR/$name/bin"
  local events="$WORK_DIR/$name/events"
  mkdir -p "$root/scripts" "$root/build/macos-player-product-only" \
    "$fixture_home" "$fake_bin"
  cp "$REPO_ROOT/scripts/install-macos-player-local.sh" \
    "$root/scripts/install-macos-player-local.sh"
  chmod u+x "$root/scripts/install-macos-player-local.sh"
  /usr/bin/ditto "$CANDIDATE" \
    "$root/build/macos-player-product-only/libfuturo_player.app"

  cat > "$fake_bin/lsof" <<'SH'
#!/usr/bin/env bash
set -u
count=0
[[ -f "$LF_TEST_LSOF_COUNT" ]] && count="$(cat "$LF_TEST_LSOF_COUNT")"
count=$((count + 1))
printf '%s\n' "$count" > "$LF_TEST_LSOF_COUNT"
expected="$HOME/Applications/LibFuturo.app/Contents/MacOS/libfuturo_player"
[[ "$#" -eq 4 && "$1" = -nP && "$2" = -F && "$3" = p && "$4" = "$expected" ]] || exit 2
if [[ "$count" -eq 2 ]]; then
  if [[ -f "$LF_TEST_STAGED_SIGNATURE_MARKER" ]]; then
    printf '%s\n' staged-signature-before-final-lsof >> "$LF_TEST_EVENTS"
  else
    printf '%s\n' missing-staged-signature-before-final-lsof >> "$LF_TEST_EVENTS"
    exit 2
  fi
fi
printf 'lsof-%s\n' "$count" >> "$LF_TEST_EVENTS"
if [[ -n "${LF_TEST_LSOF_GATE:-}" && "$count" -eq 1 ]]; then
  : > "$LF_TEST_LSOF_GATE.entered"
  attempts=0
  while [[ ! -e "$LF_TEST_LSOF_GATE.release" && "$attempts" -lt 500 ]]; do
    /bin/sleep 0.01
    attempts=$((attempts + 1))
  done
  [[ -e "$LF_TEST_LSOF_GATE.release" ]] || {
    printf '%s\n' 'lsof test gate timed out' >&2
    exit 1
  }
fi
case "$LF_TEST_ACTIVE_AT" in
  initial) [[ "$count" -eq 1 ]] && { printf 'p%s\n' "$LF_TEST_CONTROL_PID"; exit 0; } ;;
  late) [[ "$count" -eq 2 ]] && { printf 'p%s\n' "$LF_TEST_CONTROL_PID"; exit 0; } ;;
  helper-preparation) [[ -e "$LF_TEST_HELPER_ACTIVITY_MARKER" ]] && { printf 'p%s\n' "$LF_TEST_CONTROL_PID"; exit 0; } ;;
  warning-initial) [[ "$count" -eq 1 ]] && { printf '%s\n' 'lsof: WARNING: incomplete process inventory' >&2; exit 1; } ;;
  warning-late) [[ "$count" -eq 2 ]] && { printf '%s\n' 'lsof: WARNING: incomplete process inventory' >&2; exit 1; } ;;
  unknown) [[ "$count" -eq 1 ]] && { printf '%s\n' 'process inventory unavailable' >&2; exit 1; } ;;
esac
exit 1
SH

  cat > "$fake_bin/clang" <<'SH'
#!/usr/bin/env bash
set -u
if [[ "$LF_TEST_ACTIVE_AT" = helper-preparation &&
      "${!#}" = */.libfuturo-rename-excl.c ]]; then
  : > "$LF_TEST_HELPER_ACTIVITY_MARKER"
  printf '%s\n' activity-during-helper-preparation >> "$LF_TEST_EVENTS"
fi
exec /usr/bin/clang "$@"
SH

  cat > "$fake_bin/codesign" <<'SH'
#!/usr/bin/env bash
set -u
last="${!#}"
if [[ "$last" = */.libfuturo-player-update.*/LibFuturo.app &&
      "${1:-}" = --verify ]]; then
  : > "$LF_TEST_STAGED_SIGNATURE_MARKER"
fi
if [[ "$LF_TEST_ACTIVE_AT" = hard-kill && "${1:-}" = --verify &&
      "$last" = "$HOME/Applications/LibFuturo.app" ]]; then
  # Leave the installer as the only holder before injecting SIGKILL.
  exec 9<&-
  : > "$LF_TEST_HARD_KILL_MARKER"
  kill -KILL "$PPID"
  exit 1
fi
old_bundle_exists=0
for backup in "$HOME"/Applications/.LibFuturo.app.previous.*; do
  [[ -f "$backup/Contents/Resources/installer-test-old-marker" ]] &&
    old_bundle_exists=1
done
if [[ "${LF_TEST_FAIL_TARGET_VERIFY:-0}" = 1 &&
      "${1:-}" = --verify &&
      "$last" = "$HOME/Applications/LibFuturo.app" &&
      "$old_bundle_exists" = 1 &&
      ! -e "$LF_TEST_TARGET_FAILURE_MARKER" ]]; then
  : > "$LF_TEST_TARGET_FAILURE_MARKER"
  exit 1
fi
exec /usr/bin/codesign "$@"
SH

  cat > "$fake_bin/rm" <<'SH'
#!/usr/bin/env bash
set -u
target_path="${@: -1}"
case "$LF_TEST_RM_MODE" in
  interrupt-retirement)
    if [[ "$target_path" = "$HOME"/Applications/.LibFuturo.app.previous.* &&
          ! -e "$LF_TEST_RM_INTERRUPT_MARKER" ]]; then
      : > "$LF_TEST_RM_INTERRUPT_MARKER"
      kill -TERM "$PPID"
      exit 0
    fi
    ;;
esac
exec /bin/rm "$@"
SH

  python3 - "$root/scripts/install-macos-player-local.sh" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
script = path.read_text(encoding="utf-8")
original = '''move_path_exclusively() {
  "$MOVE_EXCL_HELPER" "$1" "$2"
}'''
instrumented = '''move_path_exclusively() {
  local source_path="$1"
  local destination="$2"
  local target="$HOME/Applications/LibFuturo.app"
  if [[ "$LF_TEST_MV_MODE" = placement-conflict &&
        "$destination" = "$target" &&
        "$source_path" = */.libfuturo-player-update.*/LibFuturo.app &&
        ! -e "$LF_TEST_MV_RACE_MARKER" ]]; then
    mkdir "$destination"
    printf '%s\\n' 'concurrent placement sentinel' > \\
      "$destination/installer-test-concurrent-marker"
    : > "$LF_TEST_MV_RACE_MARKER"
  elif [[ "$LF_TEST_MV_MODE" = restore-conflict &&
          "$destination" = "$target" &&
          "$source_path" = "$HOME"/Applications/.LibFuturo.app.previous.* &&
          -e "$LF_TEST_TARGET_FAILURE_MARKER" &&
          ! -e "$LF_TEST_MV_RACE_MARKER" ]]; then
    mkdir "$destination"
    printf '%s\\n' 'concurrent rollback sentinel' > \\
      "$destination/installer-test-concurrent-marker"
    : > "$LF_TEST_MV_RACE_MARKER"
  fi
  "$MOVE_EXCL_HELPER" "$source_path" "$destination"
}'''
if script.count(original) != 1:
    raise SystemExit("could not instrument the fixture move boundary")
script = script.replace(original, instrumented)
script = script.replace("/bin/rm ", '"${LF_TEST_RM:-/bin/rm}" ')
path.write_text(script, encoding="utf-8")
PY
  chmod u+x "$fake_bin/lsof" "$fake_bin/clang" "$fake_bin/codesign" "$fake_bin/rm"

  printf '%s\n' "$root" "$fixture_home" "$fake_bin" "$events" "$events.lsof-count"
}

read_case() {
  local case_dir="$WORK_DIR/$1"
  printf '%s\n' "$case_dir/repo" "$case_dir/home" "$case_dir/bin" \
    "$case_dir/events" "$case_dir/events.lsof-count"
}

manifest() {
  python3 - "$1" <<'PY'
import hashlib
import os
import stat
import sys

root = os.path.abspath(sys.argv[1])
for directory, dirs, files in os.walk(root, topdown=True, followlinks=False):
    dirs.sort()
    files.sort()
    for name in dirs + files:
        path = os.path.join(directory, name)
        relative = os.path.relpath(path, root)
        info = os.lstat(path)
        mode = stat.S_IMODE(info.st_mode)
        if stat.S_ISLNK(info.st_mode):
            print(f"L {mode:o} {relative} -> {os.readlink(path)}")
        elif stat.S_ISREG(info.st_mode):
            digest = hashlib.sha256()
            with open(path, "rb") as stream:
                for block in iter(lambda: stream.read(1024 * 1024), b""):
                    digest.update(block)
            print(f"F {mode:o} {digest.hexdigest()} {relative}")
        elif stat.S_ISDIR(info.st_mode):
            print(f"D {mode:o} {relative}")
        else:
            print(f"O {mode:o} {relative}")
PY
}

CANDIDATE_MANIFEST_BEFORE="$(manifest "$CANDIDATE")"

make_old_bundle() {
  local bundle="$1"
  mkdir -p "$(dirname "$bundle")"
  /usr/bin/ditto "$CANDIDATE" "$bundle"
  printf '%s\n' 'old signed bundle sentinel' > \
    "$bundle/Contents/Resources/installer-test-old-marker"
  /usr/bin/codesign --force --sign - "$bundle" >/dev/null 2>&1
  /usr/bin/codesign --verify --deep --strict "$bundle" >/dev/null 2>&1
}

run_installer() {
  local name="$1"
  local active_at="$2"
  local fail_target="${3:-0}"
  local mv_mode="${4:-none}"
  local rm_mode="${5:-none}"
  local log_name="${6:-primary}"
  local lsof_gate="${7:-}"
  local case_dir="$WORK_DIR/$name"
  local lsof_count="$case_dir/events.lsof-count"
  local log_path="$case_dir/installer-output.log"
  [[ "$log_name" = primary ]] || log_path="$case_dir/installer-$log_name.log"
  env -u CI -u LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL \
    HOME="$case_dir/home" PATH="$case_dir/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    LF_TEST_EVENTS="$case_dir/events" \
    LF_TEST_LSOF_COUNT="$lsof_count" \
    LF_TEST_ACTIVE_AT="$active_at" \
    LF_TEST_CONTROL_PID="$CONTROL_PID" \
    LF_TEST_STAGED_SIGNATURE_MARKER="$case_dir/staged-signature-verified" \
    LF_TEST_HELPER_ACTIVITY_MARKER="$case_dir/helper-activity-injected" \
    LF_TEST_HARD_KILL_MARKER="$case_dir/hard-kill-injected" \
    LF_TEST_FAIL_TARGET_VERIFY="$fail_target" \
    LF_TEST_TARGET_FAILURE_MARKER="$case_dir/target-verification-failed" \
    LF_TEST_RM="$case_dir/bin/rm" \
    LF_TEST_MV_MODE="$mv_mode" LF_TEST_RM_MODE="$rm_mode" \
    LF_TEST_MV_RACE_MARKER="$case_dir/mv-race-injected" \
    LF_TEST_RM_INTERRUPT_MARKER="$case_dir/rm-interrupt-injected" \
    LF_TEST_LSOF_GATE="$lsof_gate" \
    bash "$case_dir/repo/scripts/install-macos-player-local.sh" \
      > "$log_path" 2>&1
}

no_install_residue() {
  local applications="$1/Applications"
  [[ -z "$(find "$applications" -maxdepth 1 \
    \( -name '.libfuturo-player-update.*' -o \
       -name '.LibFuturo.app.previous.*' -o \
       -name '.LibFuturo.app.install-lock' -o \
       -name '.LibFuturo.app.rollback.*' \) -print -quit 2>/dev/null)" ]]
}

test_initial_active_deferral() {
  local values root home bin events count target before after
  values="$(read_case initial-active)"
  root="$(sed -n '1p' <<< "$values")"
  home="$(sed -n '2p' <<< "$values")"
  bin="$(sed -n '3p' <<< "$values")"
  events="$(sed -n '4p' <<< "$values")"
  count="$(sed -n '5p' <<< "$values")"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  if ! run_installer initial-active initial; then
    test_failure 'initial-active installer returned an error'
    return 1
  fi
  grep -Fq 'result=deferred reason=player-running' \
    "$WORK_DIR/initial-active/installer-output.log" || {
      test_failure 'initial-active installer did not defer'
      return 1
    }
  after="$(manifest "$target")"
  [[ "$before" = "$after" ]] || return 1
  [[ "$(cat "$count")" = 1 ]] || return 1
  [[ ! -e "$WORK_DIR/initial-active/staged-signature-verified" ]] || return 1
  no_install_residue "$home" || return 1
  kill -0 "$CONTROL_PID" 2>/dev/null || return 1
  [[ "$(cat "$events")" = lsof-1 ]]
}

test_late_active_deferral() {
  local values root home events count target before after event_text
  values="$(read_case late-active)"
  root="$(sed -n '1p' <<< "$values")"
  home="$(sed -n '2p' <<< "$values")"
  events="$(sed -n '4p' <<< "$values")"
  count="$(sed -n '5p' <<< "$values")"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  if ! run_installer late-active late; then
    test_failure 'late-active installer returned an error'
    return 1
  fi
  grep -Fq 'result=deferred reason=player-running' \
    "$WORK_DIR/late-active/installer-output.log" || {
      test_failure 'late-active installer did not defer after staging'
      return 1
    }
  after="$(manifest "$target")"
  [[ "$before" = "$after" ]] || return 1
  [[ "$(cat "$count")" = 2 ]] || { test_failure 'late-active query count was not two'; return 1; }
  event_text="$(cat "$events")"
  [[ "$event_text" = $'lsof-1\nstaged-signature-before-final-lsof\nlsof-2' ]] || { test_failure "late-active query order was: $event_text"; return 1; }
  no_install_residue "$home" || { test_failure 'late-active case left staging or backup residue'; return 1; }
  kill -0 "$CONTROL_PID" 2>/dev/null || { test_failure 'late-active case touched control process'; return 1; }
  [[ -d "$root/build/macos-player-product-only/libfuturo_player.app" ]] || { test_failure 'late-active case lost candidate fixture'; return 1; }
}

test_activity_during_helper_preparation_defers() {
  local case_dir home target before expected_order
  case_dir="$WORK_DIR/helper-preparation-active"
  home="$case_dir/home"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target" || return 1
  before="$(manifest "$target")"
  run_installer helper-preparation-active helper-preparation || {
    test_failure 'installer returned an error for activity during helper preparation'
    return 1
  }
  expected_order=$'lsof-1\nactivity-during-helper-preparation\nstaged-signature-before-final-lsof\nlsof-2'
  [[ "$(cat "$case_dir/events")" = "$expected_order" ]] || {
    test_failure 'final process query did not follow helper preparation'
    return 1
  }
  grep -Fq 'result=deferred reason=player-running' "$case_dir/installer-output.log" || {
    test_failure 'installer did not defer for the activity during helper preparation'
    return 1
  }
  [[ "$(manifest "$target")" = "$before" ]] || {
    test_failure 'helper preparation deferral changed the signed bundle'
    return 1
  }
  no_install_residue "$home"
}

test_unknown_process_check_refuses() {
  local values home events count target before after
  values="$(read_case unknown-process-check)"
  home="$(sed -n '2p' <<< "$values")"
  events="$(sed -n '4p' <<< "$values")"
  count="$(sed -n '5p' <<< "$values")"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  if run_installer unknown-process-check unknown; then
    test_failure 'unknown lsof result was accepted'
    return 1
  fi
  grep -Fq 'could not conclusively check whether the installed player is running result=fail' \
    "$WORK_DIR/unknown-process-check/installer-output.log" || {
      test_failure 'unknown lsof result did not fail closed'
      return 1
    }
  after="$(manifest "$target")"
  [[ "$before" = "$after" ]] || { test_failure 'unknown lsof result changed the old bundle'; return 1; }
  [[ "$(cat "$count")" = 1 && "$(cat "$events")" = lsof-1 ]] || {
    test_failure 'unknown lsof control did not stop at preflight'
    return 1
  }
  [[ ! -e "$WORK_DIR/unknown-process-check/staged-signature-verified" ]] || {
    test_failure 'unknown lsof control staged an update'
    return 1
  }
  no_install_residue "$home" || { test_failure 'unknown lsof control left staging residue'; return 1; }
  kill -0 "$CONTROL_PID" 2>/dev/null || { test_failure 'unknown lsof control touched control process'; return 1; }
}

test_lsof_warnings_refuse_initial_and_final_checks() {
  local name active_at home target before after count expected_count
  for name in warning-initial warning-late; do
    active_at="$name"
    home="$WORK_DIR/$name/home"
    target="$home/Applications/LibFuturo.app"
    make_old_bundle "$target"
    before="$(manifest "$target")"
    if run_installer "$name" "$active_at"; then
      test_failure "$name lsof warning was accepted as a no-match"
      return 1
    fi
    grep -Fq 'could not conclusively check whether the installed player is running result=fail' \
      "$WORK_DIR/$name/installer-output.log" || {
        test_failure "$name lsof warning did not fail closed"
        return 1
      }
    after="$(manifest "$target")"
    [[ "$before" = "$after" ]] || { test_failure "$name warning changed the installed bundle"; return 1; }
    count="$(cat "$WORK_DIR/$name/events.lsof-count")"
    if [[ "$name" = warning-initial ]]; then
      expected_count=1
      [[ ! -e "$WORK_DIR/$name/staged-signature-verified" ]] || return 1
    else
      expected_count=2
      [[ -e "$WORK_DIR/$name/staged-signature-verified" ]] || return 1
    fi
    [[ "$count" = "$expected_count" ]] || { test_failure "$name warning stopped at the wrong process checkpoint"; return 1; }
    no_install_residue "$home" || { test_failure "$name warning left installer residue"; return 1; }
  done
}

test_verified_candidate_survives_retirement_interrupt() {
  local home target before after backup applications
  home="$WORK_DIR/retirement-interrupted/home"
  target="$home/Applications/LibFuturo.app"
  applications="$home/Applications"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  if run_installer retirement-interrupted none 0 none interrupt-retirement; then
    test_failure 'retirement interruption unexpectedly reported success'
    return 1
  fi
  [[ -e "$WORK_DIR/retirement-interrupted/rm-interrupt-injected" ]] || {
    test_failure 'backup retirement interrupt was not injected'
    return 1
  }
  after="$(manifest "$target")"
  [[ "$after" = "$CANDIDATE_MANIFEST_BEFORE" ]] || {
    test_failure 'verified candidate was rolled back after retirement interruption'
    return 1
  }
  /usr/bin/codesign --verify --deep --strict "$target" >/dev/null 2>&1 || return 1
  backup="$(find "$applications" -maxdepth 1 -name '.LibFuturo.app.previous.*' -print -quit)"
  [[ -n "$backup" && "$(manifest "$backup")" = "$before" ]] || {
    test_failure 'previous bundle was not preserved at interruption'
    return 1
  }
  /usr/bin/codesign --verify --deep --strict "$backup" >/dev/null 2>&1 || return 1
  [[ -z "$(find "$applications" -maxdepth 1 \
    \( -name '.libfuturo-player-update.*' -o -name '.LibFuturo.app.install-lock' -o \
       -name '.LibFuturo.app.rollback.*' \) -print -quit)" ]] || {
    test_failure 'interrupted retirement left a staging, lock, or rollback path'
    return 1
  }
}

test_concurrent_installer_is_excluded() {
  local home target before gate first_log second_log
  home="$WORK_DIR/concurrent/home"
  target="$home/Applications/LibFuturo.app"
  gate="$WORK_DIR/concurrent/lsof-gate"
  first_log="$WORK_DIR/concurrent/installer-first.log"
  second_log="$WORK_DIR/concurrent/installer-second.log"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  run_installer concurrent none 0 none none first "$gate" &
  INSTALLER_PID=$!
  attempts=0
  while [[ ! -e "$gate.entered" && "$attempts" -lt 300 ]]; do
    /bin/sleep 0.02
    attempts=$((attempts + 1))
  done
  if [[ ! -e "$gate.entered" ]]; then
    : > "$gate.release"
    wait "$INSTALLER_PID" 2>/dev/null || true
    INSTALLER_PID=""
    test_failure 'first installer did not reach its held process check'
    return 1
  fi
  if run_installer concurrent none 0 none none second; then
    : > "$gate.release"
    wait "$INSTALLER_PID" 2>/dev/null || true
    INSTALLER_PID=""
    test_failure 'second concurrent installer was not excluded'
    return 1
  fi
  grep -Fq 'another local player installer is running result=fail' \
    "$second_log" || {
      : > "$gate.release"
      wait "$INSTALLER_PID" 2>/dev/null || true
      INSTALLER_PID=""
      test_failure 'second installer did not report the active lock'
      return 1
    }
  [[ "$(manifest "$target")" = "$before" ]] || {
    : > "$gate.release"
    wait "$INSTALLER_PID" 2>/dev/null || true
    INSTALLER_PID=""
    test_failure 'excluded installer changed the installed bundle'
    return 1
  }
  : > "$gate.release"
  if ! wait "$INSTALLER_PID"; then
    INSTALLER_PID=""
    test_failure 'first serialized installer failed after release'
    return 1
  fi
  INSTALLER_PID=""
  grep -Fq 'result=pass location=~/Applications/LibFuturo.app' "$first_log" || return 1
  [[ "$(manifest "$target")" = "$CANDIDATE_MANIFEST_BEFORE" ]] || return 1
  no_install_residue "$home" || { test_failure 'concurrent install left lock or staging residue'; return 1; }
}

test_hard_kill_releases_install_lock() {
  local case_dir home target before terminated_status
  case_dir="$WORK_DIR/hard-kill"
  home="$case_dir/home"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target" || return 1
  before="$(manifest "$target")"
  if run_installer hard-kill hard-kill 2>/dev/null; then
    test_failure 'hard-kill injection unexpectedly reported success'
    return 1
  else
    terminated_status=$?
  fi
  [[ "$terminated_status" = 137 && -e "$case_dir/hard-kill-injected" ]] || {
    test_failure 'installer did not reach its locked preflight before SIGKILL'
    return 1
  }
  [[ "$(manifest "$target")" = "$before" ]] || {
    test_failure 'hard-killed installer changed the installed bundle'
    return 1
  }
  run_installer hard-kill none 0 none none retry || {
    test_failure 'installer retry failed after its predecessor was hard-killed'
    return 1
  }
  grep -Fq 'result=pass location=~/Applications/LibFuturo.app' \
    "$case_dir/installer-retry.log" || return 1
  [[ "$(manifest "$target")" = "$CANDIDATE_MANIFEST_BEFORE" ]] || return 1
  no_install_residue "$home"
}

test_placement_conflict_is_not_overwritten() {
  local home target
  home="$WORK_DIR/placement-conflict/home"
  target="$home/Applications/LibFuturo.app"
  if run_installer placement-conflict none 0 placement-conflict; then
    test_failure 'placement race unexpectedly installed over the competing destination'
    return 1
  fi
  [[ -e "$WORK_DIR/placement-conflict/mv-race-injected" &&
     "$(cat "$target/installer-test-concurrent-marker")" = 'concurrent placement sentinel' ]] || {
    test_failure 'competing placement destination was not preserved'
    return 1
  }
  [[ ! -e "$target/Contents/Info.plist" ]] || {
    test_failure 'candidate was moved into the competing destination'
    return 1
  }
  no_install_residue "$home" || { test_failure 'placement conflict left lock or staging residue'; return 1; }
}

test_rollback_conflict_preserves_competitor_and_backup() {
  local home target before backup
  home="$WORK_DIR/restore-conflict/home"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  if run_installer restore-conflict none 1 restore-conflict; then
    test_failure 'rollback conflict unexpectedly reported success'
    return 1
  fi
  [[ -e "$WORK_DIR/restore-conflict/mv-race-injected" &&
     "$(cat "$target/installer-test-concurrent-marker")" = 'concurrent rollback sentinel' ]] || {
    test_failure 'rollback overwrote the competing destination'
    return 1
  }
  backup="$(find "$home/Applications" -maxdepth 1 -name '.LibFuturo.app.previous.*' -print -quit)"
  [[ -n "$backup" && "$(manifest "$backup")" = "$before" ]] || {
    test_failure 'rollback conflict did not retain the previous signed bundle'
    return 1
  }
  /usr/bin/codesign --verify --deep --strict "$backup" >/dev/null 2>&1 || return 1
  grep -Fq 'recovery=~/Applications/' "$WORK_DIR/restore-conflict/installer-output.log" || return 1
  [[ -z "$(find "$home/Applications" -maxdepth 1 \
    \( -name '.libfuturo-player-update.*' -o -name '.LibFuturo.app.install-lock' -o \
       -name '.LibFuturo.app.rollback.*' \) -print -quit)" ]] || return 1
}

test_post_backup_failure_restores_old_bundle() {
  local values home events count target before after
  values="$(read_case rollback)"
  home="$(sed -n '2p' <<< "$values")"
  events="$(sed -n '4p' <<< "$values")"
  count="$(sed -n '5p' <<< "$values")"
  target="$home/Applications/LibFuturo.app"
  make_old_bundle "$target"
  before="$(manifest "$target")"
  if run_installer rollback none 1; then
    test_failure 'target signature fault was not rejected'
    return 1
  fi
  grep -Fq 'installed app identity or signature is invalid result=fail' \
    "$WORK_DIR/rollback/installer-output.log" || {
      test_failure 'rollback failed at an unexpected boundary'
      return 1
    }
  [[ -e "$WORK_DIR/rollback/target-verification-failed" ]] || {
    test_failure 'target signature shim did not inject the post-backup failure'
    return 1
  }
  after="$(manifest "$target")"
  [[ "$before" = "$after" ]] || { test_failure 'old bundle manifest changed after rollback'; return 1; }
  /usr/bin/codesign --verify --deep --strict "$target" >/dev/null 2>&1 || { test_failure 'restored old signature is invalid'; return 1; }
  [[ "$(cat "$count")" = 2 ]] || { test_failure 'final process query was not made before rollback'; return 1; }
  no_install_residue "$home" || { test_failure 'rollback left staging or backup residue'; return 1; }
  kill -0 "$CONTROL_PID" 2>/dev/null || { test_failure 'installer touched control process'; return 1; }
  [[ "$(cat "$events")" = $'lsof-1\nstaged-signature-before-final-lsof\nlsof-2' ]] || { test_failure "rollback process-check ordering was: $(cat "$events")"; return 1; }
}

test_successful_first_and_repeated_readback() {
  local values root home count target candidate_exe target_exe candidate_hash target_hash
  local candidate_manifest target_manifest
  values="$(read_case success)"
  root="$(sed -n '1p' <<< "$values")"
  home="$(sed -n '2p' <<< "$values")"
  count="$(sed -n '5p' <<< "$values")"
  candidate="$root/build/macos-player-product-only/libfuturo_player.app"
  target="$home/Applications/LibFuturo.app"
  if ! run_installer success none; then
    test_failure 'first successful install returned an error'
    return 1
  fi
  grep -Fq 'result=pass location=~/Applications/LibFuturo.app' \
    "$WORK_DIR/success/installer-output.log" || return 1
  /usr/bin/codesign --verify --deep --strict "$target" >/dev/null 2>&1 || return 1
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
    "$target/Contents/Info.plist")" = org.libfuturo.player ]] || return 1
  candidate_exe="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
    "$candidate/Contents/Info.plist")"
  target_exe="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' \
    "$target/Contents/Info.plist")"
  [[ "$candidate_exe" = "$target_exe" ]] || return 1
  candidate_hash="$(shasum -a 256 "$candidate/Contents/MacOS/$candidate_exe" | awk '{print $1}')"
  target_hash="$(shasum -a 256 "$target/Contents/MacOS/$target_exe" | awk '{print $1}')"
  [[ "$candidate_hash" = "$target_hash" ]] || return 1
  candidate_manifest="$(manifest "$candidate")"
  target_manifest="$(manifest "$target")"
  [[ "$candidate_manifest" = "$target_manifest" ]] || return 1
  cmp -s "$candidate/Contents/Resources/Notices/Nesturbator/LICENSE" \
    "$target/Contents/Resources/Notices/Nesturbator/LICENSE" || return 1
  cmp -s "$candidate/Contents/Resources/Notices/Nesturbator/THIRD-PARTY-NOTICES.md" \
    "$target/Contents/Resources/Notices/Nesturbator/THIRD-PARTY-NOTICES.md" || return 1
  cmp -s "$candidate/Contents/Resources/Notices/Nesturbator/DABG-ZLIB-LICENSE.txt" \
    "$target/Contents/Resources/Notices/Nesturbator/DABG-ZLIB-LICENSE.txt" || return 1
  if ! run_installer success none; then
    test_failure 'repeated successful install returned an error'
    return 1
  fi
  grep -Fq 'result=pass location=~/Applications/LibFuturo.app' \
    "$WORK_DIR/success/installer-output.log" || return 1
  [[ "$(cat "$count")" = 2 ]] || { test_failure 'successful reinstall did not perform both process queries'; return 1; }
  no_install_residue "$home" || { test_failure 'successful install left staging or backup residue'; return 1; }
  kill -0 "$CONTROL_PID" 2>/dev/null || { test_failure 'installer touched control process'; return 1; }
}

test_deferred_active_verifier_requires_active_exact_inventory() {
  PYTHONDONTWRITEBYTECODE=1 python3 - \
    "$REPO_ROOT/tests/installed-macos-host/verify-local-player-install.py" \
    "$CANDIDATE" "$WORK_DIR" <<'PY'
import copy
import importlib.util
import json
import subprocess
import sys
from pathlib import Path

script = Path(sys.argv[1])
candidate_path = Path(sys.argv[2])
work_dir = Path(sys.argv[3])
spec = importlib.util.spec_from_file_location("verify_local_player_install", script)
if spec is None or spec.loader is None:
    raise SystemExit("could not import installed-bundle verifier")
verifier = importlib.util.module_from_spec(spec)
spec.loader.exec_module(verifier)
inspected = verifier.inspect_bundle(candidate_path)
base = {
    "candidate": {
        "product_version": inspected["product_version"],
        "executable_sha256": inspected["executable_sha256"],
        "inventory_sha256": inspected["inventory_sha256"],
        "files": inspected["files"],
        "signature": {
            "designated_requirement": inspected["designated_requirement"],
            "strict_verification": "pass",
        },
        "rom_or_test_surface": "absent",
    },
    "install": {
        "status": "deferred-active",
        "installer_invoked": False,
        "candidate_installed": False,
        "existing_running_app_changed": False,
        "exact_target_process_inventory": {
            "status": "active",
            "preflight": "Exact executable inventory reported an active process.",
        },
        "next_action": "Quit the player and rerun the build.",
    },
}
controls = [
    ("active", True),
    ("missing", False),
    ("inactive", False),
    ("inconclusive", False),
]
for name, should_pass in controls:
    evidence = copy.deepcopy(base)
    if name == "missing":
        del evidence["install"]["exact_target_process_inventory"]
    elif name != "active":
        evidence["install"]["exact_target_process_inventory"]["status"] = name
    evidence_path = work_dir / f"deferred-active-{name}.json"
    evidence_path.write_text(json.dumps(evidence), encoding="utf-8")
    result = subprocess.run(
        [sys.executable, str(script), str(evidence_path), str(candidate_path), str(candidate_path)],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )
    if (result.returncode == 0) != should_pass:
        print(f"deferred-active verifier control failed: {name}", file=sys.stderr)
        print(result.stdout + result.stderr, file=sys.stderr)
        raise SystemExit(1)
PY
}

test_candidate_and_control_process_unchanged() {
  local after
  after="$(manifest "$CANDIDATE")"
  [[ "$CANDIDATE_MANIFEST_BEFORE" = "$after" ]] &&
    kill -0 "$CONTROL_PID" 2>/dev/null
}

printf '%s\n' 'TAP version 13' '1..14'
new_case initial-active >/dev/null || exit 2
new_case late-active >/dev/null || exit 2
new_case helper-preparation-active >/dev/null || exit 2
new_case unknown-process-check >/dev/null || exit 2
new_case warning-initial >/dev/null || exit 2
new_case warning-late >/dev/null || exit 2
new_case rollback >/dev/null || exit 2
new_case retirement-interrupted >/dev/null || exit 2
new_case concurrent >/dev/null || exit 2
new_case hard-kill >/dev/null || exit 2
new_case placement-conflict >/dev/null || exit 2
new_case restore-conflict >/dev/null || exit 2
new_case success >/dev/null || exit 2
tap_result 'active at preflight defers without changing the signed bundle' \
  test_initial_active_deferral
tap_result 'late-active defers after staged signature and before replacement' \
  test_late_active_deferral
tap_result 'activity during helper preparation defers replacement with the old bundle intact' \
  test_activity_during_helper_preparation_defers
tap_result 'an inconclusive lsof result refuses installation without changing the bundle' \
  test_unknown_process_check_refuses
tap_result 'lsof warnings fail closed at both process checkpoints' \
  test_lsof_warnings_refuse_initial_and_final_checks
tap_result 'post-backup signature failure restores the old bundle byte-for-byte' \
  test_post_backup_failure_restores_old_bundle
tap_result 'an interruption during backup retirement preserves the verified candidate' \
  test_verified_candidate_survives_retirement_interrupt
tap_result 'a concurrent installer is excluded while the first transaction holds its lock' \
  test_concurrent_installer_is_excluded
tap_result 'SIGKILL before staging leaves the old bundle intact and allows a safe retry' \
  test_hard_kill_releases_install_lock
tap_result 'a destination created at placement is not overwritten' \
  test_placement_conflict_is_not_overwritten
tap_result 'a destination created during rollback is preserved with the old bundle recoverable' \
  test_rollback_conflict_preserves_competitor_and_backup
tap_result 'initial and repeated installation read back exact identity and notices' \
  test_successful_first_and_repeated_readback
tap_result 'historical active deferral requires exact-target active process evidence' \
  test_deferred_active_verifier_requires_active_exact_inventory
tap_result 'candidate and test-owned control process remain untouched' \
  test_candidate_and_control_process_unchanged
if [[ "$FAILURES" -ne 0 ]]; then
  exit 1
fi
