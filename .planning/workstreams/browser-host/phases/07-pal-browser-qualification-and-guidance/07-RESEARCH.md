# Phase 7: PAL Browser Qualification and Guidance — Research

**Researched:** 2026-11-12  
**Domain:** Installed WebAssembly consumer qualification, browser evidence and save compatibility  
**Confidence:** HIGH for current seams and scope; MEDIUM for the most economical ordering of the compatibility journey

## User Constraints

No phase-local `07-CONTEXT.md` existed at research time. These controlling clauses are copied verbatim from the accepted v2.1 milestone context:

- “Qualify only the existing public relocated consumer and Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64, using the existing canonical `./scripts/check-browser-package.sh` route and the existing single Linux workflow. Add no production dependency, browser row, workflow job, retries or test-only product API.” [VERIFIED: `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:37`]
- “Use focused checks while developing and one final unfiltered canonical route after the final change. Do not repeat the full route just to reconcile records. No human-run UAT is needed for these automated behaviors.” [VERIFIED: `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:41`]
- “Run hosted CI only after exact tested source, authorized remote ref and selected workflow are matched. Until then preserve hosted acceptance as pending and continue local qualification. No release/tag is selected unless exact release artifacts pass the project gates and publication is feasible.” [VERIFIED: `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:42`]

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HOST-09 | “When same-content IndexedDB data was written under Muhtari v0.11.1, the v0.12.0 host refuses it as an exact-build mismatch, preserves it until the user explicitly deletes it, and retains the existing option to start without saving; no automatic cross-build migration or overwrite occurs. After explicit deletion, a new v0.12.0 NTSC save/reload remains functional.” | Reuse the actual `host-saves` route and current store identity validator; add a valid historical row, no-save journey, preservation controls, scoped deletion and a current-build save/reload after deletion. |
| VERIFY-04 | “The canonical relocated-consumer route exercises NTSC and PAL in the pinned Chrome for Testing 157 Linux/amd64 row, including PAL raster/cadence/audio, zero PAL media/IndexedDB calls, old-build NTSC save refusal/preservation, and the existing NTSC save/reload regressions; strict evidence binds package/profile-set, selected profile, source/build, fixture, browser, served artifacts and results, and rejects missing, failed, skipped or mismatched scenarios without retry.” | Extend existing scenario evidence and strict aggregate validators; retain no-argument canonical command and one-attempt serial route. Add explicit measured profile selection per scenario. |
| DOC-03 | “Browser guidance explains explicit profile choice, exact supported identities and measured PAL output, PAL's unsupported battery saves/snapshots, the incompatible-but-preserved v0.11.1 save behavior, and the exact Chrome/target qualification limits without broader browser, hardware, gameplay or portability claims.” | Update `docs/browser-host.md` and its contract checks from the final accepted run; keep claims limited to the exact consumer, fixture, browser and target. |
</phase_requirements>

## Summary

**Primary recommendation:** Keep Phase 7 as one existing-consumer qualification slice. Extend the `host-saves` journey with a valid same-content legacy-identity envelope and the explicit no-save choice, require strict profile-set plus per-scenario selected-profile evidence, and align browser guidance. Do not add a scenario, job, dependency, retry, browser row or test-only product API. [VERIFIED: `.planning/workstreams/browser-host/ROADMAP.md:74-88`; `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:36-42`]

The current `host-saves` route already proves a v0.12.0 save, same-origin reload, restore-before-advance, continuation, stale-writer and transaction-abort behavior. Its last refusal control changes the selected row’s profile identity and payload, verifies refusal, then deletes; it does not currently represent a valid v0.11.1 build identity or exercise the separate “Start without saving” control. This is the concrete implementation gap for HOST-09. [VERIFIED: `tests/browser/cdp.mjs:2867-3009,3323-3357`; `tests/web-consumer/consumer-host.js:217-229,465-477`; `tests/web-consumer/consumer.html:96`]

Keep the report format fail-closed. Today the aggregate checks a fixed eight-scenario inventory, attempt-one pass status, empty retry history, child exit/signal/timeout/cancellation state, per-scenario report identity, browser pin, artifact digests and scenario oracles. PAL raster/cadence/audio/storage negative controls already have specific checks. Add required old-build/no-save/post-delete evidence fields and mutation controls to that existing validator contract. The package profile set and host-tracer’s NTSC→PAL→NTSC sequence are reported now; no independent selected-profile fact is required for each scenario, so add one. Generalize the existing `"selected_profiles"` evidence field: a one-pair array for single-profile scenarios and the observed ordered transition array for `"host-tracer"`, with exact per-scenario expected arrays in the validator. Source each value from runtime host/profile observations, not the package’s default NTSC identity. [VERIFIED: `tests/browser/qualification.mjs:18-53,604-666,728-755,1167-1303`; `tests/browser/cdp.mjs:1247-1255`; `tests/browser/qualification.test.mjs:590-700`]

Current-source hosted CI stays pending because the milestone records no authorized exact source/ref/workflow mapping. Continue local work through the canonical route; do not repeat unchanged remote discovery. Measure the route’s existing stage timings and compare with prior evidence before proposing efficiency changes. Existing measurements do not justify extra infrastructure. [VERIFIED: `.planning/WORKFLOW.md:23,77-85`; `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:14,42`; `.planning/workstreams/browser-host/STATE.md:43`]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| PAL profile selection, rendering, cadence, audio, save controls | Browser / Client | WebAssembly consumer | The public installed consumer owns selected browser state and calls the selected core profile. |
| Fixture execution and profile-specific observations | Browser / Client | Qualification harness | CDP drives the actual relocated consumer in the pinned browser; deterministic fixture oracles validate output. |
| Source, artifact and scenario binding | Qualification harness | CI workflow | The aggregate binds child reports and served bytes to the consumer build and exact route identity. |
| Hosted execution and source/ref gate | CI workflow | Project planning | The existing single Linux job invokes the no-argument route; planning requires exact tested-source/ref/workflow matching before dispatch. |
| User guidance | Documentation | Documentation contract tests | Explain only the supported profile/save choices and measured qualification row. |

All mapping statements reflect the existing browser consumer, CDP harness, workflow and planning contract. [VERIFIED: `tests/web-consumer/consumer-host.js:206-229,465-489`; `tests/browser/cdp.mjs:4418-4458`; `.github/workflows/browser.yml:11-24`; `.planning/WORKFLOW.md:23`]

## Standard Stack

### Core

| Existing component | Current use | Recommendation |
|--------------------|-------------|----------------|
| `tests/browser/cdp.mjs` and `qualification.mjs` | Real pinned-browser scenario driver and strict aggregate | Extend current scenario and evidence contracts; keep one serialized runner. |
| Node built-in `node:test` | Cheap report, storage-contract, docs and workflow mutation tests | Extend existing test files; no installed package is needed. |
| Emscripten 7.0.0 digest-pinned image and Chrome for Testing Headless Shell | Package build, relocation, consumer link and runtime qualification | Preserve exact existing pins and Linux/amd64 target. |
| Existing `.github/workflows/browser.yml` | One Linux browser job | Keep it on the same no-argument script. |

The script defines the current image digest, platform, Chrome version, revision and archive hash as `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, `linux/amd64`, `157.0.8103.50`, `1717349`, and `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`. [VERIFIED: `scripts/check-browser-package.sh:18-24`]

**Packages to install:** none. This phase adds no external package. [VERIFIED: `.planning/workstreams/browser-host/REQUIREMENTS.md:31-41`]

### Canonical route

With no arguments, the script performs the package build, installation/relocation, public consumer build, browser setup and all eight scenarios; it requires a clean checkout and captures its `HEAD` commit/tree before packaging. It runs the existing browser qualification command `node /src/tests/browser/qualification.mjs --run`. [VERIFIED: `scripts/check-browser-package.sh:28-39,62-66,91-97,288-300,671-679`]

The eight report names are exactly `"identity"`, `"host-tracer"`, `"host-content"`, `"host-input"`, `"host-input-audio"`, `"host-lifecycle"`, `"host-saves"`, and `"host-ui"`; preserve this ordered inventory and extend `"host-saves"`. [VERIFIED: `tests/browser/qualification.mjs:18-27`]

## Architecture Patterns

### Recommended flow

```text
clean committed source
  -> digest-pinned SDK package build
  -> install and relocate package
  -> build public consumer against relocated install
  -> serve relocated JS/Wasm and hash observed bytes
  -> pinned Chrome runs serial one-attempt scenarios
  -> strict aggregate binds scenario, source, build, fixture, browser and artifacts
  -> docs contract checks match the accepted behavior and evidence limit
```

The existing no-argument script and validator already implement this sequence; keep final acceptance on the final committed source and distinguish a local pass from hosted evidence. [VERIFIED: `scripts/check-browser-package.sh:91-97,671-679`; `tests/browser/cdp.mjs:4435-4458`; `tests/browser/qualification.mjs:1167-1303`; `docs/browser-host.md:136-143`]

### Save-compatibility pattern

Use the existing battery-save identity and store rules. The identity’s exact field list is `"contentDigest"`, `"coreId"`, `"coreBuildId"`, `"libfuturoBuildId"`, `"apiRevision"`, `"behaviorRevision"`, `"profileId"`, `"configurationId"`, `"mediaIdentity"`, `"mediaExtentBytes"`, and `"envelopeVersion"`; equality checks each field. A valid row also has exact envelope keys, a bounded payload of the expected extent, a positive revision and a matching payload digest. [VERIFIED: `tests/web-consumer/battery-saves.js:10-26,210-223`]

Seed a valid same-content legacy-identity envelope using the recorded Muhtari v0.11.1 source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, core build ID `muhtari-d58f125297c4d63a7a8108112a5eafff6f53a76a`, and historical LibFuturo package build ID `sha256:7eaad509365cff5b42103ea7338b156e577f6d8ffc38f7410e069f6f8328d607`; keep the payload and other identity fields valid. First prove the seed validates under that historical identity, then prove the v0.12.0 consumer refuses it. The current source is Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`. [VERIFIED: `build/browser-host-worktree/all-20261111T094854Z-77595/qualification/scenarios/host-input/browser-report.json`; `docs/browser-host.md:60-69`; `.planning/workstreams/browser-host/milestones/v2.0-phases/05-browser-save-qualification-and-guidance/05-03-SUMMARY.md:107-112,211-223`; `tests/browser/qualification.mjs:484-486`]

After refusal, capture the selected row byte-for-byte and assert no native import, no guest advance, and no IndexedDB replacement during the actual “Start without saving” journey. Stop and reselect the same file to test explicit confirmed deletion of only that row, preserve the independent second identity, then run a current-build save/reload/restore after deletion. Existing UI supports the no-save action, stop, and explicit selected-row delete; existing store and test helpers provide the ingredients. [VERIFIED: `tests/web-consumer/consumer-host.js:217-229,465-477,552-590,1329-1368,1391-1455`; `tests/browser/cdp.mjs:2755-2769,2867-3010`; `tests/browser/battery-save-contract.test.mjs:1598-1656`]

### Evidence and failure controls

The report schema is currently version `2`; the aggregate status values include `"qualification-running"`, `"qualification-finalizing"`, and `"qualification-pass"`, while scenario/browser statuses include `"pass"` and `"browser-pass"`. If fields/schema change, update fixtures and exact schema checks together; do not treat missing profile or save evidence as a default pass. [VERIFIED: `tests/browser/qualification.mjs:29-42,1172-1303,1340-1369,1530-1549`; `tests/browser/cdp.mjs:4454-4458`]

Required failure controls: one result for each scenario; attempt one only; empty retry history; exit code zero; null signal; false timeout/cancellation; report time inside the aggregate run; safe own-report references; matching run/scenario metadata; exact suite identity and browser/artifact hashes; required scenario evidence; and no missing/failed/skipped/cancelled results. The runner executes scenarios serially and records the remaining scenarios as not-run after a child failure or interruption. Preserve this fail-closed behavior. [VERIFIED: `tests/browser/qualification.mjs:1172-1303,1552-1650`]

Add mutation cases to `tests/browser/qualification.test.mjs` for each newly required historical-identity/no-save/deletion/post-delete and per-scenario-profile field: missing field, false value, mismatched profile or core build must fail. Retain existing PAL mutations for last pixel, cadence, PCM, bounded audio, media-copy calls and IndexedDB calls. The runner sanitizes embedded evidence via allow-lists; add only reviewed evidence fields and keep raw save bytes, filename/path, content digest and fixture bytes out of reports. [VERIFIED: `tests/browser/qualification.mjs:852-945`; `tests/browser/qualification.test.mjs:615-694`; `tests/browser/cdp.mjs:2867-2905,3035-3048`]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|------------|-------------|-----|
| Save envelope identity and atomic row operations | A second fake schema or custom store | Existing `LibFuturoBatterySaves` and `createStore` | The current store owns exact identity, bounds, revision and digest checks. |
| Scenario retries and aggregate pass logic | A new runner or parallel jobs | Existing `runQualification` and `validateAggregate` | It binds attempt-one result state and explicitly rejects missing, skipped, failed and cancelled work. |
| Browser install/build setup | Another browser image, cache framework or CI job | Existing pinned script/workflow | The accepted scope is one pinned browser row and one canonical route. |
| PAL palette/oracle dependencies | An external palette library | Existing release-provenance table and deterministic test oracle | Small copied data stays auditable and preserves provenance without dependency-tree growth. |

These recommendations follow the accepted no-new-dependency/job/retry boundary and existing implementation seams. [VERIFIED: `.planning/workstreams/browser-host/REQUIREMENTS.md:31-41`; `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:22,37-42`]

## Common Pitfalls

- **Testing a damaged row rather than the upgrade:** changing profile identity or payload proves generic refusal, not v0.11.1-to-v0.12.0 build incompatibility. Use a valid historical row and validate it under its historical identity first. [VERIFIED: `tests/browser/cdp.mjs:2867-2905`; historical identity: `.planning/workstreams/browser-host/milestones/v2.0-phases/05-browser-save-qualification-and-guidance/05-03-SUMMARY.md:107-112`]
- **Skipping the visible no-save choice:** refusal evidence alone does not prove a user can continue without persistence. Exercise its trusted UI control, keep the row unchanged, and require zero replacement. [VERIFIED: `tests/web-consumer/consumer-host.js:217-229,1391-1455`; current route evidence list: `tests/browser/qualification.mjs:747-755`]
- **Proving deletion but not post-delete recovery:** after selected-row deletion, require a fresh current-build save and restored state before guest advancement, not just an empty lookup. [VERIFIED: `.planning/workstreams/browser-host/REQUIREMENTS.md:18`; current restore oracle: `tests/browser/cdp.mjs:3188-3261`]
- **Reporting package capabilities as scenario execution:** a declared NTSC/PAL set is not evidence that each scenario selected its expected profile. Capture runtime selection per scenario; preserve host-tracer’s observed ordered transition array. [VERIFIED: `tests/browser/qualification.mjs:44-53,638-642,949-980`]
- **Calling local evidence hosted qualification:** workflow configuration and local Docker results do not prove current-source hosted pass or branch-protection enforcement. Keep hosted pending until source/ref/workflow binding exists. [VERIFIED: `docs/browser-host.md:136-143`; `.planning/WORKFLOW.md:23`]
- **Optimizing without measured benefit:** the v2.0 final local route took 154.326 s overall and 153.567 s in Docker; the serial scenarios took 71.199 s inside that Docker interval. Phase 6’s fast contract group was 303/303 in 13.42 s. These are not current hosted timings. Reuse the fast contract group and focused `host-saves` check during iteration, then run one final unfiltered route; current evidence does not justify cache/shard/job/retry infrastructure. [VERIFIED: `.planning/workstreams/browser-host/milestones/v2.0-phases/05-browser-save-qualification-and-guidance/05-03-SUMMARY.md:211-223`; `.planning/workstreams/browser-host/STATE.md:43`]

## Validation Architecture

Nyquist validation is enabled. The canonical browser script first runs `tests/browser/qualification.test.mjs` plus discovered `*-contract.test.mjs` files before compiling. Keep new schema mutations, storage assertions, docs claims and workflow boundary checks in these existing suites. [VERIFIED: `.planning/config.json:21-25`; `scripts/check-browser-package.sh:288-300`]

| Requirement | Automated verification | File/route |
|-------------|------------------------|------------|
| HOST-09 | Storage contract plus real IndexedDB refusal, no-save, row preservation, scoped deletion and post-delete current save/reload | `tests/browser/battery-save-contract.test.mjs`; focused `--scenario=host-saves`; final no-argument route |
| VERIFY-04 | Strict validator mutations for package profile set, each scenario’s selected profile, source/build/browser/artifact identity, missing/failed/skipped/cancelled result, and no retries; actual PAL+NTSC installed-consumer route | `tests/browser/qualification.test.mjs`; focused scenarios during development; final no-argument route |
| DOC-03 | Documentation contract asserts explicit selector and exact qualified scope, incompatibility choices and no broader claims | `tests/browser/browser-docs-contract.test.mjs`; final doc-linked review |
| Existing workflow guarantee | Contract confirms one Linux job runs the same canonical no-argument command with current pins, timeout and read-only permissions | `tests/browser/workflow-contract.test.mjs` |

Run one final unfiltered `./scripts/check-browser-package.sh` after the last code/docs change on a clean committed source; local browser evidence remains local. The focused mode spelling is exactly `--scenario=host-saves`; it is diagnostic and does not replace the full route. [VERIFIED: `scripts/check-browser-package.sh:28-39,49-83`; `tests/browser/qualification.test.mjs:1530-1550`]

## Project Constraints (from AGENTS.md)

- Work within the active `.planning` workstream and accepted phase requirements; keep this as an installed public-consumer outcome.
- Use the existing canonical commands locally and in CI; verify shipped consumer behavior, error/boundary cases, and critical negative controls.
- Keep documentation, interface declarations, examples and tests aligned; test installed artifacts separately from source tests.
- Keep generated/licensed fixture content only; do not track raw saves, protected SDKs, credentials or user content.
- Keep dependency surfaces flat; copy small auditable helpers only with provenance/license ownership. The phase’s accepted scope adds no dependency or job.
- Do not treat Wasm compilation or an in-process browser test as broad browser/security qualification.

These directives are taken from the project’s authored guidance. [VERIFIED: `AGENTS.md:22-41`; `.planning/WORKFLOW.md:1-4,23,61-85`]

## Security Domain

No authentication/session/access-control feature is introduced; those categories are not applicable to this local test consumer. Input validation is applicable: strict report schema, exact selected profile, source identity and fixture hashes must fail closed. Keep content digests, selected file paths/names and battery payloads out of logs/reports; retain the existing privacy scan. [VERIFIED: `.planning/config.json:50-52`; `tests/browser/cdp.mjs:3035-3048`; `tests/browser/qualification.mjs:1172-1303`]

## Environment Availability

| Dependency | Required by | Available in research environment | Version | Fallback |
|------------|-------------|-----------------------------------|---------|----------|
| Node.js | Contract/report harness | Yes | `v26.10.0` | None needed |
| Docker CLI | Canonical SDK/browser container route | Yes (CLI only; daemon was not probed) | `29.5.2` | None established |
| CMake | Browser package and workflow contracts | Yes | `4.4.3` | None needed |
| Pinned SDK image and Chrome archive | Canonical route | Not fetched or executed in this research-only task | See pins above | Existing digest-pinned download route |

No test or browser route was executed for this research assignment, so runtime availability and Phase 7 outcomes remain unverified here. [VERIFIED: environment probes recorded 2026-11-12; task boundary from orchestrator]

## Open Questions (RESOLVED)

1. **Per-scenario profile observation — RESOLVED:** Plan 07-01 uses a common `selected_profiles` array of `{profile, configuration}` pairs. Host scenarios derive it from existing runtime `active_profile_id` and `active_configuration_id` snapshots at the exercised selection; identity derives it from the actual positive public-consumer result. The tracer retains its observed NTSC→PAL→NTSC sequence and the common report must agree. Other scenarios require the observed NTSC pair. The validator and safe projection require these observations independently of the package declaration; no product API is added. This is a selected implementation approach, not an executed result. [Plan: `07-01-PLAN.md`; VERIFIED seam: `tests/web-consumer/consumer-host.js:843-844`; existing tracer: `tests/browser/cdp.mjs:1247-1251`]
2. **Hosted acceptance — RESOLVED scope decision; execution remains PENDING:** There is no exact tested-source/ref/workflow mapping. Plan 07-03 completes the local canonical route and records hosted acceptance as pending; it does not dispatch hosted CI or represent local evidence as hosted qualification. Revisit only when mapping or remote evidence changes. The missing external binding is a preserved route-local gate, not an unresolved planning choice or a blocker for the selected local work. [Plan: `07-03-PLAN.md`; VERIFIED: `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md:14,42`; `.planning/WORKFLOW.md:23`]

## Sources

### Primary (HIGH confidence)

- LibFuturo Phase 7 requirements, roadmap, v2.1 milestone context and state.
- `scripts/check-browser-package.sh`, `.github/workflows/browser.yml`, `tests/browser/{cdp,qualification}.mjs`, their contract tests, and `tests/web-consumer/{battery-saves.js,consumer-host.js,consumer.html}`.
- Browser-host v2.0 exact route summary and `docs/browser-host.md` historical/current identity records.
- `AGENTS.md`, `.planning/WORKFLOW.md` and `.planning/config.json`.

## Metadata

**Confidence breakdown:**

- Standard stack: HIGH — exact current pins and no-new-dependency boundary are source-backed.
- Architecture: HIGH — package relocation, report and consumer seams were opened directly.
- Pitfalls: HIGH — current-route omission and validator behavior are code-backed; the expanded browser journey still needs execution.
- Efficiency: MEDIUM — prior local measurements exist; no current hosted timing for this candidate exists.

**Research date:** 2026-11-12  
**Valid until:** 2026-12-12, or until source/ref/workflow evidence changes.
