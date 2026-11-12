# Phase 7: PAL Browser Qualification and Guidance - Context

**Gathered:** 2026-11-12  
**Status:** Ready for planning

<domain>
## Phase Boundary

Complete the exact v2.1 browser-host qualification through the existing relocated LibFuturo package, installed C/Wasm consumer and pinned Chrome 157 Linux/amd64 route. Exercise NTSC and PAL in the actual browser, prove the old same-content v0.11.1 save is refused and preserved through the explicit non-persistent start, verify selected deletion and current v0.12.0 save/reload, bind each scenario's observed profile separately from the declared package profile set, and align browser guidance. Keep hosted CI pending until the exact tested source, authorized remote ref and workflow are bound.

</domain>

<decisions>
## Implementation Decisions

### Old-build save compatibility
- Seed a structurally valid same-content battery-save row under the recorded v0.11.1 NTSC identity: core source/build `d58f125297c4d63a7a8108112a5eafff6f53a76a` / `muhtari-d58f125297c4d63a7a8108112a5eafff6f53a76a`, and LibFuturo package build `sha256:7eaad509365cff5b42103ea7338b156e577f6d8ffc38f7410e069f6f8328d607`.
- Prove the seeded row validates under that historical identity and that the current v0.12.0 consumer refuses it solely because the exact build identity differs. Keep the content digest, profile/configuration, extent, envelope, payload and payload digest valid.
- Observe the actual trusted “Start without saving” path. The old row must remain byte/field-equivalent and no restore/import or IndexedDB replacement may occur during the non-persistent session.
- Explicitly confirm deletion of the selected incompatible row, prove an independent content row remains unchanged, then reselect the fixture and prove a current v0.12.0 NTSC save/reload restores before the guest advances.
- Use generated deterministic content and privacy-safe in-page comparisons. Do not store raw content/save bytes or expose content digest, filename or path in reports/logs.

### Scenario evidence and report contract
- Preserve the eight-scenario inventory and one-attempt serialized runner. Extend the existing `host-saves` route for the legacy-row journey rather than adding a scenario or duplicate route.
- Report the declared ordered NTSC/PAL package set separately from the runtime profile exercised by every scenario. Preserve the tracer's actual NTSC→PAL→NTSC sequence; capture other scenarios' selected profile/configuration at the browser host boundary.
- Require explicit passing fields for historical identity validation, build-mismatch refusal, row preservation through no-save, selected-only deletion, post-delete current save/reload and each scenario's selected profile. Add a one-fault negative control for each new claim and keep the report sanitizer/privacy scan fail-closed.
- Keep exact source/build, fixture, browser, served artifact and scenario/run binding; missing, false, mismatched, failed, skipped, cancelled, retried or unsafe evidence must fail qualification.

### Canonical route, CI and documentation
- Use focused Node contracts and `--scenario=host-saves` during implementation. Run exactly one final unfiltered `./scripts/check-browser-package.sh` after the last relevant source and documentation change is committed.
- Keep the existing pinned Emscripten/Chrome row and single Linux job. Do not add a dependency, test-only product API, scenario retry, job, cache or shard without measured evidence of a meaningful critical-path improvement.
- Do not dispatch hosted CI until the exact tested source, authorized remote ref and selected workflow match. Keep that result pending while doing the complete local route.
- Update `docs/browser-host.md` and its contract tests to name the incompatible-but-preserved v0.11.1 row, the explicit no-save and deletion choices, current v0.12.0 save/reload behavior and the exact browser/target limit. Make these claims only from the final accepted local evidence; do not claim broader portability, hardware, gameplay or crash/power-loss behavior.
- No maintainer-run UAT is needed for these automatable behaviors.

### the agent's Discretion
- Use the smallest existing CDP/store/report seams that produce real consumer-boundary evidence without adding a production API.
- Keep existing stale-writer, abort, exact-readback, refusal, scoped-delete, NTSC and PAL controls while adding the new journey.
- Keep the user's standing preference for bounded fan-out, clear failure oracles, fast local feedback, low dependency count and no repeated questions for routine choices.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/browser/cdp.mjs` already drives the real `host-saves` flow, same-origin reload, refusal, deletion and privacy checks; extend its current save journey.
- `tests/web-consumer/battery-saves.js` validates exact identity, envelope, extent, payload digest and revision; its store supports selected-key replacement/deletion.
- `tests/web-consumer/consumer-host.js` has the explicit no-save control, persistence-blocked refusal state and confirmation-gated selected-row deletion.
- `tests/browser/qualification.mjs`, `qualification-fixtures.mjs` and `qualification.test.mjs` provide strict allow-listed aggregation and single-fault mutation tests.
- `tests/browser/browser-docs-contract.test.mjs` already checks save claims and qualification limits in `docs/browser-host.md`.
- Historical v0.11.1 evidence supplies exact old core build `muhtari-d58f125297c4d63a7a8108112a5eafff6f53a76a` and LibFuturo build ID `sha256:7eaad509365cff5b42103ea7338b156e577f6d8ffc38f7410e069f6f8328d607`.

### Established Patterns
- Compare the full selected row in the browser context and return booleans only; never emit raw save bytes or content identifiers.
- Confirm deletion with the actual UI, compare the exact selected row key/revision, and preserve an unrelated row.
- Wait for file/restore settlement before asserting Start readiness; keep visible/enabled/in-viewport checks around browser controls.
- Positive fixture records supply all strict schema fields; one-fault mutations must reject a missing or incorrect required observation.
- The package profile set is a declaration; scenario evidence must independently report the selected profile.

### Integration Points
- The canonical `host-saves` scenario lives inside the no-argument route with the existing relocated install and pinned Chrome.
- Report projection must preserve the new selected-profile and save-compatibility fields without widening privacy allow-lists.
- Browser docs and docs contract tests are part of the same final-source acceptance; the workflow/job invocation stays unchanged.

</code_context>

<specifics>
## Specific Ideas

- First validate the synthetic legacy row under its exact old identity; then let the current consumer discover and refuse it for the expected core-build mismatch.
- Preserve the same row through real no-save play, explicitly delete only that row, and continue the existing current-build save/reload proof after reselection.
- Use focused report mutations as fast negative controls, then one canonical full route.

</specifics>

<deferred>
## Deferred Ideas

- Hosted execution remains pending until a tested-source/ref/workflow binding exists; it does not block local phase work.
- Other browsers, hardware, power-loss/crash recovery, eviction resistance, private-mode retention, migration, extra cores/profiles and release publication remain outside this phase.
- No CI infrastructure change is justified by the currently available local timing evidence.

</deferred>

---

*Phase: 7-PAL Browser Qualification and Guidance*  
*Context gathered: 2026-11-12*
