#!/usr/bin/env bash

append_scoped_route_fingerprints() {
  if [[ $# -ne 3 ]]; then
    printf '%s\n' 'error: expected battery source report, GabbaBoy commit, and build-input fingerprint' >&2
    return 2
  fi

  local battery_source_report="$1"
  local gabbaboy_commit="$2"
  local gabbaboy_fingerprint="$3"
  local unscoped_fingerprint_count
  local battery_fingerprint

  if [[ ! -f "$battery_source_report" ]]; then
    printf '%s\n' 'error: battery source report is missing' >&2
    return 2
  fi
  if [[ ! "$gabbaboy_commit" =~ ^[0-9a-f]{40}$ ||
        ! "$gabbaboy_fingerprint" =~ ^[0-9a-f]{64}$ ]]; then
    printf '%s\n' 'error: GabbaBoy source identity is malformed' >&2
    return 2
  fi

  unscoped_fingerprint_count="$(awk '/^source_worktree_fingerprint=/ { count++ } END { print count + 0 }' "$battery_source_report")"
  if [[ "$unscoped_fingerprint_count" != 1 ]]; then
    printf 'error: expected one Nesturbator battery fingerprint in source report; found %s\n' \
      "$unscoped_fingerprint_count" >&2
    return 2
  fi

  battery_fingerprint="$(sed -n 's/^source_worktree_fingerprint=//p' "$battery_source_report")"
  if [[ ! "$battery_fingerprint" =~ ^sha256:[0-9a-f]{64}$ ]]; then
    printf '%s\n' 'error: Nesturbator battery source fingerprint is malformed' >&2
    return 2
  fi

  printf 'nesturbator_battery_snapshot_source_worktree_fingerprint=%s\n' \
    "$battery_fingerprint"
  printf 'gabbaboy_source_commit=%s\n' "$gabbaboy_commit"
  printf 'gabbaboy_source_build_inputs_fingerprint=sha256:%s\n' "$gabbaboy_fingerprint"
}
