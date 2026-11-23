# Requirements: libfuturo Browser Host

**Milestone:** v2.4 Browser Host Reliability Closeout  
**Defined:** 2026-11-22  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v2.4 Requirements

### Shell Cleanup

- [ ] **CLEAN-01**: When the browser-host worktree check exits, the wrapper attempts snapshot deletion even if evidence preservation fails. It preserves an existing route failure, and reports preservation or cleanup failure if the route otherwise succeeded.
- [ ] **CLEAN-02**: Mac player cleanup attempts each run-owned temporary path independently. It reports cleanup failures without hiding the route result or touching shared browser caches.

### Docker Process Lifecycle

- [ ] **PROC-01**: The qualification supervisor records Docker CLI process exit separately from stdio closure. A signal request or container ID does not count as exit evidence, and a timed-out invocation cannot pass without the required exit and log evidence.

## Future Requirements

### Qualification Boundaries

- **HOSTED-01**: Establish hosted qualification only after the tested source, authorized ref, workflow, and artifact identities can be bound together.
- **BROWSER-01**: Qualify another browser engine, operating system, or device target through a separately scoped consumer route and repeatable evidence.
- **FIREFOX-01**: Revisit Firefox only through a new explicit feasibility decision; the v2.2 one-attempt stop remains in force until then.

## Out of Scope

| Feature | Reason |
|---|---|
| The unrelated previous 89/90 `scripts/check.sh` failure | Its macOS product-bundle notice failure has an existing owner outside this workstream. |
| Hosted exact-source qualification | The source/ref/workflow/artifact binding is still unavailable; local cleanup work does not satisfy that gate. |
| Firefox retry or qualification | Preserve the v2.2 one-attempt stop; this milestone does not authorize another attempt. |
| Visible browser/player qualification or system-Keychain investigation | The three findings are harness cleanup and process-supervision issues and do not require a visible browser run. |
| New player capabilities, release, tag, or publication | This is a reliability closeout for existing qualification tooling, not a product feature or release milestone. |
| Writes or operational runs in upstream or sibling repositories | Research remains read-only outside this checkout; no external repository changes are needed. |
| New dependency or CI job | Existing shell and Node facilities are sufficient; no distinct recurring CI boundary was identified. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| CLEAN-01 | Pending roadmap | Pending |
| CLEAN-02 | Pending roadmap | Pending |
| PROC-01 | Pending roadmap | Pending |

---
*Research basis: [v2.4 Browser Host Reliability Closeout summary](research/v2.4-browser-host-reliability/SUMMARY.md).*
