#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
helper="$root_dir/scripts/source-worktree-fingerprint.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-api8-fingerprint.XXXXXXXX")
repo="$tmp/repo"
sentinel='libfuturo-api8-fingerprint-source-sentinel-20261111'

cleanup() {
  status=$?
  trap - 0 HUP INT TERM
  rm -rf -- "$tmp"
  exit "$status"
}
trap cleanup 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

fail() {
  printf 'muhtari_api8_source_fingerprint_controls: %s result=fail\n' "$1" >&2
  exit 1
}

if [ ! -f "$helper" ]; then
  fail 'shared fingerprint helper is missing'
fi
. "$helper"

fingerprint() {
  if fingerprint_value=$(source_worktree_fingerprint "$repo" 2>"$tmp/helper.stderr"); then
    :
  else
    if printf '%s' "${fingerprint_value-}" | grep -Fq "$sentinel" ||
       grep -Fq "$sentinel" "$tmp/helper.stderr"; then
      fail 'source sentinel escaped during a failed fingerprint call'
    fi
    cat "$tmp/helper.stderr" >&2
    return 1
  fi
  if printf '%s' "$fingerprint_value" | grep -Fq "$sentinel" ||
     grep -Fq "$sentinel" "$tmp/helper.stderr"; then
    fail 'source sentinel escaped the digest-only helper output'
  fi
  digest=$fingerprint_value
  if [ "${#digest}" -ne 64 ]; then
    fail 'helper output has an invalid SHA-256 length'
  fi
  case "$digest" in
    ''|*[!0123456789abcdef]*) fail 'helper output is not lowercase hexadecimal' ;;
  esac
  printf '%s\n' "$fingerprint_value"
}

expect_failure_without_digest() {
  if source_worktree_fingerprint "$repo" >"$tmp/failure.stdout" 2>"$tmp/failure.stderr"; then
    fail 'an incomplete source input set was accepted'
  fi
  if [ -s "$tmp/failure.stdout" ]; then
    fail 'helper emitted a digest after an input failure'
  fi
  if grep -Fq "$sentinel" "$tmp/failure.stdout" "$tmp/failure.stderr"; then
    fail 'source sentinel escaped during an input failure'
  fi
}

mkdir -p "$repo/cmake" "$repo/src" "$repo/include" "$repo/scripts" "$repo/tests"
for input in CMakeLists.txt cmake/tracked.input src/tracked.input \
    include/tracked.input scripts/tracked.input tests/tracked.input; do
  printf '%s\n' 'baseline source bytes' > "$repo/$input"
done
git -C "$repo" init -q
git -C "$repo" config user.name 'LibFuturo Test'
git -C "$repo" config user.email 'libfuturo-test@example.invalid'
git -C "$repo" config commit.gpgsign false
git -C "$repo" add -- CMakeLists.txt cmake/tracked.input src/tracked.input \
  include/tracked.input scripts/tracked.input tests/tracked.input
git -C "$repo" commit -q -m 'baseline source inputs'

baseline=$(fingerprint) || fail 'baseline fingerprint failed'
repeated=$(fingerprint) || fail 'repeat fingerprint failed'
[ "$baseline" = "$repeated" ] || fail 'unchanged source inputs produced different digests'

printf '%s\n' 'outside source roots' > "$repo/outside.txt"
outside=$(fingerprint) || fail 'fingerprint failed with an out-of-scope file'
[ "$baseline" = "$outside" ] || fail 'out-of-scope file changed the source digest'
rm -f -- "$repo/outside.txt"

printf '%s\n' 'src/ignored.input' > "$repo/.gitignore"
printf 'ignored mutation %s\n' "$sentinel" > "$repo/src/ignored.input"
ignored=$(fingerprint) || fail 'fingerprint failed with an ignored in-scope input'
[ "$baseline" != "$ignored" ] || fail 'ignored in-scope input did not change the digest'
rm -f -- "$repo/src/ignored.input" "$repo/.gitignore"
restored=$(fingerprint) || fail 'fingerprint failed after removing ignored input'
[ "$baseline" = "$restored" ] || fail 'removing ignored input did not restore the digest'

tracked_count=0
for input in CMakeLists.txt cmake/tracked.input src/tracked.input \
    include/tracked.input scripts/tracked.input tests/tracked.input; do
  tracked_count=$((tracked_count + 1))
  printf 'tracked mutation %s %s\n' "$tracked_count" "$sentinel" > "$repo/$input"
  changed=$(fingerprint) || fail 'fingerprint failed for a tracked mutation'
  [ "$baseline" != "$changed" ] || fail 'tracked mutation did not change the digest'
  git -C "$repo" add -- "$input"
  staged=$(fingerprint) || fail 'fingerprint failed for staged tracked content'
  [ "$changed" = "$staged" ] || fail 'staging changed the content fingerprint'
  printf '%s\n' 'baseline source bytes' > "$repo/$input"
  git -C "$repo" reset -q HEAD -- "$input"
  restored=$(fingerprint) || fail 'fingerprint failed after restoring tracked input'
  [ "$baseline" = "$restored" ] || fail 'restored tracked input did not restore the digest'
done

untracked_count=0
for input in cmake/UntrackedTopLevelModule.cmake cmake/nested/untracked.cmake \
    src/nested/untracked.c include/nested/untracked.h \
    scripts/nested/untracked.sh tests/nested/untracked.test; do
  untracked_count=$((untracked_count + 1))
  mkdir -p "$repo/$(dirname -- "$input")"
  printf 'untracked mutation %s %s\n' "$untracked_count" "$sentinel" > "$repo/$input"
  changed=$(fingerprint) || fail 'fingerprint failed for an untracked mutation'
  [ "$baseline" != "$changed" ] || fail 'untracked mutation did not change the digest'
  stable=$(fingerprint) || fail 'repeat fingerprint failed with an untracked input'
  [ "$changed" = "$stable" ] || fail 'unchanged untracked input produced a different digest'
  rm -f -- "$repo/$input"
  restored=$(fingerprint) || fail 'fingerprint failed after removing untracked input'
  [ "$baseline" = "$restored" ] || fail 'removing untracked input did not restore the digest'
done

rm -f -- "$repo/src/tracked.input"
expect_failure_without_digest
printf '%s\n' 'baseline source bytes' > "$repo/src/tracked.input"

ln -s "$repo/missing-target" "$repo/tests/broken-link"
expect_failure_without_digest
rm -f -- "$repo/tests/broken-link"

if [ "$(id -u)" -ne 0 ]; then
  chmod 000 "$repo/include/tracked.input"
  expect_failure_without_digest
  chmod 600 "$repo/include/tracked.input"
fi

printf 'muhtari_api8_source_fingerprint_controls: tracked=%s staged=covered untracked=%s ignored=covered stable=true outside=excluded fail-closed=true sentinel=hidden result=pass\n' \
  "$tracked_count" "$untracked_count"
