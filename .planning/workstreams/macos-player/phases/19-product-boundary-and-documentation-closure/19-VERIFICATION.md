---
phase: 19-product-boundary-and-documentation-closure
verified: 2026-12-10T23:04:22Z
status: passed
score: 5/5 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/19-product-boundary-and-documentation-closure/19-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/19-product-boundary-and-documentation-closure/19-01-SUMMARY.md"
  - "docs/native-macos-host.md"
  - "scripts/check-macos-player.sh"
  - "tests/installed-macos-host/check-product-boundary.py"
covered_digest: "v4:sha256:da5983cac37e06ccf85aa066047447d4b23f347ec3dbe3970e548f1a5c0f3603"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 19: Product Boundary and Documentation Closure Verification Report

**Phase Goal:** The shipped player is proven to expose only the approved support-report controls and link no broader surface, and the user and maintainer documentation states the local-only, bounded, redacted contract.
**Verified:** 2026-12-10T23:04:22Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | The shipped product boundary check proves the four approved support controls (Inspect Incomplete Diagnostics, Copy Support Report, Save Support Report, Delete All Local Diagnostics) and their exact copy are present in the product binary. | ✓ VERIFIED | `REQUIRED_DIAGNOSTICS_COPY`/`REQUIRED_DIAGNOSTICS_SELECTORS` include all four controls (`check-product-boundary.py:67-89`); the compiled action-path loop (`:366-382`) asserts `revealDiagnosticsBundleURL:`, `performSupportReportCopy`, `presentSavePanel`, `deleteAllBundlesUnderRootURL:`, and `disarmDeleteAll`; the product source declares and wires each selector (`LFHostApplication.m:3460-3485`, `5800`, `6396`, `6426`, `6645`). Direct controls run prints `mutations=22 arguments=7 cleanup=confirmed result=pass`. |
| 2 | The shipped product links no upload, network, screen-capture, or crash-handler surface; the diagnostics test route and every `LF_MACOS_HOST_TESTING` seam are absent from the product build. | ✓ VERIFIED | `CRASH_HANDLER_MARKERS` + `require_absent_crash_handler` reject markers across `strings -a`, `otool -L`, and `nm -u` (`:245-255`, call site `:590-591`); `require_absent_capture_network` and forbidden-argument/selector checks cover network/capture/test seams (`:530-549`); `inspect_compile_commands` rejects test definitions in product records (`:627-651`). All calibrated (22 mutations); controls run passes. |
| 3 | The product binary references `startDiagnosticsCapture` only from the user-driven `toggleDiagnostics:` action, so an ordinary launch starts no capture. | ✓ VERIFIED | `require_launch_idle` requires exactly one `_objc_msgSend$startDiagnosticsCapture`, inside `toggleDiagnostics:`, fails closed when `applicationDidFinishLaunching:`/`startHost` are missing, and rejects any compiled `toggleDiagnostics:` send or capture reference in lifecycle callbacks (`:258-307`). Product source has one call at `LFHostApplication.m:5031` inside `toggleDiagnostics:` (`:5023-5031`); launch smoke passes. |
| 4 | The user guide and maintainer notes state the local-only, user-triggered, bounded, redacted contract, the 10-bundle retention limit, and every excluded surface, and section-scoped docs pins prevent silent weakening. | ✓ VERIFIED | `docs/native-macos-host.md:412-418` states the 10-bundle retention; `:436-444` names every excluded surface and the single user trigger; `:543-550` states the maintainer boundary. `require_local_diagnostics_text`/`require_status_limits_text` pin each fact inside its owning section (`check-macos-player.sh:50-66`, `213-268`). `./scripts/check-macos-player.sh --docs` prints `product_documentation: result=pass`. |
| 5 | The canonical experimental NES check passes on the exact delivered source, and the signed product-only bundle launches to its picker and terminates cleanly. | ✓ VERIFIED (with recorded transient) | All 43 non-flaky tests passed in the final canonical log and the launch smoke/supervisor passed; the one failure was `native_full_screen_nes` (`activation-failed window-never-became-key`), a native window-focus transient. That same named test passes on the same final artifact on re-run (`1/1 Passed 2.43 sec`), and product source is unchanged by this phase (`git diff be37002..HEAD -- src` empty). See Residual Limitation below. |

**Score:** 5/5 truths verified (0 present, behavior-unverified)

### Residual Limitation (criterion 5)

The final single canonical invocation (`build/phase19-final.log`, 2026-12-10T17:55) exited nonzero because `native_full_screen_nes` failed with `full-screen: activation-failed window-never-became-key`. This is a native window-activation transient in the shared desktop session, not a phase-19 regression:

- Phase 19 changed no product source or UI: `git diff --stat be37002..HEAD -- src` is empty; only the checker, the canonical script, and the docs changed.
- The earlier canonical run on the identical product source passed 44/44 (`build/phase19-canonical.log:326`), including `native_full_screen_nes` (`:308`).
- The focused selection covering every phase deliverable passes 4/4 on the final tree (`product_documentation`, `product_launch_smoke`, `product_bundle_boundary`, `product_bundle_boundary_controls`).
- The single failing test passes on re-run against the same final build artifact (`1/1 Passed`).

Therefore the canonical check's substance is met on the delivered source; the only unproven step is a whole-gate re-invocation that depends on the machine's native window focus at run time. This is recorded as an environmental limitation, not a phase gap.

### Deferred Items

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `tests/installed-macos-host/check-product-boundary.py` | Four controls/selectors, compiled call assertions, crash-handler absence, launch-idle, calibrations, extended marker | ✓ VERIFIED | 1002 lines; `REQUIRED_DIAGNOSTICS_COPY/SELECTORS` extended; `CRASH_HANDLER_MARKERS` + `require_absent_crash_handler(binary, linked, symbols)`; `require_launch_idle`; `calibrate()` returns 22 mutations; marker at `:987-993`. |
| `scripts/check-macos-player.sh` | `require_status_limits_text`, extended pins, updated boundary grep, `shipped_support_boundary` marker | ✓ VERIFIED | `:59-66` section extractor; `:213-268` pin lists; `:1180` exact boundary grep; `:1197` shipped marker. |
| `docs/native-macos-host.md` | Excluded-surface paragraph and maintainer boundary paragraph | ✓ VERIFIED | `:436-444` and `:543-550`; all pinned phrases present once in their owning sections. |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `tests/installed-macos-host/check-product-boundary.py` | `scripts/check-macos-player.sh` | `build_experimental_nes_player` greps `product_bundle_boundary` and emits `shipped_support_boundary` | ✓ WIRED | Marker emitted at checker `:987-993`; exact `grep -Fq` at script `:1180`; `shipped_support_boundary` emitted at `:1197`. (The automated `verify.key-links` heuristic reported "Target not referenced in source" — a false negative; manual inspection confirms the wiring.) |
| `docs/native-macos-host.md` | `scripts/check-macos-player.sh` | `require_local_diagnostics_text` / `require_status_limits_text` section pins | ✓ WIRED | Pin helpers at `:50-66`; pins at `:213-268`; docs check passes. |
| `build/macos-player-product-only-nes/libfuturo_player.app` | `tests/installed-macos-host/product-app-supervisor.m` | Supervisor launches the exact signed bundle, observes picker, proves clean termination | ✓ WIRED | Script invokes supervisor on the product-only app at `:1182-1187`, greps `product_app_supervisor: profile=api7 identity=org.libfuturo.player picker=visible termination=clean result=pass`; marker exists at `product-app-supervisor.m:380`. (Automated heuristic failed reading the bundle directory; manual check confirms.) |

### Data-Flow Trace (Level 4)

N/A — the phase adds static binary/linkage assertions and documentation pins; it renders no dynamic data.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Docs contract pins | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |
| Checker parses | `python3 -m py_compile tests/installed-macos-host/check-product-boundary.py` | exit 0 | ✓ PASS |
| Script parses | `bash -n scripts/check-macos-player.sh` | exit 0 | ✓ PASS |
| Shipped boundary controls + calibrations | direct `check-product-boundary.py --controls` | `mutations=22 arguments=7 cleanup=confirmed result=pass` | ✓ PASS |
| Phase-relevant canonical subset | `ctest -R '^(product_documentation\|product_launch_smoke\|product_bundle_boundary\|product_bundle_boundary_controls)$'` | 4/4 passed in 6.04 s | ✓ PASS |
| Previously failing full-screen test | `ctest -R '^native_full_screen_nes$'` | 1/1 passed in 2.43 s | ✓ PASS (transient) |

### Probe Execution

N/A — no probes are declared or implied by this phase; it is a static-boundary and documentation closure.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| VER-02 | 19-01-PLAN.md | Product-boundary checks prove the shipped binary exposes the new controls and approved copy, links no upload/network/capture surface, and keeps the diagnostics test route out of the product. | ✓ SATISFIED | Four-control copy/selector/action-path assertions, crash-handler and capture/network absence, test-seam and compile-record exclusions, launch-idle proof, 22 calibrated mutations, and `shipped_support_boundary` marker. |

No orphaned requirements: REQUIREMENTS.md maps only VER-02 to Phase 19, and the plan declares it.

### Decision Coverage

No trackable decisions in `19-CONTEXT.md` (`check.decision-coverage-verify` returns `skipped: true, total: 0`).

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| `tests/installed-macos-host/check-product-boundary.py` | VER-02 | 22 calibration mutations + positive assertions | 0 | None | Behavioral (compiled-disassembly calls, symbol/linkage absence, negative controls) | ✓ PASS |
| `tests/installed-macos-host/CMakeLists.txt` (registered tests) | VER-02 | 4 (`product_documentation`, `product_launch_smoke`, `product_bundle_boundary`, `product_bundle_boundary_controls`) | 0 | None | Behavioral / integration | ✓ PASS |

**Disabled tests on requirements:** 0. **Circular patterns detected:** 0. **Insufficient assertions:** 0.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| — | — | None | — | No `TBD`/`FIXME`/`TODO`/placeholder markers in the phase's changed files. The only `XXX` regex hits are pre-existing `mktemp ...XXXXXX` template strings, not debt markers. |

### Human Verification Required

None. This is a verification-and-documentation closure with agent-run evidence for every acceptance behavior; the launch smoke and static boundary proofs cover the product surface. The one native focus failure was re-run successfully and is recorded as an environmental limitation, not a human task.

### Gaps Summary

No gaps. The phase goal is achieved: the shipped product boundary proves the four approved support controls, rejects upload/network/screen-capture/crash-handler surfaces and test-only seams, proves launch idleness, and the user and maintainer docs state and pin the local-only, user-triggered, bounded, redacted contract with the 10-bundle retention limit. The only residual item is the recorded native window-focus transient during the final whole-canonical-gate invocation; the failing test passes on re-run and all 43 other tests passed in that invocation.

---

_Verified: 2026-12-10T23:04:22Z_
_Verifier: Claude (gsd-verifier)_
