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

cat > "$TMP_DIR/battery-source-report.txt" <<EOF
format=libfuturo-source-battery-fresh-process-snapshot-v1
source_worktree_fingerprint=sha256:${BATTERY_FINGERPRINT}
fresh-process-result=passed
EOF

append_scoped_route_fingerprints \
  "$TMP_DIR/battery-source-report.txt" "$COMMIT" "$GABBABOY_FINGERPRINT" \
  > "$TMP_DIR/identity.txt"

grep -Fqx \
  "nesturbator_battery_snapshot_source_worktree_fingerprint=sha256:${BATTERY_FINGERPRINT}" \
  "$TMP_DIR/identity.txt"
grep -Fqx "gabbaboy_source_commit=${COMMIT}" "$TMP_DIR/identity.txt"
grep -Fqx \
  "gabbaboy_source_build_inputs_fingerprint=sha256:${GABBABOY_FINGERPRINT}" \
  "$TMP_DIR/identity.txt"
if [[ "$(wc -l < "$TMP_DIR/identity.txt" | tr -d ' ')" != 3 ]]; then
  printf '%s\n' 'error: identity helper emitted fields outside the scoped fingerprints' >&2
  exit 1
fi
if grep -Fqx 'source_worktree_fingerprint=sha256:'"$BATTERY_FINGERPRINT" "$TMP_DIR/identity.txt"; then
  printf '%s\n' 'error: output retained the ambiguous fingerprint field' >&2
  exit 1
fi

for invalid_case in missing duplicate malformed_battery malformed_gabbaboy; do
  cp "$TMP_DIR/battery-source-report.txt" "$TMP_DIR/invalid.txt"
  invalid_commit="$COMMIT"
  invalid_fingerprint="$GABBABOY_FINGERPRINT"
  case "$invalid_case" in
    missing)
      sed -i.bak '/^source_worktree_fingerprint=/d' "$TMP_DIR/invalid.txt"
      ;;
    duplicate)
      printf 'source_worktree_fingerprint=sha256:%s\n' "$BATTERY_FINGERPRINT" \
        >> "$TMP_DIR/invalid.txt"
      ;;
    malformed_battery)
      sed -i.bak 's/^source_worktree_fingerprint=.*/source_worktree_fingerprint=not-a-sha256-digest/' \
        "$TMP_DIR/invalid.txt"
      ;;
    malformed_gabbaboy)
      invalid_fingerprint='not-a-sha256-digest'
      ;;
  esac
  if append_scoped_route_fingerprints \
      "$TMP_DIR/invalid.txt" "$invalid_commit" "$invalid_fingerprint" \
      > /dev/null 2>&1; then
    printf 'error: %s identity control unexpectedly passed\n' "$invalid_case" >&2
    exit 1
  fi
done

printf 'verification_identity_fields: scopes=nesturbator-battery,gabbaboy-build-inputs result=pass\n'
printf 'verification_identity_fields_controls: missing,duplicate,malformed-battery,malformed-gabbaboy=rejected result=pass\n'
