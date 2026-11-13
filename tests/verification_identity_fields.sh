#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly ROOT_DIR
. "$ROOT_DIR/scripts/verification-identity-fields.sh"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/libfuturo-identity-fields.XXXXXX")"
readonly TMP_DIR
trap 'rm -rf "$TMP_DIR"' EXIT

readonly COMMIT='0123456789abcdef0123456789abcdef01234567'
readonly BATTERY_FINGERPRINT='aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
readonly GABBABOY_FINGERPRINT='bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'

cat > "$TMP_DIR/required-results.tsv" <<EOF
result=passed
source_worktree_fingerprint=sha256:${BATTERY_FINGERPRINT}
other_route_source_worktree_fingerprint=sha256:${GABBABOY_FINGERPRINT}
EOF

append_scoped_route_fingerprints \
  "$TMP_DIR/required-results.tsv" "$COMMIT" "$GABBABOY_FINGERPRINT" \
  > "$TMP_DIR/identity.txt"

grep -Fqx 'result=passed' "$TMP_DIR/identity.txt"
grep -Fqx \
  "nesturbator_battery_snapshot_source_worktree_fingerprint=sha256:${BATTERY_FINGERPRINT}" \
  "$TMP_DIR/identity.txt"
grep -Fqx \
  "other_route_source_worktree_fingerprint=sha256:${GABBABOY_FINGERPRINT}" \
  "$TMP_DIR/identity.txt"
grep -Fqx "gabbaboy_source_commit=${COMMIT}" "$TMP_DIR/identity.txt"
grep -Fqx \
  "gabbaboy_source_build_inputs_fingerprint=sha256:${GABBABOY_FINGERPRINT}" \
  "$TMP_DIR/identity.txt"
if grep -Fqx 'source_worktree_fingerprint=sha256:'"$BATTERY_FINGERPRINT" "$TMP_DIR/identity.txt"; then
  printf '%s\n' 'error: output retained the ambiguous fingerprint field' >&2
  exit 1
fi

for invalid_case in missing duplicate malformed; do
  cp "$TMP_DIR/required-results.tsv" "$TMP_DIR/invalid.tsv"
  invalid_commit="$COMMIT"
  invalid_fingerprint="$GABBABOY_FINGERPRINT"
  case "$invalid_case" in
    missing)
      sed -i.bak '/^source_worktree_fingerprint=/d' "$TMP_DIR/invalid.tsv"
      ;;
    duplicate)
      printf 'source_worktree_fingerprint=sha256:%s\n' "$BATTERY_FINGERPRINT" \
        >> "$TMP_DIR/invalid.tsv"
      ;;
    malformed)
      invalid_fingerprint='not-a-sha256-digest'
      ;;
  esac
  if append_scoped_route_fingerprints \
      "$TMP_DIR/invalid.tsv" "$invalid_commit" "$invalid_fingerprint" \
      > /dev/null 2>&1; then
    printf 'error: %s identity control unexpectedly passed\n' "$invalid_case" >&2
    exit 1
  fi
done

printf 'verification_identity_fields: scopes=nesturbator-battery,gabbaboy-build-inputs result=pass\n'
printf 'verification_identity_fields_controls: missing,duplicate,malformed=rejected result=pass\n'
