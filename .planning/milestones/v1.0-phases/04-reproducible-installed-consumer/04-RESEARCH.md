# Phase 4: Reproducible Installed Consumer — Research

**Researched:** 2026-11-01  
**Domain:** Native C SDK contract, CMake install/export, relocated consumer verification  
**Confidence:** MEDIUM — project and exact pinned dependency package declarations were inspected; official CMake/RFC sources were used. Relocation isolation and cancellation normalization remain unmeasured because this research was read-only and are execution-gated below.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Normative baseline and conformance
- **D-01:** Create one human-readable normative baseline for shared lifecycle, ownership/lifetime, time/input, limits, errors, and owning-layer postconditions. Give obligations stable IDs and map them to public declarations, examples, profile rules, and conformance assertions so failures name the rule and actionable mismatch.
- **D-02:** Keep profile-specific values and behavior in the existing synthetic and Nesturbator profile documentation and link them from the baseline; do not duplicate those values as a second source of truth. Use RFC-style normative keywords only after defining them; uppercase `MUST`/`SHOULD` meanings follow RFC 2119 as clarified by RFC 8174.
- **D-03:** Calibrate conformance with a small set of deliberate implementation violations across materially different, high-consequence obligations. Each detected violation must identify its obligation and failure. Keep controls targeted; do not add a general mutation-testing or fault-injection framework.

#### Installed package and dependency boundary
- **D-04:** Install/export a relocatable `libfuturo` CMake target and keep the exact pinned Nesturbator package as an explicit declared dependency. Stage both packages and their public notices in the same test prefix so the full static link closure is available to the consumer, while preserving separate package identity and upstream licensing.
- **D-05:** The downstream consumer must find and link the installed package targets and public headers only. It must not use `FetchContent`, the project build tree, private headers, or an original checkout path. Use CMake package helpers and install exports compatible with the project's declared CMake 3.25 minimum; do not introduce a packaging dependency or merge third-party code into a new combined archive.

#### Relocation proof
- **D-06:** Stage a complete SDK/core installation, move it to a different prefix, and build a separate out-of-tree C consumer against that moved prefix. During the consumer configure, build, and run, make the original source/build/staging paths unavailable to the proof and constrain package lookup to the moved prefix plus declared system toolchain inputs.
- **D-07:** Run the actual real-core input/A/V and fresh-process save/restart journey from the installed consumer. This establishes sufficiency and relocation for the tested macOS arm64 profile; it does not establish a clean-machine sandbox, another OS, a browser, or general supply-chain authenticity.

#### Artifact identity and verification results
- **D-08:** Emit a concise identity record for the installed public files and consumer executable using SHA-256 digests, together with the full libfuturo source identity and working-tree state, exact Nesturbator origin and commit, build settings, compiler/CMake/SDK/target profile, generated fixture identity, and the result references. The installed-file and consumer digests identify the exact bytes tested; they do not prove authenticity or bit-for-bit reproducibility.
- **D-09:** Keep the current CMake required-test manifest and CTest/JUnit route as the canonical execution/reporting path, with a thin project-owned validator and no new result-framework dependency. Record applicability separately from outcome: checks are required, advisory, or unsupported for a profile; outcomes include passed, failed, skipped, cancelled, or missing.
- **D-10:** Any required check that is failed, disabled, skipped, cancelled, absent, or lacks its expected evidence fails the route. Advisory and unsupported results remain visible and are never presented as passing required proof. Calibrate the aggregator against representative missing/disabled, skip, failure, and cancellation cases, as well as the obligation-linked conformance negatives.

### the agent's Discretion
- Choose install destinations, package/config filenames, and the exact external consumer source arrangement while preserving the public-target and relocated-prefix decisions above.
- Choose the small digest/report encoding and how to represent a dirty source tree, while keeping artifact digests authoritative for the exact installed bytes and avoiding local-path or personal-data leakage.
- Choose the representative conformance obligations and aggregator negative-control harnesses based on risk and the existing C/CTest patterns. Do not weaken required coverage or add a generic testing framework.
- Keep the exact experimental version policy conservative; this phase does not promise a stable binary ABI, package compatibility period, signed provenance, or release attestation.

### Deferred Ideas (OUT OF SCOPE)
- No new product capability was added during discussion. Browser/player work, another real-core comparison, plugin loading, crash isolation, and broader platform qualification remain deferred by the approved roadmap.
- The existing CORE-03 gap for unclassified parser input remains outside Phase 4 and needs a bounded follow-up or an explicit requirement revision before milestone close, as recorded in `.planning/STATE.md`.
- No hosted dispatch or retry is authorized by this context; the existing one-run allowance remains spent.
</user_constraints>

<phase_requirements>
## Phase Requirements

> “Core and host authors can implement the baseline from normative rules defining valid lifecycle states, ownership/lifetimes, time/input semantics, limits, errors and the owning layer's postconditions.” [VERIFIED: .planning/REQUIREMENTS.md:13]

| ID | Description | Research support |
|---|---|---|
| SPEC-01 | Core and host authors can implement the baseline from normative rules defining valid lifecycle states, ownership/lifetimes, time/input semantics, limits, errors and the owning layer's postconditions. | One baseline with stable obligation IDs mapped to the public header, profiles, examples and conformance assertions. |
| CONF-03 | A maintainer can demonstrate that conformance checks detect deliberate implementation violations and report the relevant obligation and failure instead of passing vacuously. | Targeted synthetic violations must fail with an obligation ID and actionable mismatch. |
| CONS-01 | A separate consumer can build and run against a staged and relocated SDK/core installation using only installed public files and declared dependencies. | Export/install the SDK and exact dependency, move the prefix, isolate original paths, then build and run an out-of-tree consumer. |
| CONS-02 | A new integrator can reproduce the supported consumer proof from documented public inputs and determine the exact core/host/build/target profile and artifact identity exercised. | Document public inputs and the canonical route; emit source/core/toolchain/profile, fixture, installed-file, executable and result identity. |
| AUTO-01 | A contributor can run one canonical required verification route locally and in CI for the selected native profile, including the real adapter, installed-consumer and save-restart seams. | Extend the current CMake manifest and CTest/JUnit route, preserving the local macOS arm64 evidence boundary. |
| AUTO-02 | The maintainer receives executable verification references and truthful outcomes for the initial acceptance behaviors, with agent-verifiable checks performed by the agent rather than assigned as user-run UAT. | Map requirements and obligations to executable cases and result references; keep unsupported/advisory distinct. |
| AUTO-03 | Required-check aggregation rejects a deliberately failed, unexpectedly skipped/cancelled or missing required proof while retaining explicitly advisory/unsupported outcomes as distinct statuses. | Validate fresh structured inventory, each required result and evidence marker; calibrate failed, skipped, cancelled and missing controls. |

[VERIFIED: .planning/REQUIREMENTS.md:13,39,50-57] Descriptions are reproduced verbatim from approved Phase 4 requirements.
</phase_requirements>

## Project Constraints (from AGENTS.md)

[VERIFIED: AGENTS.md:27-40] Preserve real-core acceptance through the public consumer boundary, sibling repository stops and the trusted in-process deployment model. Do not claim crash containment, stable plugin ABI, browser qualification or broader platform support. Public builds use this checkout and declared public dependencies without searching unrelated repositories. Keep PII, credentials, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures; use generated/licensed content and retain required notices. Keep docs, declarations, examples, tests and compatibility policy aligned.

[VERIFIED: .planning/STATE.md:113-119] CORE-03 broad parser coverage remains pending and needs bounded follow-up or an explicit requirement revision before milestone close. The hosted dispatch allowance is spent; no hosted retry, sibling change, upstream campaign or hardware run is authorized.

## Summary

[VERIFIED: .planning/phases/04-reproducible-installed-consumer/04-CONTEXT.md:5-12] Phase 4 adds one normative baseline and a separate C consumer reproducing the real Nesturbator input, audio/video and fresh-process save journey from a staged, relocated installation. The accepted evidence profile is local macOS arm64; hosted dispatch is spent, and other platforms, hardware, browser play, another core, broader save support and plugin/isolation claims remain out of scope.

[VERIFIED: CMakeLists.txt:1-6,50-54] The project already uses C17 and CMake 3.25 as its minimum. Its static libfuturo target currently has only a build-tree header interface and no install/export rules. [CITED: CMake 3.25 package docs] CMake's built-in package and export helpers support installed targets without a new packaging dependency; required dependency packages should be found from the package Config before its exported targets are included.

**Primary recommendation:** Keep one normative contract and stable obligation index. Install/export the static library, public header and Config package; make that Config discover the exact existing Nesturbator package. Build the real-core consumer as a separate C project against the moved prefix. Assert imported target locations, make original paths unavailable through configure/build/run, compare the required manifest with structured CTest inventory, and require fresh per-test evidence. Emit a compact relative-path SHA-256 manifest for installed public files and the consumer executable alongside full source/core/toolchain/profile and fixture identity. [INFERENCE from accepted D-01–D-10 and official CMake/CTest behavior]

## Architectural Responsibility Map

| Capability | Primary tier | Secondary tier | Rationale |
|---|---|---|---|
| Normative API and obligation mapping | Public contract/docs | Public C declarations and examples | The baseline states shared rules; profile docs retain profile-specific values while declarations and assertions link to stable obligations. [VERIFIED: Phase 4 D-01/D-02] |
| SDK installation and relocation | CMake build/package layer | Native filesystem | CMake exports and package Config define installed targets; the moved prefix is the proof input. [CITED: CMake package docs; VERIFIED: D-04–D-06] |
| Consumer and real-core journey | Native C host process | Installed SDK/core artifacts | Consumer owns calls, generated fixture and save orchestration; core remains linked in process. [VERIFIED: docs/bootstrap/architecture.md; Phase 4 D-04/D-07] |
| Required-result acceptance and identity | Verification tooling | CTest/JUnit and installed artifacts | Validator classifies applicability/outcome and binds results to profile and exact bytes. [VERIFIED: Phase 4 D-08–D-10; scripts/check.sh:171-234] |

This native map does not imply browser, frontend-server or database tiers. [INFERENCE from phase scope]

## Standard Stack

### Core

| Component | Version / identity | Purpose | Why standard here |
|---|---|---|---|
| C | C17 | Public library and consumer | Current project language standard. [VERIFIED: CMakeLists.txt:4-6: “set(CMAKE_C_STANDARD 17)”, “set(CMAKE_C_STANDARD_REQUIRED ON)”, “set(CMAKE_C_EXTENSIONS OFF)”] |
| CMake | Minimum 3.25; local 4.4.3 | Build, install/export and consumer configuration | Existing build system; official minimum-version docs cover package helpers. [VERIFIED: CMakeLists.txt:1: “cmake_minimum_required(VERSION 3.25)”] [CITED: CMake 3.25 package helpers] |
| CTest | Local 4.4.3 | Required-test execution and JUnit | Existing canonical route and locked requirement. [VERIFIED: scripts/check.sh:197-234] [CITED: CTest 3.25 manual] |
| Nesturbator | Exact source commit 2338608ab184f040620a30d17756f5e06a42d4e3 | Real-core dependency | Existing accepted dependency, not a new core selection. [VERIFIED: cmake/NesturbatorProbe.cmake:3-4: “set(_nesturbator_commit "2338608ab184f040620a30d17756f5e06a42d4e3")”; “set(_nesturbator_repository "https://github.com/szTheory/nesturbator.git")”] |
| Target profile | Darwin/arm64 | Only supported evidence profile | Canonical script rejects other OS/architecture values. [VERIFIED: scripts/check.sh:7-12: exact condition checks “Darwin” and “arm64”] |

### Supporting

| Component | Version / identity | Purpose | When to use |
|---|---|---|---|
| CMakePackageConfigHelpers | Built into CMake 3.25 | Generate Config and version files | Use the relocatable package-config helper; no third-party package is needed. [CITED: CMake 3.25 helper docs] |
| CTest JUnit output | Built into CTest; output option available in CTest 3.25 | Machine-readable run results | Keep as canonical report, supplementing it with process status and exact required-test evidence. [CITED: CTest 3.25 manual] |
| CMake file hash | Built into CMake | Hash installed public files and consumer binary | Use instead of extending the fixture's custom digest implementation. [CITED: CMake 3.25 file() command] |

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|---|---|---|
| CMake Config package and exported target | pkg-config only | The pinned dependency has public CMake and pkg-config integration, but this phase requires installed CMake targets; a second discovery route adds surface without satisfying that requirement alone. [CITED: pinned upstream source; D-04/D-05] |
| ExactVersion package file | Same-major compatibility or ranges | CMake documents ExactVersion for packages making no compatibility promise. It fits the experimental policy without implying binary compatibility. [CITED: CMake 3.25 helper docs; Phase 4 discretion] |
| Built-in file SHA-256 | Extend custom fixture hash code | Duplicates digest code; keep artifact identity in the existing CMake toolchain. [VERIFIED: tests/nesturbator_save_fixture.h:163-219; CITED: CMake file() docs] |
| Thin project validator | New result framework or generic XML parser | Adds maintenance/dependency cost without benefit for a fixed project manifest. [VERIFIED: Phase 4 D-09/D-10] |

### Package audit

No new package-manager dependency is recommended. The phase stages the existing exact source-pinned Nesturbator package as a declared link dependency; the npm/PyPI/crates legitimacy check does not apply to this native CMake source dependency. [VERIFIED: D-04/D-05; cmake/NesturbatorProbe.cmake:3-4]

| Package | Source | Identity / notice | Disposition |
|---|---|---|---|
| Nesturbator | Public GitHub source | Full pinned commit; upstream installs its MIT license. [CITED: pinned upstream CMakeLists.txt and LICENSE] | Preserve package identity and notice separately; do not combine its archive with libfuturo. |

The exact public source pin and upstream install/license declaration were checked; no registry package is being newly selected. [VERIFIED: cmake/NesturbatorProbe.cmake:3-4; CITED: pinned upstream source]

## Architecture Patterns

### System architecture

    Current checkout + pinned source
                 |
                 v
       Build and install package set
       libfuturo + Nesturbator + notices
                 |
                 v
       Move complete install prefix
                 |
                 v
    Separate consumer source/build directory
      CONFIG lookup constrained to moved prefix
                 |
                 v
    Imported targets -> compile -> real C consumer
                 |
                 v
    input / video / audio / save writer
                 |
                 v
    fresh process restores committed save
                 |
                 v
    CTest/JUnit + identity record + validator

This is the accepted data flow, not a clean-machine sandbox or artifact authenticity claim. [VERIFIED: Phase 4 D-04–D-10]

### Recommended project structure

Proposed paths for planner refinement, not existing files. [ASSUMED]

    docs/
    ├── contract.md
    ├── synthetic-profile.md
    └── nesturbator-profile.md
    cmake/
    ├── libfuturoConfig.cmake.in
    └── existing package helpers
    tests/
    └── installed-consumer/
        ├── CMakeLists.txt
        └── consumer, fixture, oracle and restart-driver sources

Use one normative baseline; keep profile values in the two existing profile docs. [VERIFIED: Phase 4 D-01/D-02]

### Pattern 1: Relocatable package with explicit static dependency

**What:** Install the target with an install-interface include path and export it under a namespace. Generate the package Config using CMakePackageConfigHelpers. Before importing libfuturo's exported targets, have the Config call find_dependency for the actual package name exported by the pinned Nesturbator installation. [CITED: CMake 3.25 package docs and helper docs]

**When to use:** Every installed consumer configure. Link the consumer only to libfuturo's imported target; prove that it carries the required static link closure. [VERIFIED: Phase 4 D-04/D-05; CITED: CMake package and target-link docs]

Pinned dependency Config and target, verified from the exact source checkout at commit `2338608ab184f040620a30d17756f5e06a42d4e3` (`build/check/_deps/nesturbator-src/CMakeLists.txt`, `cmake/nesturbatorConfig.cmake.in`, and generated `build/check/_deps/nesturbator-build/nesturbatorConfig.cmake`): `nesturbatorConfig.cmake` exports `nesturbator::nesturbator`. Its upstream `nesturbator` target is a static library with public install-interface include path and no linked libraries. The checked source checkout's origin is `https://github.com/szTheory/nesturbator.git`. These declarations establish the package spelling and declared target interface; the phase must still verify the staged installed package and final consumer link.

Illustrative Config skeleton:

    include(CMakeFindDependencyMacro)
    find_dependency(nesturbator CONFIG REQUIRED)
    include(<directory-of-this-config>/libfuturoTargets.cmake)

Illustrative consumer:

    find_package(libfuturo CONFIG REQUIRED)
    add_executable(installed_consumer main.c)
    target_link_libraries(installed_consumer PRIVATE libfuturo::libfuturo)

The libfuturo export name remains an implementation choice. The current build-tree target alone does not establish installed target behavior. [VERIFIED: CMakeLists.txt:50-54]

Do not bake absolute source/build paths or dependency library paths into installed files. CMake recommends relocatable paths and dependency discovery through find_dependency. [CITED: CMake 3.25 cmake-packages(7)]

### Pattern 2: Relocation proof

1. Build/install both packages into a temporary prefix, preserving separate package identities, archives and notices. [VERIFIED: D-04]
2. Move the whole prefix. Configure a separate consumer source/build tree using CONFIG package discovery. [VERIFIED: D-05/D-06; CITED: CMake find_package()]
3. During configure/build/run, make original source, build and staging paths unavailable; allow the moved prefix and declared system toolchain inputs. [VERIFIED: D-06]
4. Inspect installed Config/Targets and assert both imported archive locations resolve under the moved prefix; distinguish system libraries/toolchain files. [INFERENCE from D-06 and CMake imported-target behavior]
5. Run real input/A/V and separate-process save restoration using the installed consumer executable, not the existing build-tree executable. [VERIFIED: D-07; cmake/ExpectNesturbatorSaveRestart.cmake]
6. Provide bounded cleanup for handled exits. Do not assume a macOS isolation primitive or claim isolation from a determined same-user process until measured. [UNMEASURED execution gate: plan 04-01 Task 1 must pass normal and deliberate-interruption restoration controls and prove original path unavailability in configure/build/run probes; if it fails, Task 1 fails with the concrete blocker and plan 04-02's complete journey cannot proceed.]

CMake package lookup has multiple inputs: package-root variables, CMake/environment paths, registries and system paths. CMAKE_PREFIX_PATH alone is not an isolation proof. Use explicit CONFIG locations and search/registry controls appropriate for this native consumer, preserve declared system toolchain discovery, and assert the actual package and imported target locations. [CITED: CMake 3.25 find_package()]

### Pattern 3: Stable obligations and conformance diagnostics

- Define uppercase RFC keyword meanings and normative scope at the beginning. RFC 2119 defines requirement levels; RFC 8174 clarifies that only uppercase forms carry special meaning. [CITED: RFC 2119; RFC 8174]
- Give each obligation a stable ID and short statement covering responsible layer and postcondition. Link it to declaration, example, profile clause, positive assertion and negative control. [VERIFIED: D-01/D-02]
- Keep numeric/profile behavior in existing profile docs; baseline should link to that source of truth. [VERIFIED: D-02]
- Use isolated test-only variants or narrow wrappers, each violating one important obligation. Require baseline positive success and a failure diagnostic that names the ID and mismatch. [RECOMMENDED from D-03; unmeasured]

### Pattern 4: Applicability separate from outcome

Store profile applicability (required, advisory, unsupported) independently from observed outcome (passed, failed, skipped, cancelled, missing). A required row passes only with fresh evidence that it was registered, enabled, executed and produced its expected proof. [VERIFIED: D-09/D-10]

CTest skip return codes are reported as Not Run; disabled tests are skipped and not counted in normal test totals. [CITED: CTest 3.25 SKIP_RETURN_CODE and DISABLED docs] CTest's JSON-v1 test inventory is appropriate for manifest comparison; human-readable show-only output is not a stable machine interface. [CITED: CTest 3.25 manual] The CTest manual documents JUnit output format but not the project's cancellation taxonomy. Preserve process signal/timeout/exit facts separately; do not infer cancellation from JUnit alone. [CITED: CTest manual; latter is inference]

### Pattern 5: Compact byte identity

Recommended JSON or line-oriented record:
- Profile ID; full libfuturo commit and clean/dirty state; exact dependency origin and commit; compiler, CMake, CTest, SDK, target and build settings.
- Sorted relative paths and SHA-256 for public headers, libfuturo archive, package Config/Targets/version files, dependency archive/package files and each license notice.
- Fixture generation inputs/source identity, size and content digest; consumer executable digest; CTest/JUnit/validator result references and per-check applicability/outcome.

Use the CMake SHA-256 command. Keep paths relative and omit credentials, environment values and raw save payloads. Digests identify observed bytes; they do not prove authenticity, clean-machine isolation or reproducible builds. [VERIFIED: D-08; CITED: CMake 3.25 file()]

The current build identity is a shortened commit with optional dirty suffix; the new record should add the full source commit and explicit worktree state. [VERIFIED: CMakeLists.txt:23-47; inspected source]

### Anti-patterns to avoid

- **Export without an installed consumer:** source-tree linking can hide absent install interfaces, broken dependency closure or absolute paths. [CITED: CMake package docs; project inference]
- **Consume original source/build dependency paths:** violates the accepted public boundary. [VERIFIED: D-05/D-06]
- **Only set CMAKE_PREFIX_PATH:** other CMake search sources can select an unintended package; assert resolved Config and archive paths. [CITED: CMake find_package()]
- **Overwrite upstream license:** pinned Nesturbator installs MIT LICENSE at the root; installing another LICENSE there risks losing one notice. Put notices in component-specific destinations and hash both. [CITED: pinned upstream CMakeLists/LICENSE; collision consequence is inference]
- **Trust stale summary results:** remove old JUnit/log files, check CTest exit, verify fresh inventory and each test's result/evidence. [RECOMMENDED from D-09/D-10]
- **Treat skip/disable as pass:** CTest marks skip Not Run and disabled tests are not normally run; required checks fail closed. [CITED: CTest docs; VERIFIED: D-10]
- **Extend custom SHA implementation for package identity:** use the existing CMake toolchain hash. [CITED: CMake file(); VERIFIED: tests/nesturbator_save_fixture.h:163-219]
- **Call hashes or exports reproducible/authentic:** they do not prove signatures, rebuild determinism or wider support. [VERIFIED: D-07/D-08]

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---|---|---|---|
| CMake package relocation | Prefix-rewriting or custom path patcher | configure_package_config_file, install exports and relative paths | Official helper supports relocatable package configuration. [CITED: CMake 3.25 helper docs] |
| Static dependency discovery | Manual library path in each consumer | Package Config with find_dependency before exported target inclusion | Keeps the dependency explicit and resolvable through the installed package. [CITED: CMake package docs] |
| Required test inventory | Parse human show-only text as an API | CTest show-only JSON-v1 plus project manifest | CTest documents structured inventory; current script greps human output. [CITED: CTest manual; VERIFIED: scripts/check.sh:197-203] |
| Artifact SHA-256 | Additional handwritten digest implementation | CMake file(SHA256 ...) | Built in; avoids another implementation. [CITED: CMake file()] |
| General result framework | New dependency or generic XML parser | Thin project validator over fixed manifest and CTest/JUnit | Matches the locked low-dependency route. [VERIFIED: D-09; AGENTS.md:31] |

**Key insight:** The decisive evidence is a separate consumer resolving both packages from the moved prefix, compiling and executing the real-core and fresh-process save journey while original paths are unavailable. Hashes are supporting identity evidence, not a substitute for that boundary proof. [INFERENCE from D-05–D-08]

## Common Pitfalls

### Pitfall 1: Export looks relocated but carries absolute build/source path
**What goes wrong:** Config loads from moved prefix while a target or command references old source/build/stage paths.  
**Avoid:** Inspect installed files, assert imported archive paths, and configure/build/run with original paths unavailable. [CITED: CMake package docs; D-06]  
**Warning signs:** Exports contain old prefixes; consumer works only while original tree exists.

### Pitfall 2: Missing static dependency package
**What goes wrong:** Target imports but final consumer link lacks Nesturbator or finds another installation.  
**Avoid:** Find the exact pinned package from Config before importing libfuturo's targets and assert both resolved package and archive paths. [CITED: CMake package docs]  
**Warning signs:** Missing target, incomplete link line or imported archive outside moved prefix.

### Pitfall 3: License collision
**What goes wrong:** One component's license overwrites the other's.  
**Avoid:** Separate component license directories and include both in the artifact manifest. [CITED: pinned upstream install declaration and MIT LICENSE]  
**Warning signs:** One notice is missing or attributed to the wrong component.

### Pitfall 4: Required result omitted, disabled, skipped or interrupted
**What goes wrong:** Stale or partial report appears green.  
**Avoid:** Compare required manifest with fresh JSON inventory; delete old reports; check CTest exit; require one passing evidence record per required test. Capture signals/timeouts separately if JUnit does not encode cancellation. [CITED: CTest skip/disable/manual docs; VERIFIED: D-09/D-10]  
**Warning signs:** A manifest name has no result; report predates invocation; CTest was terminated.

### Pitfall 5: Vacuous conformance control
**What goes wrong:** A nonzero result counts even though setup failed before the intended violation.  
**Avoid:** Require positive baseline success and exact obligation ID plus actionable mismatch from each deliberate violation. [VERIFIED: D-01/D-03]  
**Warning signs:** Generic error accepted; no stable obligation appears; wrong code path never executes.

### Pitfall 6: Docs omit required save/restart test
**What goes wrong:** Integrator following development docs misses a required check. The canonical manifest contains ten names, including nesturbator_save_restart. [VERIFIED: scripts/check.sh:171-182; exact names below.] The docs say “The nine required modes are:” and their table omits nesturbator_save_restart. [VERIFIED: docs/development.md:44-56, inspected table]

The manifest's exact names are: “synthetic_tracer”, “synthetic_session”, “synthetic_boundaries”, “oracle_negative_control”, “nesturbator_probe”, “nesturbator_session”, “nesturbator_save_restart”, “nesturbator_load_failures”, “nesturbator_frame_failures”, “nesturbator_oracle_negative_control”. [VERIFIED: scripts/check.sh:171-182, values quoted verbatim]

**Avoid:** Correct the documentation and have it derive from or be checked against the manifest.

## Code Examples

### Package Config skeleton

Use the exact Config name exported by the pinned upstream package, then load libfuturo's exported target file. The package declaration at the selected source pin uses `nesturbatorConfig.cmake`; the phase still verifies its staged and relocated behavior. [VERIFIED: pinned source at `2338608ab184f040620a30d17756f5e06a42d4e3`]

    include(CMakeFindDependencyMacro)
    find_dependency(nesturbator CONFIG REQUIRED)
    include(<same-directory>/libfuturoTargets.cmake)
    check_required_components(libfuturo)

The dependency package spelling is source-verified; the exported libfuturo target filename is a project implementation choice, and staged imported target/link behavior remains an execution gate in plan 04-01 Task 1. [VERIFIED / UNMEASURED as labeled]

### External consumer skeleton

    cmake_minimum_required(VERSION 3.25)
    project(installed_consumer LANGUAGES C)
    find_package(libfuturo CONFIG REQUIRED)
    add_executable(installed_consumer main.c)
    target_link_libraries(installed_consumer PRIVATE libfuturo::libfuturo)

The namespaced target is a recommendation, not a current installed target. [ASSUMED] Consumer SDK includes should use only the public libfuturo header; fixture/oracle files are the consumer's own test source. [VERIFIED: tests/nesturbator_session.c:1-18; Phase 4 D-05]

### Artifact hash

    file(SHA256 <installed-file-path> artifact_digest)

CMake 3.25 supports file hashes. Emit relative artifact names in the report. [CITED: CMake 3.25 file(); RECOMMENDED from D-08]

## State of the Art

| Weaker approach | Recommended approach | Impact |
|---|---|---|
| Build-tree target only | Installed Config package and imported target | Exercises public consumption and relocation. [CITED: CMake package docs] |
| Human CTest inventory grep | show-only JSON-v1 | Uses documented structured inventory. [CITED: CTest 3.25 manual; VERIFIED: scripts/check.sh:197-203] |
| One summary status | Separate applicability and observed outcome | Keeps unsupported/missing/skipped/advisory evidence truthful. [VERIFIED: D-09/D-10] |
| Short runtime build ID | Full source identity plus installed-byte manifest | Distinguishes source commit, dirty state and exact bytes. [VERIFIED: CMakeLists.txt:23-47; D-08] |

An exported target or package version file creates no ABI compatibility promise. [VERIFIED: Phase 4 discretion]

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|---|---|---|
| A1 | docs/contract.md, cmake/libfuturoConfig.cmake.in and tests/installed-consumer/ are suitable paths. | Structure | Planner may choose other names; behavior is independent. |
| A2 | The original paths can be hidden on this macOS host using a cleanup-safe mechanism. | Relocation | Runtime-only; plan 04-01 Task 1 is a blocking control. Failure blocks 04-02 and leaves D-06 unsatisfied. |
| A3 | The pinned upstream package exports `nesturbatorConfig.cmake` and `nesturbator::nesturbator` as a static target. | Package Config | Source-verified at exact pin; plan 04-01 Task 1 must still verify staged installed Config/imported locations and final link closure. A mismatch blocks the consumer smoke and 04-02. |
| A4 | Narrow synthetic variants can trigger chosen violations at the public boundary. | Conformance | Controls may be vacuous if the violation cannot be isolated. |
| A5 | Existing real-session sources can be staged as an independent consumer without private/build-tree assumptions. | Consumer | Hidden source paths may reveal accidental coupling. |

Only A1, A2, A4 and A5 remain assumptions; A3's package declaration is source-verified. None of these entries claims a runtime installed-consumer result. [ASSUMED / VERIFIED as labeled]

## Runtime-Gated Prerequisites

1. **Can macOS safely hide and restore original checkout/build/staging paths during configure/build/run?**
   - Source facts: D-06 requires unavailability, but this read-only research executed no isolation experiment. [VERIFIED: D-06]
   - Runtime uncertainty: no mechanism has yet passed normal and deliberate-interruption restoration controls. [UNMEASURED]
   - Execution gate: plan 04-01 Task 1 tests bounded candidate methods and proves unavailability at configure/build/run. Failure must report the unmet condition and fails the smoke; 04-02 depends on 04-01 and cannot claim or run the full consumer acceptance without that proof.

2. **What installed dependency files and link closure are observed at runtime?**
   - Source facts: the exact pin at `2338608ab184f040620a30d17756f5e06a42d4e3` declares `nesturbatorConfig.cmake`, target `nesturbator::nesturbator`, a static archive, and no linked library dependencies. Evidence: `build/check/_deps/nesturbator-src/CMakeLists.txt`, `cmake/nesturbatorConfig.cmake.in`, generated `build/check/_deps/nesturbator-build/nesturbatorConfig.cmake`, and `git -C build/check/_deps/nesturbator-src rev-parse HEAD`; origin is `https://github.com/szTheory/nesturbator.git`. [VERIFIED]
   - Runtime uncertainty: source declarations do not prove the staged install, relocated imported locations, or final link behavior. [UNMEASURED]
   - Execution gate: plan 04-01 Task 1 verifies the installed Config, imported archive, and link in the moved prefix. Any mismatch blocks the smoke and dependent plan 04-02; do not substitute another dependency or package source.

3. **How does this host expose CTest interruption for truthful outcome normalization?**
   - Source facts: CTest supports JUnit output, but its cited documentation does not define this project's cancellation taxonomy. Preserve process signal/exit/timeout facts separately from JUnit. [CITED: CTest 3.25 manual; inference]
   - Runtime uncertainty: mapping of interruption, timeout and incomplete output to `cancelled`, `failed` or `missing` remains unmeasured. [UNMEASURED]
   - Execution gate: plan 04-04 Task 1 runs and inspects bounded interruption, timeout, skip, disabled/missing, absent-report, and absent-proof controls before implementing/using normalization. If the available facts cannot distinguish cancellation, retain that uncertainty in the report and reject the affected required result; plan 04-04 Task 2 cannot pass the canonical route on ambiguous cancellation evidence.

## Environment Availability

[VERIFIED by non-build probes] Host is Darwin/arm64, macOS 26.6.2, CMake 4.4.3, CTest 4.4.3, Apple Clang 21.0.0 (clang-2100.1.1.101), Git 2.41.0, with xcrun available and SDK 26.5. The development doc reports Apple Clang 21.0.1.101, so the static doc differs from this live probe; record tool output per actual invocation. [VERIFIED: docs/development.md:90-92; local tool probes]

| Dependency | Required by | Available | Version / identity | Fallback |
|---|---|---:|---|---|
| macOS arm64 host | Canonical local profile | Yes | macOS 26.6.2 / arm64 | None; other profiles out of scope |
| CMake | Build/package/consumer | Yes | 4.4.3; project minimum 3.25 | None |
| CTest | Required route/JUnit | Yes | 4.4.3 | None |
| Apple Clang | Native C compile | Yes | 21.0.0 (clang-2100.1.1.101) | None |
| Xcode tool selector/SDK | Selected toolchain | Yes | xcrun; SDK 26.5 | None |
| Git | Source/core identity | Yes | 2.41.0 | None |

No hosted CI, hardware or other target was tested or run; no hosted dispatch is authorized by this phase context. [VERIFIED: Phase 4 CONTEXT; .planning/STATE.md:117-119]

## Validation Architecture

### Test framework

| Property | Value |
|---|---|
| Framework | CMake/CTest; local 4.4.3, project minimum 3.25. [VERIFIED: local probes; CMakeLists.txt:1] |
| Config | Root CMakeLists.txt; includes CTest. [VERIFIED: CMakeLists.txt:7] |
| Canonical command | ./scripts/check.sh (extend; not run during research). [VERIFIED: .planning/config.json; scripts/check.sh] |
| Full route | Same script builds required targets and runs CTest/JUnit. [VERIFIED: scripts/check.sh:190-234] |

### Phase requirements to verification map

| Requirement | Behavior | Test/evidence |
|---|---|---|
| SPEC-01 | Each shared obligation maps to declaration, profile, example and assertion. | Contract traceability plus obligation-linked conformance cases. |
| CONF-03 | Deliberate violations fail for the intended obligation. | Positive baseline pass; negative variant reports ID and mismatch. |
| CONS-01 | Separate consumer builds/runs from moved install only. | Imported path checks, hidden original paths, input/A/V and fresh-process save evidence. |
| CONS-02 | Integrator can reproduce and identify proof. | Public inputs/command docs plus full identity report. |
| AUTO-01 | One route covers real adapter, installed consumer and restart. | Canonical local script; evidence limited to macOS arm64. |
| AUTO-02 | Outcomes are agent-verifiable and linked to acceptance behavior. | Requirement/obligation references and per-check result evidence. |
| AUTO-03 | Required missing/disabled/skip/fail/cancel is rejected. | Controlled status cases; advisory/unsupported stay visibly distinct. |

Requirement wording is from .planning/REQUIREMENTS.md:13,39,50-57. The verification mapping is a recommendation from the locked context and current scripts. [VERIFIED: cited sources]

### Current manifest/documentation gap

The current expected manifest has ten names, including nesturbator_save_restart; docs/development.md labels a nine-mode table and omits it. [VERIFIED: scripts/check.sh:171-182; docs/development.md:44-56] Correct this and avoid duplicated lists drifting again.

### Wave 0 gaps and sequencing recommendation

There are no libfuturo install/export rules, external relocated C consumer, normative obligation index or installed-byte identity manifest in the current tree. [VERIFIED: CMakeLists.txt:50-54; reviewed phase context and current docs]

1. **Contract and conformance:** write the single baseline/map; select a few high-impact obligations and implement positive plus obligation-linked negative controls.
2. **Package export and smoke consumer:** add install/export/config/version, explicit dependency discovery and separate notices; compile an out-of-tree consumer against installed targets.
3. **Relocation and real journey:** move complete prefix; prove original paths unavailable; run actual input/A/V and fresh-process save journey from installed consumer.
4. **Identity and aggregation:** emit hashes/profile/source record; compare structured inventory and fresh reports; calibrate required missing/disabled/skip/fail/cancel cases.
5. **Docs and closeout:** correct nine/ten docs gap, document command and inputs, link requirement/obligation/profile references, then run the authorized local verification and review it. Do not dispatch hosted CI.

This is sequencing advice, not a claim that any task has been executed. [INFERENCE from D-01–D-10 and dependencies between tasks]

## Security Domain

OWASP ASVS is scoped to web applications/web services; this native library and local C consumer have no such application tiers. The rows are therefore not claims of ASVS compliance. [CITED: OWASP ASVS official overview]

| ASVS category | Applies as ASVS control? | Native concern |
|---|---|---|
| V2 Authentication | No | No end-user authentication surface |
| V3 Session Management | No | No web session/cookie state |
| V4 Access Control | No | No account/tenant authorization boundary; preserve trusted in-process model |
| V5 Input Validation | No as ASVS category | Bound content, buffers and status effects under native contract |
| V6 Cryptography | No cryptographic protocol | SHA-256 means byte identity only, not authenticity |

| Threat pattern | STRIDE | Mitigation |
|---|---|---|
| CMake resolves unintended package from registry/environment | Spoofing/Tampering | Explicit CONFIG lookup, constrain unintended search roots where practical, inspect config and assert imported paths. [CITED: CMake find_package()] |
| Export/report leaks checkout path or personal data | Information disclosure | Relative artifact paths; scan generated files for original prefixes; omit environment values/raw saves. [VERIFIED: AGENTS.md:40; D-08] |
| Digest is presented as authenticity | Spoofing | State that hashes identify observed bytes only; make no signing/attestation claim. [VERIFIED: D-08] |
| In-process core failure is mistaken for containment | Denial of service | Preserve trusted-core model; do not claim sandbox/crash isolation. [VERIFIED: AGENTS.md:28-30; D-07] |

## Adversarial Review

- **Relocation can be cosmetic:** Config loads from moved prefix while an imported target or runtime command uses old paths. Require imported-file assertions, export inspection and source/build/stage unavailability at all three stages. Configure success alone is weak evidence. [CITED: CMake package docs; VERIFIED: D-06]
- **Dependency can resolve elsewhere:** CMake has multiple search inputs. Record/assert Config and archive paths and distinguish system toolchain libraries. [CITED: CMake find_package()]
- **Consumer may be the old build in disguise:** Stage consumer sources before hiding originals and ensure the executable links imported installed targets. [RECOMMENDED from D-05/D-06]
- **Negative control can fail for setup reasons:** Require the intended obligation ID/mismatch and separate positive success. [VERIFIED: D-03]
- **JUnit may not reveal cancellation:** Preserve process exit/signal/timeout and reject incomplete reports; do not invent an output guarantee. [CITED: CTest manual; inference]
- **Hashes can overstate certainty:** No signature, clean-machine proof or deterministic rebuild is included. [VERIFIED: D-07/D-08]
- **License overwrite can lose a notice:** Check both component destinations in the moved prefix. [CITED: pinned upstream install declaration/LICENSE]
- **No recommendation was executed here:** Isolation and validator edge cases remain tasks with evidence, not settled facts. [VERIFIED: task constraint]

## Sources

### Primary project sources
- .planning/phases/04-reproducible-installed-consumer/04-CONTEXT.md — D-01–D-10 and scope.
- .planning/REQUIREMENTS.md — SPEC-01, CONF-03, CONS-01/02 and AUTO-01–03.
- AGENTS.md, .planning/STATE.md, .planning/WORKFLOW.md, .planning/PROJECT.md, .planning/ROADMAP.md — project constraints, workflow and current stops.
- CMakeLists.txt, cmake/NesturbatorProbe.cmake, include/libfuturo/libfuturo.h, src/nesturbator_adapter.c — current target/API/profile/pin.
- scripts/check.sh, cmake/ExpectNesturbatorSaveRestart.cmake, tests/nesturbator_session.c, tests/nesturbator_save_fixture.h, tests/nesturbator_save_oracle.h — consumer, fixture and canonical route.
- docs/development.md, docs/bootstrap/architecture.md, docs/bootstrap/verification.md, docs/synthetic-profile.md, docs/nesturbator-profile.md, docs/nesturbator-seams.md, .planning/research/SUMMARY.md, docs/research/upstream-2026-10-31/09-nesturbator-integration.md, docs/research/upstream-2026-10-31/11-owned-core-sequence.md — accepted architecture and source review.
- Pinned upstream source: [CMakeLists.txt at commit 2338608ab184f040620a30d17756f5e06a42d4e3](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt) for CMake exports and license destination; [LICENSE at that commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/LICENSE) for MIT notice.

### Official tool and standards documentation
- [CMake packages manual, 3.25](https://cmake.org/cmake/help/v3.25/manual/cmake-packages.7.html) — Config packages, exports, relocatable paths and dependencies.
- [CMakePackageConfigHelpers, 3.25](https://cmake.org/cmake/help/v3.25/module/CMakePackageConfigHelpers.html) — relocatable Config and version helper.
- [CMake find_package(), 3.25](https://cmake.org/cmake/help/v3.25/command/find_package.html) — search inputs and CONFIG behavior.
- [CMake target_link_libraries(), 3.25](https://cmake.org/cmake/help/v3.25/command/target_link_libraries.html) — usage requirements and link visibility.
- [CMake file(), 3.25](https://cmake.org/cmake/help/v3.25/command/file.html) — built-in file hash.
- [CTest SKIP_RETURN_CODE, 3.25](https://cmake.org/cmake/help/v3.25/prop_test/SKIP_RETURN_CODE.html) — skip is Not Run.
- [CTest DISABLED, 3.25](https://cmake.org/cmake/help/v3.25/prop_test/DISABLED.html) — disabled tests are skipped/not counted.
- [CTest manual, 3.25](https://cmake.org/cmake/help/v3.25/manual/ctest.1.html) — JSON inventory and JUnit output.
- [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) and [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174) — normative keywords.
- [OWASP ASVS](https://asvs.owasp.org/) — scope used to assess native-phase applicability.

## Metadata

**Confidence breakdown:**
- Standard stack: MEDIUM — project language/minimum, local tools and dependency pin are directly observed; installed package behavior comes from the pinned upstream declaration but has not been built here.
- Architecture: MEDIUM — scope is locked; the upstream package spelling is source-verified, while staged install/link behavior and isolation need execution evidence.
- Pitfalls: MEDIUM — CMake/CTest/RFC points use primary docs; cancellation normalization and macOS isolation are explicitly unmeasured runtime gates in plans 04-04 Task 1 and 04-01 Task 1 respectively.

**Research date:** 2026-11-01  
**Valid until:** 2026-12-01 for stable guidance; recheck installed behavior during implementation.

