# Phase 16: Failure-Path Evidence Capture - Context

**Gathered:** 2026-12-09
**Status:** Ready for planning

<domain>
## Phase Boundary

Produce bounded, session-independent support evidence when content fails to open, and recover incomplete capture evidence after an abnormal exit. This phase creates the failure record and the recovery surface only. It does not build the human/machine report pair (Phase 17), the clipboard/save sharing actions (Phase 18), or the shipped-binary boundary and docs closure (Phase 19).

Playback failures (`Advance`, `Scheduler`, `PlaybackStopped`) already have a live session and stay on the v1.5 capture path; they are not part of the session-independent record. The failure record never claims to be a crash dump or to have observed the crash.

</domain>

<decisions>
## Implementation Decisions

### Failure record contract
- Extend `LFHostDiagnostics` with a failure-kind initializer and a manifest `kind` field, plus a dedicated fixed-schema `failure.json` and the existing `summary.txt`. One writer owns every byte, permission, bound, and the verifier. — **Reversibility:** costly — the bundle schema is pinned by the installed-host verifier, the product-boundary checks, and the maintainer guide; changing it later needs a schema revision and re-verification, not a local edit.
- Failure stages are stable lowercase tokens `content-read`, `profile-rejection`, and `session-create`, mapped from the existing `LFHostSessionErrorCode`, with the raw numeric code also recorded. — **Reversibility:** costly — the tokens become part of the versioned bundle contract.
- The record always carries player/build identity, the attempted profile, stage, and error codes. Content SHA-256 digest and bounded byte length are optional and present only when the read reached that point. No raw path or filename is ever recorded. — **Reversibility:** costly — identity fields are a persisted contract; omitting them later breaks correlation.

### Failure-capture trigger
- A bounded failure record is written the moment an open fails, before the alert appears; the alert offers inspect/reveal. This guarantees evidence even if the alert is dismissed. The record is small, path-free, and bounded by the existing limits. Delegated by the owner to Claude's discretion during discuss.

### Abnormal-exit recovery
- Surface incomplete evidence with a first-launch alert per incomplete bundle plus a menu item that stays enabled while incomplete evidence exists. The offer is one per bundle, tracked in app preferences, never by mutating the evidence. Delegated by the owner to Claude's discretion during discuss.

### Error detail and redaction
- Record structured codes and host-authored stage text always. Include a bounded core error message only when a path-token check proves it contains no path-like token; otherwise record codes only. The redaction rule is part of the privacy contract. — **Reversibility:** costly — weakening redaction later is a privacy-contract change.

### Decided autonomously
- [Stage taxonomy] Q: "How to encode the three failure stages" → Selected: "Stable lowercase tokens mapped from LFHostSessionErrorCode with the raw code" — internal schema field; the verifier and docs are updated in-phase.
- [Record location] Q: "Where failure evidence lives" → Selected: "Same diagnostics root and bundle-directory shape" — no migration; the path is already documented.
- [Bounds] Q: "What limits a failure record" → Selected: "Reuse the v1.5 bounds" — constants in one writer.
- [Compile route] Q: "How the failure path is built" → Selected: "Always-compiled under LF_HOST_DIAGNOSTICS" — one macro, no build topology change.
- [Playback failures] Q: "Do Advance/Scheduler/PlaybackStopped use the session-independent record" → Selected: "No; they stay on the session capture path" — routing choice inside the app.
- [Recovery offer] Q: "How often an incomplete bundle prompts" → Selected: "Once per bundle, tracked in app preferences" — local preference reset.
- [Event retention] Q: "Which events a failure record keeps" → Selected: "The last N events before the failure, not the first N" — a bounded ring, so the evidence nearest the fault survives.

### Process constraints (imported 2026-12-09)
- Cap this phase at three plans; if it needs more, split the phase rather than adding prerequisite plans.
- Extend existing installed-host checks before adding any new test infrastructure; add no dependency.
- Verification `covered_files` lists behavior-bearing source and test files, not planning prose. Generated evidence that is the actual proof stays covered.
- Record the measured number beside any timeout or performance claim.

### Claude's Discretion
- Exact failure-alert wording and the menu item label are delegated to the Phase 16 UI-SPEC.
- The exact event cap and byte cap for a failure record may reuse the v1.5 constants or a smaller dedicated bound; the planner chooses, provided it stays bounded and documented.
- The path-token check implementation (pattern set) is at the planner's discretion; it must fail closed.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/macos-host/LFHostDiagnostics.{h,m}` — always-compiled writer with private bundle root, manifest, summary, events, frames, INCOMPLETE sidecar, atomic finalize.
- `src/macos-host/LFHostSession.m` — stage-specific `LFHostSessionErrorCode` and `LFHostContentOpenAlertMessage` already classify read, profile, and creation failures.
- `src/macos-host/LFContentReader.{h,m}` — read-stage error codes (open, metadata, extent, read, changed, allocation, too large).
- `src/macos-host/LFHostApplication.m` — single open-failure alert branch already distinguishes CGB-unsupported, oversized NES, read/resource, limit-exceeded, unsupported profile, content failure, playback failure, and session start.
- `tests/installed-macos-host/` — installed-player test target, product-boundary checker, and diagnostics contract verifier.

### Established Patterns
- Diagnostics are off by default for ordinary playback; capture is user-triggered. A failure record is a bounded, path-free exception triggered by a failed open, not background recording.
- Bundle bytes are written only through `LFHostDiagnostics`; the app never writes bundle files directly.
- Negative controls and calibration mutations prove the cause of a check, not merely a nonzero exit.
- Verification at the installed-player boundary with injectable seams; human UAT is driven to zero.

### Integration Points
- `LFHostApplication.m` open path: failure classification, alert presentation, and the new record write.
- `LFHostSession.m`/`LFContentReader.m`: stage and error codes to record.
- `LFHostDiagnostics.m`: new failure-kind init, manifest `kind`, `failure.json`, ring-buffered last-N events.
- `tests/installed-macos-host/`: verifier for the failure shape, recovery journey, and boundary checks.

</code_context>

<specifics>
## Specific Ideas

- The support report must work for owner-local retail content, not only generated fixtures. Content is identified by digest and bounded length only, so an uncommitted local diagnosis does not require rights-cleared content and does not publish anything.
- The record must be useful for AI-assisted debugging: structured stage, codes, identity, and the last events before the fault, parseable without the human text.
- Seed `SEED-261206-yg6` is the origin: it asks for a shareable, reviewable, off-by-default support report covering open failures and abnormal exits.

</specifics>

<deferred>
## Deferred Ideas

- Human/machine report pair and the timing summary — Phase 17.
- Clipboard copy, save panel, retention, and delete-all — Phase 18.
- Product-boundary checks and documentation — Phase 19.
- Crash handler, crash dump, postmortem attach, upload, telemetry, screen capture — explicitly out of scope.
- Performance diagnosis and any pacing fix derived from the timing summary — a separate outcome.

</deferred>
