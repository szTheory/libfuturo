# Requirements: LibFuturo macOS Player

**Workstream:** `macos-player`
**Defined:** 2026-12-09
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Milestone v1.6 Requirements

Requirements for Shareable Player Support Reports. Each maps to a roadmap phase.

### Failure Evidence

- [x] **FAIL-01**: A user can produce a bounded support record when content fails to open, naming the failure stage (content read, profile/identity rejection, or core/session creation) and the specific error, without creating a playback session.
- [x] **FAIL-02**: On launch after an abnormal exit during an active capture, the player detects the incomplete session and offers to inspect or export that evidence, and never claims an in-app logger captured the crash itself.

### Support Report

- [x] **RPT-01**: A user can generate one human-readable support report containing player/build identity, core and profile identity, content digest and bounded byte length, failure stage and error chain, and a bounded recent-event summary.
- [x] **RPT-02**: The human report includes a bounded frame-pacing and input-to-present timing summary derived from recorded events, with explicit units and a stated measurement boundary that excludes physical-display and input-to-photon claims.
- [x] **RPT-03**: A versioned machine-readable report is produced alongside the human summary with the same identities, stage, and bounds, so a maintainer or AI assistant can parse it without reading the human text.

### Sharing

- [x] **SHR-01**: A user can copy the redacted support summary to the clipboard from the player menu, receives confirmation feedback, and no data leaves the machine.
- [x] **SHR-02**: A user can save the text and JSON report pair to a chosen location through a save panel, with exact confirmation of what was written; cancellation leaves no partial artifacts.

### Retention

- [x] **RET-01**: Starting a capture prunes older bundles so at most 10 are retained, never deleting the bundle just created or one the user is inspecting.
- [x] **RET-02**: A user can delete all local diagnostics from the player menu with confirmation, and the action reports what was removed.

### Privacy and Checks

- [x] **PRIV-03**: Support reports and failure records exclude ROM/save bytes, raw content paths or filenames, credentials, and unrelated machine identifiers; content is identified only by digest and bounded length, and no upload, network, or screen-capture surface is linked.
- [x] **VER-01**: The canonical installed-player route proves report generation, failure-path capture, clipboard and save output, pruning, and delete-all through injectable seams, with a contract verifier that accepts the new record shapes and rejects malformed, over-limit, or foreign variants.
- [x] **VER-02**: Product-boundary checks prove the shipped binary exposes the new controls and approved copy, links no upload/network/capture surface, and keeps the diagnostics test route out of the product.

## Future Requirements

- Platform parity for support reports on the Linux player and any later reference host, after that platform has an installed-player diagnostics route.
- An optional, explicitly user-consented upload or issue-tracker handoff, requiring its own security, retention, and authority decision.
- Encoded video or richer visual evidence, only if the bounded frame pairs and timing summary leave a specific reproduced issue unresolved.
- Performance diagnosis and any pacing/latency fix derived from the timing summary, as a separate outcome from reporting.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Automatic uploads, telemetry service, network listener, or background reporting | The accepted workflow is local and explicitly user-triggered; these add separate security and operational boundaries. |
| An OS crash handler, crash dump, or postmortem process attach | In-app evidence and the bounded sidecar are best-effort correlation; claiming crash capture would overstate what a normal process can observe. |
| Raw ROM/save bytes, raw content paths or filenames, credentials, or unrelated machine identifiers | Reports must not expose user content or filesystem details by default. |
| Screen capture, WindowServer recording, or physical-display latency measurement | Core-output, app-render, and timing evidence remain the default; system capture needs a specific reproduced question. |
| A new emulator core, profile, platform, or broader NES/title compatibility | This milestone completes the diagnostics capability around the existing qualified Experimental NES route. |
| A required third-party logging, crash-reporting, or analytics dependency | Existing host and platform facilities should be evaluated first; a dependency needs demonstrated net benefit. |
| Reopening the Experimental NES support boundary or the v1.5 privacy contract | Those are settled; this milestone extends them to sharing without weakening them. |

## Traceability

Which phases cover which requirements. Filled during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| FAIL-01 | Phase 16 | Complete |
| FAIL-02 | Phase 16 | Complete |
| RPT-01 | Phase 17 | Complete |
| RPT-02 | Phase 17 | Complete |
| RPT-03 | Phase 17 | Complete |
| SHR-01 | Phase 17 | Complete |
| SHR-02 | Phase 18 | Complete |
| RET-01 | Phase 18 | Complete |
| RET-02 | Phase 18 | Complete |
| PRIV-03 | Phase 17 | Complete |
| VER-01 | Phase 18 | Complete |
| VER-02 | Phase 19 | Complete |

**Coverage:**
- v1.6 requirements: 12 total
- Mapped to phases: 12
- Unmapped: 0 ✓

---
*Requirements defined: 2026-12-09*
*Last updated: 2026-12-09 after roadmap mapping (Phases 16–19)*
