---
phase: 02-companion-packaging-and-installed-qualification
verified: "2026-11-19T13:10:20Z"
status: passed
score: "6/6 truths verified"
covered_files:
  - .github/workflows/native.yml
  - .planning/workstreams/macos-player-pal/milestones/v1.0-phases/02-companion-packaging-and-installed-qualification/02-01-PLAN.md
  - .planning/workstreams/macos-player-pal/milestones/v1.0-phases/02-companion-packaging-and-installed-qualification/02-01-SUMMARY.md
  - .planning/workstreams/macos-player-pal/milestones/v1.0-phases/02-companion-packaging-and-installed-qualification/02-02-PLAN.md
  - .planning/workstreams/macos-player-pal/milestones/v1.0-phases/02-companion-packaging-and-installed-qualification/02-02-SUMMARY.md
  - .planning/workstreams/macos-player-pal/milestones/v1.0-phases/02-companion-packaging-and-installed-qualification/02-03-PLAN.md
  - .planning/workstreams/macos-player-pal/milestones/v1.0-phases/02-companion-packaging-and-installed-qualification/02-03-SUMMARY.md
  - cmake/CheckWorkflow.cmake
  - docs/native-macos-host.md
  - scripts/check-macos-player-pal.sh
  - scripts/check-macos-player.sh
  - src/macos-host/CMakeLists.txt
  - tests/browser/workflow-contract.test.mjs
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/product-app-supervisor.m
covered_digest: "v4:sha256:869a85460651deeed27da0e151350b6d4f64cb18e9efcee10163ed2adc5a08ad"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 2: Companion Packaging and Installed Qualification — Verification Report

**Phase Goal:** A separate PAL companion bundle is built and qualified against the relocated API 8 package, with accurate product notices and capability claims, and the recurring native CI route covers its unique host regressions efficiently.
**Verified:** 2026-11-19T13:04:20Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | The PAL app has a distinct bundle identity and executable, is built from the API 8 PAL configuration, and remains a separate product from the unchanged API 7 app. | ✓ VERIFIED | `src/macos-host/CMakeLists.txt` selects the API 8 PAL target and identity, sets the bundle output name, and links only the selected installed LibFuturo package. The actual standalone artifact at `build/macos-player-pal/standalone/LibFuturo PAL.app` has `CFBundleName=LibFuturo PAL`, `CFBundleIdentifier=org.libfuturo.player.pal`, and `CFBundleExecutable=LibFuturo PAL`; that executable exists. The API 7 CMake branch retains `libfuturo_player.app`, `LibFuturo`, `org.libfuturo.player`, and its existing executable and test route. |
| 2 | Installed PAL product-host checks exercise generated diagnostics and independent expected values for video, cadence, audio, input, and lifecycle behavior after package relocation. | ✓ VERIFIED | The moved-prefix script copies the installed API 8 prefix to a unique location, disables package/environment fallbacks, asserts configs, archives, and public includes are under that prefix, and rejects original-prefix references. CTest wires nine PAL bundle/host cases to that build; the generated consumer fixture and literal raster/PCM oracle are separate inputs. The completed supported-context run record reports 9/9 passing. |
| 3 | The PAL bundle has required notices, contains no game content, and its documentation limits support claims to the tested software profile and generated diagnostics. | ✓ VERIFIED | `check-product-boundary.py` checks all required notice files, a constrained bundle inventory, signature validity, profile identity, and negative controls for wrong identity, missing notice, and injected content. `docs/native-macos-host.md` states the approximate and uncalibrated palette and excludes hardware, retail-game, Button 2, Reset, media, save, and snapshot claims. The recorded bundle-boundary and documentation checks passed. |
| 4 | The existing API 7 product route remains a regression control and passes after the shared packaging changes. | ✓ VERIFIED | The API 7 target, identity, product path, and CTest branch remain intact in the CMake sources. The recorded API 7 regression group passed 7/7; the retained `build/macos-player/Testing/Temporary/LastTest.log` includes passing API 7 bundle, display, input, audio, and lifecycle results. |
| 5 | The recurring native route adds PAL-specific host checks, avoids replaying canonical API 8 core tests, and records the exact runner source/ref/workflow identity while preserving the pinned checkout and read-only permissions. | ✓ VERIFIED | `.github/workflows/native.yml` runs syntax/documentation preflight, requires and prints `GITHUB_SHA`, `GITHUB_REF`, and `GITHUB_WORKFLOW_REF`, prepares only the pinned API 8 package and PAL consumer, then runs the moved-prefix PAL group and docs. The workflow contract and mutation tests are present; the recorded CMake contract passed and Node workflow mutation suite passed 10/10. No cache, shard, or dependency change was introduced without hosted timing evidence. |
| 6 | Local cached-package product evidence is kept distinct from canonical API 8 source qualification and hosted CI qualification. | ✓ VERIFIED | The PAL script reports the relocated route as `cached-api8`, `canonical_api8_route=unrun`, and `source_identity=not-canonical`. `02-VALIDATION.md` and `02-SECURITY.md` explicitly leave the canonical source route and hosted workflow deferred; neither is represented as passing. |

**Score:** 6/6 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `src/macos-host/CMakeLists.txt` | Separate API 8 PAL product and bundle identity | ✓ VERIFIED | API 8 requires the pinned package identity, selects the PAL-only target, assigns `LibFuturo PAL` output/name and PAL bundle ID, and signs after the product target has copied resources. |
| `tests/installed-macos-host/CMakeLists.txt` | Moved-prefix assertions and profile-specific consumer tests | ✓ VERIFIED | Checks package configs, imported archives, and includes under the expected prefix; registers PAL boundary, launch, host, and lifecycle tests against the selected product/fixture. |
| `tests/installed-macos-host/check-product-boundary.py` | Bundle identity, notice, compile-profile, signature, and content boundary checks | ✓ VERIFIED | Checks exact PAL bundle metadata and basename, executable, notice set, allowlisted inventory, forbidden content, and calibrated negative controls. |
| `tests/installed-macos-host/product-app-supervisor.m` | Launch the expected exact bundle and verify its process identity | ✓ VERIFIED | Checks PAL bundle path/name/identifier/executable, waits within a bound, and tracks the exact launched instance; API 7 remains the default profile. |
| `scripts/check-macos-player-pal.sh` | PAL configuration, moved-prefix, CI preparation, and documentation routes | ✓ VERIFIED | Source enforces prefix isolation and keeps cached-package results explicitly separate from canonical source qualification. |
| `scripts/check-macos-player.sh` | Existing API 7 regression route | ✓ VERIFIED | The API 7 script remains present and its product/documentation and selected regression checks are retained. |
| `tests/installed-macos-host/run-native-smoke.sh` | Visible PAL host launch using generated diagnostic input | ✓ VERIFIED | The PAL CTest passes the installed bundle, generated fixture, supervisor, and PAL profile through the native smoke route. |
| `docs/native-macos-host.md` | Accurate product capabilities and limitations | ✓ VERIFIED | PAL controls, unsupported features, palette uncertainty, and the limits of generated-content evidence are explicit. |
| `.github/workflows/native.yml` | Recurring source-identified PAL host route | ✓ VERIFIED | Existing native checks remain; the PAL-specific prerequisite, moved-prefix tests, and docs are added after the cheap preflight. |
| `cmake/CheckWorkflow.cmake` and `tests/browser/workflow-contract.test.mjs` | Exact workflow contract and mutation protections | ✓ VERIFIED | Contract covers route presence/order and source/permission boundaries; mutation suite result is recorded as 10/10. |

The GSD artifact query passed all declared artifacts: 3/3 in Plan 02-01, 3/3 in Plan 02-02, and 4/4 in Plan 02-03.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `tests/installed-macos-host/CMakeLists.txt` | `tests/installed-macos-host/check-product-boundary.py` | Profile-specific bundle properties passed to the boundary checker | ✓ VERIFIED | Plan 02-01 key-link query: verified 2/2. |
| `src/macos-host/CMakeLists.txt` | `src/macos-host/MUHTARI-PALETTE-NOTICES.md` | Existing notice resource-copy function | ✓ VERIFIED | Plan 02-01 key-link query: verified 2/2. |
| `scripts/check-macos-player-pal.sh` | `tests/installed-macos-host/CMakeLists.txt` | Bounded build-tree staging copy | ✓ VERIFIED | Plan 02-02 key-link query: verified 3/3. |
| `scripts/check-macos-player-pal.sh` | `tests/installed-macos-host/CMakeLists.txt` | `EXPECTED_INSTALL_PREFIX` and package-path assertions | ✓ VERIFIED | Plan 02-02 key-link query: verified 3/3. |
| `tests/installed-macos-host/CMakeLists.txt` | `tests/installed-macos-host/run-native-smoke.sh` | Existing literal consumer oracle and native smoke supervisor | ✓ VERIFIED | Plan 02-02 key-link query: verified 3/3. |
| `.github/workflows/native.yml` | `scripts/check-macos-player-pal.sh` | `GITHUB_SHA`, `GITHUB_REF`, and `GITHUB_WORKFLOW_REF` in run output | ✓ VERIFIED | Plan 02-03 key-link query: verified 3/3. |
| `.github/workflows/native.yml` | `scripts/check-macos-player-pal.sh` | Pinned CMake package preparation without canonical CTest replay | ✓ VERIFIED | Plan 02-03 key-link query: verified 3/3. |
| `.github/workflows/native.yml` | `scripts/check-macos-player-pal.sh` | Focused moved-prefix test command | ✓ VERIFIED | Plan 02-03 key-link query: verified 3/3. |

All eight declared links now use project-relative file paths and pass the GSD queries against the self-contained project snapshot: 2/2 for Plan 02-01, 3/3 for Plan 02-02, and 3/3 for Plan 02-03. The GSD artifact queries also pass 10/10 across the three plans.

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| PAL installed product host | PAL frame/audio output | Project-generated diagnostic fixture loaded through the installed API 8 package; independent literal raster/PCM expectations live in the test oracle | Yes | ✓ FLOWING — output and profile-specific bounds are exercised by the moved-prefix host tests. |
| PAL product bundle | Notice inventory | License and notice files copied from project/package resources into the built `.app` | Yes | ✓ FLOWING — checker inspects the built bundle inventory and rejects unexpected content. |

### Behavioral Spot-Checks

| Behavior | Command / evidence | Result | Status |
|---|---|---|---|
| Moved-prefix PAL product and host qualification | Prior supported-context run of `./scripts/check-macos-player-pal.sh --relocated-tests '^(pal_product_bundle_boundary|pal_product_launch_smoke|host_pal_session|host_pal_timing|host_audio_pal|host_display|host_pal_controls|host_pal_view|native_lifecycle)$'` | 9/9 passed, as recorded in `02-VALIDATION.md` and `02-02-SUMMARY.md` | ✓ PASS — not rerun in this verification refresh |
| API 7 regression control | Prior direct API 7 rebuild and selected CTest group | 7/7 passed; retained CTest output contains passing product, input, display, audio, and lifecycle cases | ✓ PASS — not rerun in this verification refresh |
| Standalone API 8 bundle | Existing `sign_libfuturo_pal_player` build artifact and inspected `Info.plist` | Product output exists at `LibFuturo PAL.app`; all three PAL metadata values and executable match the contract | ✓ PASS — no rebuild performed by verifier |
| Workflow contract and mutation controls | Existing local CMake workflow-contract result and Node test result | Contract passed; 10/10 mutation tests passed, as recorded in validation artifacts | ✓ PASS — not rerun in this verification refresh |
| Documentation and shell checks | Existing task validation record | PAL/API 7 docs and shell syntax checks passed | ✓ PASS — not rerun in this verification refresh |

The surviving scratch log at `build/macos-player-pal/relocated.gDk7bCdv/host/Testing/Temporary/LastTest.log` is the restricted-sandbox attempt: AVFAudio component creation and Launch Services failed in that environment. The phase records a later supported-context rerun passing 9/9. I treat the sandbox attempt as an environment-limited failure, not as the successful qualification result. The successful moved-prefix scratch is removed by the script on success, so its raw CTest log is not retained in the checkout.

### Probe Execution

No phase-declared or conventional `probe-*.sh` scripts were found. Probe execution is not applicable.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| PAL-01 | 02-01 | Separate API 8 PAL companion, distinct identity, `muhtari-pal-v1` | ✓ SATISFIED | CMake profile selection, actual PAL bundle metadata, and API 7 identity regression. |
| PAL-09 | 02-02 | Product-host checks against installed/relocated API 8 with generated diagnostics and independent oracles | ✓ SATISFIED | Relocated-prefix assertions and recorded supported-context PAL suite 9/9. Canonical exact-source qualification remains unrun and is not claimed. |
| PAL-10 | 02-01 | Required notices, no game content, honest palette and compatibility claims | ✓ SATISFIED | Product-boundary checker and negative controls, plus PAL documentation contract. |
| PAL-11 | 02-02 | Existing API 7 route remains the regression control | ✓ SATISFIED | Recorded selected API 7 regression group 7/7; API 7 product identity and test branch remain intact. |
| PAL-12 | 02-03 | Recurring native CI covers unique PAL regressions and binds results to source/ref/workflow identity | ✓ SATISFIED | Focused PAL workflow route and exact local contract/mutation tests; hosted CI was not dispatched and remains deferred pending source/ref/workflow mapping. |

No additional Phase 2 requirements are mapped outside the three plans.

### Test Quality Audit

| Test File / Group | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---:|---|---|
| `tests/installed-consumer/muhtari_pal.c` with `muhtari_pal_oracle.h` | PAL-09 | Yes | 0 found | No | Value and behavioral | Generated fixture output is checked against fixed raster, cadence, audio, and profile literals; PCM points are documented as independently captured API values. |
| PAL CTest group in `tests/installed-macos-host/CMakeLists.txt` | PAL-09 | 9 selected cases | 0 found | No | Behavioral | Bundle, relocation, app launch, frame, cadence, audio, input, and lifecycle checks are registered with bounded timeouts and output assertions. |
| API 7 regression CTest group | PAL-11 | 7 selected cases | 0 found | No | Behavioral | Product boundary, controls, display, audio, and lifecycle cases remain active and passed in the recorded run. |
| `tests/browser/workflow-contract.test.mjs` | PAL-12 | Yes | 0 found | No | Mutation / value | Mutations remove, mask, or weaken workflow requirements; recorded result is 10/10. |

Static inspection found no disabled test declarations in the linked test paths. The generated fixture writer produces test input; expected output values are fixed in the separate oracle header rather than generated by the host under test.

### Decision Coverage

The GSD decision-coverage query found no trackable decision entries in `02-CONTEXT.md` (0/0). The phase context contains scope and implementation preferences, and the source, plans, validation record, and workflow preserve them.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | No blocking or warning anti-patterns found. | — | The previously identified plan wording and key-link path issues are corrected. |

No unreferenced `TBD`, `FIXME`, or `XXX` debt markers were found in the changed implementation paths. The `XXXXXXXX` / `XXXXXX` strings in temporary-directory templates are `mktemp` templates, not debt markers.

### Human Verification Required

N/A — this phase covers packaging, native host qualification, and CI wiring. The accepted output criteria use generated diagnostics, independent literal oracles, bundle inspection, and process checks; no subjective UI judgment or manual user workflow is required.

### Gaps Summary

The phase goal is achieved within its accepted scope. The local moved-prefix suite qualifies the PAL product host against the existing cached API 8 package, the API 7 regression group passes, product notices and capability claims are checked, and the native workflow contract is covered by mutation tests. The plan corrections now align the embedded executable name (`LibFuturo PAL`) with the physical bundle (`LibFuturo PAL.app`) while preserving `libfuturo_pal_player` as the logical CMake target; all eight key-link checks and ten artifact checks pass. Canonical API 8 exact-source qualification and hosted CI remain intentionally deferred and are not represented as passed. No Git operation, hosted dispatch, install, hardware run, or release qualification was performed.

---

_Verified: 2026-11-19T13:10:20Z_  
_Verifier: the agent (gsd-verifier)_
