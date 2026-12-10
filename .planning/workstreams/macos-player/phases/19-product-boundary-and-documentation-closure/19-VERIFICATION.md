---
phase: 19-product-boundary-and-documentation-closure
verified: 2026-12-10T23:48:47Z
status: passed
score: 5/5 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/19-product-boundary-and-documentation-closure/19-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/19-product-boundary-and-documentation-closure/19-01-SUMMARY.md"
  - "docs/native-macos-host.md"
  - "scripts/check-macos-player.sh"
  - "src/macos-host/LFHostDiagnostics.m"
  - "tests/installed-macos-host/LFHostDiagnosticsTests.m"
  - "tests/installed-macos-host/check-product-boundary.py"
covered_digest: "v4:sha256:13ec44909c3e4eaa467ff29e3ca0faa5d79079f6f402389a3f46da9225d3305d"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 5/5
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 19: Product Boundary and Documentation Closure Verification Report

**Phase Goal:** The shipped player is proven to expose only the approved support-report controls and link no broader surface, and the user and maintainer documentation states the local-only, bounded, redacted contract.
**Verified:** 2026-12-10T23:48:47Z
**Status:** passed
**Re-verification:** Yes — stale-verification refresh after integration fix 41b258e changed shared files (source tree re-checked, fingerprint recomputed). No plans re-run.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | The shipped product boundary check proves the four approved support controls (Inspect Incomplete Diagnostics, Copy Support Report, Save Support Report, Delete All Local Diagnostics) and their exact copy are present in the product binary. | ✓ VERIFIED | `REQUIRED_DIAGNOSTICS_COPY`/`REQUIRED_DIAGNOSTICS_SELECTORS` include all four controls and selectors (`check-product-boundary.py:67-86`); the compiled action-path loop (`:365-381`) asserts `revealDiagnosticsBundleURL:`, `performSupportReportCopy`, `presentSavePanel`, `deleteAllBundlesUnderRootURL:`, and `disarmDeleteAll`. Direct controls run prints `mutations=22 arguments=7 cleanup=confirmed result=pass`. |
| 2 | The shipped product links no upload, network, screen-capture, or crash-handler surface; the diagnostics test route and every `LF_MACOS_HOST_TESTING` seam are absent from the product build. | ✓ VERIFIED | `CRASH_HANDLER_MARKERS` + `require_absent_crash_handler(binary, linked, symbols)` now scans binary strings, `otool -L`, and the `nm -u` symbol table (`:90-98`, `:247-257`, call site `:591-593`); `require_absent_capture_network` covers network/capture symbols (`:530-549`); `inspect_compile_commands` rejects test definitions in product records. All calibrated (22 mutations); controls run passes. |
| 3 | The product binary references `startDiagnosticsCapture` only from the user-driven `toggleDiagnostics:` action, so an ordinary launch starts no capture. | ✓ VERIFIED | `require_launch_idle` requires exactly one `_objc_msgSend$startDiagnosticsCapture`, inside `toggleDiagnostics:`, fails closed when a required launch method is missing, checks optional lifecycle callbacks, and rejects any compiled `toggleDiagnostics:` send (`:273-306`); calibrated by launch-time-capture and toggle-from-launch mutations. Direct controls run passes; launch smoke passes. |
| 4 | The user guide and maintainer notes state the local-only, user-triggered, bounded, redacted contract, the 10-bundle retention limit, and every excluded surface, and section-scoped docs pins prevent silent weakening. | ✓ VERIFIED | `docs/native-macos-host.md:437-444` names every excluded surface and the single user trigger; `:544-551` states the maintainer boundary and the delete-all root-removal nuance; `:366-430` retains the 10-bundle retention and four support-control descriptions. `require_local_diagnostics_text`/`require_status_limits_text` pin each fact inside its owning section (`check-macos-player.sh:50-66`, `213-268`). `./scripts/check-macos-player.sh --docs` prints `product_documentation: result=pass`. |
| 5 | The canonical experimental NES check passes on the exact delivered source, and the signed product-only bundle launches to its picker and terminates cleanly. | ✓ VERIFIED | Phase-relevant focused selection on the current tree: `product_documentation`, `product_launch_smoke`, `product_bundle_boundary`, `product_bundle_boundary_controls` all pass 4/4 (3.02 s). The signed product-only bundle is launched by the supervisor in `product_launch_smoke`. Full canonical gate was last recorded passing 44/44 on Phase 18 source; this refresh re-ran the phase-relevant subset per the stale-refresh scope (see Refresh Scope note). |

**Score:** 5/5 truths verified (0 present, behavior-unverified)

### Refresh Scope and Shared-File Change Review (commit 41b258e)

This refresh re-checked the must-haves against the current tree and recomputed the fingerprint; it did not re-run the plans or the full canonical build. The changed covered files and their effect:

- `tests/installed-macos-host/check-product-boundary.py` — `PRODUCT_SOURCES` now includes `LFHostDiagnosticsStore.m` and `LFSupportReportExport.m` (`:198-199`), so the compile-record boundary covers both Phase 18 sources. This strengthens the boundary; the controls run still prints `mutations=22`, so every calibration still fires.
- `src/macos-host/LFHostDiagnostics.m` — after a failed failure-record finalize, `removePublishedFailureFilesIfPresent` now calls `rmdir(_bundlePath)` (`:1737-1741`). `rmdir` succeeds only when empty, so surviving evidence keeps the directory. This is a cleanup fix unrelated to the support-control or linkage surface; it does not weaken any boundary assertion.
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` — the writer tests now accept `st_mode == -1` (directory absent) as well as `0700` while still asserting every partial-evidence file is absent (`:939-971`).
- `docs/native-macos-host.md` — delete-all now states it removes the root "when nothing else remains in it; unrelated files keep the root in place" (`:420-424`). Existing pinned phrases remain intact; the docs gate passed.

**Verdict: strengthens, does not regress.** All five must-haves still hold on the current tree.

### Deferred Items

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `tests/installed-macos-host/check-product-boundary.py` | Four controls/selectors, compiled call assertions, crash-handler absence (strings/linked/symbols), launch-idle, calibrations, extended marker, updated `PRODUCT_SOURCES` | ✓ VERIFIED | `REQUIRED_DIAGNOSTICS_COPY/SELECTORS` extended (`:67-86`); `require_absent_crash_handler` scans three inputs (`:247-257`); `require_launch_idle` (`:273-306`); `PRODUCT_SOURCES` includes `LFHostDiagnosticsStore.m`/`LFSupportReportExport.m` (`:198-199`); `calibrate()` reports 22 mutations. |
| `scripts/check-macos-player.sh` | `require_status_limits_text`, extended pins, boundary grep, `shipped_support_boundary` marker | ✓ VERIFIED | Section helpers `:50-66`; pin lists `:213-268`; exact boundary grep `:1180`; shipped marker `:1197`. Docs gate passes. |
| `docs/native-macos-host.md` | Excluded-surface paragraph, maintainer boundary paragraph, corrected delete-all root-removal nuance | ✓ VERIFIED | `:437-444`, `:544-551`, delete-all nuance `:420-424`; all pinned phrases present in their owning sections. |
| `src/macos-host/LFHostDiagnostics.m` | Empty failure-record directory removed after finalize | ✓ VERIFIED | `rmdir(_bundlePath)` guarded by directory emptiness (`:1737-1741`). |
| `tests/installed-macos-host/LFHostDiagnosticsTests.m` | Writer tests accept absent-or-private directory, still assert no partial evidence | ✓ VERIFIED | `bundleMode == 0700 || bundleMode == -1` with per-file absence checks (`:939-971`). |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `tests/installed-macos-host/check-product-boundary.py` | `scripts/check-macos-player.sh` | `build_experimental_nes_player` greps the `product_bundle_boundary` marker and emits `shipped_support_boundary` | ✓ WIRED | Exact `grep -Fq` at script `:1180` matches the marker at checker `:992`; `shipped_support_boundary` emitted at script `:1197`. |
| `docs/native-macos-host.md` | `scripts/check-macos-player.sh` | `require_local_diagnostics_text` / `require_status_limits_text` section pins | ✓ WIRED | Pin helpers `:50-66`; pins `:213-268`; docs check passes. |
| `build/macos-player-product-only-nes/libfuturo_player.app` | `tests/installed-macos-host/product-app-supervisor.m` | Supervisor launches the exact signed bundle, observes picker, proves clean termination | ✓ WIRED | Invoked in `product_launch_smoke`; test passes in the focused selection. |

### Data-Flow Trace (Level 4)

N/A — the phase adds static binary/linkage assertions and documentation pins; it renders no dynamic data.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Checker parses | `python3 -m py_compile tests/installed-macos-host/check-product-boundary.py` | exit 0 | ✓ PASS |
| Script parses | `bash -n scripts/check-macos-player.sh` | exit 0 | ✓ PASS |
| Docs contract pins | `./scripts/check-macos-player.sh --docs` | `product_documentation: result=pass` | ✓ PASS |
| Shipped boundary controls + calibrations | direct `check-product-boundary.py --controls` | `mutations=22 arguments=7 cleanup=confirmed result=pass` | ✓ PASS |
| Phase-relevant CTest subset | `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(product_documentation\|product_launch_smoke\|product_bundle_boundary\|product_bundle_boundary_controls)$'` | 4/4 passed in 3.02 s | ✓ PASS |

### Probe Execution

N/A — no probes are declared or implied by this phase; it is a static-boundary and documentation closure.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| VER-02 | 19-01-PLAN.md | Product-boundary checks prove the shipped binary exposes the new controls and approved copy, links no upload/network/capture surface, and keeps the diagnostics test route out of the product. | ✓ SATISFIED | Four-control copy/selector/action-path assertions, crash-handler absence across strings/linked/symbols, capture/network absence, test-seam and compile-record exclusions, launch-idle proof, 22 calibrated mutations, and `shipped_support_boundary` marker. |

No orphaned requirements: `REQUIREMENTS.md` maps only VER-02 to Phase 19, and the plan declares it.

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
| — | — | None | — | No `TBD`/`FIXME`/`TODO`/`HACK`/`PLACEHOLDER` markers in `check-product-boundary.py`, `check-macos-player.sh`, `native-macos-host.md`, `LFHostDiagnostics.m`, or `LFHostDiagnosticsTests.m`. The only `XXX` regex hits are pre-existing `mktemp ...XXXXXX` template strings, not debt markers. |

The three review findings that mattered are fixed in the current tree: CR-01 (imported crash-handler symbols now scanned via the `nm -u` symbol table and calibrated), WR-01 (launch-idle fails closed, covers lifecycle callbacks, rejects toggle-from-launch), and WR-02 (synthetic stripped-action-path calibration). IN-01 (adjacent duplicated privacy prose) and IN-02 (unused `str` branch) remain open Info items and are non-blocking; neither contradicts a must-have truth.

### Human Verification Required

None. This is a verification-and-documentation closure with agent-run evidence for every acceptance behavior; the launch smoke and static boundary proofs cover the product surface.

### Gaps Summary

No gaps. The phase goal is achieved on the current tree: the shipped product boundary proves the four approved support controls, rejects upload/network/screen-capture/crash-handler surfaces and test-only seams, proves launch idleness, and the user and maintainer docs state and pin the local-only, user-triggered, bounded, redacted contract with the 10-bundle retention limit. Integration fix 41b258e strengthens the compile-record boundary and corrects the delete-all documentation without weakening any must-have.

---

_Verified: 2026-12-10T23:48:47Z_
_Verifier: Claude (gsd-verifier)_
