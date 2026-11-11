# Phase 5: Browser Save Qualification and Guidance - Context

**Gathered:** 2026-11-10  
**Status:** Ready for planning

<domain>
## Phase Boundary

Establish repeatable evidence and accurate consumer guidance for the existing host-owned battery-save flow. The canonical relocated consumer route must prove real IndexedDB commit and exact readback, orderly reload in the same origin and browser profile, local content reselection, restore before positive guest advancement, and the scoped failure/refusal/deletion behavior already defined by v2.0. The existing project-generated API 8 A78 fixture remains the input/audio diagnostic; `host-saves` selects the exact pinned MIT Muhtari battery diagnostic from `tests/diag/battery.a78`, verifies its source manifest, size, and digest, and proves the independent full-span 1/1 save, pre-advance 1/1 restore, and 2/2 continuation. Keep qualification limited to those fixtures and pinned Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64. Reuse the existing browser job and strict aggregator. This phase adds no public API, runtime dependency, browser row, CI job, broader storage promise, or release claim.

</domain>

<decisions>
## Implementation Decisions

### Browser scenario and reload proof
- **D-01:** Add one dedicated serial `host-saves` scenario to the existing browser qualification inventory, relocated consumer, pinned Chrome process, and required Linux job. Keep reload and storage state in that scenario so failures remain separate from `host-lifecycle`; do not add a new job, dependency, browser row, or retry path.
- **D-02:** Select the exact pinned MIT Muhtari battery diagnostic from the relocated source tree after verifying its manifest row, byte count, and digest. Save using the real consumer and native IndexedDB at the first full-span 1/1 oracle, wait for transaction completion and exact fresh readback, then reload the same page target. Assert the origin is unchanged and the JavaScript realm is new, wait on host readiness instead of fixed sleeps, and reselect the same diagnostic through the existing CDP file-input path. Keep the project-generated A78 fixture unchanged for the existing input/audio scenarios.
- **D-03:** After reload/reselection, prove the full-span 1/1 media was restored before any positive guest advance, then continue to and independently verify the full-span 2/2 media. Keep payload bytes and selected-session digests in browser memory and report only sanitized booleans, counts, statuses, and fixed public fixture provenance.

### Failure, conflict, refusal, and deletion evidence
- **D-04:** Exercise native IndexedDB transaction abort in the browser route with a one-shot test-harness wrapper around the real `IDBObjectStore.put` request. Abort from its `success` event; assert the request succeeded but the transaction emitted `abort` and not `complete`; then verify the prior committed row and acknowledgment remain unchanged from a fresh read. Do not add a production test API.
- **D-05:** Exercise stale-writer behavior with two same-origin pages in the same default browser context: let both observe revision R1, commit R2 from the first, then require the stale second writer to conflict and a new read to preserve R2. Keep identity/refusal checks on real IndexedDB and assert refusal does not import, advance, or overwrite the row.
- **D-06:** Verify confirmed deletion removes only the selected save and leaves a second identity's row unchanged. This was already assigned to Phase 5 by Phase 4 context; it closes the browser-acceptance gap without changing BROWSER-07 implementation ownership.
- **D-07:** Use the project-generated fixture, pinned battery diagnostic, and privacy sentinels to check that local content bytes, private filename/path, selected-session digest, and save payload do not enter requests, URLs, logs, reports, or telemetry. The two fixed fixture identities and digests remain allowed only in the public provenance fields. Reuse the accessible status region and confirmed delete UI.
- **D-08:** Keep broad open/write/quota error injection in the fast Node consumer contracts. Use browser-native controls where they qualify real IndexedDB transaction, reload, origin-sharing, refusal, or deletion behavior. Never fill CI storage to provoke quota behavior.

### Aggregation, documentation, and CI
- **D-09:** Extend the current strict scenario inventory and its mutation tests for the new `host-saves` result. Preserve exact order and identity matching, and fail on missing, duplicate, unknown, failed, skipped, cancelled, timed-out, retried, or mismatched results. Update scenario-count text and timing coverage; the no-argument `./scripts/check-browser-package.sh` remains the canonical command.
- **D-10:** Update the existing `docs/browser-host.md` guide as the single consumer-facing source. Explain same-origin/same-profile orderly reload, reselecting local content, the full storage identity, refusal and scoped deletion, and best-effort/user-clearable browser storage. Do not claim crash or power-loss recovery, eviction resistance, backup, sync, encryption, cross-browser support, snapshots, or private content confidentiality.
- **D-11:** Measure the added scenario and full route before suggesting CI optimization. Keep the existing single Linux browser job and one-attempt scenarios. Avoid new caching, sharding, matrix rows, or infrastructure unless timings establish a recurring critical-path benefit.

### the agent's Discretion
- Choose the smallest readiness probes and scenario-result fields that prove the criteria without exposing per-session data.
- Keep the one-shot IDB abort wrapper isolated to the `host-saves` browser child and restore patched methods after each injected failure.
- Use stronger oracle checks when the generated fixture exposes a stable independent comparison, while retaining pass/fail-only output.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Product scope and prior decisions
- `.planning/workstreams/browser-host/REQUIREMENTS.md` — BROWSER-01/05/06/07, VERIFY-03, DOC-02, and explicit out-of-scope promises.
- `.planning/workstreams/browser-host/ROADMAP.md` — v2.0 boundaries and Phase 5 success criteria.
- `.planning/workstreams/browser-host/STATE.md` — active browser-host workstream position and verification status.
- `.planning/WORKFLOW.md` — bounded fan-out, background-by-default checks, agent-run verification, and evidence-led CI efficiency.
- `.planning/workstreams/browser-host/phases/04-browser-battery-save-lifecycle/04-CONTEXT.md` — accepted lifecycle decisions and Phase 5 acceptance scope, including selected-save deletion.
- `.planning/workstreams/browser-host/phases/04-browser-battery-save-lifecycle/04-VERIFICATION.md` — Phase 4 evidence and explicit browser gaps.

### Browser-save research and consumer documentation
- `.planning/workstreams/browser-host/research/v2.0-browser-saves/SUMMARY.md` — researched architecture, exact claim boundary, evidence requirements, and open implementation questions.
- `.planning/workstreams/browser-host/research/v2.0-browser-saves/ARCHITECTURE.md` — record identity, transaction flow, stale-writer handling, and failure states.
- `.planning/workstreams/browser-host/research/v2.0-browser-saves/FEATURES.md` — user flow, refusal, privacy, and scope boundaries.
- `.planning/workstreams/browser-host/research/v2.0-browser-saves/PITFALLS.md` — failure modes and acceptance evidence.
- `.planning/workstreams/browser-host/research/v2.0-browser-saves/STACK.md` — storage and browser-platform alternatives.
- `docs/browser-host.md` — current consumer guide; remove its stale session-only save claim and keep exact route guidance here.

### Existing implementation and qualification route
- `tests/web-consumer/battery-saves.js` — native IndexedDB identity, validation, replace/readback, revision, and deletion behavior.
- `tests/web-consumer/consumer-host.js` — restore gate, guest advancement, autosave status, refusal, and deletion UI wiring.
- `tests/web-consumer/consumer.html` — accessible status and controls.
- `tests/browser/battery-save-contract.test.mjs` — fast host/store behavioral contracts and injected storage failures.
- `tests/browser/cdp.mjs` — pinned Chrome orchestration and existing host scenarios.
- `tests/browser/qualification.mjs` and `tests/browser/qualification.test.mjs` — exact ordered scenario inventory, aggregation, timing, and negative controls.
- `scripts/check-browser-package.sh` — canonical local/CI command and scenario selection.
- `.github/workflows/browser.yml` — existing Linux browser job; workflow presence alone does not establish administrative branch protection.
- `scripts/check-browser-host-worktree.sh` — clean committed-source snapshot for local browser runs when unrelated workspace files are present.

### Primary platform references
- [W3C Indexed Database API 3.0](https://www.w3.org/TR/IndexedDB/#transaction-lifecycle) — request success versus transaction completion, transaction activity, and abort rollback.
- [W3C Indexed Database API 3.0: transaction scheduling](https://www.w3.org/TR/IndexedDB/#transaction-scheduling) — ordering of overlapping read/write transactions.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) — origin-scoped storage and best-effort retention limits.
- [Chrome for Testing and automation](https://developer.chrome.com/docs/automation-and-testing) — pinned browser automation.
- [Chrome Page Lifecycle API](https://developer.chrome.com/docs/web-platform/page-lifecycle-api) — why page teardown is not a reliable asynchronous save boundary.
- [Chrome DevTools Protocol](https://chromedevtools.github.io/devtools-protocol/) — reuse of the existing version-pinned CDP harness; protocol use is qualified only on the pinned browser row.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/web-consumer/battery-saves.js` already uses native IndexedDB transactions, waits for completion, performs fresh exact readback, and checks revisions in the same transaction.
- `tests/web-consumer/consumer-host.js` exposes host status, advances the public consumer, restores before Start, and uses the accessible live status region.
- `tests/browser/cdp.mjs` already serves an allowlisted loopback consumer, drives trusted input, selects generated files, reloads/opens pages, captures reports, and pins Chrome.
- `tests/browser/qualification.mjs` runs serial scenarios against one built/relocated consumer and aggregates identity-bound results and timings.
- `scripts/check-browser-host-worktree.sh` creates a clean committed-source snapshot for local browser runs when unrelated workspace files are present; hosted CI uses the canonical clean checkout route.

### Established Patterns
- Browser scenarios run serially, use generated licensed fixtures, and emit sanitized evidence bound to source, package, browser, and attempt identity.
- Tests prefer bounded state waits over fixed sleeps; transaction commit is observed through `complete`, not individual request success.
- Fast Node contracts cover injected storage failure classes; the canonical browser route proves only real browser behavior needed for the accepted claim.
- One existing Linux job runs the canonical no-argument command; the aggregate fails closed on missing or non-pass results and does not retry scenarios.

### Integration Points
- Add `host-saves` to the existing scenario inventory, route dispatch, result fixtures, aggregate validation, report/timing schema, and scenario-select CLI help.
- Extend `tests/browser/cdp.mjs` so the same browser origin/profile supports save, same-target reload, re-selection, a second-page stale writer, and abort/refusal/delete controls.
- Extend `tests/browser/qualification.test.mjs` with result evidence and deliberate missing/failed/skipped/cancelled/mismatched mutations, including privacy sentinels.
- Update `docs/browser-host.md` in place so its scenario count and battery-save description match the accepted v2.0 route.

</code_context>

<specifics>
## Specific Ideas

Use a dedicated `host-saves` browser scenario so storage-state failures remain distinct from lifecycle failures. Preserve one temporary profile and loopback origin across page reload and the second same-origin tab. Use readiness/state predicates rather than fixed delays, and report only aggregate behavior.
</specifics>

<deferred>
## Deferred Ideas

- Export/import, backup, sync, cloud accounts, save libraries, and site-data migration.
- Crash, power-loss, browser-termination, and eviction-resistance claims.
- Persistent-storage permission requests, encryption changes, or claims that same-origin data is confidential from other same-origin scripts.
- Other cores, profiles, games, browsers, operating systems, mobile, hardware, broad Wasm, and machine snapshots.
- New CI jobs, dependencies, browser rows, retries, sharding, or a software release for this milestone.
- Administrative branch-protection policy changes; report hosted job evidence without claiming policy enforcement.

</deferred>

---

*Phase: 5-browser-save-qualification-and-guidance*
*Context gathered: 2026-11-10*
