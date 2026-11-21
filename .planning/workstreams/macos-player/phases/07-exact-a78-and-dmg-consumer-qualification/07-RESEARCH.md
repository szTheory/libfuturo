# Phase 7: Exact A78 and DMG Consumer Qualification — Research

**Researched:** 2026-11-21  
**Domain:** Exact-source CMake package builds and relocated Linux public consumers  
**Confidence:** HIGH for accepted profiles and existing consumer contracts; MEDIUM for the Linux isolation implementation because no Linux runner was available in this research environment.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Exact source and profile identity
- Use Muhtari v0.10.0 commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, `muhtari-ntsc-v1`, and `muhtari-ntsc-joystick-default`.
- Use GabbaBoy v0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, `gabbaboy-dmg-v1`, and `gabbaboy-dmg-default`.
- Record tested LibFuturo source, public package, core source, generated fixture, consumer binary, toolchain, and result identities together.

#### Consumer and relocation boundary
- Follow existing CMake/public-package and installed-consumer patterns, adapting them only where Linux target evidence requires it.
- Prove both a fresh source consumer and an installed consumer after prefix relocation; deny the relocated consumer access to checkout/build/original staging paths using the established per-process isolation approach.
- Keep generated diagnostic fixtures, oracle code, and reports out of installed/player assets.

#### Behavior and negative controls
- Compare bounded guest progress, profile-specific input, video, audio, and supported capabilities against independent generated-content oracles for both profiles.
- Check DMG battery-save capability only for its exact supported battery cartridge; do not imply an A78 persistent-save route.
- Reject wrong profile/configuration, malformed/unsupported content, contradictory metadata, and any attempt to rely on fixture labels or filenames as profile identity.

#### Evidence boundary
- Keep this source/relocated-consumer report local and separate from future native Ubuntu desktop and hosted reports.
- Bind the report to the exact package, fixtures, binaries, toolchain, and source tuple. Do not infer picker, window, event, physical audio, or hosted behavior.

### the agent's Discretion
- Reuse the smallest existing probe, fixture, oracle, CMake, and relocation helpers that establish these criteria.
- Keep the positive and negative checks focused; do not rerun unrelated macOS, browser, or Playstead routes.

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| QUAL-02 | A maintainer can freshly qualify the pinned Muhtari v0.10.0/API 7 A78 profile and GabbaBoy v0.3.0 DMG profile through source and relocated installed public consumers, with generated fixtures, independent behavior oracles, and recorded source/package/fixture/consumer identities. | The existing exact-source CMake probes, generated A78/DMG consumers, independent oracles, package metadata checks, and macOS relocation flow provide reusable pieces. The report must add/verify Linux denial isolation and complete A78 fixture plus both consumer-binary identities. |
| VERIFY-06 | The consumer gate detects incorrect profile/configuration, malformed or unsupported content, stale/original-prefix access, and contradictory results without relying on filenames or fixture labels. | Existing source and installed CTest controls cover profile refusals, content boundaries, metadata mismatch, oracle perturbations, and original-prefix denial patterns; ensure the Linux route executes those controls and validates identity from bytes/metadata. |
</phase_requirements>

### Deferred Ideas (OUT OF SCOPE)
- Native Ubuntu window, picker, event-loop, and audio backend feasibility belongs to Phase 8. The integrated Linux player belongs to Phase 9. DMG save lifecycle, user guidance, final desktop acceptance, and exact-source hosted binding belong to Phase 10. No native Chrome rerun or Keychain action is part of this phase.
</user_constraints>

## Summary

The accepted phase is an SDK boundary qualification on Ubuntu 24.04 x86_64. It must start from a fresh LibFuturo build with the exact pinned Muhtari API 7 A78 and GabbaBoy DMG sources, run source-tree public consumers, install the package, move that install prefix, and run downstream consumers while the process is denied access to the checkout, build tree, and original staging prefix. The macOS scripts demonstrate the structure and many checks, but their `sandbox-exec` isolation is not a Linux implementation. The Linux route must fail closed if it cannot demonstrate those denied paths before configuring, building, or testing the relocated consumer. [VERIFIED: `cmake/MuhtariProbe.cmake:3-35,46-69,71-113`; `cmake/GabbaBoyProbe.cmake:3-21,33-45,47-89`; `tests/installed-consumer/relocate-gabbaboy.sh:217-285,566-624`]

Use exact public package metadata and measured bytes/results as identity. The current A78 consumer output includes a fixture label but the route does not record the generated A78 fixture bytes/hash as part of the qualification manifest; the DMG route already records DMG fixture hashes. Record both generated fixture identities, both consumer binary hashes, package archive(s), package metadata/configuration, core revisions, LibFuturo commit plus worktree fingerprint, toolchain/platform, and CTest results as one local report. Recheck source identity around the evidence run so edits during a run cannot be misattributed. [VERIFIED: `tests/installed-consumer/muhtari_session.c:927-1039`; `tests/installed-consumer/relocate-gabbaboy.sh:637-646,720-730,1026-1055`; `scripts/source-worktree-fingerprint.sh:40-66,68-117,122-144`]

Keep persistence claims profile-appropriate: the selected default A78 config has no media-copy route, so this is not an A78 battery-save claim. For DMG, prove only the media capability of the exact supported battery-backed cartridge fixture. The later save restore/export lifecycle is a separate phase. No new package is needed for the accepted scope; choose and probe the Linux process-level isolation mechanism on the actual target runner before planning its implementation details. [VERIFIED: `docs/muhtari-profile.md:39-42,153-178`; `docs/gabbaboy-profile.md:209-245`; `.planning/workstreams/macos-player/ROADMAP.md:68-82`]

**Primary recommendation:** Reuse the existing exact-source probes, public consumer programs, generated fixtures, and independent oracles; add only the smallest Linux relocation/isolation/reporting adaptation needed to run the focused A78 and DMG source and installed-consumer tests. Keep the gate fail-closed and leave UI/audio/device claims for later phases.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Exact source acquisition, version/revision validation, and package export | Build / package | — | CMake probes own FetchContent pins and reject overridden, dirty, or mismatched upstream trees. [VERIFIED: `cmake/MuhtariProbe.cmake:20-35,46-113`; `cmake/GabbaBoyProbe.cmake:7-21,33-89`] |
| Public consumer behavior and generated oracles | Consumer / SDK boundary | Core test input | Consumers link the exported public target; generated fixtures and literal expected behavior test the API/profile contract. [VERIFIED: `tests/installed-consumer/CMakeLists.txt:403-435,471-506,823-864`] |
| Relocation and denied-path proof | Test harness / OS process isolation | Package consumer | The harness moves the installed prefix and runs the downstream configure/build/tests with source/build/staging paths denied. Linux isolation remains to be selected and proven on Ubuntu. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:243-285,566-624`; `tests/installed-consumer/relocate-bounded-stage.sh:157-189`] |
| Evidence identity and report | Qualification harness | Build outputs | Bind source, package, cores, fixtures, consumer executables, toolchain, and results; hashes are evidence identifiers rather than signatures. [VERIFIED: `scripts/source-worktree-fingerprint.sh:40-66,122-144`; `tests/installed-consumer/relocate-gabbaboy.sh:637-646,720-730`] |

## Standard Stack

### Core

| Tool / component | Version or pin | Purpose | Why standard here |
|------------------|----------------|---------|-------------------|
| CMake + CTest | Project requires CMake 3.25; uses C17 and CTest | Fresh core build, install/export, downstream package consumer, and focused checks. [VERIFIED: `CMakeLists.txt:1-6`] | Existing project build and public package contract; no parallel build system is needed. |
| Muhtari | `0.10.0`, commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`; API 7 | A78 core and selected profile. The probe contains `set(_muhtari_repository "https://github.com/szTheory/muhtari.git")`, `set(_muhtari_commit "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")`, and `set(_muhtari_expected_version "0.10.0")`. [VERIFIED: `cmake/MuhtariProbe.cmake:3-6`] | Accepted exact profile dependency; the CMake probe verifies it is public, pinned, clean, and in the build tree. [VERIFIED: `cmake/MuhtariProbe.cmake:20-35,46-113`] |
| GabbaBoy | `0.3.0`, commit `a3f3390451f9a893aa47475f15a722ada86daaa6` | DMG core and selected profile. The probe contains `set(_gabbaboy_repository "https://github.com/szTheory/gabbaboy.git")`, `set(_gabbaboy_commit "a3f3390451f9a893aa47475f15a722ada86daaa6")`, and `set(_gabbaboy_expected_version "0.3.0")`. [VERIFIED: `cmake/GabbaBoyProbe.cmake:3-5`] | Accepted exact profile dependency; the probe checks source override, build-tree placement, version, origin, revision, and clean source. [VERIFIED: `cmake/GabbaBoyProbe.cmake:7-21,33-89`] |
| C compiler / Git | Target toolchain is Ubuntu 24.04 x86_64; compiler exact version must be recorded per run | Build exact cores and consumer binaries; identify source revisions and worktree cleanliness. [VERIFIED: `.planning/workstreams/macos-player/REQUIREMENTS.md:1-8`; `cmake/MuhtariProbe.cmake:71-113`; `cmake/GabbaBoyProbe.cmake:47-89`] | These are already required by the build and source-pin checks. Record actual versions, not a remembered default. |

### Supporting

| Tool / component | Purpose | When to use |
|------------------|---------|-------------|
| Existing C fixture generators and literal oracles | Produce controlled A78 and DMG bytes and compare expected input/video/audio/media behavior. [VERIFIED: `tests/installed-consumer/muhtari_fixture.h:8-11,46-81`; `tests/installed-consumer/muhtari_oracle.h:8-28,219-270`; `tests/installed-consumer/gabbaboy_fixture.h:8-37,68-92`; `tests/installed-consumer/gabbaboy_oracle.h:7-16,25-56,109-137`] | Keep them in diagnostics/tests and record generated bytes, not just fixture names. |
| Existing package metadata validators | Confirm installed metadata resolves to the package's colocated archive and expected core/profile inputs. [VERIFIED: `cmake/libfuturoConfig.cmake.in:3-99,134-205`; `tests/installed-consumer/CMakeLists.txt:149-169,270-307`] | Run for both relocated downstream consumers and include resolved metadata in the evidence. |
| Linux per-process isolation | Deny reads from the checkout, build root, and original staging prefix while the moved consumer configures, builds, and runs. | Select only after probing the actual Ubuntu runner. Existing macOS `sandbox-exec` cannot be treated as Linux support. The exact Linux mechanism and runner availability were not proven here. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:243-285`; `tests/installed-consumer/relocate-bounded-stage.sh:157-189`] |

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| Existing exact pins and public package | Local source overrides or source-tree linking | These weaken the question being proved and are explicitly rejected by the probes; do not use them for acceptance. [VERIFIED: `cmake/MuhtariProbe.cmake:20-35`; `cmake/GabbaBoyProbe.cmake:7-21`] |
| Linux per-process denial | `chmod` on checkout/build or a test that merely inspects paths | Permission mutation impacts live shared state; path inspection does not prove the consumer cannot read those paths. Use process isolation and access probes. [VERIFIED: `.planning/WORKFLOW.md:65-85`; `tests/installed-consumer/relocate-gabbaboy.sh:243-285`] |
| Existing focused A78 API 7 route | API 8 diagnostic consumer | API 8 is a distinct diagnostic contract and must not stand in for the selected API 7 default route. [VERIFIED: `docs/muhtari-profile.md:103-117,153-178`; `.planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-CONTEXT.md`] |

**Installation:** No new external package installation is recommended. Build the already pinned project/core sources through the repository CMake flow. The Linux isolation tool is an unresolved target-environment prerequisite, not a verified package recommendation.

## Package Legitimacy Audit

Not applicable: this phase can use the existing CMake/CTest stack and exact pinned source inputs; no new third-party package is needed. Do not add an isolation dependency until the Ubuntu runner's available mechanisms and maintenance/security costs have been checked. [VERIFIED: `.planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-CONTEXT.md`; `.planning/WORKFLOW.md:65-85`]

## Architecture Patterns

### System flow

```text
fresh LibFuturo configure/build
        |
        +--> fetch/check exact Muhtari + GabbaBoy sources
        |          |
        |          +--> build source-tree public consumers
        |                    +--> generated bytes -> core/API -> independent oracles
        |
        +--> install public package -> stage -> move prefix
                                      |
                                      +--> start isolated downstream consumer
                                             | deny checkout/build/original stage
                                             +--> configure against moved package
                                             +--> build and run focused tests
                                                      |
                                                      +--> identities + outcomes -> local report
```

**ASCII summary:** exact source probes feed the build; source consumers verify the API; the installed package is moved; a path-denied process consumes only that moved package; a local report binds all tested bytes and results. This route says nothing about a desktop window, picker, audio device, or hosted run. [VERIFIED: phase boundary in `07-CONTEXT.md:7-11`; existing routes in `tests/installed-consumer/relocate-gabbaboy.sh:566-730`]

### Recommended Project Structure

Keep changes beside the existing probe, generated-fixture/oracle, installed-consumer, and relocation helpers rather than creating a parallel test framework. The current sources are `cmake/MuhtariProbe.cmake`, `cmake/GabbaBoyProbe.cmake`, `tests/installed-consumer/`, and the existing `relocate-*.sh` scripts. [VERIFIED: `07-CONTEXT.md:24-37`; source paths and targets at `CMakeLists.txt:838-903,1215-1257,1576-1615`]

### Pattern 1: Exact source before behavior

**What:** Configure from public pinned sources; reject `FETCHCONTENT_SOURCE_DIR_*` overrides, wrong remotes/revisions/versions, source trees outside the build, and dirty or untracked upstream source before accepting behavior results. [VERIFIED: `cmake/MuhtariProbe.cmake:20-35,46-113`; `cmake/GabbaBoyProbe.cmake:7-21,33-89`]

**When to use:** Both fresh source consumers and installed package acceptance. A passing emulator test against an unpinned checkout is not evidence for the selected source tuple.

**Pattern 2: Fixture bytes plus independent oracle**

**What:** Generate small original diagnostic programs, then compare input response, bounded guest progress, video pixels, audio samples, and the DMG battery capability against separate expected data. The A78 generator makes a linear 16 KiB ROM plus 128-byte header; its oracle contains expected sample counts, PCM hashes, and input-controlled pixels. The DMG generator and oracle independently cover image/audio output and supported battery span. [VERIFIED: `tests/installed-consumer/muhtari_fixture.h:8-11,46-81`; `tests/installed-consumer/muhtari_oracle.h:219-270`; `tests/installed-consumer/gabbaboy_fixture.h:8-37,68-92`; `tests/installed-consumer/gabbaboy_oracle.h:109-137`]

**When to use:** Both source and relocated package consumers. Report generated byte/hash identity; labels such as `owned-a78-linear-16k` are descriptive only and cannot establish profile or fixture identity. [VERIFIED: `tests/installed-consumer/muhtari_session.c:927-1039`; phase decision at `07-CONTEXT.md:29-32`]

**Pattern 3: Move, deny, probe, then consume**

**What:** Move the install prefix, deny access to checkout/build/original staging roots for the downstream process, positively verify each denial, and only then configure/build/run against the moved prefix. Existing macOS scripts demonstrate this order using `sandbox-exec`; that mechanism does not transfer to Linux. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:243-285,566-624`; `tests/installed-consumer/relocate-bounded-stage.sh:157-189`]

**Plan action:** Add a focused Linux process isolation path or use an already provisioned target-runner mechanism, but make the preflight test the exact deny behavior. If denied-path probes cannot pass, stop the acceptance run as unsupported; never fall back to a non-isolated result or chmod the shared source/build tree. The Linux mechanism remains unverified in this environment. [ASSUMED]

### Anti-Patterns to Avoid

- **Treating a label as identity:** Labels are editable metadata; hash the exact generated bytes and bind those bytes to the binary/report. [VERIFIED: phase decision at `07-CONTEXT.md:29-32`; current marker at `tests/installed-consumer/muhtari_session.c:927-1039`]
- **Letting installed tests see their origin:** A downstream test may accidentally find the checkout, build products, or old prefix and pass. Prove those reads fail under the same isolation wrapper that runs the test. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:243-285,566-624`]
- **Mixing profile contracts:** The A78 default route has no media copy; do not report battery saves for it. DMG capability is only for the precise supported cartridge metadata and span; do not generalize to arbitrary cartridge layouts. [VERIFIED: `docs/muhtari-profile.md:39-42,153-178`; `docs/gabbaboy-profile.md:209-245`]
- **Running the broad unrelated suite as the first check:** The current GabbaBoy relocation helper defaults to many CTests, including routes beyond this phase. Run the focused phase subset first and reserve broader suite work only when it adds relevant evidence. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:749-756`]
- **Calling API 8 a fallback acceptance:** It does not prove the accepted API 7 contract. Preserve API 7 route or leave the gap explicit. [VERIFIED: `docs/muhtari-profile.md:103-117,153-178`]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Pin/source identity | A second ad hoc revision check | Existing `MuhtariProbe.cmake` and `GabbaBoyProbe.cmake` | The probes already reject source overrides, verify public origin/revision/version, and require a clean in-build source tree. [VERIFIED: `cmake/MuhtariProbe.cmake:20-113`; `cmake/GabbaBoyProbe.cmake:7-89`] |
| Behavioral expected output | Self-derived expected output from the same consumer result | Existing separate fixture generators and literal oracles; extend narrowly if an exact criterion is missing | Shared derivation can make a broken output compare equal to its own expectation. [VERIFIED: `tests/installed-consumer/muhtari_oracle.h:219-270`; `tests/installed-consumer/gabbaboy_oracle.h:109-137`] |
| Worktree evidence hash | New file-walker/hash format | `scripts/source-worktree-fingerprint.sh` and existing source/package digest paths | Existing fingerprint has defined coverage for cached and untracked build inputs. [VERIFIED: `scripts/source-worktree-fingerprint.sh:40-66,68-117,122-144`] |
| Linux isolation | `chmod` toggles or a custom privileged sandbox | A small wrapper around a runner-supported per-process deny mechanism, only after its real availability and denial semantics are confirmed | This avoids shared-tree mutation and unnecessary sandbox complexity. Exact mechanism availability is unknown and must be confirmed before implementation. [VERIFIED: `.planning/WORKFLOW.md:65-85`; Linux recommendation [ASSUMED]] |

**Key insight:** The gate's hard part is not another emulator test. It is proving that the exact bytes and profile are consumed from the moved public package while the original source/build paths are unavailable, and keeping every identity/result in one auditable local record.

## Project Constraints (from AGENTS.md)

- Use the accepted project and workstream scope as authority; preserve exact upstream pins and the public consumer boundary. [VERIFIED: `AGENTS.md:11-22,26-43`]
- Keep one canonical implementation per core and adapters thin; do not turn the native/in-process API into a sandbox claim. [VERIFIED: `AGENTS.md:26-43`]
- Do not modify sibling repositories or perform hardware/operational runs. Keep those repos read-only and their safety stops intact. [VERIFIED: `AGENTS.md:11-22,26-43`]
- Preserve the dirty worktree; do not clean/reset unrelated changes. Keep generated fixtures lawful and untracked/out of installed or player assets. [VERIFIED: `AGENTS.md:26-43`; phase decisions at `07-CONTEXT.md:17-23`]
- Run current checks after the final relevant change and report exact scope; do not claim unrun, unsupported, or failed checks complete. [VERIFIED: `AGENTS.md:26-43`]
- Prefer flat dependencies and small understandable helpers when they cost less to maintain and secure than a dependency; record source/toolchain/package/result identities. [VERIFIED: `AGENTS.md:26-43`; phase decisions at `07-CONTEXT.md:13-23`]
- Apply WORKFLOW defaults: cheap preflights before broad work, focused checks before scoped gates, per-process deny isolation, no permission changes to live checkout/build, and separate local versus hosted evidence. [VERIFIED: `.planning/WORKFLOW.md:65-85`]

## Common Pitfalls

### 1. macOS relocation helper mistaken for Linux support

**What goes wrong:** A script's platform guard or `sandbox-exec` call is adapted superficially and the Linux test runs without actual path denial. **Why:** Existing general route scripts and API 8 stage scripts contain Darwin isolation dependencies. **Avoid:** Probe the Linux runner mechanism first; prove access to each protected root is denied before invoking CMake/CTest. **Warning sign:** A script marks relocation successful while direct reads of the old prefix still work. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:134-136,243-285`; `tests/installed-consumer/relocate-bounded-stage.sh:157-189`; `tests/installed-consumer/relocate-muhtari-api8.sh:12-20,69-70`]

### 2. A78 fixture report is name-only

**What goes wrong:** Two different generated fixtures can share a label, so evidence can be attached to the wrong bytes. **Avoid:** Hash the exact generated A78 bytes used by both source and installed consumer, and include fixture generator/oracle plus binary hashes. Existing DMG reporting is a pattern to reuse, not proof that A78 identity is already present. [VERIFIED: `tests/installed-consumer/muhtari_session.c:927-1039`; `tests/installed-consumer/relocate-gabbaboy.sh:720-730`]

### 3. Package/fixture/results are individually correct but not the same run

**What goes wrong:** A manifest combines source from one build with an archive, fixture, or binary from another. **Avoid:** Record source commit and fingerprint, exact core revisions, package archive/config hashes, fixture byte hashes, source and relocated binary hashes, tool versions, result set, and before/after source fingerprint in the same report. **Warning sign:** Report contains a fixture filename/label or git commit without content hashes and no generated-at-run binding. [VERIFIED: `scripts/source-worktree-fingerprint.sh:40-66,122-144`; `tests/installed-consumer/relocate-gabbaboy.sh:637-646,720-730,1026-1055`]

### 4. Capability confused with save lifecycle

**What goes wrong:** DMG battery-backed capability is described as fully qualified persistence, or A78 is described as having battery saves. **Avoid:** Report the DMG supported-cartridge capability for its exact generated cartridge only, with A78 media capability explicitly absent for the selected default config. Restore/export and process restart behavior belongs to the later save phase. [VERIFIED: `docs/muhtari-profile.md:39-42,153-178`; `docs/gabbaboy-profile.md:209-245`; `.planning/workstreams/macos-player/ROADMAP.md:68-82`]

### 5. Full route cost incurred before cheap failures are known

**What goes wrong:** Fetch/build of pinned cores or an entire CTest suite runs before a syntax, identity, or isolation failure is detected. **Avoid:** Stage checks: script/CMake syntax and pin preflight; compile any changed consumer/helper; fresh exact-source configure/build; focused source CTest; install/move; denied-access probe; focused relocated CTest; report consistency check. Keep the existing broad relocation suite separate. [VERIFIED: `.planning/WORKFLOW.md:65-85`; `tests/installed-consumer/relocate-gabbaboy.sh:749-756`]

## Code Examples

Recommended flow (pseudocode; the Linux denial wrapper must be selected and verified on the target runner):

```sh
check_script_syntax
check_exact_public_source_pins
build_fresh_source_tree
run_focused_source_consumers
install_public_package
move_install_prefix
run_denial_probes_for_checkout_build_and_old_prefix
configure_downstream_consumer_against_moved_prefix
build_downstream_consumer
run_focused_relocated_consumers
verify_report_source_fixture_package_binary_and_result_identities
```

The exact test targets already present include `muhtari_session`, `muhtari_load_refusals`, `muhtari_frame_boundaries`, `muhtari_oracle_negative_control`, `gabbaboy_source_session`, `gabbaboy_source_battery_media`, and `gabbaboy_source_oracle_controls`; installed counterparts include `muhtari_installed_consumer`, `muhtari_installed_load_refusals`, `muhtari_installed_frame_boundaries`, `muhtari_installed_oracle_negative_control`, `gabbaboy_installed_session`, `gabbaboy_installed_battery_media`, and `gabbaboy_installed_oracle_controls`. These are current registrations, not a guarantee that the Linux route currently works. [VERIFIED: `CMakeLists.txt:838-903,1215-1257,1576-1615`; `tests/installed-consumer/CMakeLists.txt:403-435,471-506,823-864`]

## State of the Art

| Old approach | Current approach | Impact |
|--------------|------------------|--------|
| Accept package tests when the original checkout/build is still discoverable | Relocate the installed prefix and run downstream under an OS-enforced process-level deny policy | Proves package independence rather than accidental source-tree reuse. Existing macOS route demonstrates the contract; Linux still needs a proven mechanism. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:243-285,566-624`] |
| Record a descriptive fixture label | Bind generated fixture bytes/hashes to test binaries and results | Prevents filename/label substitution from creating false evidence. [VERIFIED: phase decisions at `07-CONTEXT.md:13-23,29-32`] |
| Treat capability support as end-to-end save acceptance | Separate selected-profile capability from later restore/export lifecycle | Keeps A78 and DMG claims accurate and within phase scope. [VERIFIED: `docs/muhtari-profile.md:39-42,153-178`; `.planning/workstreams/macos-player/ROADMAP.md:68-82`] |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | A small wrapper around an already available Ubuntu process-isolation mechanism will have lower total maintenance/security cost than introducing a dedicated sandbox dependency. | Standard Stack, Don't Hand-Roll | The route might need a pinned, provisioned isolation dependency or a different runner contract. Decide from target-runner probes before implementation; never silently skip denial. |
| A2 | A Linux x86_64 runner can execute CMake/CTest for the existing pinned cores with the project's declared public dependencies. | Environment Availability | Fresh source qualification may be blocked by missing compiler, network, or core build requirements. Probe the real runner before long builds. |

## Resolved Planning Decisions

1. **Linux process isolation remains an execution-time, fail-closed selection.** The local runner now has a pre-existing Ubuntu 24.04 `linux/amd64` image; an isolated no-network/no-mount invocation reported `ID=ubuntu`, `VERSION_ID=24.04`, and `uname -m=x86_64` while Docker reports `linux/aarch64`. This target process is therefore emulated and must be labeled as such; it proves neither build-tool availability nor path denial. Use a no-pull, no-network preflight before source work. A disposable Ubuntu container may install standard build tools from its signed Ubuntu apt repositories only after that preflight passes; record exact package versions and repository identity. Never install tools on the Mac host or change shared-path permissions. On the accepted route, prove the same consumer boundary positively reads the relocated package and negatively probes every checkout, build, and original staging path; if any proof is unavailable, stop before pinned-source fetch/configure/build/install. [VERIFIED: Phase 7 context; 2026-11-21 `docker image inspect`, no-network target probe, and `docker info`; `.planning/WORKFLOW.md:65-85`; existing macOS-only isolation at `tests/installed-consumer/relocate-gabbaboy.sh:243-285` and `tests/installed-consumer/relocate-bounded-stage.sh:157-189`]

2. **A standalone ELF dependency scan is not required for this phase's relocation claim.** The shipped `libfuturo` target is declared `STATIC` in root `CMakeLists.txt:616-621`; `cmake/libfuturoConfig.cmake.in:3-99` requires imported static-library targets and checks their resolved locations against colocated installed archives. The source and relocated configure/link records must capture the imported archive paths, and the source/relocated binaries must execute under the proven denial boundary. That establishes the selected package link and runtime relocation behavior needed here; it does not claim absence of system shared libraries or a complete ELF dependency audit. If the package target ceases to be static or a link/runtime record points into a denied origin, fail closed and revisit the evidence contract before claiming qualification. [VERIFIED: `CMakeLists.txt:616-621`; `cmake/libfuturoConfig.cmake.in:3-99`]

## Environment Availability

| Dependency | Required by | Available here | Version / observation | Fallback |
|------------|-------------|---------------|-----------------------|----------|
| Ubuntu 24.04 x86_64 | Accepted qualification target | Yes, emulated container only | Pre-existing local image `sha256:7da97f743f397971f35dd21cd2d19a7da070a150e0cfa3eda559e71891ec7533`; `ID=ubuntu`, `VERSION_ID=24.04`, `uname -m=x86_64`; Docker daemon `linux/aarch64`. | Keep the emulated route explicit; this does not establish native Ubuntu desktop availability. |
| CMake / CTest / Ninja / Git / C compiler | Fresh build and consumers | No in Ubuntu image; yes on macOS only | Ubuntu image lacks CMake, CTest, Ninja, C compiler, and Git. Mac versions are CMake/CTest 4.4.3, Ninja 1.13.2, Apple Clang 21, Git 2.41 and do not establish Ubuntu toolchain compatibility. | After the no-network isolation preflight passes, provision standard tools only inside a disposable Ubuntu container and record exact versions/repository. |
| `bwrap` / `unshare` / `readelf` | Potential Linux isolation/artifact inspection | No on this host | Not installed/available in the Darwin environment; Linux availability unknown. | Probe the real runner. Do not translate missing local Linux tools into a Linux capability claim. |
| Docker CLI / daemon | Possible container runner | CLI yes; daemon reports `linux/aarch64` | This does not establish Ubuntu 24.04 x86_64 execution or emulation. | Use only if the actual process reports Ubuntu 24.04 and x86_64 and target mode is measured; prove the same deny controls before source work. |
| Network access to pinned public Git sources | Fresh FetchContent population | Not tested for this phase | A fresh uncached build may need the declared public upstream sources. | Use already populated build cache only if source/revision/cleanliness checks still establish the exact pins; otherwise report the unavailable dependency. |

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest registered by CMake; C project uses C17. [VERIFIED: `CMakeLists.txt:1-6`] |
| Config file | Root CMake project and `tests/installed-consumer/CMakeLists.txt`. [VERIFIED: `CMakeLists.txt:1-6`; `tests/installed-consumer/CMakeLists.txt:403-435,823-864`] |
| Quick checks | Shell syntax and focused CMake/test registration oracles, then compile changed consumer/helper before fetching/building all pinned sources. Exact runnable route commands depend on the phase plan and Linux runner. [VERIFIED: `.planning/WORKFLOW.md:65-85`] |
| Focused test invocation | `ctest --test-dir <consumer-build> --output-on-failure -R '<phase-specific anchored regex>'`; populate regex from exact registered test names cited below. |
| Full suite | Repository canonical route is `./scripts/check.sh`, but it is macOS-specific and not appropriate as the Ubuntu phase gate. [VERIFIED: `scripts/check.sh:1-24`] |

### Requirement-to-test map

| Req ID | Behavior | Test type | Current registered coverage | Existing? |
|--------|----------|-----------|------------------------------|-----------|
| QUAL-02 | Exact source and profile metadata, generated A78/DMG behavior, source plus relocated installed package independence | Integration / installed-consumer | Source targets include `muhtari_session`, `gabbaboy_source_session`; installed targets include `muhtari_installed_consumer`, `gabbaboy_installed_session`. Relocation and report binding need Linux adaptation and A78 fixture/binary hashes. [VERIFIED: `CMakeLists.txt:838-858,1576-1615`; `tests/installed-consumer/CMakeLists.txt:403-435,823-864`; `relocate-gabbaboy.sh:637-646,720-730`] | Partial — behavior assets exist; Linux process denial and complete bound report are not demonstrated. |
| VERIFY-06 | Wrong profile/config, invalid/unsupported media, contradictory oracle/result controls, and denial of old prefixes without label identity | Integration / negative control | Existing refusal/boundary/oracle controls are registered for both profiles. The stale-path negative must execute on Linux under the actual isolation wrapper; include explicit mismatched package/profile metadata and fixture byte identity in the report. [VERIFIED: `CMakeLists.txt:890-903,1215-1257,1576-1615`; `tests/installed-consumer/CMakeLists.txt:471-506,823-864`] | Partial — negative tests exist; Linux denial and byte-identity reporting need proof. |

### Sampling Rate and Wave 0 Gaps

- Per change: run cheap syntax/configuration checks and the smallest affected consumer test before expensive full dependency builds. [VERIFIED: `.planning/WORKFLOW.md:65-85`]
- Per source route: fresh exact-pin build followed by focused A78 and DMG source consumers.
- Per relocated route: validate all denied-path probes first, then configure/build/run the focused installed consumers against the moved prefix.
- Phase gate: source and relocated reports must bind matching source/package/core/fixture/consumer/toolchain identities and have no unrun result represented as passing.
- Wave 0 gap: a no-network Docker probe now establishes that the existing emulated Ubuntu 24.04 x86_64 container and one-read-only-mount allowlist behave as expected, but no reusable qualification driver, source build, or actual relocated-package denial run exists yet. Implement and execute the fail-closed driver before fetching pinned sources; a failed proof keeps the phase unsupported rather than using an unisolated substitute. [VERIFIED: planning-time probe recorded below]

## Security Domain

### Applicable ASVS Categories

| ASVS category | Applies | Standard control |
|---------------|---------|------------------|
| V2 Authentication | No | No account/authentication route is in scope. [VERIFIED: `07-CONTEXT.md:7-11`] |
| V3 Session Management | No | No user session is in scope. [VERIFIED: `07-CONTEXT.md:7-11`] |
| V4 Access Control | Yes, for test isolation only | OS-enforced per-process denial of checkout/build/staging paths; probe each deny before consumer invocation. This is not a product sandbox claim. [VERIFIED: `AGENTS.md:26-43`; `tests/installed-consumer/relocate-gabbaboy.sh:243-285`] |
| V5 Input Validation | Yes | Existing profile/config checks, bounded content validation, malformed/unsupported refusal controls, and oracle contradiction tests. [VERIFIED: `CMakeLists.txt:890-903,1215-1257,1576-1615`; `tests/installed-consumer/CMakeLists.txt:471-506,823-864`] |
| V6 Cryptography | Limited | Use SHA-256 content fingerprints for evidence integrity/identity. Do not describe a hash as signature/authentication. [VERIFIED: `scripts/source-worktree-fingerprint.sh:122-144`; `tests/installed-consumer/relocate-gabbaboy.sh:720-730`] |

### Known threat patterns

| Pattern | STRIDE | Mitigation |
|---------|--------|------------|
| Source substitution or dirty upstream input | Tampering | Exact public origin, commit, version and clean-tree checks before build. [VERIFIED: `cmake/MuhtariProbe.cmake:71-113`; `cmake/GabbaBoyProbe.cmake:47-89`] |
| Consumer quietly loading from checkout/build/original prefix | Information disclosure / Tampering | Move prefix; use process-level OS denial and explicit access-denial probes. Fail closed if any protected path remains readable. [VERIFIED: `tests/installed-consumer/relocate-gabbaboy.sh:243-285,566-624`] |
| Fixture label reused for different content | Spoofing | Hash exact generated fixture bytes and bind them to source/installed binaries and results. [VERIFIED: `07-CONTEXT.md:29-32`; A78 marker at `tests/installed-consumer/muhtari_session.c:927-1039`] |
| Capability overstated as profile support or save lifecycle | Information disclosure | Match claims to exact profile configuration and supported DMG cartridge metadata; explicitly state no A78 battery route. [VERIFIED: `docs/muhtari-profile.md:39-42,153-178`; `docs/gabbaboy-profile.md:209-245`] |

## Sources

### Primary local sources (HIGH confidence)

- `.planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-CONTEXT.md` — locked decisions, phase boundary, deferred work.
- `.planning/workstreams/macos-player/REQUIREMENTS.md`, `STATE.md`, and `ROADMAP.md` — exact requirements, current phase position, target OS, and success criteria.
- `cmake/MuhtariProbe.cmake`, `cmake/GabbaBoyProbe.cmake`, and `cmake/libfuturoConfig.cmake.in` — exact pins, source validation, and installed package metadata rules.
- `docs/muhtari-profile.md` and `docs/gabbaboy-profile.md` — accepted profile behavior and save-capability boundaries.
- `tests/installed-consumer/` plus root `CMakeLists.txt` — generated fixture/oracle assets, source and installed test registrations, and current relocation patterns.
- `scripts/source-worktree-fingerprint.sh` and `tests/installed-consumer/relocate-gabbaboy.sh` — source/package/fixture/result evidence patterns.
- `AGENTS.md` and `.planning/WORKFLOW.md` — source boundaries, shared-worktree safety, cheap-check ordering, and evidence constraints.

No external source was needed: the contract is in the accepted phase context and repository source. Linux runner and sandbox availability remain unobserved.

## Metadata

**Confidence breakdown:**
- Exact source/profile and behavior contract: HIGH — phase context and source-of-truth probes/profile docs were inspected.
- Existing fixtures/oracles and CTest coverage: HIGH — implementation and registration files were inspected.
- Linux target route: HIGH for the bounded emulated Ubuntu 24.04 x86_64 container probe; Linux isolation driver and actual relocated-package route: MEDIUM/LOW until the phase driver proves them against built artifacts. Native Ubuntu desktop availability remains unestablished.

**Research date:** 2026-11-21  
**Valid until:** Recheck at plan/execution time; runner and tool availability are environment-sensitive.

## Planning-time environment recheck

On 2026-11-21, `docker info --format '{{.OSType}}/{{.Architecture}}'` returned `linux/aarch64`; the already-local `ubuntu:24.04` image inspected as `linux/amd64` with ID `sha256:7da97f743f397971f35dd21cd2d19a7da070a150e0cfa3eda559e71891ec7533`. A bounded `docker run --pull=never --platform=linux/amd64 --network=none` with no mounts and a read-only root filesystem reported `ubuntu 24.04 noble`, `uname -m=x86_64`, and LinuxKit kernel `6.12.76-linuxkit`; this is an emulated x86_64 target process. A second no-network container received exactly one read-only run-owned prefix mount, read its sentinel, and denied the run-owned checkout/build/stage sentinel paths; the driver must repeat this proof before source work and probe actual moved-package access before relocated configure/build/test. The image lacks CMake/CTest, Ninja, a C compiler, and Git. These checks do not establish successful pinned-source builds or a native Ubuntu desktop. After the passing isolation preflight, use only a disposable container and signed Ubuntu apt repositories to provision the standard build tools; do not install host tools or pull an image.
