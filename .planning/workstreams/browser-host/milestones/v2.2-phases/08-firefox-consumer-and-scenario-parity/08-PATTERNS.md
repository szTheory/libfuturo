# Phase 8 Pattern Map: Firefox Consumer and Scenario Parity

**Scope:** Implementation patterns for the pinned Firefox BiDi route and shared consumer outcomes. Read-only mapping; no source changes or checks were run.

## Likely implementation files and closest analogs

| Likely file | Existing analog and pattern | Guidance / risk |
|---|---|---|
| `scripts/check-browser-package.sh` | Existing Chrome archive setup uses explicit version/revision/URL/hash constants, digest-verified cache/download, extracted binary version check, runtime-package inventory, stage timing, and evidence identity inside the digest-pinned SDK container. | Add Firefox/geckodriver setup after the shared package/consumer build. Keep cache keys/content checks exact, record all runtime versions, run both browser routes serially, and do not duplicate compilation. Inspect whether existing apt packages satisfy official Firefox's shared-library requirements before adding packages. |
| `tests/browser/bidi.mjs` (new) | `CdpConnection` in `tests/browser/cdp.mjs` provides built-in WebSocket connection, request IDs, pending response map, deadline, event listeners, and close rejection. | Use a separate BiDi session/connection implementation and BiDi envelope/error decoding. Do not make BiDi pretend to be CDP or copy CDP domain names. Test malformed messages, command timeout/error, event routing, and close cleanup. |
| `tests/browser/cdp.mjs` and/or shared scenario module | The current runner owns browser setup, utilities, privacy/log/network observations, and eight scenario implementations in one file. Scenario-specific expectations live in `expectedScenarioResults`. | Keep Chrome behavior as the baseline while extracting only the high-level operations/assertions proven reusable. Preserve per-engine diagnostics. Do not duplicate the entire runner or broadly refactor without a Chrome regression route. Existing tests inspect CDP source structure, so update those source contracts explicitly. |
| `tests/browser/qualification.mjs` | Owns pinned runner selection/injection, required scenario inventory, serialization, attempt count, child status, and strict aggregate validation. | Add engine-aware Firefox evidence through an explicit schema/versioned path. Keep missing/failed/skipped/cancelled/retried results fail-closed and do not weaken the current Chrome contract. |
| `tests/browser/qualification-fixtures.mjs` and `qualification.test.mjs` | Positive fixture records and one-fault mutation tests prove that required observations are actually checked by the validator. | Add Firefox identity/runtime fields and one deliberate invalid value at a time; assert each missing/mismatched required field rejects. Keep source/profile/artifact and privacy checks. |
| `tests/browser/hosted-evidence.mjs`, `.github/workflows/browser.yml` | Current hosted report validator binds run/ref/workflow/source evidence; one Linux workflow route is gated on exact identity. | Phase 8 may emit local evidence and engine identity; hosted source/ref/workflow wiring belongs to Phase 9. Keep an unbound hosted result visibly pending. Do not dispatch against a source mapping that is not established. |
| `tests/browser/browser-docs-contract.test.mjs`, `docs/browser-host.md` | Docs contract tests ensure public statements match measured browser scope and limitations. | Phase 9 should name the exact Firefox row only after accepted route evidence exists. Do not claim Firefox support from the protocol probe alone. |

## Data and behavior owners

- `tests/browser/cdp.mjs` currently owns browser-observed behavior and Chrome protocol facts; do not move product acceptance into the BiDi transport.
- `tests/browser/qualification.mjs` owns scenario completeness and no-retry aggregation.
- `tests/browser/qualification-fixtures.mjs` and mutation assertions own validator negative controls.
- `scripts/check-browser-package.sh` owns the build/relocation/browser execution boundary and reusable build artifacts.
- `tests/browser/hosted-evidence.mjs` and `docs/browser-host.md` own hosted trust/evidence and public qualification claims respectively.

## Planning consequences

1. Start with exact-artifact setup plus an exact Firefox/geckodriver capability probe in the existing container. The protocol specification is not a Firefox implementation guarantee.
2. Make the protocol transport independently testable before adding all scenario routes.
3. Preserve the current Chrome route and run it after shared scenario extraction.
4. Keep one artifact build, one Firefox attempt, and all eight outcomes; validate the report with calibrated one-fault mutations.
5. Add no package dependency by default. Only add a test dependency after a bounded prototype proves a concrete advantage over the existing Node built-ins.

## Required reading for implementation

- [Phase 8 context](08-CONTEXT.md)
- [Phase 8 research](08-RESEARCH.md)
- [Phase 8 UI preservation contract](08-UI-SPEC.md)
- [Current route](../../../../../scripts/check-browser-package.sh)
- [Current Chrome scenarios](../../../../../tests/browser/cdp.mjs)
- [Qualification aggregator](../../../../../tests/browser/qualification.mjs)
- [Strict validator tests](../../../../../tests/browser/qualification.test.mjs)
