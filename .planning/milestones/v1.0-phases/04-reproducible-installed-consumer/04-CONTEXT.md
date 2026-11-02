# Phase 4: Reproducible Installed Consumer - Context

**Gathered:** 2026-11-01  
**Status:** Ready for planning

<domain>
## Phase Boundary

Complete the normative baseline and prove that a separate native C consumer can reproduce the real Nesturbator input, audio/video, and save/restart journey from a staged and relocated installation of libfuturo and its declared core dependency. The consumer must use installed public files, report the exact tested profile and artifact identities, and fail clearly when conformance or required evidence is missing, skipped, cancelled, or wrong.

The selected evidence profile remains local macOS arm64. Hosted CI configuration may use the same canonical route, but the previously approved hosted dispatch allowance is spent; this phase discussion does not authorize another dispatch or retry. Other operating systems, hardware, browser play, a second real core, broader save compatibility, stable ABI/plugin support, and crash isolation remain outside this phase.

</domain>

<decisions>
## Implementation Decisions

### Normative baseline and conformance
- **D-01:** Create one human-readable normative baseline for shared lifecycle, ownership/lifetime, time/input, limits, errors, and owning-layer postconditions. Give obligations stable IDs and map them to public declarations, examples, profile rules, and conformance assertions so failures name the rule and actionable mismatch.
- **D-02:** Keep profile-specific values and behavior in the existing synthetic and Nesturbator profile documentation and link them from the baseline; do not duplicate those values as a second source of truth. Use RFC-style normative keywords only after defining them; uppercase `MUST`/`SHOULD` meanings follow RFC 2119 as clarified by RFC 8174.
- **D-03:** Calibrate conformance with a small set of deliberate implementation violations across materially different, high-consequence obligations. Each detected violation must identify its obligation and failure. Keep controls targeted; do not add a general mutation-testing or fault-injection framework.

### Installed package and dependency boundary
- **D-04:** Install/export a relocatable `libfuturo` CMake target and keep the exact pinned Nesturbator package as an explicit declared dependency. Stage both packages and their public notices in the same test prefix so the full static link closure is available to the consumer, while preserving separate package identity and upstream licensing.
- **D-05:** The downstream consumer must find and link the installed package targets and public headers only. It must not use `FetchContent`, the project build tree, private headers, or an original checkout path. Use CMake package helpers and install exports compatible with the project's declared CMake 3.25 minimum; do not introduce a packaging dependency or merge third-party code into a new combined archive.

### Relocation proof
- **D-06:** Stage a complete SDK/core installation, move it to a different prefix, and build a separate out-of-tree C consumer against that moved prefix. During the consumer configure, build, and run, make the original source/build/staging paths unavailable to the proof and constrain package lookup to the moved prefix plus declared system toolchain inputs.
- **D-07:** Run the actual real-core input/A/V and fresh-process save/restart journey from the installed consumer. This establishes sufficiency and relocation for the tested macOS arm64 profile; it does not establish a clean-machine sandbox, another OS, a browser, or general supply-chain authenticity.

### Artifact identity and verification results
- **D-08:** Emit a concise identity record for the installed public files and consumer executable using SHA-256 digests, together with the full libfuturo source identity and working-tree state, exact Nesturbator origin and commit, build settings, compiler/CMake/SDK/target profile, generated fixture identity, and the result references. The installed-file and consumer digests identify the exact bytes tested; they do not prove authenticity or bit-for-bit reproducibility.
- **D-09:** Keep the current CMake required-test manifest and CTest/JUnit route as the canonical execution/reporting path, with a thin project-owned validator and no new result-framework dependency. Record applicability separately from outcome: checks are required, advisory, or unsupported for a profile; outcomes include passed, failed, skipped, cancelled, or missing.
- **D-10:** Any required check that is failed, disabled, skipped, cancelled, absent, or lacks its expected evidence fails the route. Advisory and unsupported results remain visible and are never presented as passing required proof. Calibrate the aggregator against representative missing/disabled, skip, failure, and cancellation cases, as well as the obligation-linked conformance negatives.

### the agent's Discretion
- Choose install destinations, package/config filenames, and the exact external consumer source arrangement while preserving the public-target and relocated-prefix decisions above.
- Choose the small digest/report encoding and how to represent a dirty source tree, while keeping artifact digests authoritative for the exact installed bytes and avoiding local-path or personal-data leakage.
- Choose the representative conformance obligations and aggregator negative-control harnesses based on risk and the existing C/CTest patterns. Do not weaken required coverage or add a generic testing framework.
- Keep the exact experimental version policy conservative; this phase does not promise a stable binary ABI, package compatibility period, signed provenance, or release attestation.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope, requirements, and workflow
- `.planning/PROJECT.md` — selected native deployment, accepted boundaries, dependency preference, evidence limits, and current cross-project stops.
- `.planning/REQUIREMENTS.md` — Phase 4 requirements SPEC-01, CONF-03, CONS-01/02, and AUTO-01–03.
- `.planning/ROADMAP.md` — Phase 4 goal, success criteria, CI/consumer route, and profile/evidence limits.
- `.planning/STATE.md` — current blockers, including the spent hosted-run allowance and pending CORE-03 parser-input coverage.
- `.planning/WORKFLOW.md` — agent-owned verification, research and recommendation defaults, and evidence-led CI practices.
- `.planning/phases/01-executable-synthetic-session/01-CONTEXT.md` — public C boundary, independent oracles, dependency preference, and canonical verification decisions.
- `.planning/phases/03-game-progress-across-process-restart/03-CONTEXT.md` — save identity, fresh-process recovery, fixture provenance, and the Phase 4 boundary.

### Existing package and real-core integration
- `CMakeLists.txt` — static libfuturo target, private Nesturbator link, build identity, and required-test registration; no install/export rules exist yet.
- `cmake/NesturbatorProbe.cmake` — exact public Nesturbator pin, source-origin checks, and build-tree acquisition restrictions.
- `include/libfuturo/libfuturo.h` — current public C API, profile/build identity fields, and consumer-facing declarations.
- `docs/development.md` — selected local profile, dependency/toolchain inputs, current verification behavior, and evidence limits.
- `docs/research/upstream-2026-10-31/09-nesturbator-integration.md` — read-only review of the pinned core's public installed CMake/pkg-config package, static target, notice, and external consumer precedent.
- `docs/research/upstream-2026-10-31/11-owned-core-sequence.md` — approved real-core sequence, generated fixtures, and preserved upstream stops.
- `.planning/research/SUMMARY.md` — retained source-backed project research and alternatives.

### Normative rules and profile details
- `docs/bootstrap/architecture.md` — candidate ownership, time/input, errors, limits, and separation of persistence concepts.
- `docs/synthetic-profile.md` — synthetic profile semantics and existing public error/lifetime patterns.
- `docs/nesturbator-profile.md` — selected real profile and measured limits.
- `docs/nesturbator-seams.md` — exact core pin, source-reported behavior, and adapter boundaries.
- `docs/bootstrap/verification.md` — independent oracles, failure controls, artifact identity, and evidence rules.

### Existing consumer and verification implementation
- `scripts/check.sh` — canonical local check, required test list, profile/toolchain log, CTest/JUnit output, and required success markers.
- `cmake/ExpectNesturbatorSaveRestart.cmake` — distinct writer/restorer process journey, fixture digest, and controlled prior-save recovery.
- `tests/nesturbator_session.c` — public real-core consumer and generated fixture/session assertions.
- `tests/nesturbator_save_fixture.h` — generated save fixture and current digest implementation.
- `tests/nesturbator_save_oracle.h` — independent literal save/continuation expectations.

### Primary standards and tool documentation
- `https://cmake.org/cmake/help/v3.25/manual/cmake-packages.7.html` — CMake config packages, installed exports, and declared dependency guidance at the project minimum version.
- `https://cmake.org/cmake/help/v3.25/module/CMakePackageConfigHelpers.html` — relocatable installed package configuration helpers at the project minimum version.
- `https://cmake.org/cmake/help/v3.25/prop_test/SKIP_RETURN_CODE.html` — CTest's skipped/Not Run result behavior.
- `https://www.rfc-editor.org/rfc/rfc2119` — normative requirement keywords.
- `https://www.rfc-editor.org/rfc/rfc8174` — uppercase interpretation of RFC 2119 keywords.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `include/libfuturo/libfuturo.h` and the `libfuturo` CMake target provide the existing public SDK seam; the target currently has only a build-tree include interface.
- `cmake/NesturbatorProbe.cmake` pins and verifies Nesturbator at `2338608ab184f040620a30d17756f5e06a42d4e3`. The project-owned source review records that upstream supplies a public static CMake target, installed package, pkg-config metadata, and MIT notice.
- `scripts/check.sh`, the CMake required-test/target manifests, CTest, and JUnit already provide one required verification path with result checks and real-core markers.
- `tests/nesturbator_session.c`, `tests/nesturbator_save_fixture.h`, and `cmake/ExpectNesturbatorSaveRestart.cmake` already generate lawful test input and exercise the real input/A/V/save journey in distinct processes.
- `src/nesturbator_adapter.c` reports the exact core source revision as its real-profile build ID. The consumer identity record must also identify the libfuturo host build and the installed bytes.

### Established Patterns
- The project uses C17, CMake/CTest, static in-process integration, public C declarations, bounded consumers, literal oracles, and controlled negative checks; it has no third-party test framework.
- `scripts/check.sh` is the canonical local route and verifies required registrations, discoverability, passed output, exact markers, and generated result files. The current project tree has no libfuturo install/export rules.
- The only selected and executed target profile is local macOS arm64. The one approved hosted run is spent; other targets remain unqualified.
- Nesturbator is acquired from its public pinned source inside the build tree. No sibling checkout, upstream tests, stopped campaign, or other-project workflow is part of this work.

### Integration Points
- Add installation and relocatable export rules for the public SDK, while preserving the pinned Nesturbator package as an explicit dependency in the staged prefix.
- Extend the canonical local/CI route with an external consumer built from installed headers and targets after moving the complete package prefix.
- Extend verification output to bind installed artifact digests, the consumer binary, source/core identities, fixture, target/toolchain profile, and test outcomes.
- Add the normative baseline and stable obligation references across the public header, profile docs, examples, and conformance failures without duplicating profile-specific facts.

</code_context>

<specifics>
## Specific Ideas

- The maintainer requested role-relevant, primary-source research, an adversarial synthesis, and following coherent recommendations within approved scope. For dependencies, the preference is to copy a small understandable helper when that lowers lifetime cost, while still allowing a dependency with a concrete correctness, security, portability, or maintenance benefit.
- Keep hashes and profile data as evidence, not as claims of authenticity or support for unrun targets. A later public release can consider signed provenance or a broader software inventory when its builder and distribution process are actually selected.

</specifics>

<deferred>
## Deferred Ideas

- No new product capability was added during discussion. Browser/player work, another real-core comparison, plugin loading, crash isolation, and broader platform qualification remain deferred by the approved roadmap.
- The existing CORE-03 gap for unclassified parser input remains outside Phase 4 and needs a bounded follow-up or an explicit requirement revision before milestone close, as recorded in `.planning/STATE.md`.
- No hosted dispatch or retry is authorized by this context; the existing one-run allowance remains spent.

</deferred>

---

*Phase: 4-reproducible-installed-consumer*
*Context gathered: 2026-11-01*
