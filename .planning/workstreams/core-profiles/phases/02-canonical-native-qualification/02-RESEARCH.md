# Phase 2: Canonical Native Qualification - Research

**Researched:** 2026-11-11  
**Domain:** CMake/CTest qualification evidence and public profile documentation  
**Confidence:** HIGH for in-repository contracts; MEDIUM for CTest documentation lookup

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Canonical route and evidence
- Keep `./scripts/check-muhtari-api8.sh` as the one unfiltered API 8 qualification route. Its PAL source and relocated-installed consumers, result rows, identities, and required-result validator are already integrated; do not add a separate route, CI job, dependency, or scenario retry.
- Preserve the validator's in-run source/installed identity checks. Do not add a workflow artifact-upload action unless a later acceptance requirement needs independently downloadable post-run artifacts; no such requirement or measured benefit is established here.
- Add only PAL-specific fail-closed mutation cases that the current control matrix does not exercise directly: missing source/installed PAL test registration and a skipped PAL JUnit case. Reuse `tests/muhtari_api8_result_controls.cmake` and the existing CTest registration.

#### Public profile guide
- Extend the authoritative `docs/muhtari-profile.md` with a distinct API 8 `muhtari-pal-v1` section; update the title and the README's profile summary. Do not create a separate PAL guide that duplicates shared Muhtari profile facts.
- Identify released Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8 / ABI 1 / behavior 6 / state format 1, profile `muhtari-pal-v1`, and configuration `muhtari-pal-joystick-default`. Preserve the API 7 and API 8 NTSC sections and the default-off package statement.
- State 320x292 INDEX8 output, 3,546,894/71,051 frames per second, 48,000/1 Hz mono S16 audio, 962-sample capacity, and the observed 960-sample first interval followed by 962/961/962/961/962 samples. Keep the exact generated fixture and source/installed consumer evidence linked.
- Say PAL is verified only on local macOS arm64 through source-build and relocated installed consumers. Explicitly mark native Linux/x86_64 and hosted API 8 evidence pending. PAL snapshots and media copy/import are unsupported. Do not claim pixel aspect ratio, physical PAL hardware accuracy, retail-game compatibility, broad PAL support, or other platforms.
- Extend the existing `cmake/ValidateMuhtariDocs.cmake` and `tests/muhtari-api8-docs-contract.cmake` so the guide cannot regress to the old NTSC-only claim or overstate target support. Keep the documentation check dependency-free.

#### External gate and delivery
- The latest exact tested API 8 source commit is `9b15ecca701db382582c4b420a2b0891c9906620`. This checkout has no Git remote configured; read-only GitHub lookup found `szTheory/libfuturo`, but that exact commit is not present there. Record this gate once and do not repeat unchanged discovery.
- Do not dispatch hosted Linux CI until an authorized remote ref containing `.github/workflows/muhtari-api8-linux.yml` is bound to the exact final tested source. When that mapping changes, use the existing `ubuntu-24.04` job and the unfiltered canonical command; validate the run and reports against the exact commit/ref/workflow.
- Keep CI-01 and the v1.0 milestone incomplete while native Linux/hosted evidence is missing. Local guide, validator-control, and macOS work can proceed now; if the external gate remains unavailable, continue with another independent project outcome rather than waiting on it.
- The current workflow has one Linux job and a 20-minute timeout. Local source CTest took 96.10 seconds and the relocated installed CTest took 4.78 seconds; hosted queue/setup/runtime measurements are unavailable. Do not add cache, sharding, retry, Docker/`act`, artifact upload, or timeout changes without evidence that they improve the critical path or meet a demonstrated evidence need.

#### Verification
- Run the focused documentation contract and the new validator mutation controls. After final source changes, run `./scripts/check-muhtari-api8.sh` without `--focus` once on macOS arm64 so the route binds the final tested source identity.
- Reuse the already passing API 7/default-off evidence unless behavior or scope changes; the fingerprint helper did not change API 7 behavior. No user UAT is required for this API and documentation phase.

### the agent's Discretion

No discretion section is recorded in CONTEXT.md; implementation details should stay within the locked scope above.

### Deferred Ideas (OUT OF SCOPE)

Native Linux and hosted qualification until the exact source/ref/workflow gate is established; browser PAL playback; PAL snapshots or save recovery; physical hardware calibration; retail-game compatibility; broader PAL, core, or platform support; a downloadable hosted evidence bundle unless later required.
</user_constraints>

## Project Constraints (from AGENTS.md)

- Keep the work inside LibFuturo and the selected phase; do not operate on or edit Muhtari or another repository. Public checks must work from this checkout and declared public dependencies. `[VERIFIED: AGENTS.md:27,40]`
- Reuse the public consumer boundary and preserve happy, refusal, boundary, and critical negative-control checks. Keep one canonical route and align documentation with interface declarations and tests. `[VERIFIED: AGENTS.md:37-39]`
- Use generated/licensed fixtures. Keep commercial ROM/BIOS content, credentials, raw saves, and protected SDK material out of tracked files and logs. `[VERIFIED: AGENTS.md:41]`
- Keep the dependency surface small; do not add a production dependency where the existing CMake/CTest and documentation contracts suffice. `[VERIFIED: AGENTS.md:32; 02-CONTEXT.md:26]`
- Run the current checks after the final change and report what each proves; do not call unrun work complete. `[VERIFIED: AGENTS.md:38]`
- Do not weaken exact tested-source and artifact identity requirements for hosted qualification. `[VERIFIED: AGENTS.md:39; 02-CONTEXT.md:28-32]`

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| CI-01 | The existing canonical API 8 check and required result validator include the PAL source and relocated-installed route on the selected macOS arm64 and Linux/x86_64 targets, with no scenario retry or duplicate CI job. Hosted evidence must bind the exact current source and workflow ref. | The route, source/installed CTest names, CTest/JUnit inventory, result rows, identity bindings, and validator are present. Add only the direct PAL registration/JUnit mutations; macOS can be rerun locally. Native Linux and hosted evidence remain pending the exact source/ref/workflow mapping. `[VERIFIED: REQUIREMENTS.md:19; 02-CONTEXT.md:17-19,28-32]` |
| DOC-01 | The public profile guide describes the exact released Muhtari PAL route, selected configuration, geometry, cadence, audio bounds, supported targets actually verified, unsupported snapshots, and the limits on hardware/gameplay claims. | Extend the existing authoritative guide and scoped CMake documentation validator/contract test. Phase 1 consumer/oracle evidence supplies the actual figures and local platform boundary. `[VERIFIED: REQUIREMENTS.md:23; 02-CONTEXT.md:21-26; 01-VERIFICATION.md:48-54]` |
</phase_requirements>

## Summary

The Phase 1 PAL consumer is already wired into both halves of the API 8 route. The only route-control gap in the accepted local scope is direct mutation coverage for missing PAL test registration on source and installed inventories and a skipped PAL JUnit case. Add those cases inside `tests/muhtari_api8_result_controls.cmake`; its existing CTest entry is already part of the API 8 required manifest. Do not change the route, result schema, workflow topology, or installed-consumer registration. `[VERIFIED: CMakeLists.txt:739-750,766-779; tests/installed-consumer/CMakeLists.txt:435-449; ValidateMuhtariApi8Results.cmake:541-641; 02-CONTEXT.md:17-19]`

For DOC-01, add a separately scoped API 8 PAL section to `docs/muhtari-profile.md`, refresh the title and README profile summary, and extend the existing CMake validator/contract test. Keep the API 7 and API 8 NTSC sections intact. Require the PAL identity, fixture evidence, unsupported capabilities, exact macOS-only verified scope, and pending Linux/hosted status; reject claims that imply broader platform or gameplay qualification. `[VERIFIED: docs/muhtari-profile.md:1,174-203,260; README.md:3-8; cmake/ValidateMuhtariDocs.cmake:308-340,455-507; tests/muhtari-api8-docs-contract.cmake:258-291; 02-CONTEXT.md:21-26]`

The exact-source/ref/workflow gate is already documented and was not re-opened. A local macOS run can verify final source identity and the one canonical route, but cannot qualify native Linux/x86_64 or prove a hosted run is bound to an authorized ref. Keep CI-01 and milestone acceptance pending until that external mapping and its exact-run evidence exist. `[VERIFIED: 02-CONTEXT.md:28-32; 02-DISCUSSION-LOG.md:14,18-21]`

**Primary recommendation:** Make the two focused test-file updates and the guide/title/README/validator contract update, run the focused docs and result-control CTests, then run the unfiltered API 8 route once on macOS arm64. Preserve the external gate and do not add route or CI machinery. `[VERIFIED: 02-CONTEXT.md:17-19,21-26,34-36]`

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| PAL source and installed qualification evidence | Build / test harness | API consumer | CMake/CTest builds public consumers and captures inventory, JUnit, logs, and artifacts; the result validator joins source and relocated-installed reports. `[VERIFIED: scripts/check-muhtari-api8.sh:287-327,417-452; ValidateMuhtariApi8Results.cmake:541-641]` |
| Required-evidence refusal behavior | Result validator | CTest mutation controls | The validator checks each route's exact test inventory, JUnit case status, log presence, and passing report row; mutation controls prove rejected evidence remains rejected. `[VERIFIED: ValidateMuhtariApi8Results.cmake:573-634; tests/muhtari_api8_result_controls.cmake:164-200,244-279]` |
| Public PAL support claims | Documentation | CMake documentation contract | The profile guide is authoritative; the validator checks visible/scoped claims and the contract test mutates copied docs to test rejection behavior. `[VERIFIED: 02-CONTEXT.md:43-51; ValidateMuhtariDocs.cmake:26-28,221-223,308-340; tests/muhtari-api8-docs-contract.cmake:22-40]` |
| Native Linux/hosted CI-01 evidence | Hosted CI | Exact-source/ref gate | The existing workflow has one `ubuntu-24.04` job that runs the canonical route; dispatch remains blocked until the exact tested commit is authorized on a ref containing that workflow. `[VERIFIED: .github/workflows/muhtari-api8-linux.yml:11-25; 02-CONTEXT.md:28-32]` |

## Standard Stack

### Core

| Library / tool | Version | Purpose | Why standard |
|----------------|---------|---------|--------------|
| CMake + CTest | Project minimum 3.25; current local 4.4.3 | Register required source tests, stage installed consumer tests, emit JSON inventory/JUnit, run contract and mutation checks. | Already owns the canonical route and dependency-free contracts. The source declares `cmake_minimum_required(VERSION 3.25)`, `CMAKE_C_STANDARD 17`, and includes CTest. `[VERIFIED: CMakeLists.txt:1-8; local probe 2026-11-11]` |
| C17 | CMake-required standard | Existing public source/installed consumer implementation and contract tests. | No product C code change is needed for this phase; use the existing consumer API and CMake targets. `[VERIFIED: CMakeLists.txt:2-8; 02-CONTEXT.md:17,21-26]` |
| Bash + system tools | System-provided | Drive the canonical native route, choose host compiler/target, and bind source/build/artifact identities. | The route checks required tools and has explicit Darwin arm64 and Linux x86_64 branches. `[VERIFIED: scripts/check-muhtari-api8.sh:31-89]` |

### Supporting

| Tool | Version | Purpose | When to use |
|------|---------|---------|-------------|
| CTest JSON inventory (`--show-only=json-v1`) | Supported by declared CMake 3.25 floor | Record which tests are registered and their properties. | Existing canonical route only; JSON inventory does not execute tests. `[CITED: cmake.org/cmake/help/v3.25/manual/ctest.1.html]` |
| CTest JUnit (`--output-junit`) | Available since CTest 3.21 | Record per-test run outcomes used by the required-result validator. | Existing canonical source and installed route; mutate the PAL testcase status in validator controls. `[CITED: cmake.org/cmake/help/v3.25/manual/ctest.1.html]` |
| CMake script mode | 3.25 minimum | Run documentation validation and synthetic evidence mutation controls without adding a runtime dependency. | Focused local contract checks and normal required CTest inventory. `[VERIFIED: CMakeLists.txt:739-750,817-829; tests/muhtari_api8_result_controls.cmake:1-6]` |

**Installation:** None. This phase adds no package or production dependency. `[VERIFIED: 02-CONTEXT.md:17,26; REQUIREMENTS.md:37]`

**Package legitimacy audit:** Not applicable; the selected scope explicitly adds no dependency. `[VERIFIED: 02-CONTEXT.md:17,26]`

## Architecture Patterns

### System Architecture Diagram

```text
LibFuturo checkout
  -> configure/build pinned API 8 core and source PAL public consumer
  -> source CTest inventory + JUnit + log + binaries/source artifacts
  -> source route report -------------------------+
                                                    \
  -> install package -> move prefix -> downstream PAL consumer CTest
  -> installed inventory + JUnit + log + artifacts -> installed report
                                                    /
  -> required-result validator checks both reports, route identities,
     registered and run tests, PAL output, and matching source/fixture/build
  -> required-results manifest

docs/muhtari-profile.md + README.md
  -> ValidateMuhtariDocs.cmake
  -> muhtari_api8_docs_contract (baseline + malformed/overclaim mutations)
  -> same required CTest manifest

authorized exact remote ref + selected workflow
  -> existing ubuntu-24.04 api8-linux job
  -> ./scripts/check-muhtari-api8.sh (only after the source/ref gate opens)
```

### Existing component responsibilities

| Component | Responsibility | Planning implication |
|-----------|----------------|----------------------|
| `scripts/check-muhtari-api8.sh` | Unfiltered configure/build/install, source CTest evidence, source report, and required-result validation. Focus mode is labeled sampling. | Keep one invocation as the final local qualification; do not make a second route. `[VERIFIED: scripts/check-muhtari-api8.sh:8-25,143-159,189-223,279-303,465-490]` |
| `tests/installed-consumer/relocate-muhtari-api8.sh` | Configures, builds, runs and records the relocated installed downstream tests. | Keep this as the installed half of the same route. `[VERIFIED: CMakeLists.txt:766-779; 02-CONTEXT.md:17]` |
| `cmake/ValidateMuhtariApi8Results.cmake` | Verifies exact source/installed route test IDs, inventory, JUnit run status, logs, PAL success output, and identity-linked artifacts. | Production logic already knows both PAL test names; the missing work is direct negative-control coverage. `[VERIFIED: ValidateMuhtariApi8Results.cmake:541-641]` |
| `tests/muhtari_api8_result_controls.cmake` | Creates positive smoke evidence and mutates artifacts/reports while refreshing hashes, so failures target the intended contract check. | Add PAL-specific inventory/JUnit mutations here; use current helper pattern and assert the intended failure reason. `[VERIFIED: tests/muhtari_api8_result_controls.cmake:90-111,128-200,244-279]` |
| `cmake/ValidateMuhtariDocs.cmake` | Strips non-rendered Markdown and scopes existing API 8 NTSC claims to one section; checks required and forbidden phrases. | Add a distinct PAL section scope and affirmative/forbidden PAL scope claims without changing API 7/NTSC rules. `[VERIFIED: cmake/ValidateMuhtariDocs.cmake:26-28,221-223,308-340,455-507]` |
| `tests/muhtari-api8-docs-contract.cmake` | Runs the validator against copied baseline docs and adversarial duplicate/hidden/indented heading/claim mutations. | Extend existing contract coverage for the PAL section, pending-target language, and overclaim rejection. `[VERIFIED: tests/muhtari-api8-docs-contract.cmake:22-40,42-109,258-291]` |

### Pattern 1: Direct fail-closed mutation against a positive pair

**What:** Restore a known-good source/installed smoke pair, mutate one selected inventory or JUnit artifact, refresh its digest and report identity, then require the production validator to reject for the expected reason. `[VERIFIED: tests/muhtari_api8_result_controls.cmake:90-111,164-200,244-279]`

**When to use:** For the missing direct PAL registration and skipped-PAL-JUnit cases only. Existing cases already exercise a missing generic source test, a skipped generic installed testcase, skipped/failed PAL report rows, absent PAL configuration, and PAL oracle hash mismatch. `[VERIFIED: tests/muhtari_api8_result_controls.cmake:480-491,520-531]`

**Recommended direct mutations:**

- Remove `muhtari_api8_pal_profile` from the source CTest inventory and require reason `source-test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_pal_profile`. `[VERIFIED: ValidateMuhtariApi8Results.cmake:543-553,608-625; tests/muhtari_api8_result_controls.cmake:520-526]`
- Remove `muhtari_api8_installed_pal_profile` from the installed CTest inventory and require reason `installed-test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_installed_pal_profile`. `[VERIFIED: ValidateMuhtariApi8Results.cmake:543-553,608-625; tests/installed-consumer/CMakeLists.txt:443-449]`
- Change one PAL JUnit testcase from `status="run"` to a non-run/skipped status and require the same validator refusal reason for that exact PAL testcase. This must alter the testcase element, not only the suite-level `skipped` count; the latter is already covered generically. `[VERIFIED: ValidateMuhtariApi8Results.cmake:612-627; tests/muhtari_api8_result_controls.cmake:453-456,527-531]`

The exact source/installed PAL test IDs appear verbatim as `muhtari_api8_pal_profile` and `muhtari_api8_installed_pal_profile`. The canonical route already emits `ctest_inventory`, `ctest_junit`, `ctest_log`, and per-test report rows; do not add another report format. `[VERIFIED: CMakeLists.txt:653-659; tests/installed-consumer/CMakeLists.txt:443-449; scripts/check-muhtari-api8.sh:287-303,439-452]`

### Pattern 2: Scope each documentation contract to its rendered section

**What:** Require one unique PAL heading, truncate its claim scope at the next visible level-two heading, then check exact required and forbidden claims in that section. Mirror the existing NTSC API 8 validation pattern. `[VERIFIED: cmake/ValidateMuhtariDocs.cmake:308-340,342-352,455-507]`

**When to use:** Keep PAL source/config/output/limits separate from `muhtari-ntsc-v2` snapshot claims. Tests should prove a missing PAL heading/claim fails, duplicate or hidden PAL headings do not satisfy it, and a replacement that states Linux/hosted PAL is verified is rejected. Keep README summary aligned; current docs validator's API 8 claim list is for the guide section, so add any README assertion deliberately rather than assuming it is already covered. `[VERIFIED: docs/muhtari-profile.md:174-203,260; README.md:3-8; cmake/ValidateMuhtariDocs.cmake:308-340,455-507]`

### Anti-Patterns to Avoid

- **Add a separate PAL command/job or duplicate test suite:** the current route already has source and relocated-installed consumers, report identities, required rows, and one workflow job. This would duplicate build/evidence work. `[VERIFIED: 02-CONTEXT.md:17-19,32; .github/workflows/muhtari-api8-linux.yml:14-25]`
- **Treat smoke mutation evidence as qualification:** the validator-control positive pair is synthetic and explicitly says it does not qualify; only the full consumer route produces accepted target evidence. `[VERIFIED: CMakeLists.txt:725-750; scripts/check-muhtari-api8.sh:189-223]`
- **Count CTest test listing as execution:** CTest documents `--show-only` as disabling test execution; the route's JUnit/log and pass rows are separate execution evidence. `[CITED: cmake.org/cmake/help/v3.25/manual/ctest.1.html; VERIFIED: scripts/check-muhtari-api8.sh:293-303; ValidateMuhtariApi8Results.cmake:612-634]`
- **Broaden PAL support language from the NTSC section or a platform label:** PAL acceptance is only the local macOS arm64 public source and relocated-installed consumer proof; Linux/hosted, hardware and gameplay claims remain excluded/pending. `[VERIFIED: 02-CONTEXT.md:9,24-26; 01-VERIFICATION.md:48-54]`
- **Add artifact upload, cache, sharding, retry, Docker/`act`, or timeout changes without measured hosted bottleneck or evidence need.** `[VERIFIED: 02-CONTEXT.md:18,32]`

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---------|------------|-------------|-----|
| PAL test registration/execution evidence | A new manifest, custom JUnit parser, or duplicate route | Existing CTest JSON inventory, JUnit report, result rows and `ValidateMuhtariApi8Results.cmake` | They already bind exact source/installed test IDs, run status, logs and report identity. `[VERIFIED: scripts/check-muhtari-api8.sh:287-303,417-452; ValidateMuhtariApi8Results.cmake:541-641]` |
| Evidence mutation tests | A second test framework or generated workflow | `tests/muhtari_api8_result_controls.cmake` and its positive-pair mutation helpers | Existing CTest registration is required and supports intended-reason assertions. `[VERIFIED: CMakeLists.txt:739-750; tests/muhtari_api8_result_controls.cmake:164-200,244-279]` |
| Public profile documentation validation | A separate PAL page/checker/runtime dependency | `docs/muhtari-profile.md`, `cmake/ValidateMuhtariDocs.cmake`, and `tests/muhtari-api8-docs-contract.cmake` | The guide owns shared Muhtari facts and its current contract already parses rendered/scoped profile claims. `[VERIFIED: 02-CONTEXT.md:21-26,43-51]` |

**Key insight:** Most acceptance machinery already exists; phase value is in covering the PAL-specific blind spots and making the public guide say exactly what the existing consumer evidence proves. `[VERIFIED: 02-CONTEXT.md:17-26; 01-VERIFICATION.md:48-67]`

## Common Pitfalls

### Pitfall 1: Confusing a PAL report row with a PAL test execution

**What goes wrong:** The route can contain a PAL `test_result=...|passed` row while a required CTest registration or its JUnit testcase is missing/skipped.  
**Why it happens:** The report row is one evidence input; the validator separately checks one enabled inventory entry, one JUnit case with `status="run"`, log presence, and one passed row. `[VERIFIED: ValidateMuhtariApi8Results.cmake:573-634]`  
**How to avoid:** Mutate source and installed PAL inventory entries directly, then mutate a PAL testcase's own status. Preserve refreshed digests so the intended validator branch is exercised. `[VERIFIED: tests/muhtari_api8_result_controls.cmake:164-200,244-279]`  
**Warning signs:** A new control only changes `test_result=...|skipped`, or only changes suite-level `skipped="0"`; both controls already exist and do not directly prove the PAL testcase registration/run check. `[VERIFIED: tests/muhtari_api8_result_controls.cmake:480-487,520-531]`

### Pitfall 2: Letting PAL claims inherit NTSC snapshot scope

**What goes wrong:** Readers can infer PAL snapshot support or broad platform support from a page whose heading and acceptance statements only describe the NTSC snapshot path.  
**Why it happens:** The current API 8 validator has one scoped NTSC snapshot heading and its claims include the pending hosted Linux path for that route. `[VERIFIED: docs/muhtari-profile.md:174-203; cmake/ValidateMuhtariDocs.cmake:308-340,455-507]`  
**How to avoid:** Add a distinct API 8 PAL section and require its exact profile/configuration, output bounds, locally verified target, pending targets, unsupported snapshot/media operations, and hardware/gameplay limits. Keep API 7 and API 8 NTSC sections. `[VERIFIED: 02-CONTEXT.md:21-26]`  
**Warning signs:** PAL assertions are only in the page title/README; Linux or hosted PAL results appear as complete; or the PAL section repeats shared identity facts in a second guide.

### Pitfall 3: Treating local/emulated results as native Linux evidence

**What goes wrong:** CI-01 is marked complete without the exact source/ref/workflow binding and native runner result.  
**Why it happens:** A checked-in workflow or ARM-host emulation is not the selected hosted Linux run. `[VERIFIED: 02-CONTEXT.md:9,28-32; 02-DISCUSSION-LOG.md:14,18-21]`  
**How to avoid:** Preserve the gate; when its mapping changes, use the existing `ubuntu-24.04` job and unfiltered canonical command and validate report identities to the exact run/ref/source. `[VERIFIED: 02-CONTEXT.md:28-32]`  
**Warning signs:** The exact tested commit is absent from the authorized ref, a different PR/workflow is used, or Linux evidence is from emulation.

## Code Examples

Focused local contract checks, after the API 8 build tree has been configured:

```sh
ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error \
  -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$'
```

Final local qualification must use the unfiltered command once:

```sh
./scripts/check-muhtari-api8.sh
```

The route source defines `build/muhtari-api8` and treats focused modes as sampling; the no-argument mode requires the complete API 8 manifest. `[VERIFIED: scripts/check-muhtari-api8.sh:8-25,86-89,189-223,279-285]` The direct CTest syntax uses CTest's documented `--test-dir`, `--output-on-failure`, and regex selection options. `[CITED: cmake.org/cmake/help/v3.25/manual/ctest.1.html]`

## State of the Art

| Existing approach | Phase action | Impact |
|-------------------|--------------|--------|
| Generic required-test registration/JUnit mutations and PAL report-row mutations | Add exact missing-registration cases for each PAL route and one PAL testcase skipped-status mutation | Closes direct PAL evidence-control gaps without changing route or artifact formats. `[VERIFIED: tests/muhtari_api8_result_controls.cmake:480-531; 02-CONTEXT.md:19]` |
| API 8 documentation contract scoped only to `muhtari-ntsc-v2` | Add a separately scoped PAL profile contract and overclaim refusal | Makes DOC-01 enforceable while retaining legacy API 7 and NTSC rules. `[VERIFIED: cmake/ValidateMuhtariDocs.cmake:308-340,455-507; 02-CONTEXT.md:21-26]` |
| In-run source/installed identity evidence | Keep unchanged | No independently downloadable artifact acceptance exists, and no measured hosted bottleneck justifies new workflow machinery. `[VERIFIED: 02-CONTEXT.md:18,32]` |

**Deprecated/outdated:** No replacement is needed. The guide's current title and API 8 section are NTSC-only; update their summary to include PAL while retaining the existing API 7 and NTSC details. `[VERIFIED: docs/muhtari-profile.md:1,174-180; README.md:3-8; 02-CONTEXT.md:22-26]`

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|

No unresolved assumed claims affect this plan. The existing source/ref blocker is accepted phase context, not a claim newly re-probed in this research. `[VERIFIED: 02-CONTEXT.md:28-32; 02-DISCUSSION-LOG.md:14,21-25]`

## Open Questions

None for the locally accepted work. The exact remote ref mapping is a known external gate; do not repeat unchanged discovery or dispatch hosted CI before it changes. `[VERIFIED: 02-CONTEXT.md:28-32; 02-DISCUSSION-LOG.md:23-25]`

## Environment Availability

| Dependency | Required by | Available here | Version / evidence | Fallback |
|------------|-------------|----------------|--------------------|----------|
| CMake / CTest | Focused contracts and canonical route | Yes | 4.4.3 / 4.4.3; project floor `cmake_minimum_required(VERSION 3.25)`. `[VERIFIED: CMakeLists.txt:1-8; local probe 2026-11-11]` | None needed on this host |
| macOS native compiler / SDK / architecture inspector | Local API 8 route | Yes | Host `Darwin/arm64`; `xcrun`, `cc`, `shasum` are available; script resolves Apple Clang, SDK, and lipo. `[VERIFIED: scripts/check-muhtari-api8.sh:45-63; local probe 2026-11-11]` | None needed |
| Git | Source identity and route reports | Yes | 2.41.0. `[VERIFIED: scripts/check-muhtari-api8.sh:40-42; local probe 2026-11-11]` | None |
| Native Linux x86_64 host and `readelf` | Native Linux target verification | No on this machine | Current host is Darwin arm64; script's Linux branch requires `readelf` and validates ELF64/x86-64. `[VERIFIED: scripts/check-muhtari-api8.sh:64-80,249-264; local probe 2026-11-11]` | Do not substitute emulation; wait for exact-source hosted gate and selected native runner. |
| Authorized remote ref with `.github/workflows/muhtari-api8-linux.yml` | Hosted CI-01 | No mapping currently recorded | Exact tested source/ref mapping is pending per phase context; no remote is configured in this checkout. `[VERIFIED: 02-CONTEXT.md:28-32; local `git remote -v` probe]` | Preserve blocker; maintainer supplies/establishes mapping, then agent validates and runs existing workflow. |

**Missing dependencies with no fallback:** Native Linux and hosted evidence remain blocked by the accepted exact-source/ref/workflow gate; this does not block docs, mutation controls, or the final macOS route. `[VERIFIED: 02-CONTEXT.md:28-32]`

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest, paired with CMake script-mode contracts; current local CTest 4.4.3. `[VERIFIED: CMakeLists.txt:1-8; local probe 2026-11-11]` |
| Config file | Root `CMakeLists.txt`; no separate test framework configuration is needed. `[VERIFIED: CMakeLists.txt:1-10]` |
| Quick run command | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$'` |
| Full suite command | `./scripts/check-muhtari-api8.sh` (no `--focus`) `[VERIFIED: scripts/check-muhtari-api8.sh:8-25,189-223,279-285]` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test type | Automated command | File exists? |
|--------|----------|-----------|-------------------|--------------|
| CI-01 | Source/installed PAL route evidence cannot pass with missing PAL registration or a skipped PAL JUnit case; complete route binds exact reports/artifacts. | CMake validator mutation + integration | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^muhtari_api8_result_controls$'`; final `./scripts/check-muhtari-api8.sh` | Yes; extend existing `tests/muhtari_api8_result_controls.cmake`. `[VERIFIED: CMakeLists.txt:739-750; tests/muhtari_api8_result_controls.cmake:480-531]` |
| DOC-01 | Rendered PAL section states the exact profile/configuration/geometry/cadence/audio/targets/unsupported features and rejects scope overclaims. | CMake docs contract mutation | `ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^muhtari_api8_docs_contract$'` | Yes; extend `cmake/ValidateMuhtariDocs.cmake` and `tests/muhtari-api8-docs-contract.cmake`. `[VERIFIED: CMakeLists.txt:817-829; cmake/ValidateMuhtariDocs.cmake:308-340,455-507]` |

### Sampling Rate

- **Focused iteration:** run the two existing contract tests together with the quick command above after edits. `[VERIFIED: CMakeLists.txt:739-750,817-829]`
- **Final local phase gate:** run the unfiltered canonical command once on macOS arm64; it rebuilds, runs source and relocated-installed checks, and writes identity-bound evidence. `[VERIFIED: 02-CONTEXT.md:34-36; scripts/check-muhtari-api8.sh:143-159,287-303,315-452]`
- **Hosted/native gate:** only after authorized exact-source/ref mapping changes; then use the one existing workflow and same unfiltered command. Keep CI-01 incomplete until actual native Linux and hosted evidence passes. `[VERIFIED: 02-CONTEXT.md:28-32]`

### Wave 0 Gaps

None. Both CTest entries already exist in the API 8 required test inventory; no framework or CTest registration is needed for the new mutations. `[VERIFIED: CMakeLists.txt:739-750,817-829; scripts/check-muhtari-api8.sh:191-208]`

## Security Domain

Security enforcement is enabled in project configuration; the relevant checks here are documentation/evidence integrity and least-privilege hosted workflow settings. `[VERIFIED: .planning/config.json:38-47; .github/workflows/muhtari-api8-linux.yml:11-25]`

### Applicable ASVS Categories

| ASVS Category | Applies | Standard control |
|---------------|---------|------------------|
| V2 Authentication | No | No new user authentication surface. |
| V3 Session Management | No | No user session or credential lifecycle changes. |
| V4 Access Control | Yes, workflow boundary | Preserve `permissions: contents: read` and checkout `persist-credentials: false`; do not add dispatch, upload, or write permissions in this local scope. `[VERIFIED: .github/workflows/muhtari-api8-linux.yml:11-25; 02-CONTEXT.md:18,28-32]` |
| V5 Input Validation | Yes, documentation/evidence contract | Keep claims scoped to rendered headings and ensure malformed, hidden, duplicate, or overclaim mutations fail. `[VERIFIED: cmake/ValidateMuhtariDocs.cmake:26-28,221-223,308-352; tests/muhtari-api8-docs-contract.cmake:42-109,258-291]` |
| V6 Cryptography | No new scope | Reuse existing artifact digests and identity checks; do not add cryptographic mechanisms or dependencies. `[VERIFIED: 02-CONTEXT.md:17-18,26]` |

### Known Threat Patterns for CMake/CTest evidence and Markdown claims

| Pattern | STRIDE | Standard mitigation |
|---------|--------|---------------------|
| A passing report row masks a missing/disabled/skipped PAL test | Tampering | Independently require exactly one enabled inventory item, one run JUnit testcase, expected log entry, and one passed route row; add direct PAL mutations. `[VERIFIED: ValidateMuhtariApi8Results.cmake:573-634]` |
| Hidden or out-of-section text falsely implies verified Linux/PAL support | Tampering / repudiation | Strip non-rendered Markdown, scope PAL claims to its own heading, and mutation-test visible/hidden/duplicate/overstated claims. `[VERIFIED: cmake/ValidateMuhtariDocs.cmake:26-28,221-223,308-340; tests/muhtari-api8-docs-contract.cmake:42-109,258-291]` |

## Sources

### Primary (HIGH confidence)

- `02-CONTEXT.md` and `02-DISCUSSION-LOG.md` — locked route, docs, verification scope, and exact-source gate.
- `CMakeLists.txt`, `scripts/check-muhtari-api8.sh`, `cmake/ValidateMuhtariApi8Results.cmake`, `tests/muhtari_api8_result_controls.cmake` — canonical route, evidence fields, mutation helper contracts, and required tests.
- `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-muhtari-api8.sh` — installed PAL test registration and evidence path.
- `docs/muhtari-profile.md`, `README.md`, `cmake/ValidateMuhtariDocs.cmake`, `tests/muhtari-api8-docs-contract.cmake` — public guide and existing rendered/scoped Markdown contract.
- `01-VERIFICATION.md` — Phase 1 consumer/oracle proof and precise macOS-only boundary.
- `.github/workflows/muhtari-api8-linux.yml` — existing one-job hosted route and its current permission scope.

### Secondary (MEDIUM confidence)

- [CTest 3.25 manual](https://cmake.org/cmake/help/v3.25/manual/ctest.1.html) — `--show-only=json-v1` emits a JSON test inventory; `--output-junit` writes JUnit XML; show-only does not execute tests.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — CMake/CTest/C17 requirements and route commands were read from the current checkout; local tool versions were probed.
- Architecture: HIGH — source, installed, report validator, docs validator, and required-test boundaries are present in code and existing phase verification.
- Pitfalls: HIGH — current test-control cases and validator branches directly show the uncovered PAL cases and report scope.
- CTest report semantics: MEDIUM — confirmed from official CMake 3.25 documentation; no additional runtime uncertainty changes the plan.

**Research date:** 2026-11-11  
**Valid until:** 2026-12-11 for this stable CMake/CTest route; refresh only if test report format or route policy changes.
