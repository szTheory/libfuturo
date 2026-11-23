---
phase: 10-api-7-web-package-and-relocated-consumer
verified: 2026-11-23T00:59:10Z
status: passed
score: 4/4 must-have truths verified
covered_files:
  - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-01-PLAN.md
  - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-01-SUMMARY.md
  - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-02-PLAN.md
  - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-02-SUMMARY.md
  - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/10-VALIDATION.md
  - .planning/workstreams/browser-host/phases/10-api-7-web-package-and-relocated-consumer/evidence/10-final-route.md
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/12.1-REVIEW.md
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/12.1-VALIDATION.md
  - .planning/workstreams/browser-host/phases/12.1-fix-localized-picker-status-at-320-css-pixels/evidence/mac-player-run/mac-player-qualification.json
  - build/browser-host-worktree/all-20261122T202927Z-70627/api7-package/consumer-report.json
  - build/browser-host-worktree/all-20261122T202927Z-70627/api8-browser/browser-qualification.json
  - build/browser-host-worktree/all-20261122T202927Z-70627/api8-browser/canonical-route-report.json
  - build/browser-host-worktree/all-20261122T202927Z-70627/api8-browser/consumer-report.json
  - scripts/check-browser-host-worktree.sh
covered_digest: "v4:sha256:7222d5a8454f57e6bc14b836c2149499949a6fb70134acb23481304b070fc97a"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 4/4
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
human_verification: []
---

# Phase 10: API 7 Web Package and Relocated Consumer Verification

**Phase goal:** An integrator can build and consume the exact API 7 Web package from a moved installation prefix through the public LibFuturo API.
**Verified:** 2026-11-23T00:59:10Z  
**Status:** passed  
**Refresh:** The prior 4/4 report became stale when the shared worktree wrapper gained a foreground-app preflight for native Mac routes. This refresh verifies that narrow change from saved Phase 12.1 evidence and source inspection. It does not rerun Phase 10 package/browser routes or `scripts/check.sh`.

## Goal achievement

| # | Observable truth | Status | Evidence |
|---|---|---|---|
| 1 | The pinned API 7 Web package has a distinct identity, exact accepted profile/configuration and capabilities; API 8 retains its existing identity, profile set and behavior. | ✓ VERIFIED | The preserved canonical report records API 7 Muhtari 0.10.0/source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, API 7/ABI 1/behavior 6 and only `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default`. The same route records API 8 v0.12.0 and its NTSC/PAL profiles. The API 7 consumer report and API 8 qualification are separate and share the recorded Phase 10 snapshot identity. |
| 2 | A downstream consumer links from the relocated prefix and exercises the public API, generated fixture, input/profile/capability limits and mismatch refusals while checkout/build/staging paths are denied. | ✓ VERIFIED | The API 7 report records relocated headers and archives, 16 input cases, guest-visible Reset/Select oracles, unsupported media-copy/snapshot capability, refusal of API 8/PAL identities, and continued live session after refusal. The container mount and compile/link path checks are recorded in [10-final-route.md](evidence/10-final-route.md). |
| 3 | One canonical route validates the API 7 package and consumer before the complete API 8 eight-scenario regression, with local/hosted evidence bound to its source and artifacts. | ✓ VERIFIED | The canonical route report has status `canonical-api7-api8-browser-route-pass`, API 7 pass and API 8 pass, each bound to snapshot `b700106b213bc5881614bd66d533e698990c30e2` / tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`. All eight API 8 scenarios passed on attempt one; the current Phase 10 workflow contract run passed 13/13. Hosted qualification remains pending because no exact tested-source/authorized-ref/workflow/artifact run is bound. |
| 4 | Snapshot verification isolates the shared worktree and preserves the stopped Firefox decision. | ✓ VERIFIED | The wrapper creates and executes a synthetic snapshot; the saved route binds its synthetic revision/tree separately from checkout HEAD. The current wrapper's new foreground check is limited to `mac-player` and `mac-player-smoke`, before cache/snapshot/Docker setup; the Phase 12.1 regression contract and native route validate that preflight. API 7 and `all` routes do not enter that conditional. Firefox remains stopped at its recorded single attempt with zero retries. |

**Score:** 4/4 truths verified; no behavior-unverified truths.

## Required artifacts

`verification.fingerprint` checked the phase plans and summaries plus the current wrapper and saved route/closure evidence. GSD's artifact checks passed all plan-declared artifacts: 3/3 for Plan 10-01 and 5/5 for Plan 10-02. The Phase 10 route reports and Phase 12.1 evidence are present and substantive; the consumer, canonical runner and contract tests are connected and exercised by their recorded routes/checks.

## Key links

| Link | Status | Evidence |
|---|---|---|
| CMake package metadata generation → `cmake/libfuturoWebConfig.cmake.in` | ✓ VERIFIED | GSD key-link check passed; template exports the API-specific identity consumed by the package report. |
| Relocated API 7 package → public consumer executable | ✓ VERIFIED through dedicated API 7 project | The generic `tests/installed-consumer/CMakeLists.txt` does not directly reference the API 7 source (the mechanical link query reported this accurately). The dedicated `tests/installed-consumer/api7-web-consumer/CMakeLists.txt` references `../muhtari_api7_web_consumer.c`, checks exact installed identity, and links `libfuturo::web`; the isolated API 7 route compiled and ran it from the relocated prefix. |
| Snapshot wrapper → package route and workflow checks → route contract | ✓ VERIFIED | The wrapper invokes `scripts/check-browser-package.sh`; `tests/browser/workflow-contract.test.mjs` covers route ordering and report requirements. |

## Behavior and evidence refresh

| Behavior | Existing evidence | Result |
|---|---|---|
| API 7 package identity, relocation, public consumer and refusal controls | Phase 10 canonical route API 7 report, same-snapshot API 8 reports and [10-final-route.md](evidence/10-final-route.md) | PASS; preserved, not rerun. |
| API 8 regression | Phase 10 canonical API 8 qualification JSON | PASS; eight scenarios, all on attempt one. |
| Native Mac preflight ordering on the shared wrapper | Phase 12.1 focused host/build suite and [review](../12.1-fix-localized-picker-status-at-320-css-pixels/12.1-REVIEW.md) | PASS; 45/45 focused checks. The contract checks foreground access before cache, snapshot and Docker work. |
| Current-source Mac wrapper route | Phase 12.1 source-bound qualification JSON | PASS; 10/10 on its Mac snapshot. This is evidence for the native route and preflight, not a requalification of the Phase 10 API 8 route. |

Source inspection confirms the new preflight is a Mac-only branch at the top of `scripts/check-browser-host-worktree.sh`; the `all` and `api7-package` routes bypass it. The change therefore resolves the stale wrapper fingerprint without changing either package contract. Phase 10 Nyquist validation remains compliant and now records the reused closure evidence.

No full suite, long package/browser route, or hosted CI run was repeated. No user UAT is required for this infrastructure/package phase. The local Linux/amd64 evidence ran under emulation on macOS arm64 and is not native Linux or hosted evidence. Hosted exact-source binding remains pending; Firefox remains stopped. No hardware, release, or publication claim is made.

## Requirements coverage

| Requirement | Status | Evidence |
|---|---|---|
| BUILD-05 | ✓ SATISFIED | Exact API 7 package identity and unchanged API 8 identity are recorded in the canonical route reports. |
| HOST-11 | ✓ SATISFIED | Relocated API 7 public consumer, fixture/oracles, path isolation, capability/input checks and mismatch refusals are recorded in the consumer report. |
| CI-03 | ✓ SATISFIED | Canonical API 7 → API 8 route and 13/13 route contract evidence; hosted status correctly remains pending without exact binding. |

No other Phase 10 requirement mappings are orphaned. CONTEXT decision coverage had no trackable decisions.

## Anti-patterns

No unreferenced `TBD`, `FIXME` or `XXX` debt markers were found in the phase implementation files inspected. The `XXXXXX` matches in `mktemp` templates are temporary-name templates, not placeholder debt.

## Human verification

None. The phase is infrastructure/package work; its observable acceptance criteria have automated route and contract evidence. No user judgment is needed to establish the recorded result.

## Gaps summary

No Phase 10 goal gaps remain. Hosted exact-source qualification is still pending by design until the exact tested source, authorized ref, workflow and artifacts are bound. This is a qualification boundary, not an unverified local package result.

---
Verified: 2026-11-23T00:59:10Z  
Verifier: the agent (gsd-verifier)
