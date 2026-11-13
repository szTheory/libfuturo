#!/usr/bin/env bash

append_scoped_route_fingerprints() {
  if [[ $# -ne 3 ]]; then
    printf '%s\n' 'error: expected required-results file, GabbaBoy commit, and build-input fingerprint' >&2
    return 2
  fi

  local required_results="$1"
  local gabbaboy_commit="$2"
  local gabbaboy_fingerprint="$3"
  local unscoped_fingerprint_count

  if [[ ! -f "$required_results" ]]; then
    printf '%s\n' 'error: required-results file is missing' >&2
    return 2
  fi
  if [[ ! "$gabbaboy_commit" =~ ^[0-9a-f]{40}$ ||
        ! "$gabbaboy_fingerprint" =~ ^[0-9a-f]{64}$ ]]; then
    printf '%s\n' 'error: GabbaBoy source identity is malformed' >&2
    return 2
  fi

  unscoped_fingerprint_count="$(awk '/^source_worktree_fingerprint=/ { count++ } END { print count + 0 }' "$required_results")"
  if [[ "$unscoped_fingerprint_count" != 1 ]]; then
    printf 'error: expected one Nesturbator battery fingerprint in required results; found %s\n' \
      "$unscoped_fingerprint_count" >&2
    return 2
  fi

  awk '
    /^source_worktree_fingerprint=/ {
      sub(/^source_worktree_fingerprint=/,
        "nesturbator_battery_snapshot_source_worktree_fingerprint=")
    }
    { print }
  ' "$required_results"
  printf 'gabbaboy_source_commit=%s\n' "$gabbaboy_commit"
  printf 'gabbaboy_source_build_inputs_fingerprint=sha256:%s\n' "$gabbaboy_fingerprint"
}
