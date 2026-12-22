#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Shared survivor sweep for the desktop gate scripts. Sourced, not executed.
#
# Both gate scripts run under `set -euo pipefail`. A bare `node harness.mjs`
# would abort the script on a non-zero harness status, skipping the pgrep/kill
# sweep below it -- exactly the failure path where a leaked `--gate` Electron
# process matters. `run_gate_then_sweep` sequences the harness and the sweep
# explicitly so the sweep always runs. The `GATE_PGREP`, `GATE_KILL` and
# `GATE_SWEEP_GRACE_SECONDS` indirections exist so the negative control in
# tests/desktop/gate-sweep.test.mjs can stub them without a real Electron child.

sweep_gate_survivors() {
  local pattern="$1"
  local survivors remain
  survivors="$("${GATE_PGREP:-pgrep}" -f "$pattern" || true)"
  if [[ -z "$survivors" ]]; then
    return 0
  fi
  printf 'error: surviving --gate Electron processes: %s\n' "$survivors" >&2
  # shellcheck disable=SC2086  # split the pid list
  "${GATE_KILL:-kill}" -TERM $survivors 2>/dev/null || true
  sleep "${GATE_SWEEP_GRACE_SECONDS:-1}"
  remain="$("${GATE_PGREP:-pgrep}" -f "$pattern" || true)"
  if [[ -n "$remain" ]]; then
    # shellcheck disable=SC2086  # split the pid list
    "${GATE_KILL:-kill}" -KILL $remain 2>/dev/null || true
  fi
  return 1
}

# Run the harness command, then sweep unconditionally. Returns the harness
# status when the sweep is clean, non-zero when a survivor remains, and the
# harness status when both fail (a harness failure is the more useful signal).
run_gate_then_sweep() {
  local pattern="$1"
  shift
  local harness_status=0
  local sweep_status=0
  "$@" || harness_status=$?
  sweep_gate_survivors "$pattern" || sweep_status=$?
  if [[ "$harness_status" -ne 0 ]]; then
    return "$harness_status"
  fi
  return "$sweep_status"
}
