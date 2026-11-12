---
phase: 07-pal-browser-qualification-and-guidance
verified: 2026-11-12T09:27:47.829Z
status: passed
score: 12/12 must-haves verified
covered_files:
  - .github/workflows/browser.yml
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-01-PLAN.md
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-01-SUMMARY.md
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-02-PLAN.md
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-02-SUMMARY.md
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-03-PLAN.md
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/07-03-SUMMARY.md
  - .planning/workstreams/browser-host/phases/07-pal-browser-qualification-and-guidance/evidence/07-final-route.md
  - docs/browser-host.md
  - scripts/check-browser-package.sh
  - tests/browser/battery-save-contract.test.mjs
  - tests/browser/browser-docs-contract.test.mjs
  - tests/browser/cdp.mjs
  - tests/browser/profile-contract.test.mjs
  - tests/browser/qualification-fixtures.mjs
  - tests/browser/qualification.mjs
  - tests/browser/qualification.test.mjs
  - tests/browser/workflow-contract.test.mjs
  - tests/web-consumer/battery-saves.js
  - tests/web-consumer/consumer-host.js
  - tests/web-consumer/consumer.html
covered_digest: "v4:sha256:dfe94dc8004dd839afbbc398c53e593f036c0f0d4008d03c1c9f8e53ba8c4ab7"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 7: PAL Browser Qualification and Guidance Verification Report

**Phase Goal:** The maintainer can reproduce the exact NTSC/PAL browser journeys and assess save compatibility from strict current-source evidence and accurate user guidance.
**Verified:** 2026-11-12T09:27:47.829Z
**Status:** passed
**Re-verification:** No — no earlier Phase 7 verification report was present.

## Goal Achievement

The latest source candidate is commit `d181005c536f2b466fed19e896f815be236242dc`, tree `15a76a34fb0413c0bfadad308c3f28de610fd885`. I checked the implementation and the report itself rather than relying on the plan summaries. The strict aggregate validator accepts the final report; the clean exact-source route is `qualification-pass` with all eight scenarios passing on attempt one.

### Observable Truths

| # | Truth | Status | Evidence |
|---:|---|---|---|
| 1 | The relocated consumer runs PAL in pinned Chrome and checks the complete raster, cadence, bounded PCM and absence of PAL media/IndexedDB operations, while retaining NTSC playback and persistence journeys. | ✓ VERIFIED | `host-tracer` reports the PAL 320×292 raster (93,440 pixels), last row/pixel, raster and PCM oracles, 3,546,894/71,051 cadence, bounded 48 kHz mono S16 samples and zero media-copy/import/IndexedDB calls. All eight scenario reports pass. See [final route evidence](evidence/07-final-route.md) and ignored aggregate `build/browser-package/phase07-d181005/final-evidence/browser-qualification.json`. |
| 2 | A schema-valid same-content historical v0.11.1 row is refused solely for its old build identity and preserved through refusal and trusted non-persistent play; confirmed selected-row deletion preserves the unrelated row and enables current-build save/reload before advancement. | ✓ VERIFIED | `host-saves` reports `legacy_identity_valid`, build mismatch refusal, full row preservation, trusted no-save advancement with no import/replacement/acknowledgment, selected-only confirmed deletion, independent-row preservation, and current save/restore before advance. All required booleans are true in the passing browser report. The row is a deterministic in-page fixture constructed under the recorded historical identity, not a captured user's browser database. |
| 3 | Reports distinguish declared package profiles from runtime-selected profiles, bind source/build, fixture, browser, served artifacts and scenario results, and reject absent, malformed or mismatched evidence without retries. | ✓ VERIFIED | The exact aggregate binds source commit/tree, package identity, ordered NTSC/PAL profile set, fixture, Chrome 157 Linux/amd64, and four served assets. `host-tracer` reports NTSC→PAL→NTSC; every other scenario reports NTSC. The validator passed and the aggregate has eight pass results, each attempt 1 with empty retry history. Mutation tests exercise missing/wrong/extra profile/hash/save evidence and malformed projection. |
| 4 | The existing one-job Linux workflow still invokes the canonical route; hosted execution remains pending without exact authorized source/ref/workflow binding and is not presented as passing CI or a release gate. | ✓ VERIFIED | [.github/workflows/browser.yml](../../../../../.github/workflows/browser.yml) has one Linux browser job invoking `./scripts/check-browser-package.sh`; workflow contracts enforce that route. Local evidence explicitly distinguishes the local run from hosted execution and says branch-protection enforcement is unverified. No hosted run is claimed. |
| 5 | Browser guidance describes explicit NTSC/PAL choice, exact identities and bounds, unsupported PAL saves/snapshots, preserved incompatible saves and choices, and the narrow qualification scope. | ✓ VERIFIED | [docs/browser-host.md](../../../../../docs/browser-host.md) states these boundaries. The docs contract checks current package/profile identity, PAL limits, historical save choices, hosted status and unsupported claims; the five-file group passed. |
| 6 | Runtime selection evidence reflects the profile sequence actually exercised: tracer NTSC→PAL→NTSC, and NTSC for other scenarios. | ✓ VERIFIED | `cdp.mjs` observes active profile/configuration through `LibFuturoHost.report()` around actual scenario transitions; strict validation compares the common selected-profile sequence with the tracer's independent observation. Final child reports contain the expected sequences. |
| 7 | The seeded historical row is valid under its recorded old identity and differs from the current identity only in core/package build fields. | ✓ VERIFIED | `refuseAndDeleteHostSavesIdentity()` validates the row under the historical identity, verifies the current identity refuses it, and checks the changed fields are exactly the two build fields before seeding IndexedDB. The actual route reports those controls true. |
| 8 | Start-without-saving is a real trusted user path that advances the guest while leaving the old row intact and avoiding import, replacement and acknowledgment. | ✓ VERIFIED | The browser route verifies the control is visible/enabled and the selection/restore state settled, clicks it through trusted CDP input, observes positive advancement, then checks the row and wrapped import/put counters. The `host-saves` report records every corresponding required field true. |
| 9 | Confirmed deletion affects only the selected historical row, preserves another row, and a current v0.12.0 save restores in a new same-origin realm before the guest advances. | ✓ VERIFIED | The route checks the independent row, waits for transaction completion and exact readback, reloads into a new JavaScript realm, reselects the fixture, and requires restore at progress zero before positive advancement. `post_delete_current_save` and `post_delete_current_restore_before_advance` are required aggregate fields and both pass. |
| 10 | Missing or unsafe evidence cannot silently pass, and private content/save values do not appear in persisted reports. | ✓ VERIFIED | `qualification.mjs` applies allow-listed projections, retains served-asset hashes only when they equal trusted identity digests, and validates exact keys and required fields. Mutation tests check sentinel leakage and missing/false fields; the real host-saves privacy scan reports complete and clean. |
| 11 | Browser guidance and route claims do not silently broaden compatibility, storage or release claims. | ✓ VERIFIED | The source-bound docs tests reject unsupported crash/power-loss, eviction, encryption, cross-browser, hardware and broad Wasm claims. The final guide limits evidence to the generated/licensed fixtures and the one pinned browser/target row. |
| 12 | The canonical route remains one-attempt and serialized, without adding a job or dependency. | ✓ VERIFIED | The validator requires the exact eight-scenario inventory, attempt one, empty retry history, and fails after missing/failing results. The browser workflow has one job and the package manifest/code changes introduce no test dependency. The workflow contract group is part of the passing 361-test run. |

**Score:** 12/12 truths verified; 0 present-but-behavior-unverified.

## Required Artifacts

| Artifact | Status | Evidence |
|---|---|---|
| `tests/browser/cdp.mjs` | ✓ VERIFIED | Substantive CDP routes collect live consumer/profile/save/output evidence and produce scenario reports; the canonical route executes them through the relocated consumer. |
| `tests/browser/qualification.mjs` | ✓ VERIFIED | Strictly validates identity, all eight results, attempt/retry policy, required scenario fields, exact served assets and safe projection; it validates the passing aggregate. |
| `tests/browser/qualification-fixtures.mjs` and `qualification.test.mjs` | ✓ VERIFIED | Fixtures are explicitly validator inputs; tests supply them to the validator and cover one-fault failures. They are not used as runtime browser evidence. |
| `tests/web-consumer/consumer-host.js`, `battery-saves.js`, `consumer.html` | ✓ VERIFIED | Live host state and visible controls are read by the CDP route; the browser journey uses the real same-origin IndexedDB implementation and public installed C/Wasm consumer. |
| `tests/browser/battery-save-contract.test.mjs`, `profile-contract.test.mjs`, `browser-docs-contract.test.mjs`, `workflow-contract.test.mjs` | ✓ VERIFIED | Active contract tests cover asynchronous restore settlement, profile/state behavior, documentation and workflow drift; the final group passed 361/361. |
| `scripts/check-browser-package.sh` and `.github/workflows/browser.yml` | ✓ VERIFIED | The canonical no-argument script builds, relocates, validates and runs the eight scenarios; the only browser CI job calls that same command. |
| `docs/browser-host.md` and `evidence/07-final-route.md` | ✓ VERIFIED | Guidance and sanitized evidence state the actual source, local result, timing and remaining hosted/portability boundaries. |

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `tests/browser/cdp.mjs` | `tests/web-consumer/consumer-host.js` | CDP reads active profile, file-read settlement, save status and visible controls from `LibFuturoHost.report()` and DOM state. | ✓ WIRED | Live `host-tracer`, `host-content` and `host-saves` results prove this path. |
| `tests/browser/cdp.mjs` | `tests/web-consumer/battery-saves.js` | Companion page calls the actual store lookup/validation/replace flow and compares rows in browser memory. | ✓ WIRED | The final `host-saves` result includes legacy refusal, transaction/readback, restore and privacy controls. |
| `tests/browser/qualification-fixtures.mjs` | `tests/browser/qualification.mjs` | `qualification.test.mjs` imports both, passes fixture reports into aggregate validation, and checks each mutation. | ✓ WIRED | The GSD static link checker returned `invalid` for the indirect test-data flow; manual import/call tracing confirms it is intentional and exercised by the 361-test contract group. |
| `scripts/check-browser-package.sh` | `tests/browser/qualification.mjs` | The container invokes `node /src/tests/browser/qualification.mjs --run` and validates/finalizes the aggregate. | ✓ WIRED | The final exact-source route produced a passing strict aggregate. |
| `docs/browser-host.md` | `tests/browser/browser-docs-contract.test.mjs` | Tests read the guide and assert required statements and one-fault drift controls. | ✓ WIRED | The final contract group passed. |
| `.github/workflows/browser.yml` | `scripts/check-browser-package.sh` | The sole Linux browser job runs the no-argument canonical command. | ✓ WIRED | Workflow file and workflow contract agree; no hosted run is claimed. |

## Data-Flow Trace (Level 4)

| Artifact | Data variable | Source | Produces real evidence | Status |
|---|---|---|---|---|
| Browser selected-profile report | `selected_profiles` | Active IDs from real host reports during CDP scenario execution; C profile query from installed consumer for tracer. | Yes; final reports show actual NTSC/PAL/NTSC transitions and selected NTSC for other scenarios. | ✓ FLOWING |
| PAL output evidence | `pal` | Public consumer frame/audio state plus independent pinned palette and PCM expectations. | Yes; complete raster/cadence/audio and negative storage observations are checked in pinned Chrome. | ✓ FLOWING |
| Save compatibility evidence | `host_saves` | In-page IndexedDB row validation, wrapped native-import/IDB methods, trusted UI actions and reload in a new realm. | Yes; booleans are derived from row equality, transaction/readback and real guest progress; raw row data is not returned. | ✓ FLOWING |
| Aggregate result | `scenario_reports` and `results` | Child browser reports and process exit facts bound to the consumer report identity. | Yes; final validator accepts exactly eight attempt-one passing results. | ✓ FLOWING |
| User guidance | `docs/browser-host.md` | Current route, pinned package/browser facts and accepted phase boundaries. | Yes; contract tests tie required guidance to exact text and reject unsupported claims. | ✓ FLOWING |

## Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Current-source browser contract group | `compile-route.log` from final canonical run | 361 tests passed, 0 failed, 13.85 seconds. | ✓ PASS |
| Focused settled content selection and Start readiness | `build/browser-host-worktree/host-content-20261112T091219Z-72923/` | Relocated consumer passed on a synthetic snapshot whose tree equals the exact source tree; browser scenario passed in 3.4 seconds. | ✓ PASS |
| Full relocated consumer and pinned browser journey | `scripts/check-browser-package.sh` in clean detached clone at `d181005` | Aggregate validator: `qualification-pass`; all eight scenarios passed attempt one, no retry. Total 152.42 seconds; serial scenarios 75.60 seconds. | ✓ PASS |

No test or browser route was rerun during this independent review; the exact-source reports above were just produced and independently validated by the aggregate validator.

## Probe Execution

N/A — this phase is browser qualification and documentation, not a migration/tooling phase; its plans declare no probe script.

## Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| HOST-09 | 07-02 / 07-03 | Refuse and preserve the historical row, honor explicit no-save/deletion choices, then restore a current-build save after reload. | ✓ SATISFIED | Real `host-saves` browser report; all required historical, preservation, deletion, privacy and current-save fields pass. |
| VERIFY-04 | 07-01 / 07-02 / 07-03 | Strict current-source qualification at the relocated consumer and pinned Chrome boundary. | ✓ SATISFIED | Exact-source aggregate and validator pass with the eight required reports, bindings, profile evidence and no retries. |
| DOC-03 | 07-03 | Accurate profile, output, save and qualification guidance. | ✓ SATISFIED | `docs/browser-host.md` plus passing docs mutation contracts. |

No additional Phase 7 requirement is orphaned: the workstream requirements map HOST-09, VERIFY-04 and DOC-03 to this phase, and all three appear in plan frontmatter.

## Test Quality Audit

| Requirement-linked tests | Active | Skipped | Circular expected-value generation | Assertion level | Verdict |
|---|---:|---:|---|---|---|
| Five-file browser contract group: battery-save, profile, qualification, docs and workflow tests | 361 total | 0 | None found in the accepted behavior route. Synthetic passing reports are used only as validator inputs; the installed consumer/Chrome route supplies runtime behavior and independent PAL palette/PCM oracles. | Value and multi-step behavioral assertions, plus missing/false/malformed mutations. | ✓ PASS |

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | No unresolved `TBD`/`FIXME`/`XXX`, placeholder implementation, or skipped requirement-linked test found in the reviewed source/test set. | — | — |

## Human Verification Required

N/A — this phase's acceptance behaviors are automated at the relocated consumer and pinned browser boundary. The route captures and checks the host UI states; subjective product preference is not a phase success criterion. No maintainer-run UAT was planned.

## Decision Coverage

The supported decision-coverage handler returned `skipped: true` with reason `no trackable decisions` (0/0). It did not identify entries from the Markdown implementation-decisions section, so the automated gate did not score those decisions. Manual trace confirms the phase's concrete decisions are reflected in its plans, source, report contracts and user guidance. This non-blocking gate result does not affect the phase verdict.

## Limitations and Gaps Summary

No in-scope blocker, failed truth, missing artifact or unverified behavior remains. Hosted CI is still pending because no authorized exact source/ref/workflow binding was established; branch-protection enforcement remains unverified. The local result covers only the generated/licensed fixtures, Muhtari v0.12.0, the relocated browser consumer and Chrome for Testing 157 Linux/amd64. It does not establish another browser/OS, hardware output, broad gameplay, arbitrary user database contents, crash/power-loss recovery, eviction resistance, or a release gate pass.

The GSD key-link helper did not recognize the fixture-to-aggregate relationship because it passes through `qualification.test.mjs`; direct import and call-site inspection shows that link is wired. No code change or test rerun was needed.

---

_Verified: 2026-11-12T09:27:47.829Z_  
_Verifier: gsd-verifier_
