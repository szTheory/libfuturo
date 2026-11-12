# Phase 7: PAL Browser Qualification and Guidance - Pattern Map

**Mapped:** 2026-11-12  
**Files analyzed:** 7 existing route, test, fixture, and documentation files  
**Analogs found:** 7 / 7

Phase 7 extends the existing `host-saves` browser journey and its report contract. The closest patterns already cover IndexedDB identity checks, same-origin reload, explicit delete, report validation, and documentation drift. Keep the eight-scenario inventory and one canonical package route. No new dependency or production storage abstraction is indicated.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `tests/browser/cdp.mjs` | browser integration test | event-driven, IndexedDB/file I/O, request-response | `refuseAndDeleteHostSavesIdentity()` and `prepareHostSavesCompanion()` | exact |
| `tests/browser/qualification.mjs` | report validator/aggregator | batch transform and validation | `scenarioEvidenceErrors()` plus `validateAggregate()` | exact |
| `tests/browser/qualification-fixtures.mjs` | test fixture | transform | `passingScenarioEvidence("host-saves")` | exact |
| `tests/browser/qualification.test.mjs` | report contract test | batch mutation/validation | host-saves mutation table and exact inventory test | exact |
| `tests/browser/browser-docs-contract.test.mjs` | documentation contract test | file I/O and validation | route identity and one-fault documentation drift tests | exact |
| `docs/browser-host.md` | user/developer documentation | static contract | current save guidance and historical qualified-row table | exact |
| `scripts/check-browser-package.sh` | canonical route runner | batch orchestration | existing no-argument full-route branch | existing contract; likely no edit |

The existing `tests/browser/battery-save-contract.test.mjs` is a useful lower-layer analog for host state-machine behavior. It is supplementary to the real-browser `cdp.mjs` oracle, not a substitute for it.

## Pattern Assignments

### `tests/browser/cdp.mjs` (browser integration test, event-driven and IndexedDB I/O)

**Analog:** `refuseAndDeleteHostSavesIdentity()` (lines 2867-3048); surrounding `host-saves` route owns reload/restore and evidence aggregation.

The current refusal helper creates a row, selects the same content again, waits for settled refusal, instruments native import and IndexedDB `put`, then compares the selected row before and after refusal:

```js
const corrupt = structuredClone(row);
corrupt.identity.profileId = "host-saves-private-profile-canary";
// ...replace payload with a privacy sentinel and recompute its digest...
state.corruptBeforeRefusal = structuredClone(corrupt);
```

```js
const refused = await waitForValue(companion, "window.LibFuturoHost.report()",
  value => value.last_selection === "loaded" && !value.file_read_pending &&
    value.battery_save_status === "refused",
  "identity-mismatch save refusal without import or guest advance");
```

```js
refusal_no_import: instrumentation.counters.importCalls === 0,
refusal_no_advance: host.progress === 0 && host.advances === 0,
refusal_no_replace: instrumentation.counters.putCalls === 0 &&
  privateRowText(current) === privateRowText(state.corruptBeforeRefusal),
```

**Minimal extension:** Replace or supplement the deliberately corrupt row with a structurally valid, digest-valid historical v0.11.1 row for the same selected content and NTSC profile/configuration. Its old core build identity must be the mismatch that causes refusal. Capture the entire row before selection; assert refusal and explicit “Start without saving” leave it byte/field-equivalent, with no import, `put`, acknowledgment, or guest advance. Then use the existing confirmation/delete path and verify only that content-digest key is removed. Complete the current v0.12.0 save/reload continuation in this same `host-saves` scenario. Keep the existing selected-only delete evidence and privacy scan.

The helper currently proves a different case (corrupt identity plus payload sentinel), so reusing it unchanged would not establish old-build incompatibility. Avoid adding a second scenario or route. Preserve the existing settled-wait condition (`!file_read_pending`) so the test cannot race the asynchronous restore lookup. The old row fixture must retain a valid envelope, expected extent, and payload digest; otherwise the test only proves corruption refusal.

### `tests/web-consumer/battery-saves.js` (store implementation, IndexedDB file I/O)

**Analog:** exact store validation and compare-before-delete.

```js
const rowFields = ["contentDigest", "identity", "envelopeVersion", "hostRevision", "payload", "payloadDigest"];
if (!hasExactKeys(row, rowFields) || !hasExactKeys(row.identity, IDENTITY_FIELDS) ||
    row.contentDigest !== identity.contentDigest ||
    row.envelopeVersion !== ENVELOPE_VERSION ||
    !equalIdentity(row.identity, identity) ||
    !Number.isSafeInteger(row.hostRevision) || row.hostRevision < 1) return false;
```

```js
const sameObservedRevision = currentHasRevision === observedToken.hasRevision &&
  (!currentHasRevision || equalObservedValue(current.hostRevision, observedToken.revision));
if (!current || current.contentDigest !== identity.contentDigest || !sameObservedRevision) {
  try { transaction.abort(); } catch {}
  await done.catch(() => {});
  throw Object.assign(new Error("selected save row changed in another session"), { code: "conflict" });
}
await requestValue(objectStore.delete(identity.contentDigest));
await done;
```

This is the contract the fixture should exercise: old core-build identity fails exact identity matching before restore; deletion uses the captured raw revision token and the selected content digest. Do not add migration logic, rewrite the key, or broaden the store API for this proof.

### `tests/web-consumer/consumer-host.js` (host controller, request-response with asynchronous store)

**Analog:** restore/refusal state transition (lines 439-494) and explicit deletion (lines 552-590).

```js
state.save.deleteToken = { hasRevision, revision };
state.save.recordPresent = true;
let valid = false;
try { valid = await store.validate(row, identity); } catch {}
if (!valid) {
  state.persistenceBlocked = true;
  setSaveStatus("refused", "Saved battery data could not be verified. Start without saving, delete it for this game, or choose another game.");
  return;
}
```

```js
if (!window.confirm("Delete the saved battery data for this selected game? This cannot be undone.")) return false;
await state.save.store.delete(state.save.identity, state.save.deleteToken);
state.save.recordPresent = false;
state.save.expectedRevision = 0;
state.save.acknowledgedRevision = 0;
```

Phase 7 should verify these current transitions at the shipped consumer boundary; no controller change is implied unless the new browser journey exposes a defect. Keep explicit confirmation and current-content scoping.

### `tests/browser/qualification.mjs` (strict evidence validator and route aggregator)

**Analog:** `SCENARIO_INVENTORY` and `SCENARIO_EVIDENCE_KEY` (lines 18-42), then `scenarioEvidenceErrors()` host-saves branch (lines 728-755) and required report fields (lines 852-879).

```js
} else if (scenario === "host-saves") {
  const saves = evidence.saves;
  if (saves?.save_status !== "saved" || saves?.transaction_complete !== true ||
      saves?.new_javascript_realm !== true || saves?.fixture_reselected !== true ||
      saves?.restore_status !== "restored" || saves?.restore_before_advance !== true) {
    errors.push("host-saves CDP evidence lacks the 1/1 save, pre-advance 1/1 restore, or 2/2 continuation readback");
  }
  const requiredNativeControls = ["abort_after_put_success", "stale_writer_conflict",
    "refusal_no_import", "refusal_no_advance", "refusal_no_replace", "delete_confirmed"];
  if (requiredNativeControls.some(field => saves?.[field] !== true)) { /* reject */ }
}
```

**Minimal extension:** Add explicit required evidence for historical-build refusal, refusal-row preservation after non-persistent start, and current-build save/reload after selected-row deletion. Add the fields to the same `saves` schema. Keep strict booleans/statuses, attempt-one run metadata, and run/source identity checks. Do not add a scenario name or retry behavior. `SCENARIO_INVENTORY` currently has exactly one `host-saves` entry among eight scenarios.

### `tests/browser/qualification-fixtures.mjs` and `tests/browser/qualification.test.mjs` (fixture and report contract test)

**Analog:** the passing host-saves fixture (fixture lines 222-237) supplies every accepted field. The contract test first asserts one exact eight-scenario inventory (lines 14-28), then uses a one-field mutation table (lines 809-850): mutate an otherwise passing scenario report, call `validateAggregate`, and require a diagnostic.

```js
["refusal imported media", saves => { saves.refusal_no_import = false; }],
["refusal advanced guest", saves => { saves.refusal_no_advance = false; }],
["refusal replaced row", saves => { saves.refusal_no_replace = false; }],
["deletion lacked confirmation", saves => { saves.delete_confirmed = false; }],
["deletion changed unrelated row", saves => { saves.delete_selected_only = false; }],
```

**Minimal extension:** Set new fields true only in the synthetic passing fixture, then add one negative-control mutation per new acceptance claim, including absent/false result cases as appropriate. Keep the exact inventory assertion unchanged. Fixture truth is synthetic validator input, not browser evidence; the actual `cdp.mjs` route must produce the corresponding measurements.

### `tests/browser/browser-docs-contract.test.mjs` and `docs/browser-host.md` (documentation contract)

**Analog:** the contract test binds documentation to exact script/package identity (lines 247-261), rejects unsupported storage promises (lines 271-290), and mutates one pinned field at a time to expose stale guidance (lines 292 onward). The guide has the existing user-facing save contract (lines 71-100), historical v0.11.1 row (lines 54-69), and pass interpretation (lines 127-156).

```js
const errors = validateDocumentation(files);
assert.deepEqual(errors, [], errors.join("\n"));
```

The guide already says mismatched rows are refused, old rows are not replaced, non-persistent start and selected-row deletion are available, and confirmation is required. Update the current qualification status only after final aggregate evidence passes. Add a contract for the concrete old-build behavior: the v0.11.1 row remains unchanged on refusal and non-persistent start, the user must explicitly delete it to use the selected identity, and v0.12.0 then creates/restores its own save on the qualified same-origin orderly-reload route. Retain the historical row and limits on crash/power-loss, eviction, migration, portability, backup/sync, and privacy promises. Do not imply old saves are migrated.

### `scripts/check-browser-package.sh` (canonical build and browser route)

**Analog:** usage identifies focused scenario modes (lines 26-40), while the no-argument path enables package, consumer, and full browser qualification; full mode calls `qualification.mjs --run` once (lines 671-678).

Keep the default route as the only final qualification route and add old-build compatibility within its existing `host-saves` scenario. Focused `--scenario=host-saves` is useful during development; it is not the final aggregate. No new CI job, duplicate command, or dependency is indicated by Phase 7.

## Shared Patterns

### Exact identity and preservation

**Sources:** `tests/web-consumer/battery-saves.js` lines 210-223 and 285-319; `tests/browser/cdp.mjs` lines 2933-2953. Seed one record under the selected content digest, use the current exact identity validator, and compare the full row before/after refusal and the non-persistent start. A refusal result alone is insufficient if the row may have changed.

### Same-origin reload evidence

**Sources:** `tests/browser/cdp.mjs` `prepareHostSavesCompanion()` around lines 2702 onward and the existing host-saves evidence collection around lines 3151-3380. Keep the same origin, create a new page/JS realm, reselect the fixture, wait for restore to settle before any guest advance, and use the independent media oracle. Continue to use trusted UI actions and in-viewport/enabled checks for browser buttons.

### Strict report and docs contracts

**Sources:** `tests/browser/qualification.mjs` lines 728-755 and 1280-1303; `tests/browser/qualification.test.mjs` lines 809-850; `tests/browser/browser-docs-contract.test.mjs` lines 247-315. Positive fixture, one-fault negative controls, exact scenario count, source/run identity, and documentation identity pins should remain aligned. Do not accept missing, failed, skipped, mismatched, or retried scenario evidence as qualification.

### Small dependency surface and privacy

Use the existing Node built-ins, CDP harness, IndexedDB instrumentation, and report machinery. Continue scanning evidence/logs for local paths, filenames, selected bytes, and payload canaries. Do not put ROM/content bytes or user file metadata into tracked fixtures, reports, or logs.

## No New Analog Needed

No new production file or alternate IndexedDB abstraction is implied. Existing tests already cover refusal and explicit delete at the store/state-machine layer; Phase 7's distinct gap is a valid prior-build row observed through the real browser consumer, plus strict evidence and documentation of that result.

## Metadata

**Analog search scope:** `tests/web-consumer/`, `tests/browser/`, `scripts/`, and `docs/`.  
**Tracked-source gate:** every path above was confirmed tracked with `git ls-files`.  
**Verification:** read-only source mapping; no tests or CI were run.
