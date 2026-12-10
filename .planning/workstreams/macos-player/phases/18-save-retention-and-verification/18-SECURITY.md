---
phase: "18"
slug: "save-retention-and-verification"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-10"
---

# Phase 18 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Report pair to user-chosen folder | The save action reads a writer-produced pair and publishes it outside the app-owned root. | Redacted report text and JSON |
| Diagnostics root to retention/delete | The store enumerates and removes app-owned bundle directories. | Bundle metadata and report bytes |
| Test seams to product build | Test-only save/delete/inspect hooks must not exist in the product build. | Test flags and injected paths |
| Announcements to the user | Outcome text must not leak a path, filename, or content identity. | Counts, bytes, folder display name |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-18-01 | Tampering | `LFSupportReportExport` destination path | high | mitigate | `lstat` parent and target, reject symlinks/non-directories, `O_NOFOLLOW` reads/writes, `renamex_np(..., RENAME_EXCL)` for a new folder (`LFSupportReportExport.m:40,107,168,195,212`). | closed |
| T-18-02 | Tampering | Pair publication | high | mitigate | New folder: one exclusive directory rename. Existing folder: stage both, back up the prior pair, rename both, roll back on failure, remove every staged/backup file (`LFSupportReportExport.m:195,258,267`). | closed |
| T-18-03 | Information Disclosure | Saved report bytes | medium | mitigate | Temps and finals written mode 0600; the user folder's mode is not changed; the 512 KiB bounded private read runs before copying. | closed |
| T-18-04 | Spoofing / Information Disclosure | Save announcements | medium | mitigate | Announce only the destination folder's last path component, strip control characters, never include a content filename or full path. | closed |
| T-18-05 | Elevation of Privilege | Test-only save seam | high | mitigate | `testSaveResponse`, `testSavePath`, `testSaveFailure`, `provideTestSavePanelResponseForPanel:` guarded under `LF_MACOS_HOST_TESTING`; the product build never parses them (`LFHostApplication.m:13-211`). Phase 19 extends the product-boundary check. | closed |
| T-18-06 | Denial of Service | Save panel lifetime | low | accept | A second invocation while the sheet is open is ignored by the `_savePanel` guard; the app remains responsive and the user can retry. | closed (accepted) |
| T-18-07 | Tampering | `LFHostDiagnosticsStore` enumeration and removal | high | mitigate | `lstat` every entry, require a current-user real directory with no group/other bits, skip hidden entries, rename to hidden quarantine, delete with `FTS_PHYSICAL` (`LFHostDiagnosticsStore.m:28,70,107,130-148,167`). | closed |
| T-18-08 | Tampering / Information Disclosure | Inspected-bundle protection | medium | mitigate | Inspected URL passed from `revealDiagnosticsBundleURL:` and `inspectIncompleteDiagnostics:`; standardized-path comparison; unit-tested for finalized and incomplete bundles. | closed |
| T-18-09 | Tampering | Whole-bundle removal | medium | mitigate | Rename to hidden quarantine before deletion; restore the original name only when the attempted deletion removed nothing, and leave a partial delete under the hidden quarantine name; never leave a half-deleted bundle under its real name (`lf_store_remove_bundle` / `lf_store_remove_tree` in `LFHostDiagnosticsStore.m`). | closed |
| T-18-10 | Tampering | Non-bundle files and root | high | mitigate | Enumerate only real bundle directories; never delete the root during prune; preserve unknown non-bundle files; unit-tested. | closed |
| T-18-11 | Tampering | Recursive delete | high | mitigate | Delete only enumerated real bundle directories; `FTS_PHYSICAL`; never follow symlinks; never recursively delete the root (`LFHostDiagnosticsStore.m:70,167`). | closed |
| T-18-12 | Information Disclosure / Integrity | Delete result counts | medium | mitigate | Sum logical `st_size` of regular files only for fully removed bundles; count failed bundles separately; announce only counts and bytes, never a path or content filename. | closed |
| T-18-13 | Tampering | Root and non-bundle files | high | mitigate | Remove only bundle directories; `rmdir` the root only when empty; preserve unknown files; unit-tested. | closed |
| T-18-14 | Spoofing | Armed delete state | medium | mitigate | Disarm on Start/Stop, Inspect, Copy, Save, and capture start; drop the arm when the root is empty or a capture is active; title and enabled state stay in sync in `validateMenuItem:`. | closed |
| T-18-15 | Elevation of Privilege | Test-only delete seam | high | mitigate | `--test-delete-failure` and `setDeleteFailureBundleNamesForTesting:` guarded under `LF_MACOS_HOST_TESTING`; the product build never parses them. Phase 19 extends the product-boundary check. | closed |
| T-18-SC | Tampering | npm/pip/cargo installs | high | mitigate | No new package installed; the research audit records an empty package set. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-18-01 | T-18-06 | A second save invocation while the sheet is open is ignored; low severity, the app stays responsive and the user can retry. | Claude (autonomous run) | 2026-12-10 |

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-10 | 16 | 16 | 0 | gsd-secure-phase (L1 mitigation check) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-10
