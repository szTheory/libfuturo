---
phase: 01-muhtari-emscripten-package-and-consumer
verified: 2026-11-10T23:16:53Z
status: passed
score: 3/3 must-haves verified
covered_files:
  - .planning/workstreams/browser-host/phases/01-muhtari-emscripten-package-and-consumer/01-01-PLAN.md
  - .planning/workstreams/browser-host/phases/01-muhtari-emscripten-package-and-consumer/01-01-SUMMARY.md
  - .planning/workstreams/browser-host/phases/01-muhtari-emscripten-package-and-consumer/01-02-PLAN.md
  - .planning/workstreams/browser-host/phases/01-muhtari-emscripten-package-and-consumer/01-02-SUMMARY.md
  - CMakeLists.txt
  - cmake/MuhtariProbe.cmake
  - cmake/libfuturoWebConfig.cmake.in
  - docs/muhtari-session-fixture.md
  - scripts/check-browser-package.sh
  - scripts/probe-process-tree-cleanup.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/synthetic.c
  - tests/browser/cdp.mjs
  - tests/installed-consumer/muhtari_fixture.h
  - tests/installed-consumer/muhtari_oracle.h
  - tests/installed-consumer/muhtari_snapshot_fixture.h
  - tests/web-consumer/CMakeLists.txt
  - tests/web-consumer/consumer-host.js
  - tests/web-consumer/consumer.c
  - tests/web-consumer/consumer.html
  - tests/web-package/CMakeLists.txt
  - tests/web-package/snapshot_identity_probe.c
  - tests/web-package/snapshot_identity_probe.cjs
covered_digest: "v4:sha256:6239f167615212cd73a6eec0dcbf38e5edbb0ccb8287641fb4439933c06e1ec7"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: "3/3"
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 1
  total: 13
  not_honored:
    - D-01
    - D-02
    - D-03
    - D-04
    - D-05
    - D-06
    - D-07
    - D-08
    - D-10
    - D-11
    - D-12
    - D-13
---

# Phase 1: Muhtari Emscripten Package and Consumer Verification

**Phase Goal:** Deliver an opt-in Muhtari-only Emscripten package for the exact released Muhtari v0.11.1/API 8 profile, plus a separate public C consumer built from installed and relocated artifacts. The consumer links final JavaScript/WebAssembly and starts in one pinned Chromium build over loopback HTTP, proving expected profile/build identity and rejecting a mismatched identity before content load.

**Verified:** 2026-11-10T23:16:53Z
**Status:** passed
**Re-verification:** Yes — refreshed source identity and acceptance evidence against the final exact candidate. The original report had no carried gaps; no regression was found.

## Source Identity and Evidence

The clean isolated candidate is commit `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, tree `665c6e7a0e5e002b321687e9a774e78755a8d9b9`. Its browser report classifies the built source as `archived-head`; the candidate checkout was clean. The planning checkout has a different HEAD and is not claimed as the tested build source. All files covered by this report were compared byte-for-byte with the candidate checkout.

The original Phase 1 candidate `a28cccd03bc47e0b066aca668c99e00a6b45d85a` passed its assigned browser and native checks. Those results remain historical. The current candidate's complete canonical browser and native checks supersede them for the current source without another build or CI run. The current exact-source report and hosted results are also recorded in [Phase 3 hosted evidence](../03-browser-qualification-and-linux-ci/03-HOSTED-EVIDENCE.md).

Current local evidence in the isolated candidate's ignored build directory:

- `build/browser-package/20261110T215551Z-39240/evidence/compile-route.log` — Muhtari-only graph/export controls pass; package compile result binds source `51a639c`, API 8, and the exact Muhtari revision.
- `build/browser-package/20261110T215551Z-39240/evidence/consumer-report.json` — relocated public-header-only consumer build passes; JavaScript SHA-256 `b5e8c37e684246138eb57f2b1d2e0e5aeb8f6a64312bb6202cfa72f55310032d` and WebAssembly SHA-256 `9b003f72b4ae28a482549f9b3ef324bd29ed05dde190035b2e1488f7bff80be5`.
- `build/browser-package/20261110T215551Z-39240/evidence/browser-qualification.json` — `qualification-pass`; all seven scenarios pass on attempt 1 with no retries. The aggregate digest is `abc027be7239a2a0cdf04a003b29145c1328f5490004811ad4ddfa75ea6c4d96`.
- `build/check/ctest-output.log` and `build/check/required-results.tsv` — the native route passes 40/40 CTests and all 51/51 required result rows.

The exact package identity is Muhtari v0.11.1, API 8, source revision `d58f125297c4d63a7a8108112a5eafff6f53a76a`, profile `muhtari-ntsc-v2`, and configuration `muhtari-ntsc-battery-diagnostic`. The package report also binds the digest-pinned Emscripten 7.0.0 Linux/amd64 SDK and Chrome for Testing 157.0.8103.50 with its verified archive digest.

## Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | BUILD-01: the opt-in Emscripten package builds the exact Muhtari API 8 adapter without Nesturbator, while the native default and required checks remain intact. | ✓ VERIFIED | The early `LIBFUTURO_BUILD_WEB` branch requires Emscripten and API 8 before native-only setup; `web_package_graph` and `web_package_export` pass and inspect the configure/build graph, archive symbols and relocation. The same candidate's native command passes 40/40 CTests and 51/51 required rows. |
| 2 | BUILD-02: a public C consumer configures and links the distinct browser package from installed, relocated artifacts, using only the public LibFuturo API and exact Muhtari pin. | ✓ VERIFIED | `consumer-report.json` records a passing relocated public-header-only build. Package and consumer CMake checks require both imported archives, headers and configs to resolve under the moved prefix and reject native/Nesturbator targets. The browser identity scenario executes this consumer. |
| 3 | BUILD-03: the final JavaScript/WebAssembly consumer runs in the selected browser; the positive package identity succeeds and a deliberate mismatch is refused before content access. | ✓ VERIFIED | The current candidate aggregate's `identity` scenario passes. Its positive browser result matches the package/profile/core/API/build identity and creates/destroys an instance without loading content. The mismatch result is non-success and records `load_called:false` and `content_accessed:false`. Served JS/Wasm hashes are bound in the browser report. |

**Score:** 3/3 truths verified (0 present, behavior-unverified).

## Artifacts and Wiring

| Artifact | Verification |
|---|---|
| `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `src/synthetic.c`, `src/muhtari_adapter.c` | Substantive, connected to the opt-in browser target. The browser branch reuses the selected Muhtari adapter and shared dispatcher, then checks its recursively collected graph and archive for Nesturbator references. |
| `cmake/libfuturoWebConfig.cmake.in` | Exports and validates the distinct `libfuturo::web` target, colocated Muhtari package, exact revision/profile/configuration, and archive paths under the install prefix. |
| `tests/web-package/CMakeLists.txt` | Wired CMake controls verify the configured graph and relocated package export; both controls pass in the final compile route. |
| `tests/web-package/snapshot_identity_probe.c` and `.cjs` | Wired cross-runtime snapshot-identity control; the package route confirms distinct Wasm instance identity and the documented battery-backed restore behavior. |
| `tests/web-consumer/CMakeLists.txt`, `consumer.c`, `consumer.html`, and `consumer-host.js` | The consumer links `libfuturo::web`; the page initializes the host, starts the generated module, and collects positive/mismatch results. The browser route checks actual loaded outputs, identities and digests. |
| `tests/browser/cdp.mjs`, `scripts/check-browser-package.sh` | The canonical script builds, installs and relocates the package, starts the local server and pinned browser in the same container/network namespace, and applies positive and refusal assertions. The driver uses Node built-ins rather than an added browser automation package. |

### Key Links and Data Flow

| From | To | Via | Status |
|---|---|---|---|
| `CMakeLists.txt` | `libfuturo_web` and `muhtari::muhtari` | Opt-in Emscripten branch and exact Muhtari probe | ✓ WIRED |
| Installed web package | Public consumer | Relocated `libfuturo::web` target and colocated archives/config | ✓ WIRED |
| Public consumer | Browser page | Final JavaScript/WebAssembly loaded over loopback HTTP | ✓ WIRED |
| Browser identity scenario | Package identity contract | Positive create/destroy and mismatch-before-load checks | ✓ WIRED |

The browser report contains actual JS/Wasm artifact digests and the output values from the browser page. Its generated fixture metadata is identity-only; raw fixture bytes are not included in the report or loaded in the Phase 1 identity scenario.

## Behavioral Evidence and Test Quality

| Check | Result |
|---|---|
| `web_package_graph` and `web_package_export` | Both pass in the final exact-candidate compile route. |
| Relocated public consumer build | Pass; uses public headers and the moved `libfuturo::web` package. |
| Browser `identity` scenario | Pass; positive profile/build identity and deliberate mismatch refusal both observed in Chrome for Testing. |
| Cross-runtime snapshot identity | Pass in the package route; native snapshot identity behavior was not replaced by the browser adaptation. |
| Native regression | 40/40 CTests and 51/51 required result rows pass on the final candidate. The unsupported Darwin-arm64 `hosted_current_profile` row remains clearly marked unsupported rather than a pass. |

The linked controls have active assertions; no skipped or todo test markers were found in the phase-owned browser/package files. Expected profile/build identity comes from package metadata; the mismatch case is explicit and the browser route verifies refusal before content access. No circular output oracle or phase-owned placeholder implementation was found. No separate shell probe was declared: the package graph/export tests and actual browser route are the executable feasibility checks.

## Requirements Coverage

| Requirement | Status | Evidence |
|---|---|---|
| BUILD-01 | ✓ SATISFIED | Exact API 8 web target and Muhtari-only graph/export controls pass; native command also passes. |
| BUILD-02 | ✓ SATISFIED | Relocated public consumer builds from the moved package and checks exact identity. |
| BUILD-03 | ✓ SATISFIED | Actual pinned Chromium identity route passes positive and mismatch cases; served final artifact hashes match. |

There are no orphaned Phase 1 requirements and no human-only acceptance criteria. `01-VALIDATION.md` is now Nyquist-compliant with zero unresolved validation rows. `01-SECURITY.md` records all threats closed and `threats_open: 0`; the old warning about those missing records is obsolete and removed.

## Decision Coverage Warning

The GSD decision-coverage helper reported 1/13 decisions as text-matched and listed D-01 through D-08 and D-10 through D-13 as not found. This gate is non-blocking. Manual comparison found the decisions reflected in the current implementation and accepted roadmap: the isolated CMake graph and relocated target (D-01–04), compiled exact API 8 adapter and preserved snapshot identity (D-05–07), pinned Chrome and Node built-ins (D-08–09), same-container relocated browser route and mismatch control (D-10–11), later-phase ownership of full host/CI scope (D-12), and exact profile/configuration/source/fixture boundary (D-13). The helper warning is retained in frontmatter rather than misreported as 13/13 automated matches.

## Scope Limits

This verifies one Muhtari v0.11.1/API 8 profile, one generated fixture, one digest-pinned Emscripten SDK and one pinned Chromium build. It does not establish physical audio, broad WebAssembly portability, other browser/OS targets, stable ABI, release readiness, or full gameplay. Phase 2 owns user file selection, input, rendering, audio and lifecycle behavior; Phase 3 owns the canonical hosted Linux route and consumer instructions. Later Phase 3 local and hosted checks passed, but they do not broaden these platform/profile claims. No release was produced.

**Phase 1 outcome:** BUILD-01 through BUILD-03 pass against the current exact candidate. The earlier `a28cccd` evidence remains historical; the Phase 2 and Phase 3 phase records own their additional scope.

---

_Verified: 2026-11-10T23:16:53Z_
_Verifier: gsd-verifier agent_
