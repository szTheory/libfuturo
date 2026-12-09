#!/usr/bin/env bash
set -euo pipefail

readonly FIREFOX_VERSION='160.0'
readonly FIREFOX_ARCHIVE='firefox-160.0.tar.xz'
readonly FIREFOX_URL='https://ftp.mozilla.org/pub/firefox/releases/160.0/linux-x86_64/en-US/firefox-160.0.tar.xz'
readonly FIREFOX_SHA256='fde774e9757c8878534c05ec210db592bf6a1b244c57941ffb2e364c04f35fcd'
readonly FIREFOX_SHA256SUMS_URL='https://ftp.mozilla.org/pub/firefox/releases/160.0/SHA256SUMS'
readonly FIREFOX_SHA256SUMS_ASC_URL='https://ftp.mozilla.org/pub/firefox/releases/160.0/SHA256SUMS.asc'
readonly FIREFOX_KEY_URL='https://ftp.mozilla.org/pub/firefox/releases/160.0/KEY'
readonly MOZILLA_PRIMARY_FINGERPRINT='14F26682D0916CDD81E37B6D61B7B526D98F0353'
readonly MOZILLA_SIGNING_FINGERPRINT='827E658608679618CD349F93678E455D76767AA3'

readonly GECKODRIVER_VERSION='0.37.1'
readonly GECKODRIVER_ARCHIVE='geckodriver-v0.37.1-linux64.tar.gz'
readonly GECKODRIVER_URL='https://github.com/mozilla/geckodriver/releases/download/v0.37.1/geckodriver-v0.37.1-linux64.tar.gz'
readonly GECKODRIVER_SHA256='e815130ea95983e162ae91843b48d3a3ce991735635fce83a647afde21e09f7e'
readonly GECKODRIVER_RELEASE_API='https://api.github.com/repos/mozilla/geckodriver/releases/tags/v0.37.1'
readonly GECKODRIVER_COMMIT='3ae7e7879ac7eb3ee6c3bde6c63959b874948d9a'
readonly GECKODRIVER_COMMIT_API="https://api.github.com/repos/mozilla/geckodriver/commits/$GECKODRIVER_COMMIT"

readonly CACHE_DIR=/browser-cache/firefox-feasibility-v1
readonly EVIDENCE_DIR=/work/evidence
readonly FIREFOX_ROOT=/work/firefox
readonly GECKODRIVER_ROOT=/work/geckodriver
readonly GPG_HOME=/work/firefox-gnupg

download_once() {
  local url="$1" destination="$2"
  if ! curl --fail --location --show-error --silent --retry 0 --max-time 300 \
      "$url" --output "$destination"; then
    printf 'error: one-attempt artifact download failed: %s\n' "$url" >&2
    return 1
  fi
}

verified_cache_or_download() {
  local url="$1" cache_file="$2" expected="$3" temp_file
  if [[ -s "$cache_file" ]] && [[ "$(sha256sum "$cache_file" | cut -d ' ' -f 1)" == "$expected" ]]; then
    printf 'Verified cache hit: %s\n' "$(basename "$cache_file")"
    return
  fi
  if [[ -e "$cache_file" ]]; then
    printf 'Discarding cached archive with a mismatched digest: %s\n' "$(basename "$cache_file")"
    rm -f "$cache_file"
  fi
  temp_file="$cache_file.download"
  rm -f "$temp_file"
  download_once "$url" "$temp_file"
  if [[ "$(sha256sum "$temp_file" | cut -d ' ' -f 1)" != "$expected" ]]; then
    printf 'error: downloaded archive SHA-256 does not match the pinned release digest: %s\n' "$url" >&2
    rm -f "$temp_file"
    return 1
  fi
  mv -f "$temp_file" "$cache_file"
  printf 'Downloaded and verified archive: %s\n' "$(basename "$cache_file")"
}

mkdir -p "$CACHE_DIR" "$EVIDENCE_DIR" "$FIREFOX_ROOT" "$GECKODRIVER_ROOT" "$GPG_HOME"
chmod 700 "$GPG_HOME"

APT_SOURCES=/etc/apt/sources.list.d/ubuntu.sources
if [[ ! -f "$APT_SOURCES" ]]; then
  printf '%s\n' 'error: pinned SDK image no longer has its expected Ubuntu deb822 sources' >&2
  exit 7
fi
sed -i \
  -e 's#http://archive.ubuntu.com/#https://archive.ubuntu.com/#g' \
  -e 's#http://security.ubuntu.com/#https://security.ubuntu.com/#g' \
  "$APT_SOURCES"
timeout 300s apt-get update -qq -o Acquire::ForceIPv4=true
timeout 300s env DEBIAN_FRONTEND=noninteractive apt-get install \
  -o Acquire::ForceIPv4=true -o APT::Keep-Downloaded-Packages=true \
  -y --no-install-recommends \
  gnupg \
  libasound2t64 \
  libatk1.0-0t64 \
  libatk-bridge2.0-0t64 \
  libdbus-glib-1-2 \
  libgbm1 \
  libglib2.0-0t64 \
  libgtk-3-0t64 \
  libnss3 \
  libpango-1.0-0 \
  libx11-6 \
  libx11-xcb1 \
  libxcb1 \
  libxcomposite1 \
  libxdamage1 \
  libxext6 \
  libxfixes3 \
  libxkbcommon0 \
  libxrandr2 \
  libxrender1 \
  libxt6 \
  fontconfig \
  fonts-liberation

dpkg-query -W --showformat='${binary:Package}=${Version}\n' | LC_ALL=C sort \
  > "$EVIDENCE_DIR/firefox-runtime-packages.txt"

readonly FIREFOX_CACHE="$CACHE_DIR/$FIREFOX_ARCHIVE"
readonly GECKODRIVER_CACHE="$CACHE_DIR/$GECKODRIVER_ARCHIVE"
verified_cache_or_download "$FIREFOX_URL" "$FIREFOX_CACHE" "$FIREFOX_SHA256"
verified_cache_or_download "$GECKODRIVER_URL" "$GECKODRIVER_CACHE" "$GECKODRIVER_SHA256"

download_once "$FIREFOX_SHA256SUMS_URL" "$EVIDENCE_DIR/firefox-SHA256SUMS"
download_once "$FIREFOX_SHA256SUMS_ASC_URL" "$EVIDENCE_DIR/firefox-SHA256SUMS.asc"
download_once "$FIREFOX_KEY_URL" "$EVIDENCE_DIR/firefox-release-key.asc"
gpg --batch --homedir "$GPG_HOME" --import "$EVIDENCE_DIR/firefox-release-key.asc" \
  > "$EVIDENCE_DIR/firefox-key-import.log" 2>&1
gpg --batch --homedir "$GPG_HOME" --status-fd 3 \
  --verify "$EVIDENCE_DIR/firefox-SHA256SUMS.asc" "$EVIDENCE_DIR/firefox-SHA256SUMS" \
  3>"$EVIDENCE_DIR/firefox-manifest-signature.status" \
  2>"$EVIDENCE_DIR/firefox-manifest-signature.log"
node --input-type=module - "$EVIDENCE_DIR/firefox-manifest-signature.status" \
  "$MOZILLA_SIGNING_FINGERPRINT" "$MOZILLA_PRIMARY_FINGERPRINT" <<'NODE'
import { readFileSync } from 'node:fs';
const [statusPath, signingFingerprint, primaryFingerprint] = process.argv.slice(2);
const status = readFileSync(statusPath, 'utf8').split('\n');
const valid = status.find(line => line.startsWith('[GNUPG:] VALIDSIG '))?.split(/\s+/);
if (!valid || valid[2] !== signingFingerprint || valid.at(-1) !== primaryFingerprint) {
  throw new Error('Firefox manifest signature did not match Mozilla\'s pinned signing and primary fingerprints');
}
NODE

const_manifest_digest="$(awk '$2 == "linux-x86_64/en-US/firefox-160.0.tar.xz" { print $1 }' \
  "$EVIDENCE_DIR/firefox-SHA256SUMS")"
if [[ "$const_manifest_digest" != "$FIREFOX_SHA256" ]]; then
  printf '%s\n' 'error: signed Mozilla manifest did not bind the selected Firefox archive digest' >&2
  exit 7
fi
if [[ "$(sha256sum "$FIREFOX_CACHE" | cut -d ' ' -f 1)" != "$FIREFOX_SHA256" ]]; then
  printf '%s\n' 'error: Firefox archive failed the signed-manifest digest check' >&2
  exit 7
fi

# The detached geckodriver signature uses a Mozilla subkey revoked in 2026.
# Bind the bytes to the pinned official GitHub asset digest and verify the exact
# release commit using GitHub's commit-verification API instead of that key.
download_once "$GECKODRIVER_RELEASE_API" "$EVIDENCE_DIR/geckodriver-release.json"
download_once "$GECKODRIVER_COMMIT_API" "$EVIDENCE_DIR/geckodriver-commit.json"
node --input-type=module - "$EVIDENCE_DIR/geckodriver-release.json" \
  "$EVIDENCE_DIR/geckodriver-commit.json" "$GECKODRIVER_ARCHIVE" \
  "$GECKODRIVER_SHA256" "$GECKODRIVER_COMMIT" <<'NODE'
import { readFileSync } from 'node:fs';
const [releasePath, commitPath, archiveName, archiveDigest, commitSha] = process.argv.slice(2);
const release = JSON.parse(readFileSync(releasePath, 'utf8'));
const commit = JSON.parse(readFileSync(commitPath, 'utf8'));
const asset = release.assets?.find(item => item.name === archiveName);
if (release.tag_name !== 'v0.37.1' || asset?.digest !== `sha256:${archiveDigest}`) {
  throw new Error('GitHub release metadata did not match the pinned geckodriver asset');
}
if (commit.sha !== commitSha || commit.commit?.verification?.verified !== true ||
    commit.commit?.verification?.reason !== 'valid') {
  throw new Error('GitHub did not report the exact geckodriver release commit as validly signed');
}
NODE

tar -xJf "$FIREFOX_CACHE" -C "$FIREFOX_ROOT"
tar -xzf "$GECKODRIVER_CACHE" -C "$GECKODRIVER_ROOT"
chmod 755 "$FIREFOX_ROOT/firefox/firefox" "$GECKODRIVER_ROOT/geckodriver"
if ldd "$FIREFOX_ROOT/firefox/firefox" | grep -q 'not found'; then
  printf '%s\n' 'error: Firefox has unresolved runtime libraries in the pinned SDK image' >&2
  exit 7
fi
if [[ "$("$FIREFOX_ROOT/firefox/firefox" --headless --version)" != "Mozilla Firefox $FIREFOX_VERSION" ]]; then
  printf '%s\n' 'error: Firefox binary reported a version different from the pinned release' >&2
  exit 7
fi
GECKODRIVER_VERSION_OUTPUT="$("$GECKODRIVER_ROOT/geckodriver" --version | sed -n '1p')"
if [[ "$GECKODRIVER_VERSION_OUTPUT" != "geckodriver $GECKODRIVER_VERSION "* ]]; then
  printf '%s\n' 'error: geckodriver binary reported a version different from the pinned release' >&2
  exit 7
fi

export LIBFUTURO_FIREFOX_BINARY="$FIREFOX_ROOT/firefox/firefox"
export LIBFUTURO_FIREFOX_BUILD_ID="$(sed -n 's/^BuildID=//p' "$FIREFOX_ROOT/firefox/application.ini" | head -1)"
export LIBFUTURO_FIREFOX_SHA256="$FIREFOX_SHA256"
export LIBFUTURO_GECKODRIVER="$GECKODRIVER_ROOT/geckodriver"
export LIBFUTURO_GECKODRIVER_SHA256="$GECKODRIVER_SHA256"
export LIBFUTURO_GECKODRIVER_COMMIT="$GECKODRIVER_COMMIT"
export LIBFUTURO_GECKODRIVER_VERSION="$GECKODRIVER_VERSION"
export LIBFUTURO_FIREFOX_FEASIBILITY_REPORT="$EVIDENCE_DIR/firefox-feasibility.json"
export LIBFUTURO_FIREFOX_RUNTIME_PACKAGES="$EVIDENCE_DIR/firefox-runtime-packages.txt"
export LIBFUTURO_FIREFOX_RELEASE_METADATA="$EVIDENCE_DIR/geckodriver-release.json"
export LIBFUTURO_FIREFOX_COMMIT_METADATA="$EVIDENCE_DIR/geckodriver-commit.json"
export LIBFUTURO_CONSUMER_DIR=/work/consumer-build/artifacts
export LIBFUTURO_HOST_SAVES_FIXTURE=/work/consumer-build/artifacts/host-saves-fixture.a78
export LIBFUTURO_SOURCE_REVISION LIBFUTURO_SDK_IMAGE LIBFUTURO_SDK_PLATFORM
node /src/tests/browser/firefox-feasibility.mjs
