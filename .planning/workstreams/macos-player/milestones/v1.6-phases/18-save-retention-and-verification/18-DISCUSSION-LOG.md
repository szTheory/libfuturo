# Phase 18: Save, Retention, and Verification - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-10
**Phase:** 18-save-retention-and-verification
**Areas discussed:** Save surface, Delete surface

---

## Save surface

| Option | Description | Selected |
|--------|-------------|----------|
| Choose a folder, write both files | NSSavePanel in folder mode; writes report.txt and report.json into the chosen folder. Two directly readable files. | |
| Save one .zip archive | Single file containing both reports, named support-report-<date>.zip. One artifact to share, less directly readable. | |
| You decide | Delegated to Claude's discretion. | ✓ |

**User's choice:** You decide
**Notes:** Delegated. Claude selected the folder-pair approach: NSSavePanel directory mode, atomic two-file write, confirmation naming both files and the destination.

---

## Delete surface

| Option | Description | Selected |
|--------|-------------|----------|
| Modal confirmation dialog | A standard NSAlert with Delete/Cancel before removing. Clearest for a destructive action, but breaks the phase-17 no-alert pattern. | |
| Two-step menu + non-modal notice | Menu item requires a second explicit confirm step, then a non-modal announcement reports what was removed. Keeps the no-alert pattern. | |
| You decide | Delegated to Claude's discretion. | ✓ |

**User's choice:** You decide
**Notes:** Delegated. Claude selected the two-step menu + non-modal notice to stay consistent with the phase-17 pattern that support-report surfaces never present an NSAlert.

---

## Decided autonomously

[auto] [Save] — Q: "Default save location and name" → Selected: "Last-used directory when available, otherwise the diagnostics root's parent; folder name support-report-YYYYMMDD-HHMMSS" (reversible technical — decided autonomously: a default value, not a stored contract)
[auto] [Save] — Q: "How the pair is written" → Selected: "Write both to temp files in the destination, then rename into place; remove staged files on failure" (reversible technical — decided autonomously: an internal write pattern)
[auto] [Delete] — Q: "What delete-all removes" → Selected: "Every bundle under the diagnostics root, finalized and incomplete, then the root itself" (reversible technical — decided autonomously: scope of one action, re-created on next capture)
[auto] [Retention] — Q: "How the inspected bundle is tracked" → Selected: "The bundle currently revealed or being inspected by the menu action" (reversible technical — decided autonomously: in-process state)
[auto] [Reporting] — Q: "How removal is reported" → Selected: "Non-modal accessibility announcement with bundle count and total bytes" (reversible technical — decided autonomously: wording)

## Claude's Discretion

- Exact menu labels, confirmation wording, and save-panel prompt text.

## Deferred Ideas

- Product-boundary binary linkage proof and full documentation closure — Phase 19.
- Upload, network, telemetry, crash handler, screen capture — out of scope.
- Configurable retention limits or per-bundle pinning — not needed for this milestone.
