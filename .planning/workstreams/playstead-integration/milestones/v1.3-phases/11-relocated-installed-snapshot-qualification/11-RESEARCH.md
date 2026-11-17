<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Selected consumer route
- Preserve the selected `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` tuple: generated 32 KiB DMG MBC1 type `$03`, 8 KiB battery RAM, no RTC or rumble, pinned GabbaBoy source/build, local macOS arm64. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:17-21]
- The relocated consumer must independently prove the complete Phase 10 fresh-process R2/R3 journey, refusal controls, and literal continuation checks while it cannot read the checkout, build tree, or staging directory. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:17-21]
- Keep the public API/ABI and snapshot compatibility identity unchanged. Machine snapshots remain distinct from host-managed durable save revisions. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:17-21]
- Bind reports to the exact package, source, generated fixture, and installed consumer results. Missing, skipped, failed, or mismatched evidence cannot count as qualification. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:17-21]

### Claims and boundaries
- Support guidance names only the exact qualified GabbaBoy DMG MBC1 route and executed local target, including caller ownership and orderly fresh-process limits. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:23-27]
- Do not claim Playstead cutover, mGBA save/state interoperability, broad Game Boy compatibility, stable cross-build snapshot portability, or crash/power-loss durability. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:23-27]
- Keep Playstead's current mGBA runtime identity and process boundary; no Playstead repository changes are authorized by this milestone. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:23-27]
- Do not run hosted qualification, publish a release/tag, or perform hardware/other-platform runs; those are excluded from this milestone. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:23-27]

### Specific Ideas
- The installed producer and restorer must be distinct processes; evidence should show the orderly handoff, R3 preservation, R2 restore, explicit successful replacement, and literal continuation. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:35-39]
- A passing source-only result is not installed-consumer qualification. Use relocated package artifacts as the sole installed consumer dependency. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:35-39]

### the agent's Discretion
- Choose the smallest extension to the established relocation and report-validation scripts that proves the existing Phase 10 journey from installed artifacts without duplicating production behavior. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:29-32]
- Keep generated fixtures, independent literal expectations, deterministic cleanup, and bounded local checks; introduce no dependency unless the planner finds a concrete necessity within scope. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:29-32]

### Deferred Ideas (OUT OF SCOPE)

Playstead runtime cutover, mGBA state/save interchange, additional cartridge routes, portable snapshot migration, crash recovery, and broad platform qualification remain future work or out of scope. [VERIFIED: .planning/workstreams/playstead-integration/phases/11-relocated-installed-snapshot-qualification/11-CONTEXT.md:66-71]
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| CONS-02 | A relocated installed public consumer independently proves the same journey and refusal controls without access to the checkout, build tree, or staging directory; its evidence identifies the exact package, source, fixture and consumer results. | Extend the installed CMake consumer and relocation evidence path using the existing producer/restorer supervisor; add explicit three-path isolation evidence and identity-bound result checks. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:23-27; tests/installed-consumer/relocate-gabbaboy.sh:123-179,229-279,638-735] |
| DOC-01 | Public guidance documents snapshot ownership, exact compatibility identity, orderly fresh-process limits, and the separation between machine snapshots and durable game-save revisions; it does not claim a stable portable state format or crash/power-loss durability. | Reconcile `docs/contract.md` snapshot rules, `docs/gabbaboy-profile.md`'s currently source-only statement, and a route-specific support record; enforce obligations through `cmake/CheckContract.cmake`. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:29-32; docs/contract.md:182-256; docs/gabbaboy-profile.md:130-146; cmake/CheckContract.cmake:85-105,373-390] |
| ADOPT-01 | The support record identifies this as a LibFuturo SDK capability for one exact GabbaBoy route; it does not claim Playstead cutover, mGBA save/state interoperability, or broad Game Boy compatibility. | Use a narrowly scoped route record modeled on existing support records, with exact source/package/fixture/target evidence and explicit non-claims. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:29-32; docs/support/gabbaboy-dmg-mbc5-battery.md:1-6,46-59] |
</phase_requirements>

# Phase 11: Relocated Installed Snapshot Qualification - Research

**Researched:** 2026-11-17  
**Domain:** CMake SDK relocation, native consumer qualification, snapshot/save evidence, public support documentation  
**Confidence:** HIGH

## Summary

Phase 11 is a packaging-boundary and evidence phase. The producer/restorer journey and its independent mismatch controls already exist in the public C test consumer and CMake supervisor; the installed route currently stages and relocates the SDK, but its installed CTest inventory does not include those snapshot/save tests. Extend the installed consumer wiring and report validator around the existing implementation rather than adding behavior to the library or changing API, ABI, or snapshot identity. [VERIFIED: tests/installed-consumer/gabbaboy_session.c:8213-8221; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:219-225,283-326; tests/installed-consumer/CMakeLists.txt:403-451]

The installed result must stand on its own: compile and link a fresh downstream consumer against the moved package, execute its producer and restorer as different processes, run the four established wrong-oracle controls, and preserve the literal continuation assertion. Keep the fixture and independent expected values as generated consumer test inputs. Bind report fields and hashes to the actual installed archives/configs, source/core identity, fixture, executed consumer binary, and CTest results. The existing relocation report already has package, source fingerprint, fixture, test inventory, executable and evidence hashes to extend. [VERIFIED: cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:51-126,219-225,320-384; tests/installed-consumer/relocate-gabbaboy.sh:638-735]

Public documentation needs a route-specific installed qualification result. The profile guide currently says the fresh-process journey and relocated snapshot consumer are future work, while the contract describes snapshot identity and fresh-process exceptions for other cores but not the selected GabbaBoy route. Update that stale boundary and add a small MBC1 snapshot support record; do not broaden the existing MBC5 support record. [VERIFIED: docs/gabbaboy-profile.md:130-146; docs/contract.md:207-256,321-363; docs/support/gabbaboy-dmg-mbc5-battery.md:1-6]

**Primary recommendation:** Add installed CTests for the existing positive snapshot/save restart supervisor and its oracle controls; make the relocation report fail closed on missing/skipped/mismatched results and explicitly record denial of checkout, build, and original staging paths; then align the contract, profile guide, and exact-route support record. [VERIFIED: tests/installed-consumer/CMakeLists.txt:403-451; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:51-126; tests/installed-consumer/relocate-gabbaboy.sh:143-179,638-735; ASSUMED: proposed Phase 11 wiring]

### Compatibility identity to preserve

Phase 9 records the selected route's exact identity fields as: “LibFuturo API / DMG behavior revisions `1 / 4`”; “GabbaBoy native state format / behavior `1 / 1`”; “Snapshot adapter API / behavior `1 / 5`”; generated fixture “32,768 bytes” with SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`; and snapshot header “Magic `LFGBSNP\0`”, envelope “version, `1`”, header size “`512`”. These are quoted from the existing qualification record and are not proposed new values. Phase 10 binds the exact GabbaBoy source revision to `a3f3390451f9a893aa47475f15a722ada86daaa6`, version `0.3.0`, profile `gabbaboy-dmg-v1`, configuration `gabbaboy-dmg-default`, and local target `Darwin/arm64`. Preserve the established identity; the installed report should identify the exact current build/package rather than hard-coding a historical LibFuturo source fingerprint. [VERIFIED: .planning/workstreams/playstead-integration/phases/09-qualified-dmg-mbc1-snapshot-contract/09-QUALIFICATION.md:12-20,49-70; .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:7-11,27-32]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Machine snapshot capture/restore and compatibility checks | API / Backend (native SDK boundary) | — | The public `libfuturo` API validates and restores opaque machine state; the consumer owns the passed spans and calls. [VERIFIED: docs/contract.md:182-205,293-304] |
| Checkpoint files and durable save revisions | Host consumer / Storage | API / Backend | The host owns checkpoint paths, serialization, writes, readback and durable acknowledgment; snapshot restore may rewind guest RAM while the selected host save remains independent. [VERIFIED: docs/contract.md:223-227,241-255; .planning/workstreams/playstead-integration/REQUIREMENTS.md:18-21] |
| Relocated package resolution and installed evidence | Build / Packaging | Native consumer | The downstream CMake project resolves the package under the moved prefix, links its imported target, and emits results from the installed executable. [VERIFIED: tests/installed-consumer/CMakeLists.txt:149-155,403-421; tests/installed-consumer/relocate-gabbaboy.sh:229-279,394-423] |
| Filesystem boundary for the consumer test | Test harness / OS process policy | Build / Packaging | A per-process macOS deny profile should restrict checkout, build, and staging paths while preserving the moved package and scratch consumer artifacts. Current code denies checkout and build only. [VERIFIED: .planning/WORKFLOW.md:63; tests/installed-consumer/relocate-gabbaboy.sh:143-179; ASSUMED: staging-path extension]

## Standard Stack

### Core

| Library/tool | Version | Purpose | Why standard |
|--------------|---------|---------|--------------|
| C | C17 | Public consumer exercises the installed SDK and independent fixture/oracle. | Existing installed consumer is explicitly built as C17 with required standard and extensions disabled. [VERIFIED: tests/installed-consumer/CMakeLists.txt:1-7] |
| CMake / CTest | Consumer project requires CMake 3.25; observed local CMake and CTest are 4.4.3 | Install/export the package, configure an independent consumer, and inventory/run bounded tests. | The existing route already uses a downstream CMake project, `find_package`, imported targets, and CTest. [VERIFIED: tests/installed-consumer/CMakeLists.txt:1-7,149-155,403-451; environment probe 2026-11-17] |
| POSIX shell + macOS sandbox-exec | System tools; no new version requirement | Relocation orchestration, path isolation, process cleanup and evidence assembly. | Current relocation harness is a shell script and requires per-process `sandbox-exec`; project workflow forbids changing permissions on the live checkout/build tree. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:1-3,143-179; .planning/WORKFLOW.md:63] |
| Xcode-selected Clang / macOS SDK | Observed SDK 26.5 | Compile the consumer for the approved local Darwin/arm64 target. | Phase 10 recorded this target/toolchain, and the Phase 11 context fixes the same local macOS arm64 route. [VERIFIED: .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:7-11,27-32; environment probe 2026-11-17] |

### Supporting

| Tool | Version | Purpose | When to use |
|------|---------|---------|-------------|
| `shasum` | System; available at `/usr/bin/shasum` | Hash package artifacts, the generated fixture and result files. | Existing report uses SHA-256 artifact identities; keep digests as identity/corruption evidence, not authentication. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:680-707; docs/contract.md:285-291; environment probe 2026-11-17] |
| Python 3 | System; available at `/opt/homebrew/bin/python3` | Existing report inventory/result normalization helpers. | Retain the current evidence pipeline; no new Python library is indicated. [VERIFIED: environment probe 2026-11-17; ASSUMED: retain current helper usage]

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| Reusing the existing public consumer and supervisor | Reimplement the journey in a second consumer or add production behavior | Avoid: duplicate test logic risks divergent expectations and needlessly changes the product surface. [VERIFIED: tests/installed-consumer/gabbaboy_session.c:8213-8221; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:219-384; ASSUMED: planning recommendation] |
| Per-process filesystem denial | Changing checkout/build permissions or moving the whole repository | Avoid: project workflow forbids changing live shared-path permissions; the existing route already uses a child sandbox profile. [VERIFIED: .planning/WORKFLOW.md:63; tests/installed-consumer/relocate-gabbaboy.sh:143-179] |

**Installation:** No new external package is recommended. This phase qualifies the already pinned GabbaBoy source/library through the existing package and adds no package-manager dependency. [VERIFIED: 11-CONTEXT.md:29-32; .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:27-32]

**Package legitimacy audit:** Not triggered: the proposed phase adds no external package install. If planning introduces one, run the project package-legitimacy and correct-ecosystem registry checks before approving it. [VERIFIED: 11-CONTEXT.md:29-32]

## Architecture Patterns

### System Architecture Diagram

```mermaid
flowchart LR
  A[LibFuturo build artifacts] -->|install to staging prefix| B[Staged SDK]
  B -->|move prefix| C[Relocated SDK package]
  D[Copied consumer source, generated fixture, literal oracle] --> E[Independent downstream CMake configure]
  C --> E
  E -->|find package under relocated prefix| F[Installed public consumer executable]
  F --> G[Producer process: snapshot at R2, select R3, orderly exit]
  G --> H[Host-owned checkpoint and save files in scratch]
  H --> I[Fresh restorer process: import R3, restore R2, literal continuation]
  F --> J[Wrong-oracle controls: mismatch exits, no positive marker]
  K[Per-process deny profile: checkout, build, staging] -. denies .-> E
  K -. denies .-> F
  I --> L[Identity-bound CTest/JUnit and installed-route report]
  J --> L
```

The existing route performs install, move, consumer-source staging and downstream package configuration; CTest then runs inside the isolated stage wrapper and the outer script assembles hashed evidence. Extend this flow with the snapshot supervisor and the explicit staging-path denial probe. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:123-179,229-279,394-448,638-735; ASSUMED: staging-path extension]

ASCII alternative:

```text
build -> stage SDK -> move SDK -> downstream configure/link -> installed consumer
                                                     |              |
                    deny checkout/build/stage ------+              +--> producer (R2 + R3)
                                                                    +--> fresh restorer (R3 -> R2 -> literal)
                                                                    +--> wrong-oracle controls
                                                                            |
                                                                   identity-bound report
```

### Recommended Project Structure

```text
tests/installed-consumer/
├── CMakeLists.txt                 # add snapshot journey and oracle-control tests
├── gabbaboy_session.c             # reuse its existing producer/restorer modes
├── gabbaboy_fixture.h             # generated DMG fixture source
├── gabbaboy_oracle.h              # independent literal expectations
└── relocate-gabbaboy.sh           # stage, move, deny paths, collect report
cmake/
└── ExpectGabbaBoySnapshotSaveRestart.cmake  # reuse supervisor in installed CTests
docs/
├── contract.md                    # host ownership and exact snapshot boundary
├── gabbaboy-profile.md            # current profile overview
└── support/
    └── [new exact-route support record]     # one route/target and explicit exclusions
```

The new support-record filename is intentionally left as a plan choice; a candidate such as `docs/support/gabbaboy-dmg-mbc1-snapshot.md` is a recommendation, not an existing path. [ASSUMED]

### Pattern 1: Reuse the public snapshot/save journey behind installed CTest

**What:** Register the existing CMake supervisor as a downstream CTest against the installed consumer executable. Keep the C-level producer/restorer and independent oracles shared with the source route. The code already accepts `--snapshot-save-producer`, `--snapshot-save-restorer`, and `--snapshot-save-oracle-negative`; the supervisor already checks distinct PIDs, the fixture digest, the success marker, and ordinary mismatch exit with no positive marker. [VERIFIED: tests/installed-consumer/gabbaboy_session.c:8213-8221; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:51-126,219-225,283-326,320-384]

**When to use:** For the new relocated installed route, so its tested binary is compiled and linked against the moved package rather than a build-tree target. The installed consumer's current CMake uses `find_package(libfuturo CONFIG REQUIRED PATHS "${_expected_prefix}/lib/cmake/libfuturo" NO_DEFAULT_PATH)` and links `libfuturo::libfuturo`. [VERIFIED: tests/installed-consumer/CMakeLists.txt:149-155,403-421]

**Example (existing package-resolution pattern):**

```cmake
find_package(libfuturo CONFIG REQUIRED
  PATHS "${_expected_prefix}/lib/cmake/libfuturo"
  NO_DEFAULT_PATH
)
target_link_libraries(gabbaboy_installed_consumer PRIVATE
  libfuturo::libfuturo)
```

This illustrates existing literals only; the exact source target wiring is in `tests/installed-consumer/CMakeLists.txt`. [VERIFIED: tests/installed-consumer/CMakeLists.txt:149-155,403-421]

### Pattern 2: Treat relocation report validation as part of the gate

**What:** Require the installed CTest inventory, all expected positive/refusal results, exact package/source/fixture identities, executable hash, and report hashes before printing the success marker. Current code already cross-checks the installed test count across root CTest registration, the relocation report, and `scripts/check.sh`; keep those sources synchronized when adding tests. [VERIFIED: cmake/CheckContract.cmake:255-278; CMakeLists.txt:1170-1180; scripts/check.sh:867; tests/installed-consumer/relocate-gabbaboy.sh:638-735]

**When to use:** Any time tests are added to the relocated consumer; a successful source-only marker or an installed suite with no snapshot journey cannot satisfy CONS-02. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:23-27; .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:14-19]

### Anti-Patterns to Avoid

- **Treating the existing 27-test installed suite as snapshot acceptance:** it currently contains no installed snapshot/save restart or snapshot oracle-control CTest. [VERIFIED: tests/installed-consumer/CMakeLists.txt:403-451; CMakeLists.txt:1170-1180]
- **Running the source route and calling it relocated proof:** Phase 10 explicitly limits its result to the source consumer; its command does not establish installed package isolation. [VERIFIED: .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:14-19,39-53]
- **Using the build tree as a downstream package source:** the installed consumer must resolve the moved prefix with default registries disabled and use only its installed imported target. [VERIFIED: tests/installed-consumer/CMakeLists.txt:149-155; tests/installed-consumer/relocate-gabbaboy.sh:394-412]
- **Assuming the existing sandbox already denies the staging directory:** the active profile currently lists checkout and build only; its probe and report record only those two paths. Add the original staging prefix to the active profile and evidence. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:123-179,229-259]
- **Using chmod on shared source/build paths:** this can leave the shared worktree inaccessible. Keep path denial per-process and scratch-owned. [VERIFIED: .planning/WORKFLOW.md:63]
- **Calling a checksum authentication or crash-safety evidence:** project contract explicitly says digests detect identity/corruption, not authenticity, and Phase 10 excludes abrupt termination, `fsync`, power-loss, and uncertain post-rename recovery. [VERIFIED: docs/contract.md:252-256,285-291; .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:99-115]

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---------|------------|-------------|-----|
| Fresh-process behavior and wrong-oracle controls | A second snapshot/save implementation or cloned expected-byte logic | Existing `gabbaboy_session.c` modes plus `ExpectGabbaBoySnapshotSaveRestart.cmake` | Keeps source and installed tests on the same public behavior and independent oracle. [VERIFIED: tests/installed-consumer/gabbaboy_session.c:8213-8221; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:51-126,219-384] |
| Installed package resolution | Absolute build-tree include/archive paths | CMake config package lookup under the moved prefix and imported `libfuturo::libfuturo` target | CMake's install-export mechanism is intended to let downstreams import installed targets with paths relative to the install tree. [VERIFIED: tests/installed-consumer/CMakeLists.txt:149-155; CITED: https://cmake.org/cmake/help/latest/guide/importing-exporting/index.html] |
| Test inventory drift | Manually updating one test count and trusting it | Existing three-way CTest/check/report count assertion in `CheckContract.cmake` | The traceability check fails if CTest, report, and canonical script inventory counts diverge. [VERIFIED: cmake/CheckContract.cmake:255-278] |

**Key insight:** Phase 11's new proof is about which artifact the installed consumer actually loaded and what paths it could access. The core journey, refusal mechanism, and oracle already exist; duplicated logic adds maintenance risk without strengthening the package boundary. [VERIFIED: tests/installed-consumer/gabbaboy_session.c:8213-8221; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:219-384; ASSUMED: engineering rationale]

## Common Pitfalls

### Pitfall 1: Installed test passes without exercising snapshots

**What goes wrong:** The standard installed route passes its current 27 tests, but never runs the R2/R3 snapshot handoff or the four oracle controls.  
**Why it happens:** Current installed CMake registers save-only tests and other profile coverage but not the snapshot/save supervisor.  
**How to avoid:** Add explicit installed CTests for the positive supervisor and its oracle-control mode; fail if either is missing or skipped, and require their output in the route report.  
**Warning signs:** Inventory still reports 27 tests, and the installed log contains no `gabbaboy_source_snapshot_save_restart` marker. [VERIFIED: tests/installed-consumer/CMakeLists.txt:403-451; tests/installed-consumer/relocate-gabbaboy.sh:670-678,734-735]

### Pitfall 2: Staging path is absent but not shown as denied

**What goes wrong:** A consumer cannot read the original staging prefix because it was moved away, but the evidence proves only checkout/build sandbox denial.  
**Why it happens:** The active sandbox profile and its check/report currently list two paths, while the route moves `stage-prefix` to `moved prefix`.  
**How to avoid:** Include the original staging prefix in the active deny profile and record it as a third unavailable path. To distinguish policy denial from a nonexistent path, a scratch-only sentinel at the original prefix can be probed inside the sandbox; do not create that sentinel in the moved package. This sentinel approach is a recommendation.  
**Warning signs:** Report still says `checked_paths=checkout,build`, or a probe only checks that the old prefix does not exist. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:123-179,229-259; ASSUMED: sentinel probe]

### Pitfall 3: Relocation accidentally uses checkout or build artifacts

**What goes wrong:** CMake finds a build-tree or ambient package, or an executable dynamically depends on files in the checkout, so package relocation is not independently qualified.  
**Why it happens:** Package registries and ambient package configs can influence search; an exported config may accidentally retain absolute build paths.  
**How to avoid:** Keep `NO_DEFAULT_PATH`, disable package registries, poison ambient package configs, assert imported artifacts are under the expected moved prefix, and execute the installed binary under the deny profile. CMake's official guide recommends install exports/relative paths for relocatable imported targets. [VERIFIED: tests/installed-consumer/CMakeLists.txt:136-155,273-307; tests/installed-consumer/relocate-gabbaboy.sh:233-238,394-412; CITED: https://cmake.org/cmake/help/latest/guide/importing-exporting/index.html]
**Warning signs:** Package-resolution report names the build prefix or ambient prefix; executable hash changes during execution; a denied-path probe succeeds. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:159-179,708-721]

### Pitfall 4: Snapshot and durable save are described as one persistent format

**What goes wrong:** Public guidance implies LibFuturo owns a save file/revision or promises durable snapshots across builds.  
**Why it happens:** Snapshot restore rewinds guest battery RAM, and the host's R2/R3 save example uses the same media bytes.  
**How to avoid:** State separately that snapshot bytes are opaque/caller-owned and compatibility-bound; host code owns save files, writes, readback, revision choice and acknowledgment. Limit fresh-process wording to a successful close and orderly process exit. [VERIFIED: docs/contract.md:182-205,223-255; docs/support/gabbaboy-dmg-mbc5-battery.md:28-44]
**Warning signs:** Claims of a public stable state format, mGBA interchange, crash/power-loss durability, or persisted monotonic revision counters. [VERIFIED: 11-CONTEXT.md:23-27; .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:99-115]

## Code Examples

### Existing producer/restorer supervisor invocation

```cmake
execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --snapshot-save-producer
    "${snapshot_save_checkpoint}" "${snapshot_save_storage}"
  RESULT_VARIABLE producer_result
  OUTPUT_VARIABLE producer_stdout
  ERROR_VARIABLE producer_stderr
  TIMEOUT 20
)
```

The installed route should invoke the existing supervisor from the downstream CTest project, passing the installed consumer executable. The existing code enforces a bounded child process and distinct producer/restorer identities. [VERIFIED: cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:219-225,320-326,364-384]

### Existing package-resolution controls

```cmake
find_package(libfuturo CONFIG REQUIRED
  PATHS "${_expected_prefix}/lib/cmake/libfuturo"
  NO_DEFAULT_PATH
)
```

The relocation wrapper configures with package registries disabled and the moved prefix as the expected install prefix. [VERIFIED: tests/installed-consumer/CMakeLists.txt:149-152; tests/installed-consumer/relocate-gabbaboy.sh:394-412]

## State of the Art

| Old approach | Current approach | When changed | Impact |
|--------------|------------------|--------------|--------|
| Source-only fresh-process snapshot/save proof | Independently relocated installed consumer also proves the same public journey | Phase 11 target; not yet implemented | Do not mark installed support until the moved package runs under the path-deny boundary. [VERIFIED: Phase 10 qualification at `10-QUALIFICATION.md:14-19`; Phase 11 context at `11-CONTEXT.md:10-21`] |
| Current report path check records checkout/build | Phase 11 report should include checkout/build/staging denial | Phase 11 target; not yet implemented | Report and sandbox need a third path; existing script currently lists only two. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:149-179; ASSUMED: planned update] |

**Deprecated/outdated:** `docs/gabbaboy-profile.md` currently says the fresh-process snapshot/save journey and relocated installed snapshot consumer remain future work. Replace that statement only after the new installed proof succeeds and its support record is complete. [VERIFIED: docs/gabbaboy-profile.md:143-146]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Split the installed route into separate positive journey and oracle-control CTests, mirroring the source route. | Architecture / Validation | Test inventory and gate counts change; an aggregate test may be a better fit if it preserves distinct missing/failure evidence. |
| A2 | Add a new MBC1 snapshot support record, with a candidate path `docs/support/gabbaboy-dmg-mbc1-snapshot.md`. | Architecture / Documentation | If the project prefers one existing record, documentation and the checker allowlist need a different organization. |
| A3 — resolved | Explicitly deny the original `stage_prefix` for reads/writes, recreate that private prefix after relocation, and place `.libfuturo-stage-denial-probe` inside it. Require an outside-policy read to succeed and a child-policy read to fail before downstream work. | Pitfalls / Security; resolved staging design below | This is the selected implementation of accepted CONS-02 three-path denial, not an open route choice. Runtime proof remains pending Phase 11 execution. |
| A4 — superseded | The original two-addition estimate of 27 to 29 is superseded by verified plan coverage: add six existing snapshot behaviors for 33 installed CTests total. Installed registrations currently omit replay, capture, refusals and refusal-oracle controls as well as the fresh-process restart/control pair. | Validation; 11-01-PLAN.md Task 1; 11-SOURCE-AUDIT.md Research correction | CONS-02 requires the same journey and refusal controls through installed artifacts. Keep all six additions and synchronize root CTest marker, relocation report, validator, canonical check marker and contract inventory assertion to 33. No new production behavior is added. |
| A5 | Existing test dependencies and pinned GabbaBoy source are sufficient; no package should be added. | Standard Stack | A concrete missing capability could justify a new dependency, which would trigger package legitimacy verification. |

## Open Questions — Resolved

**Staging-path denial has a selected, concrete implementation.** CONS-02 requires the relocated installed consumer to run without checkout, build-tree or staging-directory access; the Phase 11 context repeats that boundary. The existing macOS process-isolation pattern already uses a private scratch directory, `stage_prefix="$scratch/stage-prefix"`, a moved package prefix, a `sandbox-exec` deny profile, an outside-policy orchestrator and an isolated child probe. Extend that pattern rather than inventing another isolation boundary. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md, CONS-02; 11-CONTEXT.md, Selected consumer route; tests/installed-consumer/relocate-gabbaboy.sh:123-179,229-259; .planning/WORKFLOW.md, Shared-path safety for isolation tests]

After moving the installed SDK from `stage_prefix` into `moved_prefix`, recreate only the original private `stage_prefix` directory and write the fixed probe file `.libfuturo-stage-denial-probe` there. Keep the file in that scratch prefix and out of the moved package. The orchestrator must successfully read its known content outside the child policy. Add read/write denial for the original `stage_prefix` alongside the existing checkout/build deny rules. Before downstream work, the isolated child must fail to read all three concrete existing inputs: checkout `CMakeLists.txt`, build `CMakeCache.txt`, and the staging probe file. An outside-policy read failure, any successful child read, or failure to launch the policy fails the route. Keep all downstream configure/build/CTest descendants under that same profile and retain the sentinel until downstream work finishes. [PLANNED IMPLEMENTATION: 11-01-PLAN.md, Task 1; grounded in the verified existing private staging and inherited process-policy pattern above]

Only after those probes and the downstream stage succeed may the report state `checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed`. Record successful outside-policy staging readability and denied child access as bounded metadata, never payload bytes. The sentinel prevents an absent moved-away directory from masquerading as policy denial. Existing owner-only scratch and cleanup rules cover its lifetime; never change shared checkout/build permissions. [PLANNED EVIDENCE: 11-01-PLAN.md, Tasks 1–2; existing report/probe pattern at tests/installed-consumer/relocate-gabbaboy.sh:159-179]

No question remains open for planning. This selects the permitted harness implementation of CONS-02, preserves the exact local Darwin/arm64 route, and makes no general sandboxing or in-process core crash-isolation claim. Actual three-path denial is not yet a passing result: Phase 11 execution must produce the sentinel/probe/report evidence before qualification.

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 host | Exact approved qualification route | ✓ | Darwin/arm64 | No route-equivalent fallback is in scope. [VERIFIED: environment probe 2026-11-17; 11-CONTEXT.md:17-21] |
| Xcode-selected Clang and macOS SDK | Installed consumer build | ✓ | SDK 26.5; Clang at Xcode toolchain path | No fallback for the approved target. [VERIFIED: environment probe 2026-11-17] |
| CMake / CTest | Package configure/build and consumer tests | ✓ | 4.4.3 / 4.4.3 | — [VERIFIED: environment probe 2026-11-17] |
| macOS `sandbox-exec` | Per-process path denial | ✓ | `/usr/bin/sandbox-exec` | No approved fallback; current relocation harness fails closed if absent. [VERIFIED: environment probe 2026-11-17; tests/installed-consumer/relocate-gabbaboy.sh:143-147] |
| make, Python 3, `shasum` | Existing scripts/build and evidence | ✓ | System `make`; Python 3; `shasum` | — [VERIFIED: environment probe 2026-11-17] |

**Missing dependencies with no fallback:** None observed for the approved local host route. [VERIFIED: environment probe 2026-11-17]  
**Missing dependencies with fallback:** None observed. [VERIFIED: environment probe 2026-11-17]

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CTest, driven by CMake; downstream consumer is C17. [VERIFIED: tests/installed-consumer/CMakeLists.txt:1-7] |
| Config file | Root `CMakeLists.txt` and `tests/installed-consumer/CMakeLists.txt`. [VERIFIED: CMakeLists.txt:1170-1180; tests/installed-consumer/CMakeLists.txt:1-7] |
| Quick run command | After implementation, run the installed relocation CTest alone from the configured build. Exact CTest name is `gabbaboy_installed_consumer`; this is an outer test that invokes the relocation script. [VERIFIED: CMakeLists.txt:1170-1180] |
| Full suite command | `./scripts/check.sh` is the configured project test command. [VERIFIED: .planning/config.json:21-52] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test type | Automated command | File exists? |
|--------|----------|-----------|--------------------|--------------|
| CONS-02 | Installed positive R2/R3 restart, literal continuation, four wrong-oracle classes, and explicit isolation/evidence | Integration | `ctest --test-dir <configured-build> -R '^gabbaboy_installed_consumer$' --output-on-failure` (outer relocation route); require installed child inventory and markers. [VERIFIED: CMakeLists.txt:1170-1180; ASSUMED: bounded command invocation] | Relocation harness exists; snapshot installed test registrations and staging denial evidence are Wave 0/phase work. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:123-179; tests/installed-consumer/CMakeLists.txt:403-451] |
| DOC-01 | Required ownership, compatibility identity, fresh-process and persistence limits remain explicit | Contract check | `ctest --test-dir <configured-build> -R '^contract_traceability$' --output-on-failure` | Checker exists; MBC1 installed evidence obligations need to be added. [VERIFIED: CMakeLists.txt:2004-2010; cmake/CheckContract.cmake:373-390] |
| ADOPT-01 | Exact-route support record names its evidence and exclusions | Contract check | Same `contract_traceability` CTest plus review the generated support record against final installed-route report | New route record and corresponding checker obligations are not present yet. [VERIFIED: cmake/CheckContract.cmake:85-105,215-225; ASSUMED: new MBC1 support record] |

### Sampling Rate

- **Per implementation task:** Run the narrow installed test or contract CTest affected by the task. [ASSUMED]
- **Per integration:** Run the canonical fresh-process source gate and the relocated installed consumer route; Phase 10 already proved `bash scripts/check-gabbaboy-snapshot.sh --fresh-process`, which verifies the source route but is not the installed acceptance test. [VERIFIED: .planning/workstreams/playstead-integration/phases/10-fresh-process-restore-and-independent-save-revisions/10-QUALIFICATION.md:39-53]
- **Phase gate:** Run `./scripts/check.sh` after final changes and retain a distinct installed route marker/report. [VERIFIED: .planning/config.json:21-52; ASSUMED: phase gate recommendation]

### Wave 0 Gaps

- [ ] Add six installed CTests reusing the existing public snapshot behaviors: `gabbaboy_installed_snapshot_replay`, `gabbaboy_installed_snapshot_capture`, `gabbaboy_installed_snapshot_refusals`, `gabbaboy_installed_snapshot_oracle_controls`, `gabbaboy_installed_snapshot_save_restart`, and `gabbaboy_installed_snapshot_save_oracle_controls`. Preserve the existing 27 installed cases for exactly 33 total. The earlier restart/control-only pair and 29-test estimate are superseded because they omit the selected snapshot refusal boundary. [VERIFIED: source registrations in CMakeLists.txt:836-868,920-944; installed GabbaBoy registrations in tests/installed-consumer/CMakeLists.txt:403-451 omit these snapshot-specific cases; PLANNED: 11-01-PLAN.md Task 1 implements accepted CONS-02 journey/refusal coverage]
- [ ] Copy both `ExpectGabbaBoySnapshotFailure.cmake` and `ExpectGabbaBoySnapshotSaveRestart.cmake` into staged consumer source for the installed refusal-oracle and restart/control cases; current relocation staging lacks these snapshot supervisors. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:261-280; source snapshot supervisor registrations in CMakeLists.txt:857-868,920-944; PLANNED: 11-01-PLAN.md Task 1]
- [ ] Extend sandbox profile, path probe, and report to include the original staging prefix; current profile/report list checkout and build only. [VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:143-179]
- [ ] Update the installed test count to 33 and require all six new case/semantic-result mappings consistently in root CMake, relocation report, `cmake/ValidateGabbaBoyResults.cmake`, `scripts/check.sh`, `cmake/CheckContract.cmake`, and the positive/negative report controls. [VERIFIED: CMakeLists.txt:1170-1180; tests/installed-consumer/relocate-gabbaboy.sh:670-678,734-735; scripts/check.sh:867; cmake/CheckContract.cmake:255-278; PLANNED: 11-01-PLAN.md Tasks 1–2]
- [ ] Add MBC1 support-record file/text obligations to contract traceability and update stale profile-guide language after qualification evidence exists. [VERIFIED: cmake/CheckContract.cmake:85-105; docs/gabbaboy-profile.md:143-146]

## Security Domain

Security enforcement is enabled and ASVS level is 1 in project configuration. ASVS 5.0 is a web-application/web-service verification standard, so map only the file, validation, error-reporting, and configuration controls that apply; do not present this native SDK phase as ASVS certification. [VERIFIED: .planning/config.json:21-52; CITED: https://asvs.owasp.org/; https://cornucopia.owasp.org/taxonomy/asvs-5.0]

### Applicable ASVS Categories

| ASVS 5.0 category | Applies | Standard control for this phase |
|-------------------|---------|--------------------------------|
| V1 Encoding and Sanitization | No | No browser-rendered or text-encoding surface is added; keep binary envelope and command parsing under validation/file-handling checks. [CITED: https://cornucopia.owasp.org/taxonomy/asvs-5.0; ASSUMED: stack mapping] |
| V2 Validation and Business Logic | Yes | Preserve exact identity/bounds checks and fail before any mutation; retain independent refusal controls. [VERIFIED: docs/contract.md:293-319; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:51-126] |
| V3 Web Frontend Security | No | No web frontend is in this phase. [VERIFIED: 11-CONTEXT.md:23-27; CITED: https://cornucopia.owasp.org/taxonomy/asvs-5.0] |
| V4 API and Web Service | No (web-specific controls) | The surface is native C, not HTTP; continue contract checks for the public C API without importing web-specific claims. [VERIFIED: tests/installed-consumer/CMakeLists.txt:1-7,149-155; CITED: https://cornucopia.owasp.org/taxonomy/asvs-5.0] |
| V5 File Handling | Yes | Keep generated files in owner-only scratch, validate expected digest/size, reject unexpected inventory, and clean scratch on success while retaining bounded diagnostics on failure. [VERIFIED: cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:10-49,130-171,270-280,382-384] |
| V6 Authentication, V7 Session Management, V8 Authorization | No | No accounts, web sessions, or authorization layer is added. [VERIFIED: 11-CONTEXT.md:10-27; CITED: https://cornucopia.owasp.org/taxonomy/asvs-5.0] |
| V11 Cryptography | No new cryptographic trust control | Continue exact SHA-256 identity checks but do not describe hashes as authenticity; no new key or cryptographic protocol is required. [VERIFIED: docs/contract.md:285-291; ASSUMED: phase mapping] |
| V13 Configuration | Yes | Pin package lookup to the moved prefix, disable package registries, poison ambient configs, and record the selected build/core inputs. [VERIFIED: tests/installed-consumer/CMakeLists.txt:136-155; tests/installed-consumer/relocate-gabbaboy.sh:233-238,394-412] |
| V14 Data Protection | Yes, for test artifacts | Keep generated checkpoint/save files out of tracked outputs and use private scratch; reports should contain identity/hashes and results, not raw save/snapshot payload bytes. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:41-47; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:130-171; ASSUMED: report-content recommendation] |
| V15 Secure Coding and Architecture | Yes | Preserve the existing trusted in-process core boundary; `sandbox-exec` constrains the qualification child process and is not core crash isolation. [VERIFIED: AGENTS.md:24-32; .planning/WORKFLOW.md:63; .planning/workstreams/playstead-integration/REQUIREMENTS.md:41-47] |
| V16 Security Logging and Error Handling | Yes | Missing, skipped, malformed or mismatched result evidence must fail the route; mismatch controls must have exact ordinary failure and no positive success marker. [VERIFIED: 11-CONTEXT.md:17-21; cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:79-120] |

### Known Threat Patterns for CMake / Native Test Harness

| Pattern | STRIDE | Standard mitigation |
|---------|--------|---------------------|
| Package search resolves an ambient or build-tree library | Tampering | Restrict `find_package` to expected moved prefix, disable registries, poison ambient configs, and verify imported paths remain under prefix. [VERIFIED: tests/installed-consumer/CMakeLists.txt:136-155,273-307; tests/installed-consumer/relocate-gabbaboy.sh:233-238,394-412] |
| Consumer reads checkout/build/stage despite claimed isolation | Information disclosure / Tampering | Per-process deny profile and a separate probe for each required path; do not change shared path permissions. [VERIFIED: .planning/WORKFLOW.md:63; tests/installed-consumer/relocate-gabbaboy.sh:143-179; ASSUMED: staging probe extension] |
| Stale, skipped or substituted evidence is accepted | Tampering | Compare expected CTest membership and exact markers; bind result files and executable/package hashes into the report. [VERIFIED: 11-CONTEXT.md:17-21; tests/installed-consumer/relocate-gabbaboy.sh:638-735] |
| Snapshot/save scratch contains raw test data after interruption | Information disclosure | Use generated fixture only, owner-only scratch, deterministic cleanup on success and bounded diagnostic retention on failure; avoid copying raw checkpoint/save payload to tracked reports. [VERIFIED: cmake/ExpectGabbaBoySnapshotSaveRestart.cmake:130-171,382-384; AGENTS.md:36-41] |

## Project Constraints (from AGENTS.md)

- Keep the exact selected route and claims bounded; no sibling-repository reads/writes or operational runs are authorized by this task. [VERIFIED: AGENTS.md:24-32; 11-CONTEXT.md:23-27]
- Maintain one public native SDK boundary, preserve the in-process trusted-core model, and do not describe filesystem test isolation as core sandboxing or crash containment. [VERIFIED: AGENTS.md:26-31]
- Specify ownership, lifetimes, errors, limits and side effects; keep machine snapshots separate from persistent game saves and host-managed durable revisions. [VERIFIED: AGENTS.md:29-32; docs/contract.md:182-205,223-255]
- Use generated/licensed fixtures; keep raw saves, commercial ROM/BIOS bytes and sensitive records out of tracked files and logs. [VERIFIED: AGENTS.md:36-41]
- Align docs, interface declarations, examples, tests, and compatibility policy; test installed artifacts separately from source tests. [VERIFIED: AGENTS.md:37-40]
- Use a per-process deny profile or isolated scratch for path isolation; never change permissions on the shared checkout/build. [VERIFIED: .planning/WORKFLOW.md:63]
- Use `./scripts/check.sh` as the configured canonical project check after final changes; keep unrun, failed, skipped and unsupported checks distinct. [VERIFIED: .planning/config.json:21-52; AGENTS.md:36-40]

## Sources

### Primary (HIGH confidence)

- Phase 11 context, requirements, workstream state, Phase 10 qualification/verification and current workflow instructions. [VERIFIED: source paths cited inline]
- `tests/installed-consumer/gabbaboy_session.c`, `cmake/ExpectGabbaBoySnapshotSaveRestart.cmake`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-gabbaboy.sh`, `CMakeLists.txt`, `scripts/check.sh`, `cmake/CheckContract.cmake`. [VERIFIED: paths and line ranges cited inline]
- Environment probes on 2026-11-17: Darwin/arm64, CMake/CTest 4.4.3, macOS SDK 26.5, Xcode-selected Clang, `sandbox-exec`, `make`, Python 3 and `shasum` available. [VERIFIED: environment probe 2026-11-17]

### Official documentation (MEDIUM confidence)

- CMake `cmake-packages(7)` and Importing and Exporting Guide — config package discovery and installed package relocation. [CITED: https://cmake.org/cmake/help/latest/manual/cmake-packages.7.html; https://cmake.org/cmake/help/latest/guide/importing-exporting/index.html]
- OWASP ASVS 5.0.0 overview and category taxonomy — ASVS scope and current category names. [CITED: https://asvs.owasp.org/; https://cornucopia.owasp.org/taxonomy/asvs-5.0]

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — current installed consumer source and local tool probes agree.
- Architecture: HIGH — CMake, relocation, test supervisor and report links were inspected directly; the only proposed extension is staging-path denial.
- Pitfalls: HIGH — current gaps and existing failure-closed patterns are visible in checked-in source.
- Security mapping: MEDIUM — ASVS 5 categories were checked against official OWASP taxonomy; this native SDK harness is outside ASVS's primary web-app scope.

**Research date:** 2026-11-17  
**Valid until:** 2026-12-17 (phase-local code findings; recheck tool versions before execution)
