# Phase 17: Support Report Generation and Copy - Context

**Gathered:** 2026-12-10
**Status:** Ready for planning

<domain>
## Phase Boundary

Generate one complete support report pair — a human-readable `report.txt` and a versioned `report.json` — for a failed open or a completed capture, with a bounded timing summary and the settled privacy contract, and add a menu action that copies the redacted summary to the clipboard. Save-panel export, retention, and delete-all stay in Phase 18; shipped-binary boundary and docs closure stay in Phase 19.

</domain>

<decisions>
## Implementation Decisions

### Report artifacts
- Add a dedicated versioned `report.json` plus a human `report.txt` beside the existing `manifest.json`, `events.json`, and `summary.txt`. One report contract for both failure and capture bundles, independently verifiable. — **Reversibility:** costly — the report schema is pinned by the stdlib verifier, the product-boundary checks, and the maintainer guide; changing it later needs a schema revision and re-verification.
- Every newly written bundle must carry the report pair. The verifier still accepts older v1.5 bundles that lack it, so existing fixtures stay valid. — **Reversibility:** costly — this is a forward compatibility contract; dropping the requirement later would weaken the support guarantee.

### Report content
- The human report is concise, one page: player/build identity, core and profile identity, content digest and bounded byte length, failure stage and error chain where applicable, the timing summary, and the last 20 events.
- The machine report carries the same identities, stage, bounds, timing summary, and the bounded recent-event list, with `report_schema: 1`. It must be parseable without the human text.

### Copy surface
- A menu action copies `report.txt` verbatim to the clipboard and confirms success with a non-modal status or VoiceOver announcement, never a modal alert. It performs no network or upload.

### Decided autonomously
- [Artifacts] Q: "Where the report lives" → Selected: "report.txt + report.json inside the existing bundle" — bundle-internal names; no external path contract.
- [Schema] Q: "How the machine report is versioned" → Selected: "integer report_schema: 1" — one field in a new file.
- [Timing] Q: "Which metrics the summary carries" → Selected: "frame interval, advance duration, render latency, input-to-sample delay (mean/p95/max, ms), dropped-audio count, frame total" — computed from existing events; no new capture.
- [Generation] Q: "When the pair is produced" → Selected: "at finalize and at failure-record write" — one call site each.
- [Copy source] Q: "What the clipboard action copies" → Selected: "report.txt verbatim" — single string.
- [Incomplete bundles] Q: "Whether recovery offers a report" → Selected: "No; incomplete evidence stays reveal-only" — no report.json exists.

### Claude's Discretion
- Exact menu label and the non-modal confirmation wording are delegated to the plan (no UI-SPEC is expected for this phase).
- The p95 calculation method and the exact metric field names are the planner's choice, provided units and the measurement boundary are stated.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/macos-host/LFHostDiagnostics.{h,m}` — bundle writer, manifest, summary, events, frames, failure record, atomic finalize.
- `tests/installed-macos-host/diagnostics_evidence.py` — stdlib-only verifier for bundle shapes; extend it for the report pair.
- `src/macos-host/LFHostApplication.m` — diagnostics menu, reveal action, alert path, failure-record write.
- Existing event schema: `event_seq`, `event_type`, `monotonic_ns`, `guest_advance_id`, `guest_frame_sequence`, `host_callback_id`.

### Established Patterns
- One writer owns every bundle byte; the app never writes bundle files directly.
- Reports are local, bounded, redacted; content is digest plus length only.
- Verification at the installed-player boundary with injectable seams; zero human UAT.
- Negative controls and calibration mutations prove rejection causes.

### Integration Points
- Writer finalize and failure-record write: generate the report pair.
- Verifier: accept the pair for new bundles, accept old bundles without it, reject malformed/over-limit/privacy-leaking reports.
- App menu: add the copy action and non-modal confirmation.
- Tests: extend the existing diagnostics suites and native journeys; no new framework.

</code_context>

<specifics>
## Specific Ideas

- The report must work for owner-local retail content: digest and bounded length only, no filename or path, so local diagnosis does not require rights-cleared content.
- The timing summary makes the reported lag/jumping symptom measurable without claiming physical-display or input-to-photon latency.
- Seed `SEED-261206-yg6` is the origin: a concise human report plus machine-readable context usable by a maintainer or an AI assistant.

</specifics>

<deferred>
## Deferred Ideas

- Save-panel export, retention, and delete-all — Phase 18.
- Product-boundary checks and documentation — Phase 19 (in-phase docs for the new surfaces remain allowed).
- Crash handler, upload, telemetry, screen capture — out of scope.
- Performance diagnosis and any pacing fix derived from the timing summary — separate outcome.

</deferred>
