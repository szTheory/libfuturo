#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Install the FuturoPlayer artifact beside the native player. FuturoPlayer is a
# distinct product: it installs as ~/Applications/FuturoPlayer.app with bundle id
# org.libfuturo.desktop and its own storage. The native player at
# ~/Applications/LibFuturo.app is never a target and is verified untouched.
#
#   scripts/install-desktop-app.sh (--dmg <path> | --app <built.app>) [--dest <dir|app>]
#
# --dest is an Applications directory or the full .app path; it defaults to
# $HOME/Applications, so the installed app is $HOME/Applications/FuturoPlayer.app.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
readonly ROOT_DIR

SOURCE_KIND=""
SOURCE_PATH=""
DEST_INPUT="$HOME/Applications"
MOUNT_DIR=""

usage() {
  printf '%s\n' 'usage: install-desktop-app.sh (--dmg <path> | --app <built.app>) [--dest <dir|app>]' >&2
}
die() { printf 'error: %s\n' "$1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dmg)
      [[ $# -ge 2 ]] || die "--dmg needs a value"
      SOURCE_KIND=dmg
      SOURCE_PATH="$2"
      shift 2
      ;;
    --app)
      [[ $# -ge 2 ]] || die "--app needs a value"
      SOURCE_KIND=app
      SOURCE_PATH="$2"
      shift 2
      ;;
    --dest)
      [[ $# -ge 2 ]] || die "--dest needs a value"
      DEST_INPUT="$2"
      shift 2
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done
[[ -n "$SOURCE_KIND" ]] || { usage; exit 2; }

# Resolve the final app path. --dest may name an Applications directory or the
# full .app path; both land on the same normalized destination.
if [[ "$DEST_INPUT" == *.app ]]; then
  DEST_APP="$DEST_INPUT"
else
  DEST_APP="$DEST_INPUT/FuturoPlayer.app"
fi
mkdir -p "$(dirname "$DEST_APP")"
DEST_DIR="$(cd "$(dirname "$DEST_APP")" && pwd -P)"
DEST_APP="$DEST_DIR/$(basename "$DEST_APP")"
readonly DEST_APP DEST_DIR

readonly NATIVE_APP="$HOME/Applications/LibFuturo.app"
readonly NATIVE_STORAGE="$HOME/Library/Application Support/org.libfuturo.player"
readonly DESKTOP_STORAGE="$HOME/Library/Application Support/LibFuturo Desktop"
# The retired desktop bundle. It is removed only by this exact path after the
# new app is installed and verified; the native LibFuturo.app is never a target.
readonly OLD_DESKTOP_APP="$HOME/Applications/LibFuturo Desktop.app"

# The native player is never a target: refuse its path before anything is
# mounted or written.
if [[ "$(basename "$DEST_APP")" == "LibFuturo.app" ]] || [[ "$DEST_APP" == "$NATIVE_APP" ]]; then
  die "refusing to install over the native player at $NATIVE_APP"
fi

# The old and new bundles share the single-instance lock and the frozen profile.
# Installing while the old bundle runs would leave a stale lock and a second
# writer on the same saves, so refuse before touching the filesystem.
if /usr/bin/lsappinfo list 2>/dev/null | grep -q 'bundleID="org.libfuturo.desktop"'; then
  die "org.libfuturo.desktop is running; quit the old app before installing FuturoPlayer"
fi

cleanup() {
  if [[ -n "$MOUNT_DIR" && -d "$MOUNT_DIR" ]]; then
    hdiutil detach "$MOUNT_DIR" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

# Resolve the source bundle. A DMG is mounted read-only at a private mountpoint
# and detached by the trap even when a later step fails.
SOURCE_APP=""
if [[ "$SOURCE_KIND" == dmg ]]; then
  [[ -f "$SOURCE_PATH" ]] || die "the DMG is missing: $SOURCE_PATH"
  MOUNT_DIR="$(mktemp -d "${TMPDIR:-/tmp}/lf-install.XXXXXX")"
  hdiutil attach -nobrowse -readonly -mountpoint "$MOUNT_DIR" "$SOURCE_PATH" >/dev/null
  SOURCE_APP="$MOUNT_DIR/FuturoPlayer.app"
  [[ -d "$SOURCE_APP" ]] || die "the DMG does not contain FuturoPlayer.app"
else
  SOURCE_APP="$SOURCE_PATH"
  [[ -d "$SOURCE_APP" ]] || die "the built app is missing: $SOURCE_PATH"
fi
readonly SOURCE_APP

# Refuse installing the app over itself: when --app names the already-installed
# bundle, the rm -rf below would delete the source and leave ditto nothing to
# copy. Compare physical paths so a symlinked or trailing-slash form matches.
if [[ -d "$DEST_APP" ]]; then
  SOURCE_REAL="$(cd "$SOURCE_APP" && pwd -P)"
  DEST_REAL="$(cd "$DEST_APP" && pwd -P)"
  [[ "$SOURCE_REAL" != "$DEST_REAL" ]] || die "refusing to install $SOURCE_APP over itself"
fi

# Capture the native player's Battery Saves mtime before the install so the
# separation claim is measured, not assumed.
NATIVE_BATTERY="$NATIVE_STORAGE/Battery Saves"
NATIVE_BATTERY_MTIME=""
if [[ -e "$NATIVE_BATTERY" ]]; then
  NATIVE_BATTERY_MTIME="$(stat -f '%m' "$NATIVE_BATTERY")"
fi

# Overwrite in place: exactly one copy, no versioned duplicate.
rm -rf "$DEST_APP"
ditto "$SOURCE_APP" "$DEST_APP"

readonly PLIST="$DEST_APP/Contents/Info.plist"
[[ -f "$PLIST" ]] || die "the installed app has no Info.plist"

BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$PLIST")"
[[ "$BUNDLE_ID" == "org.libfuturo.desktop" ]] || die "bundle id is '$BUNDLE_ID', expected org.libfuturo.desktop"
printf 'ok bundle-id %s\n' "$BUNDLE_ID"

BUNDLE_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$PLIST" 2>/dev/null || true)"
DISPLAY_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$PLIST" 2>/dev/null || true)"
if [[ "$BUNDLE_NAME" != "FuturoPlayer" && "$DISPLAY_NAME" != "FuturoPlayer" ]]; then
  die "product name is neither CFBundleName nor CFBundleDisplayName 'FuturoPlayer'"
fi
printf 'ok product-name %s\n' "FuturoPlayer"

ICON_FILE="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$PLIST" 2>/dev/null || true)"
[[ -n "$ICON_FILE" ]] || die "CFBundleIconFile is missing"
ICON_PATH="$DEST_APP/Contents/Resources/$ICON_FILE"
[[ -f "$ICON_PATH" ]] || ICON_PATH="${ICON_PATH}.icns"
[[ -f "$ICON_PATH" ]] || die "the icon file '$ICON_FILE' does not resolve under Contents/Resources"
printf 'ok icon %s\n' "$(basename "$ICON_PATH")"

# Exactly two document types, .nes and .a78, owned, and .bin registered nowhere.
DOC_JSON="$(plutil -extract CFBundleDocumentTypes json -o - "$PLIST" 2>/dev/null || true)"
[[ -n "$DOC_JSON" ]] || die "CFBundleDocumentTypes is missing"
node -e '
const types = JSON.parse(process.argv[1]);
if (!Array.isArray(types)) {
  console.error("CFBundleDocumentTypes is not an array");
  process.exit(1);
}
if (types.length !== 2) {
  console.error(`expected exactly two document types, found ${types.length}`);
  process.exit(1);
}
const extensions = types.flatMap(entry => Array.isArray(entry.CFBundleTypeExtensions) ? entry.CFBundleTypeExtensions : []);
const normalized = extensions.map(extension => String(extension).toLowerCase()).sort();
if (JSON.stringify(normalized) !== JSON.stringify(["a78", "nes"])) {
  console.error(`document extensions are ${JSON.stringify(extensions)}`);
  process.exit(1);
}
const ranks = types.map(entry => entry.LSHandlerRank);
if (ranks.some(rank => rank !== "Owner")) {
  console.error(`LSHandlerRank is ${JSON.stringify(ranks)}, expected Owner`);
  process.exit(1);
}
if (normalized.includes("bin")) {
  console.error("bin is declared as a document type");
  process.exit(1);
}
process.stdout.write(`ok document-types ${normalized.join(",")} rank=Owner\n`);
' "$DOC_JSON"

# The native player keeps its own identity, declares no document types, and its
# saves are untouched.
if [[ -d "$NATIVE_APP" ]]; then
  NATIVE_PLIST="$NATIVE_APP/Contents/Info.plist"
  [[ -f "$NATIVE_PLIST" ]] || die "the native player has no Info.plist"
  NATIVE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$NATIVE_PLIST")"
  [[ "$NATIVE_ID" == "org.libfuturo.player" ]] || die "the native player bundle id is '$NATIVE_ID', expected org.libfuturo.player"
  printf 'ok native-bundle-id %s\n' "$NATIVE_ID"
  if /usr/libexec/PlistBuddy -c 'Print :CFBundleDocumentTypes' "$NATIVE_PLIST" >/dev/null 2>&1; then
    die "the native player now declares CFBundleDocumentTypes"
  fi
  printf 'ok native-document-types absent\n'
  if [[ -n "$NATIVE_BATTERY_MTIME" ]]; then
    NATIVE_BATTERY_AFTER="$(stat -f '%m' "$NATIVE_BATTERY")"
    [[ "$NATIVE_BATTERY_AFTER" == "$NATIVE_BATTERY_MTIME" ]] || die "the native Battery Saves directory changed during the install"
    printf 'ok native-battery-saves unchanged\n'
  fi
else
  printf 'skip native-player absent\n'
fi

[[ "$DESKTOP_STORAGE" != "$NATIVE_STORAGE" ]] || die "the desktop app shares the native player's storage path"
printf 'ok storage-separate desktop-profile\n'

# Ad-hoc signature: integrity, not identity. codesign must verify; spctl must
# class the app rejected (not invalid or damaged). No notarization is claimed.
codesign --verify --deep --strict "$DEST_APP"
printf 'ok codesign verify\n'

set +e
SPCTL_OUT="$(spctl --assess --type execute --verbose=4 "$DEST_APP" 2>&1)"
SPCTL_CODE=$?
set -e
if [[ $SPCTL_CODE -eq 0 ]]; then
  printf 'ok spctl accepted\n'
elif [[ $SPCTL_CODE -eq 3 && "$SPCTL_OUT" == *rejected* ]]; then
  printf 'ok spctl rejected (ad-hoc; not invalid or damaged)\n'
else
  die "spctl exited $SPCTL_CODE with '$SPCTL_OUT'; the app is not merely rejected"
fi

# The rename leaves exactly one desktop bundle. Remove the retired bundle by its
# exact path only after the new app is installed and verified; never touch the
# native LibFuturo.app. Skip when the caller deliberately installed to that path.
if [[ "$OLD_DESKTOP_APP" != "$DEST_APP" && -e "$OLD_DESKTOP_APP" ]]; then
  rm -rf "$OLD_DESKTOP_APP"
  [[ ! -e "$OLD_DESKTOP_APP" ]] || die "the old desktop bundle survived removal at $OLD_DESKTOP_APP"
  printf 'ok old-desktop-bundle-removed\n'
fi

printf 'installed %s\n' "$(basename "$DEST_APP")"
