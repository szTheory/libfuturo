---
phase: 11-mac-browser-player-and-qualification
audited: 2026-11-21
status: open_threats
asvs_level: 1
threats_total: 16
threats_closed: 15
threats_open: 0
accepted_risks: 0
block_on: high
---

# Phase 11 Security Review

**Current disposition:** `OPEN_THREATS`. Fifteen of 16 registered threats are closed; T-11-13 remains open at medium severity and is non-blocking under `block_on: high`. In this report, `threats_open: 0` counts only threats at or above the blocking threshold. T-11-13 is neither closed nor accepted.

**Current qualification status addendum (2026-11-22):** The maintainer clarified that the earlier screenshot was old and that this Mac has a GUI. The prior Crashpad denial was specific to the ordinary shell sandbox. The pinned temporary-profile native route has now passed 10/10, and the separate API 8 route passed 8/8; see [final local qualification](evidence/11-local-qualification.md). This security audit remains a source/test review and does not record OS-dialog state or prove system-Keychain isolation. No system Keychain change was made.

**Initial 2026-11-21 verdict (superseded by the current follow-up below):** The planned source mitigations were verified at that point. This was a source and focused-test audit; it did not replace fresh native browser qualification. No hosted, hardware, speaker, publication, tag, or release evidence was claimed.

## Post-audit fixes

| Threat | Disposition | Evidence |
|---|---|---|
| T-11-05 — unbounded queued audio and stale lifecycle continuation | Closed | Scheduled audio is limited to eight nodes and a 160 ms lookahead. Hiding/page exit invalidate a pending start. A delayed explicit audio resume captures its original `AudioContext` and can suspend it only if that same context still belongs to a paused/hidden session with no new start pending. The Stop/reopen regression confirms a late continuation cannot suspend the new session. [Controller](../../../../../../examples/web-player/player.mjs) · [Regression](../../../../../../tests/browser/mac-player-host.test.mjs) |
| T-11-06 — queued Reset/Select surviving blur and hidden console controls | Closed | Canvas/window blur clear held keys and pending console switches. `.console-actions[hidden]` overrides the component flex rule, and tests cover empty, running, and paused visibility. [Controller](../../../../../../examples/web-player/player.mjs) · [Styles](../../../../../../examples/web-player/player.css) · [Tests](../../../../../../tests/browser/mac-player-host.test.mjs) |
| T-11-07 — process identity confusion and unsafe zoom keystrokes | Closed in source and evidence contract | System Events process lookup, activation, and restoration use `unix id`, which its installed scripting dictionary defines as the native PID; `id` is a distinct unique process-object ID. The harness captures the pre-launch PID, each Cmd+ checks that exact browser PID immediately before sending, and cleanup restores only the existing pre-launch PID after retiring Chrome. The validator requires restoration evidence. Source-contract and validator negative-control tests cover these requirements. [Harness](../../../../../../tests/browser/mac-player.mjs) · [System Events dictionary](/System/Library/CoreServices/System%20Events.app/Contents/Resources/SystemEvents.sdef) · [Validator](../../../../../../tests/browser/mac-player-evidence.mjs) · [Tests](../../../../../../tests/browser/mac-player-build.test.mjs) |
| T-11-08 — report mutation and missing evidence validation | Closed | The wrapper copies the build report byte-for-byte and records the preserved asset path in a sidecar. Evidence validation requires native macOS/arm64 host identity, the exact SDK image/platform tuple, expected MIME for all served files including `application/wasm`, and restoration of the pre-launch foreground process; focused negative controls reject mismatches. The reconstructed historical report pair matched the previously recorded browser-bound digest and passed the validator before the focus-restoration requirement was added. It lacks that new field and is rejected by the current validator, so it remains historical evidence only. [Wrapper](../../../../../../scripts/check-browser-host-worktree.sh) · [Validator](../../../../../../tests/browser/mac-player-evidence.mjs) · [Tests](../../../../../../tests/browser/mac-player-evidence.test.mjs) |

## Remaining planned mitigations

The audit also rechecked T-11-01 through T-11-04 and T-11-09, T-11-10, and the security-control coverage row. Existing isolation, size limits, refusal behavior, local-content privacy, fixed asset serving, report identity, and dependency/license boundaries remain present. No further mitigation gap was found in the current source.

## Historical runtime evidence boundary (before the final native rerun)

A visible Chrome for Testing smoke run without a recorded mock-keychain mode is time-adjacent to the Keychain dialog reported by the maintainer at about 06:05 local on 2026-11-21, but the screenshot's process attribution remains **unknown**; the maintainer is unsure of the timing. A later visible smoke used `--use-mock-keychain`, a temporary `HOME`, and a unique profile. It fetched fixed assets but timed out before Wasm runtime readiness; its report did not record whether a Keychain dialog appeared. The source review cannot prove the screenshot's exact process or that keychain state was untouched. Respect the standing stop: cancel the dialog if it is still present, never reset/default the system keychain, and do not launch native Chrome again until the dialog source and isolation path are diagnosed. Docker headless API 8 evidence does not replace the native visible-browser/zoom check.

The saved Mac 10/10 report discussed in this section is historical and bound to source tree `f4202a07f4efe327fd9289177a4270ce1d553ca2`. It does not include the later post-audit fixes or process-restoration evidence field, so the current validator rejects it as current qualification. The final current-source qualification is separate; hosted exact-source evidence remains pending its authorized source/ref/workflow/artifact binding.

## Follow-up audit — 2026-11-21

**Initial follow-up disposition (superseded below):** This review originally recorded T-11-13 and T-11-14 as closed after Plan 11-05. The later bounded-process review reopened T-11-13 because it could not prove the Docker CLI exits when no close event is observed; T-11-14 remains closed:

| Threat | Closure evidence |
|---|---|
| T-11-13 — cleanup could treat a Docker inspection error as proof of retirement | The readiness helper gives each attempted run a private `--cidfile` under its mode-0700 run directory. `docker-container-cleanup.mjs` accepts only the generated cidfile name, requires a regular non-symlink file containing a full Docker ID, lists all full IDs, removes only that returned ID, then confirms absence with a second successful list. Missing/malformed cidfiles, list/daemon errors, and remaining IDs stay unconfirmed. Container process `spawn` is distinguished from later child-process errors, and the TERM/KILL/close wait has a fixed upper bound. Worker reports are read only after all recorded containers are confirmed retired. If retirement remains unknown, the report says `unknown` or `failed`, not `not-run`. A later child error alone cannot downgrade a successful final exit. |
| T-11-14 — native smoke and qualification modes bypassed the recorded safety stop | The shell route exits before repository and host preflight for `--smoke`/`--qualify`; direct Node runner invocation also exits at the first statement of `main`, before environment/platform checks or browser spawn. Neither gate is controlled by an environment variable. |

Focused local source contracts passed 53/53, including direct-entry safety-stop checks, Docker cidfile cleanup, bounded process termination, outcome preservation, and existing Mac player build/host contracts. The auditor itself ran no tests, browser, or Docker commands and made no file changes. This is a source-level security result only: it does not identify the screenshot's source or authorize native launch, and it does not qualify the player or rendered UI. Docker's [official `--cidfile` reference](https://docs.docker.com/reference/cli/docker/container/run/#capture-container-id---cidfile) documents that the CLI creates a new file for the container ID and errors if that file already exists.

## Current follow-up — 2026-11-21

**Current verdict:** `OPEN_THREATS` — 15/16 registered threats closed, with one **medium, non-blocking** issue under `block_on: high`. The zero `threats_open` frontmatter count means no blocking threats remain; it does not mean the medium issue is closed.

| Threat | Disposition | Current evidence |
|---|---|---|
| T-11-13 — Docker CLI may remain alive when its close event is never observed | **Open, medium, non-blocking.** Both Docker routes use the shared bounded wait, send TERM/KILL, destroy pipes and unref the child at the final deadline. Reports distinguish observed close from close-wait expiry and do not invent an exit signal. The failure path still has no positive process-exit observation if no `close` event arrives, so source cannot guarantee the Docker CLI itself exited. In the current isolated API 7 diagnostic, both actual Docker CLI close events were observed and both run-owned containers were confirmed absent; this proves that run’s cleanup, not the exceptional no-close path. The test suite covers the bounded timeout behavior. |
| T-11-14 — native smoke/qualification bypasses the safety stop | **Closed.** Shell `--smoke`/`--qualify` and direct Node runner invocation fail before host checks or browser spawn. The literal stop has no environment-variable bypass, and source-contract tests assert ordering. |

Current focused checks pass 54/54; shell/Node syntax and `git diff --check` pass. The current-source API 7 headless report is local Linux/amd64 diagnostic evidence only. It records one pinned Headless Chrome launch inside a `--network none` container, readiness and generated-fixture admission, observed Docker CLI close events, confirmed container retirement, and `native_mac_qualification: not-run` / `rendered_ui_signoff: not-run`. No native Chrome or Keychain operation was run in this continuation. The screenshot's process attribution remains unknown. The standing stop remains: cancel any open dialog; never reset/default the system keychain; do not relaunch native Chrome until its source and safe isolation path are resolved.
