# Phase 18: Save, Retention, and Verification - Context

**Gathered:** 2026-12-10
**Status:** Ready for planning

<domain>
## Phase Boundary

Let a user save the redacted support report pair to a chosen location, bound local diagnostics retention to at most 10 bundles, add a confirmed delete-all action, and prove the complete support surface through the canonical installed-player route. Save-panel export, pruning, and delete-all are the new surfaces; the shipped-binary boundary and documentation closure stay in Phase 19.

</domain>

<decisions>
## Implementation Decisions

### Save surface
- Save both files as a pair into a user-chosen folder: an `NSSavePanel` whose returned URL names the destination folder (the name field defaults to `support-report-YYYYMMDD-HHMMSS`, `directoryURL` to the last-used or diagnostics-root parent, `canCreateDirectories = YES`). `NSSavePanel` returns a file URL — directory selection is `NSOpenPanel.canChooseDirectories` — so the plan treats the returned path as a folder, creates it when absent, and reuses it when it is an existing real directory. The two files stay directly readable, which matches the phase-17 bundle-internal pair. — **Claude's Discretion** (the maintainer delegated the save shape).
- Write atomically: stage both files in the destination and publish only when both succeed; a cancelled or failed save leaves no partial artifacts. Confirmation states exactly what was written (both filenames and the destination).

### Delete surface
- Delete-all uses a two-step menu action (a `Delete All Local Diagnostics…` item that requires a second explicit confirm step) followed by a non-modal announcement, keeping the phase-17 pattern that support-report surfaces never present an `NSAlert`. — **Claude's Discretion** (the maintainer delegated the confirmation style).
- The announcement reports what was removed: bundle count and total bytes, and whether incomplete/recovery evidence was included.

### Retention
- Prune at capture start so at most 10 bundles remain. Prune oldest finalized bundles first; prune incomplete/recovery bundles only after every finalized bundle is gone and the cap is still exceeded, oldest first. Never delete the bundle just created or the bundle the user is currently inspecting. — **Reversibility:** costly — the retention policy is user-visible data deletion; changing it later needs a migration note and re-verification, though the code change itself is small.

### Decided autonomously
- [Save] Q: "How NSSavePanel provides the destination folder" → Selected: "Treat the panel's returned file URL as the destination folder path; create it when absent, reuse an existing real directory" — reversible: a call-site interpretation of a standard API, and the UI-SPEC copy is unchanged.
- [Save] Q: "How the pair is published atomically" → Selected: "Stage both files in a sibling hidden directory and publish with one exclusive directory rename for a new folder; stage, back up, rename both, and roll back for an existing folder" — reversible: an internal write pattern.
- [Retention] Q: "When pruning runs" → Selected: "Before capture start (RET-01) and before failure-record creation, so the absolute 10-bundle cap holds for both paths" — reversible: one call site each.
- [Verification] Q: "How the inspected bundle is protected deterministically" → Selected: "A test-only protected-path injection plus one real action-state assertion" — reversible: test-only seam.
- [Save] Q: "Default save location and name" → Selected: "Last-used directory when available, otherwise the diagnostics root's parent; folder name `support-report-YYYYMMDD-HHMMSS`" — reversible: a default value, not a stored contract.
- [Save] Q: "How the pair is written" → Selected: "Write both to temp files in the destination, then rename into place; remove staged files on failure" — reversible: an internal write pattern.
- [Delete] Q: "What delete-all removes" → Selected: "Every bundle under the diagnostics root, finalized and incomplete, then the root itself" — reversible: scope of one action, re-created on next capture.
- [Retention] Q: "How the inspected bundle is tracked" → Selected: "The bundle currently revealed or being inspected by the menu action" — reversible: in-process state.
- [Reporting] Q: "How removal is reported" → Selected: "Non-modal accessibility announcement with bundle count and total bytes" — reversible: wording.

### Claude's Discretion
- Exact menu labels, confirmation wording, and the save-panel prompt text.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/macos-host/LFHostApplication.m` — diagnostics menu, reveal action, non-modal announcement helpers, copy-report bounded read, test-driver modes and `--test-diagnostics` parsing.
- `src/macos-host/LFHostDiagnostics.{h,m}` — bundle writer, atomic 0600 writes, report pair, failure records, bundle root override.
- `tests/installed-macos-host/diagnostics_evidence.py` — stdlib verifier for bundle shapes and the report pair.
- `tests/installed-macos-host/run-native-diagnostics.sh` — eighteen installed-player journeys with injectable seams.
- Existing `NSOpenPanel` test seam (`provideTestPanelResponseForPanel:`) — the pattern to extend for a save panel.

### Established Patterns
- One writer owns every bundle byte; the app never writes bundle files directly.
- Support-report confirmations are non-modal (accessibility announcement), never `NSAlert`.
- Verification at the installed-player boundary with injectable seams; zero human UAT.
- Atomic 0600 writes with `O_NOFOLLOW`; bounded private-file reads.

### Integration Points
- Save action: read the writer-produced pair, stage and publish into the chosen folder.
- Capture start: prune before creating the new bundle.
- Menu: add Save and Delete All actions with enable/disable state.
- Tests: extend the existing native journeys and verifier contract; no new framework.

</code_context>

<specifics>
## Specific Ideas

- Save must work for owner-local retail content: the saved pair carries digest and bounded length only, never a filename or path.
- Delete-all is the user's escape hatch; it must say what it removed rather than silently clearing evidence.
- Retention is bounded, not unbounded growth: 10 bundles, oldest first, with the active and inspected bundle protected.

</specifics>

<deferred>
## Deferred Ideas

- Product-boundary binary linkage proof and full documentation closure — Phase 19 (in-phase docs for the new surfaces remain allowed).
- Upload, network, telemetry, crash handler, screen capture — out of scope.
- Configurable retention limits or per-bundle pinning — not needed for this milestone.

</deferred>
