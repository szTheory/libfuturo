# Phase 5: Browser Save Qualification and Guidance - Research

**Researched:** 2026-11-10
**Domain:** Browser IndexedDB acceptance, pinned Chrome/CDP qualification, Linux CI aggregation, and consumer documentation
**Confidence:** HIGH for repository patterns and locked scope; MEDIUM for new scenario runtime until measured

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Browser scenario and reload proof
- **D-01:** Add one dedicated serial `host-saves` scenario to the existing browser qualification inventory, relocated consumer, pinned Chrome process, and required Linux job. Keep reload and storage state in that scenario so failures remain separate from `host-lifecycle`; do not add a new job, dependency, browser row, or retry path.
- **D-02:** Save using the real consumer and native IndexedDB, wait for transaction completion and exact fresh readback, then reload the same page target. Assert the origin is unchanged and the JavaScript realm is new, wait on host readiness instead of fixed sleeps, and reselect the generated fixture through the existing CDP file-input path.
- **D-03:** Prove matching media is imported before any positive guest advance. Use the independent generated-fixture continuation oracle. Keep payload bytes and selected-session digests in browser memory and report only sanitized booleans, counts, statuses, and scenario identity.

### Failure, conflict, refusal, and deletion evidence
- **D-04:** Exercise native IndexedDB transaction abort in the browser route with a one-shot test-harness wrapper around the real `IDBObjectStore.put` request. Abort from its `success` event; assert the request succeeded but the transaction emitted `abort` and not `complete`; then verify the prior committed row and acknowledgment remain unchanged from a fresh read. Do not add a production test API.
- **D-05:** Exercise stale-writer behavior with two same-origin pages in the same default browser context: let both observe revision R1, commit R2 from the first, then require the stale second writer to conflict and a new read to preserve R2. Keep identity/refusal checks on real IndexedDB and assert refusal does not import, advance, or overwrite the row.
- **D-06:** Verify confirmed deletion removes only the selected save and leaves a second identity's row unchanged. This was already assigned to Phase 5 by Phase 4 context; it closes the browser-acceptance gap without changing BROWSER-07 implementation ownership.
- **D-07:** Use the generated fixture and privacy sentinels to check that local content bytes, private filename/path, selected-session digest, and save payload do not enter requests, URLs, logs, reports, or telemetry. The fixed generated-fixture digest remains allowed only in the existing public provenance field. Reuse the accessible status region and confirmed delete UI.
- **D-08:** Keep broad open/write/quota error injection in the fast Node consumer contracts. Use browser-native controls where they qualify real IndexedDB transaction, reload, origin-sharing, refusal, or deletion behavior. Never fill CI storage to provoke quota behavior.

### Aggregation, documentation, and CI
- **D-09:** Extend the current strict scenario inventory and its mutation tests for the new `host-saves` result. Preserve exact order and identity matching, and fail on missing, duplicate, unknown, failed, skipped, cancelled, timed-out, retried, or mismatched results. Update scenario-count text and timing coverage; the no-argument `./scripts/check-browser-package.sh` remains the canonical command.
- **D-10:** Update the existing `docs/browser-host.md` guide as the single consumer-facing source. Explain same-origin/same-profile orderly reload, reselecting local content, the full storage identity, refusal and scoped deletion, and best-effort/user-clearable browser storage. Do not claim crash or power-loss recovery, eviction resistance, backup, sync, encryption, cross-browser support, snapshots, or private content confidentiality.
- **D-11:** Measure the added scenario and full route before suggesting CI optimization. Keep the existing single Linux browser job and one-attempt scenarios. Avoid new caching, sharding, matrix rows, or infrastructure unless timings establish a recurring critical-path benefit.

### the agent's Discretion
- Choose the smallest readiness probes and scenario-result fields that prove the criteria without exposing per-session data.
- Keep the one-shot IDB abort wrapper isolated to the `host-saves` browser child and restore patched methods after each injected failure.
- Use stronger oracle checks when the generated fixture exposes a stable independent comparison, while retaining pass/fail-only output.

### Deferred Ideas (OUT OF SCOPE)
- Export/import, backup, sync, cloud accounts, save libraries, and site-data migration.
- Crash, power-loss, browser-termination, and eviction-resistance claims.
- Persistent-storage permission requests, encryption changes, or claims that same-origin data is confidential from other same-origin scripts.
- Other cores, profiles, games, browsers, operating systems, mobile, hardware, broad Wasm, and machine snapshots.
- New CI jobs, dependencies, browser rows, retries, sharding, or a software release for this milestone.
- Administrative branch-protection policy changes; report hosted job evidence without claiming policy enforcement.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| VERIFY-03 | Canonical real-browser save/reload/restore route plus deterministic abort, identity/refusal, privacy, stale-writer and scoped-deletion controls, with strict required Linux aggregation | Existing `tests/browser/qualification.mjs`, `qualification.test.mjs`, `cdp.mjs`, browser consumer contract tests, and `scripts/check-browser-package.sh` are the extension points. |
| DOC-02 | Consumer guidance for exact route, reselection, identity/refusal, deletion and best-effort storage limits | Update the existing `docs/browser-host.md`; its current battery-save statements are stale. |
</phase_requirements>

## Project Constraints (from AGENTS.md)

- Use the selected `browser-host` workstream paths and preserve current project/phase decisions.
- Keep native defaults/API 7/default-off checks and the separate macOS CI intact.
- Use generated/licensed fixtures; keep ROM/content bytes and private filenames/paths out of tracked files, logs and evidence.
- Use the same canonical command locally and in CI, and prove behavior at the relocated installed-consumer and actual browser boundary.
- Run repeatable automated checks in background by default; keep verification agent-run and avoid user-run UAT for deterministic behavior.
- Use timing evidence before changing CI layout; distinguish setup/queue time from execution and keep artifact/source identity and failure reporting.
- Work only in this repository. Do not alter sibling repositories, release, publish, or claim browser/platform support beyond accepted scope.

## Summary

Phase 5 is a qualification and documentation phase over the Phase 4 host-owned save path. Extend the existing browser suite with the `host-saves` scenario, keeping the current generated fixture, relocated consumer build, serial scenario runner, temporary browser profile, and pinned Linux/amd64 Chrome route. Reuse current IndexedDB operations rather than adding test-only production interfaces. The browser case must distinguish request success from transaction completion and successful replacement from acknowledgment, and must prove the same-origin orderly reload/import sequence against an independent generated-fixture continuation oracle.

The cheap Node contracts should continue to own broad storage error classes and strict result-aggregation mutations. The real browser scenario owns only the browser semantics that doubles cannot establish: IndexedDB abort rollback, same-origin sharing across pages, reload/realm identity, real refusal/deletion behavior, and privacy boundary. The phase’s extra selected-save deletion case closes the Phase 4 browser evidence gap while BROWSER-07 implementation remains owned by Phase 4. No extra CI job, dependency, browser row, retry, matrix or quota exhaustion experiment is warranted.

**Primary recommendation:** add and validate one ordered `host-saves` evidence result in the existing strict aggregate; execute it through the existing no-argument route on current source; update the existing guide and scenario count; compare per-scenario and end-to-end timings before proposing any CI optimization.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| IndexedDB save, readback, restore, abort and deletion browser behavior | Browser / Client | Database / Storage | IndexedDB and the consumer host own the persistence boundary; no server/database service participates. |
| Same-origin second-page stale-writer control and reload | Browser / Client | — | Existing CDP orchestration controls the two pages and the same browser context. |
| Scenario identity, order, status and timing validation | Test / CI harness | Browser / Client | The Node aggregate validates sanitized child reports and binds them to the exact consumer/browser run. |
| User-facing storage claims and limitations | Documentation | Browser / Client | The guide must match the qualified route and avoid promises beyond that route. |

## Standard Stack

### Core

| Library / tool | Version | Purpose | Why standard |
|---|---|---|---|
| Native IndexedDB | Browser-provided | Real save, readback, transaction-abort, reload and same-origin tests | Existing `tests/web-consumer/battery-saves.js` uses the real API; phase decisions require browser-native behavior. |
| Node.js built-ins and CDP WebSocket | Existing pinned runtime | Serial scenario orchestration, test server, CDP control and aggregation | Existing harness explicitly checks for built-in `WebSocket`; no new test dependency is approved. |
| Chrome for Testing Headless Shell | `157.0.8103.50`, Linux/amd64 | One pinned browser qualification row | Fixed by browser-host roadmap/context; do not widen it. |
| Canonical browser route | `./scripts/check-browser-package.sh` | Local and required Linux CI qualification | Existing workflow calls this no-argument command. |

### Supporting

| Existing component | Purpose | Use |
|---|---|---|
| `tests/browser/cdp.mjs` | Browser child launch, CDP, input, file selection, reporting | Add dedicated scenario behavior and normalized sanitized fields here. |
| `tests/browser/qualification.mjs` | Ordered scenario inventory, child execution, aggregate validation, timing | Include `host-saves` in the exact inventory/evidence schema, serial one-attempt run, and timing validation. |
| `tests/browser/qualification.test.mjs` | Aggregate/result fixture mutation tests | Assert order and reject missing/duplicate/unknown/non-pass/cancelled/timed-out/retried/mismatched result controls. |
| `tests/browser/battery-save-contract.test.mjs` | Fast consumer/store behavioral tests | Retain broad deterministic open/write/quota/refusal/acknowledgment failures here. |
| `docs/browser-host.md` | Single consumer guide | Replace stale session-only claim and explain qualified persistence boundaries. |

**Installation:** none. Do not add runtime or test packages for this phase.

## Architecture Patterns

### Existing qualification seam

`qualification.mjs` owns an immutable serial inventory and expected scenario evidence keys. `cdp.mjs` handles scenario dispatch and validates scenario-specific browser results. `qualification.test.mjs` builds synthetic reports and deliberately mutates them to prove the aggregate rejects invalid evidence. Preserve this division: browser behavior stays in the browser child; deterministic report-policy tests stay in Node.

### `host-saves` scenario flow

Use one dedicated scenario and an isolated temporary browser profile. Through the relocated public consumer, select generated fixture, advance to a deterministic saved state, and observe native transaction completion plus exact fresh readback before marking saved. Capture the current target URL/origin and realm identity; reload that same target; wait for host readiness through a state predicate; reselect the fixture using the current file-input/CDP path; then assert matching media is imported before positive advance. Compare against the independently generated continuation oracle. Never infer correctness from a fixed delay or only from a successful IndexedDB request callback.

For abort, patch only the browser child’s `IDBObjectStore.put` once, abort the live transaction from request success, verify abort-not-complete, then make a fresh read of the prior row and acknowledgment. For stale writer, open two same-origin pages in the same default browser context, read R1 in both, commit R2 in one, and assert the stale write conflicts and a fresh read remains R2. Use real IndexedDB for identity/refusal and deletion assertions. Delete only the currently selected exact identity and prove a second identity remains byte-for-byte unchanged.

### Evidence and privacy

Extend only allowlisted report fields. Report pass/fail booleans, counts, statuses, scenario identity, source/browser/package/run identity and elapsed time. Keep selected-session digest and save bytes in page memory; do not include them in URLs, logs, reports, telemetry, artifacts or network requests. The existing fixed generated-fixture digest is permitted only in the established public source-provenance field. Use privacy sentinels and assert the aggregate’s allowlist strips unexpected nested fields.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Browser protocol transport | A new automation library or WebSocket package | Existing Node built-in WebSocket and `tests/browser/cdp.mjs` | Locked dependency-free CDP harness is already in use. |
| Fake proof of IndexedDB commit/abort | Test-only production storage API or Node-only imitation | Actual browser IndexedDB and the one-shot harness wrapper | Request success alone does not prove transaction completion; abort semantics require the real browser storage engine. |
| Quota behavior | Fill CI/browser storage to exhaustion | Existing deterministic Node contract injection | Quota exhaustion is nondeterministic, costly, and expressly excluded from browser acceptance. |
| Aggregate acceptance | Lenient report counting or rerunning failed scenarios | Existing strict ordered aggregate and mutation tests | Missing, duplicate, skipped, cancelled or mismatched evidence must not pass. |

## Common Pitfalls

1. **Request success mistaken for commit.** The injected `put` request can succeed before its transaction aborts. Verify abort event and absence of complete, then fresh-read the prior row.
2. **Reload tested in the wrong page/profile.** Preserve the same origin and browser context, assert a new JS realm, and reselect the generated local file after reload.
3. **Restore oracle is circular.** Generate expected continuation independently and assert restore precedes any positive guest advancement.
4. **Scenario output leaks private content identity.** Do not serialize per-session digests, payloads, paths, or sentinel values; assert privacy from request/URL/log/report surfaces.
5. **Strict aggregation weakened to accommodate a new result.** Extend exact order and identity checks; keep attempt count at one and add negative mutation controls for the new scenario.
6. **CI timing interpreted as additive.** Scenario intervals are serial, while build/setup intervals nest inside Docker execution; compare stage domains correctly and do not sum nested intervals into total.
7. **Documentation overstates browser storage guarantees.** Limit claims to orderly same-origin/same-profile reload for this exact route; storage remains best-effort and user-clearable.

## Validation Architecture

| Requirement | Behavior | Test type | Automated command | Existing infrastructure |
|---|---|---|---|---|
| VERIFY-03 | Real IndexedDB commit/readback/reload/restore, abort, stale writer, refusal, privacy and selected-save deletion | Pinned browser integration/e2e | `./scripts/check-browser-package.sh` | Canonical command exists; `host-saves` scenario and its assertions are new. |
| VERIFY-03 | Exact ordered inventory, sanitized fields, result identity and strict rejection of malformed/missing/non-pass results | Node unit/contract | `node --test tests/browser/qualification.test.mjs` | Existing aggregate mutation suite; extend with `host-saves`. |
| VERIFY-03 | Broad storage error, refusal, acknowledgment and helper behavior | Node consumer contract | `node --test tests/browser/battery-save-contract.test.mjs` | Existing deterministic contract suite; retain it as low-cost coverage. |
| DOC-02 | Guide describes the accepted route, identity, refusal/deletion and storage limits accurately | Node documentation contract and browser-suite doc check | Canonical `./scripts/check-browser-package.sh` | Existing guide contract is part of the canonical route; update its scenario count and battery-save assertions. |

The canonical command rebuilds and relocates the consumer before running the complete suite, which establishes current-source routing. Do not use a previous phase’s saved lifecycle report as current-source proof. The only CI job remains `.github/workflows/browser.yml`’s existing Linux browser job; workflow declaration alone does not prove branch-protection enforcement.

## CI Timing Review

The scenario’s time is currently unknown. Add its normal per-scenario timing to the existing report and compare the full route plus nested setup/build/scenario intervals against available local or hosted historical evidence. Separate queue/setup from execution where timing metadata exists. Do not infer an optimization or introduce cache/sharding/matrix/infrastructure solely from expected runtime. If evidence shows a recurring critical-path cost, propose the smallest scoped improvement while preserving source identity, required browser acceptance and one-attempt failure semantics. Do not treat the phase as an external hosted-run count gate; project policy authorizes recurring LibFuturo CI for this scope subject to provider limits.

## Security Domain

### Applicable ASVS Categories

| Category | Applies | Control in this phase |
|---|---|---|
| V4 Access Control | Yes | Deletion is scoped to the selected exact identity; assert unrelated record remains. |
| V5 Input Validation | Yes | Refusal controls ensure incompatible/corrupt records are not imported, advanced or overwritten. |
| V6 Cryptography | Limited | Treat digest as local identity metadata only; do not claim encryption or same-origin confidentiality. |
| V8 Data Protection | Yes | Sentinel checks ensure content bytes, private path/name, selected digest and payload do not escape allowed local storage/report surfaces. |

### Known threat patterns

| Pattern | STRIDE | Mitigation evidence |
|---|---|---|
| Cross-identity deletion or stale tab replacement | Tampering | Real IndexedDB second-row preservation and R1/R2 compare-and-swap conflict assertions. |
| Incompatible save imported before validation | Tampering / Elevation of privilege | Refusal asserts no import or positive advance and preserves stored record. |
| Save/content identity escapes to logs or network | Information disclosure | Sentinel inspection across requests, URLs, logs, reports and telemetry; allowlisted aggregation. |

## Sources

### Primary in-repository evidence

- `tests/browser/qualification.mjs` — current serial scenario inventory, evidence schema and aggregate validation.
- `tests/browser/qualification.test.mjs` — exact order, mutation fixtures and aggregation contract tests.
- `tests/browser/cdp.mjs` — CDP orchestration, browser scenario dispatch and evidence checks.
- `tests/web-consumer/battery-saves.js` — native IndexedDB helper, transaction handling, fresh readback and exact-identity deletion.
- `scripts/check-browser-package.sh` — clean committed-source archive, canonical no-argument route and one-attempt selection.
- `.github/workflows/browser.yml` — current Linux job calls canonical command.
- `docs/browser-host.md` — existing guide and stale battery-session-only statements to replace.
- `.planning/workstreams/browser-host/phases/04-browser-battery-save-lifecycle/04-VERIFICATION.md` — Phase 4 implementation truths and explicit current-source/browser gaps.

### External platform references

- [W3C Indexed Database API 3.0: transaction lifecycle](https://www.w3.org/TR/IndexedDB/#transaction-lifecycle) — transaction completion/abort semantics (specified in Phase 5 CONTEXT; no alternative storage design considered).
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) — best-effort origin storage boundary (specified in Phase 5 CONTEXT).
- [Chrome for Testing automation](https://developer.chrome.com/docs/automation-and-testing) — pinned browser automation context (specified in Phase 5 CONTEXT).

## Assumptions Log

No unresolved implementation assumptions identified. Runtime cost and the successful browser result remain to be measured by the phase’s canonical route; neither is assumed to pass or to justify optimization in advance.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — pinned by accepted scope and observed existing route files.
- Architecture: HIGH — current consumer and harness sources were inspected; implementation boundaries are explicit.
- Pitfalls: HIGH — derived from current evidence contract and Phase 4 verification gaps.
- CI timing: MEDIUM — the reporting mechanism exists but the added scenario has not been measured.

**Research date:** 2026-11-10
**Valid until:** 2026-12-10 (repository-local patterns; recheck if route or pinned browser changes)
