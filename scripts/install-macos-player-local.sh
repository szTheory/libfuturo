#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_APP="$ROOT_DIR/build/macos-player-product-only/libfuturo_player.app"
EXPECTED_BUNDLE_ID="org.libfuturo.player"

fail() {
  printf 'macos_player_install: %s result=fail\n' "$1" >&2
  exit 1
}

case "${LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL:-}" in
  1|true|yes)
    printf '%s\n' 'macos_player_install: result=skip reason=requested'
    exit 0
    ;;
esac

case "${CI:-}" in
  1|true|TRUE|yes|YES)
    printf '%s\n' 'macos_player_install: result=skip reason=ci'
    exit 0
    ;;
esac

[[ "$(uname -s)" = Darwin ]] || fail 'local Applications install requires macOS'
[[ -d "$SOURCE_APP" && ! -L "$SOURCE_APP" ]] ||
  fail 'product-only app bundle is missing or is a symlink'
command -v codesign >/dev/null 2>&1 || fail 'codesign is unavailable'
command -v lsof >/dev/null 2>&1 || fail 'cannot check whether the installed player is running'

read_bundle_value() {
  local bundle="$1"
  local property="$2"
  /usr/libexec/PlistBuddy -c "Print :$property" "$bundle/Contents/Info.plist" 2>/dev/null
}

validate_bundle() {
  local bundle="$1"
  local bundle_id
  [[ -d "$bundle" && ! -L "$bundle" ]] || return 1
  bundle_id="$(read_bundle_value "$bundle" CFBundleIdentifier)" || return 1
  [[ "$bundle_id" = "$EXPECTED_BUNDLE_ID" ]] || return 1
  codesign --verify --deep --strict "$bundle" >/dev/null 2>&1 || return 1
}

filesystem_item_id() {
  /usr/bin/stat -f '%d:%i' "$1" 2>/dev/null
}

lock_applications_directory() {
  if [[ -x /usr/bin/lockf ]]; then
    /usr/bin/lockf -s -t 0 9
  else
    # Older macOS versions lack the lockf utility. Use the same flock operation.
    /usr/bin/perl -MFcntl=:flock -MErrno=EWOULDBLOCK -e '
      open(my $directory, "<&=9") or exit 1;
      flock($directory, LOCK_EX | LOCK_NB) or exit($! == EWOULDBLOCK ? 75 : 1);
    '
  fi
}

check_player_running() {
  local executable="$1"
  local output=""
  local status=0
  local found_process=0
  local line=""
  if output="$(lsof -nP -F p "$executable" 2>&1)"; then
    status=0
  else
    status=$?
  fi
  if [[ "$status" = 1 && -z "$output" ]]; then
    return 1
  fi
  [[ "$status" = 0 && -n "$output" ]] || return 2
  while IFS= read -r line; do
    [[ "$line" =~ ^p[0-9]+$ ]] || return 2
    found_process=1
  done <<< "$output"
  [[ "$found_process" = 1 ]] && return 0
  return 2
}

move_path_exclusively() {
  "$MOVE_EXCL_HELPER" "$1" "$2"
}

prepare_exclusive_move_helper() {
  local clang_bin=""
  MOVE_EXCL_HELPER_SOURCE="$TEMP_DIR/.libfuturo-rename-excl.c"
  MOVE_EXCL_HELPER="$TEMP_DIR/.libfuturo-rename-excl"
  clang_bin="$(command -v clang)" || fail 'clang is unavailable for safe app placement'
  cat > "$MOVE_EXCL_HELPER_SOURCE" <<'C'
#include <fcntl.h>
#include <stdio.h>
#include <sys/stdio.h>

int main(int argc, char **argv) {
    if (argc != 3) {
        fprintf(stderr, "usage: rename-excl SOURCE DESTINATION\\n");
        return 2;
    }
    if (renameatx_np(AT_FDCWD, argv[1], AT_FDCWD, argv[2], RENAME_EXCL) != 0) {
        perror("renameatx_np");
        return 1;
    }
    return 0;
}
C
  "$clang_bin" -x c -std=c11 -O2 -Wall -Wextra -Werror \
    -o "$MOVE_EXCL_HELPER" "$MOVE_EXCL_HELPER_SOURCE" ||
    fail 'could not prepare the exclusive app-move helper'
}

verify_installed_candidate_and_commit() {
  local verification_status=0
  trap '' HUP INT TERM
  if validate_bundle "$TARGET_APP"; then
    INSTALLED_NEW=0
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    return 0
  else
    verification_status=$?
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    return "$verification_status"
  fi
}

APPLICATIONS_DIR=""
TARGET_APP=""
TEMP_DIR=""
BACKUP_APP=""
ROLLBACK_APP=""
INSTALLED_NEW=0
STAGED_APP_ITEM_ID=""
INSTALLED_TARGET_ITEM_ID=""
MOVE_EXCL_HELPER=""
MOVE_EXCL_HELPER_SOURCE=""
TARGET_PREFLIGHT_ITEM_ID=""

cleanup() {
  local status=$?
  local current_target_id=""
  local moved_item_id=""
  trap - EXIT HUP INT TERM
  if [[ "$status" -ne 0 ]]; then
    if [[ "$INSTALLED_NEW" = 1 && -d "$TARGET_APP" && ! -L "$TARGET_APP" ]]; then
      current_target_id="$(filesystem_item_id "$TARGET_APP" || true)"
      ROLLBACK_APP="$APPLICATIONS_DIR/.LibFuturo.app.rollback.$$"
      if [[ -n "$INSTALLED_TARGET_ITEM_ID" &&
            "$current_target_id" = "$INSTALLED_TARGET_ITEM_ID" &&
            ! -e "$ROLLBACK_APP" && ! -L "$ROLLBACK_APP" ]] &&
         move_path_exclusively "$TARGET_APP" "$ROLLBACK_APP"; then
        moved_item_id="$(filesystem_item_id "$ROLLBACK_APP" || true)"
        if [[ "$moved_item_id" = "$INSTALLED_TARGET_ITEM_ID" ]]; then
          INSTALLED_NEW=0
          /bin/rm -rf -- "$ROLLBACK_APP" || status=1
        else
          if [[ ! -e "$TARGET_APP" && ! -L "$TARGET_APP" ]]; then
            move_path_exclusively "$ROLLBACK_APP" "$TARGET_APP" || true
          fi
          printf '%s\n' 'macos_player_install: rollback=deferred reason=destination-changed' >&2
          status=1
        fi
      else
        printf '%s\n' 'macos_player_install: rollback=deferred reason=destination-changed' >&2
        status=1
      fi
    fi
    if [[ -n "$BACKUP_APP" && ( -e "$BACKUP_APP" || -L "$BACKUP_APP" ) ]]; then
      if [[ ! -e "$TARGET_APP" && ! -L "$TARGET_APP" ]]; then
        if move_path_exclusively "$BACKUP_APP" "$TARGET_APP"; then
          moved_item_id="$(filesystem_item_id "$TARGET_APP" || true)"
          if [[ -n "$TARGET_PREFLIGHT_ITEM_ID" &&
                "$moved_item_id" = "$TARGET_PREFLIGHT_ITEM_ID" ]]; then
            BACKUP_APP=""
          else
            printf 'macos_player_install: recovery=~/Applications/%s\n' \
              "$(basename "$BACKUP_APP")" >&2
            status=1
          fi
        else
          printf 'macos_player_install: recovery=~/Applications/%s\n' \
            "$(basename "$BACKUP_APP")" >&2
          status=1
        fi
      else
        printf 'macos_player_install: recovery=~/Applications/%s\n' \
          "$(basename "$BACKUP_APP")" >&2
        status=1
      fi
    fi
  fi
  if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
    /bin/rm -rf -- "$TEMP_DIR" || status=1
  fi
  exit "$status"
}

trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

validate_bundle "$SOURCE_APP" || fail 'built app identity or signature is invalid'

HOME_DIR="${HOME:?HOME must be set for the local Applications install}"
APPLICATIONS_DIR="$HOME_DIR/Applications"
mkdir -p "$APPLICATIONS_DIR" || fail 'could not create the user Applications directory'
APPLICATIONS_DIR="$(cd "$APPLICATIONS_DIR" && pwd -P)" ||
  fail 'could not resolve the user Applications directory'
TARGET_APP="$APPLICATIONS_DIR/LibFuturo.app"
[[ -w "$APPLICATIONS_DIR" ]] || fail 'user Applications directory is not writable'
# Keep the directory descriptor open through rollback and cleanup. The kernel
# releases the lock when its last descriptor closes, even after SIGKILL.
exec 9< "$APPLICATIONS_DIR" || fail 'could not open the user Applications directory for locking'
if lock_applications_directory; then
  :
else
  lock_status=$?
  if [[ "$lock_status" = 75 ]]; then
    fail 'another local player installer is running'
  fi
  fail 'could not lock the user Applications directory'
fi

TARGET_PRESENT_AT_PREFLIGHT=0
TARGET_EXECUTABLE=""

if [[ -e "$TARGET_APP" || -L "$TARGET_APP" ]]; then
  [[ -d "$TARGET_APP" && ! -L "$TARGET_APP" ]] ||
    fail 'existing Applications item is not a LibFuturo app bundle'
  validate_bundle "$TARGET_APP" ||
    fail 'existing Applications bundle identity or signature is invalid'
  installed_executable="$(read_bundle_value "$TARGET_APP" CFBundleExecutable)" ||
    fail 'existing Applications bundle has no readable executable name'
  [[ -n "$installed_executable" && "$installed_executable" != */* &&
     "$installed_executable" != . && "$installed_executable" != .. ]] ||
    fail 'existing Applications bundle executable name is invalid'
  [[ -d "$TARGET_APP/Contents" && ! -L "$TARGET_APP/Contents" &&
     -d "$TARGET_APP/Contents/MacOS" && ! -L "$TARGET_APP/Contents/MacOS" ]] ||
    fail 'existing Applications bundle executable directory is invalid'
  TARGET_EXECUTABLE="$TARGET_APP/Contents/MacOS/$installed_executable"
  [[ -f "$TARGET_EXECUTABLE" && ! -L "$TARGET_EXECUTABLE" &&
     -x "$TARGET_EXECUTABLE" ]] ||
    fail 'existing Applications bundle executable is missing or invalid'
  TARGET_PREFLIGHT_ITEM_ID="$(filesystem_item_id "$TARGET_APP")" ||
    fail 'could not identify the existing Applications bundle item'
  [[ -n "$TARGET_PREFLIGHT_ITEM_ID" ]] ||
    fail 'could not identify the existing Applications bundle item'
  TARGET_PRESENT_AT_PREFLIGHT=1
  if check_player_running "$TARGET_EXECUTABLE"; then
    printf '%s\n' 'macos_player_install: result=deferred reason=player-running action=quit-and-rerun-build'
    exit 0
  else
    process_check_status=$?
    [[ "$process_check_status" = 1 ]] ||
      fail 'could not conclusively check whether the installed player is running'
  fi
fi

TEMP_DIR="$(mktemp -d "$APPLICATIONS_DIR/.libfuturo-player-update.XXXXXX")" ||
  fail 'could not create an Applications staging directory'
STAGED_APP="$TEMP_DIR/LibFuturo.app"

/usr/bin/ditto "$SOURCE_APP" "$STAGED_APP" || fail 'could not stage the built app bundle'
validate_bundle "$STAGED_APP" || fail 'staged app identity or signature is invalid'
STAGED_APP_ITEM_ID="$(filesystem_item_id "$STAGED_APP")" ||
  fail 'could not identify the staged app bundle item'
[[ -n "$STAGED_APP_ITEM_ID" ]] ||
  fail 'could not identify the staged app bundle item'
prepare_exclusive_move_helper

if [[ "$TARGET_PRESENT_AT_PREFLIGHT" = 1 ]]; then
  [[ -d "$TARGET_APP" && ! -L "$TARGET_APP" ]] ||
    fail 'existing Applications bundle changed while staging the update'
  final_bundle_id="$(read_bundle_value "$TARGET_APP" CFBundleIdentifier)" ||
    fail 'existing Applications bundle identity changed while staging the update'
  [[ "$final_bundle_id" = "$EXPECTED_BUNDLE_ID" ]] ||
    fail 'existing Applications bundle identity changed while staging the update'
  final_executable="$(read_bundle_value "$TARGET_APP" CFBundleExecutable)" ||
    fail 'existing Applications bundle executable changed while staging the update'
  [[ "$final_executable" = "${TARGET_EXECUTABLE##*/}" &&
     -f "$TARGET_EXECUTABLE" && ! -L "$TARGET_EXECUTABLE" &&
     -x "$TARGET_EXECUTABLE" ]] ||
    fail 'existing Applications bundle executable changed while staging the update'
  validate_bundle "$TARGET_APP" ||
    fail 'existing Applications bundle signature changed while staging the update'
  final_target_item_id="$(filesystem_item_id "$TARGET_APP")" ||
    fail 'could not recheck the existing Applications bundle item'
  [[ "$final_target_item_id" = "$TARGET_PREFLIGHT_ITEM_ID" ]] ||
    fail 'existing Applications bundle item changed while staging the update'
  BACKUP_APP="$APPLICATIONS_DIR/.LibFuturo.app.previous.$$"
  [[ ! -e "$BACKUP_APP" && ! -L "$BACKUP_APP" ]] ||
    fail 'an Applications backup path already exists'
  if check_player_running "$TARGET_EXECUTABLE"; then
    printf '%s\n' 'macos_player_install: result=deferred reason=player-running action=quit-and-rerun-build'
    exit 0
  else
    process_check_status=$?
    [[ "$process_check_status" = 1 ]] ||
      fail 'could not conclusively check whether the installed player is running'
  fi
  move_path_exclusively "$TARGET_APP" "$BACKUP_APP" ||
    fail 'could not preserve the previous local app before updating'
  moved_backup_id="$(filesystem_item_id "$BACKUP_APP")" || true
  if [[ "$moved_backup_id" != "$TARGET_PREFLIGHT_ITEM_ID" ||
        -e "$TARGET_APP" || -L "$TARGET_APP" ]]; then
    current_target_id="$(filesystem_item_id "$TARGET_APP" || true)"
    if [[ "$current_target_id" = "$TARGET_PREFLIGHT_ITEM_ID" ]]; then
      BACKUP_APP=""
    elif [[ ! -e "$TARGET_APP" && ! -L "$TARGET_APP" &&
            "$moved_backup_id" = "$TARGET_PREFLIGHT_ITEM_ID" ]]; then
      if move_path_exclusively "$BACKUP_APP" "$TARGET_APP"; then
        restored_item_id="$(filesystem_item_id "$TARGET_APP" || true)"
        [[ "$restored_item_id" = "$TARGET_PREFLIGHT_ITEM_ID" ]] && BACKUP_APP=""
      fi
    fi
    fail 'Applications bundle changed during the replacement transaction'
  fi
elif [[ -e "$TARGET_APP" || -L "$TARGET_APP" ]]; then
  fail 'Applications destination appeared while staging the first install'
fi

[[ ! -e "$TARGET_APP" && ! -L "$TARGET_APP" ]] ||
  fail 'Applications destination is occupied before candidate placement'
INSTALLED_TARGET_ITEM_ID="$STAGED_APP_ITEM_ID"
INSTALLED_NEW=1
move_path_exclusively "$STAGED_APP" "$TARGET_APP" ||
  fail 'could not install the built app bundle'
installed_item_id="$(filesystem_item_id "$TARGET_APP" || true)"
[[ "$installed_item_id" = "$INSTALLED_TARGET_ITEM_ID" ]] ||
  fail 'installed app bundle item changed during placement'
verify_installed_candidate_and_commit || fail 'installed app identity or signature is invalid'

# The candidate has passed readback. An interruption while retiring the
# previous bundle must preserve this verified app.
/bin/rm -f -- "$MOVE_EXCL_HELPER" "$MOVE_EXCL_HELPER_SOURCE" ||
  fail 'could not remove the temporary exclusive-move helper'
/bin/rmdir "$TEMP_DIR" || fail 'could not remove the empty Applications staging directory'
TEMP_DIR=""
if [[ -n "$BACKUP_APP" ]]; then
  if ! /bin/rm -rf -- "$BACKUP_APP"; then
    fail 'installed app verified but previous bundle cleanup failed'
  fi
  BACKUP_APP=""
fi

printf '%s\n' 'macos_player_install: result=pass location=~/Applications/LibFuturo.app'
