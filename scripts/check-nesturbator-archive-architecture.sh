#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  printf 'usage: %s <static-archive> <expected-architecture>\n' "$0" >&2
  exit 2
fi
archive=$1
expected=$2
if [[ ! -f "$archive" || ( "$expected" != arm64 && "$expected" != x86_64 ) ]]; then
  printf 'archive architecture check: invalid input\n' >&2
  exit 2
fi
actual=$(lipo -archs "$archive" 2>&1) || {
  printf 'archive architecture check: unreadable Mach-O archive\n' >&2
  exit 1
}
if [[ "$actual" != "$expected" ]]; then
  printf 'archive architecture check: expected=%s actual=%s result=refused\n' \
    "$expected" "$actual" >&2
  exit 1
fi
printf 'nesturbator_archive_architecture: expected=%s actual=%s result=pass\n' \
  "$expected" "$actual"
