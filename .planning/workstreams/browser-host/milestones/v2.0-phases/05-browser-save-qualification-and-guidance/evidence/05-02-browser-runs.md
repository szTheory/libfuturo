# Phase 05 Plan 02 Browser Run Evidence

## Accepted Run

- Command: `./scripts/check-browser-host-worktree.sh host-saves`
- Result: **PASS** (`browser-pass`)
- Report: `build/browser-host-worktree/host-saves-20261111T063805Z-16996/browser-report.json`
- Snapshot: `build/browser-host-worktree/host-saves-20261111T063805Z-16996/snapshot.txt`
- Snapshot source commit: `8bc153ffe7e2d262b791a3ea0eb5a4f698d64543`
- Snapshot source tree: `0b8179eaecf15531a1f1e933fd64a0d8d1f0536c`
- Browser: Chrome for Testing Headless Shell 157.0.8103.50, Linux/amd64; archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`.
- SDK: `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`.
- Consumer package build ID: `sha256:5052be91a01356e1c91abf196e2732edb5abce649b09402dfd291bbee749c5ac`; package archive SHA-256 `8c16ccf39b1c4b5174961f6c18c18f42ceca1d39de045e46684f6b0486abf169`.
- Core: Muhtari 0.11.1, source revision `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`.
- Save oracle fixture: MIT `tests/diag/battery.a78` from source commit `4642ded6d026f456acf798a43efb081b76987018`, verified against `tests/roms/manifest.txt`; 16,512 bytes, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`.

The browser report proves revision 1 committed and read back exactly, then a same-origin reload and reselection restored 1/1 at progress zero before any advance. The later 2/2 continuation committed at revision 2 with exact fresh readback. Same-context stale-writer conflict preserved R2 and acknowledgment. Native `put` request success followed by transaction abort preserved the prior row and acknowledgment with no transaction completion. Refusal performed no import, positive advance, or replacement; selected-row deletion was confirmed and left the second identity byte-for-byte unchanged. The privacy scan completed cleanly. Browser console and network error lists were empty.

The run also passed the existing package identity checks, relocated consumer compilation, and `web_package_export` CTest (1/1). It is a focused local current-source run; the existing hosted Linux job was not run in this plan.

## Preserved Failed Attempts and Corrections

Each failed report remains in its original build output directory. The final route used the same scenario and bounds; no retries were added inside the route and no timeout was increased.

| Report | Observed cause | Correction reflected in the passing route |
|---|---|---|
| `build/browser-host-worktree/host-saves-20261111T062826Z-13379/browser-report.json` | The second identity was seeded before the base `inspectHostSaveRecord` helper's exact one-row assertion. | Seed the second identity only after the base 2/2 row and readback assertions finish. |
| `build/browser-host-worktree/host-saves-20261111T063148Z-5148/browser-report.json` | The newly selected companion's local acknowledgment correctly reset to zero; the assertion incorrectly expected its former in-memory acknowledgment. | Assert the stored R2 row and preserve the selected-page acknowledgment semantics. |
| `build/browser-host-worktree/host-saves-20261111T063508Z-38843/browser-report.json` | A trusted deletion click waited for its CDP dispatch response while the synchronous browser confirmation dialog blocked that response. | Register `Page.javascriptDialogOpening` concurrently with the click, accept the dialog, then await the click result; a contract checks this ordering. |

