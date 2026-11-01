---
phase: 03-game-progress-across-process-restart
verified: 2026-11-01T13:38:08Z
status: passed
score: 8/8
covered_files:
  - .planning/phases/03-game-progress-across-process-restart/03-01-PLAN.md
  - .planning/phases/03-game-progress-across-process-restart/03-01-SUMMARY.md
  - .planning/phases/03-game-progress-across-process-restart/03-02-PLAN.md
  - .planning/phases/03-game-progress-across-process-restart/03-02-SUMMARY.md
  - .planning/phases/03-game-progress-across-process-restart/03-03-PLAN.md
  - .planning/phases/03-game-progress-across-process-restart/03-03-SUMMARY.md
  - CMakeLists.txt
  - cmake/ExpectNesturbatorSaveRestart.cmake
  - docs/nesturbator-profile.md
  - docs/nesturbator-save-fixture.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/nesturbator_save_fixture.h
  - tests/nesturbator_save_oracle.h
  - tests/nesturbator_session.c
  - tests/synthetic_boundaries.c
covered_digest: "v4:sha256:44c2718a910f4280a3d7e97a86275268fa5b0d44dd18e9b66b45a74072fe3c8b"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 9
  total: 9
  not_honored: []
human_verification: []
human_verification_completed:
  - test: "Review the generated fixture authorship and rights statement."
    result: confirmed
    evidence: "03-UAT.md test 10; maintainer confirmed as written on 2026-11-01."
  - test: "Review the public scope and compatibility statements for the selected MMC1 save proof."
    result: confirmed
    evidence: "03-UAT.md test 11; maintainer confirmed as written on 2026-11-01."
---

# Phase 03: Game Progress Across Process Restart — Verification Report

**Phase Goal:** A host integrator can preserve real game-written progress across fresh processes and recover the previous committed save after a controlled host-storage failure.
**Verified:** 2026-11-01T13:38:08Z
**Status:** passed
**Re-verification:** No — initial verification.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A serialized host call copies real game-written media into caller-owned bytes with matching identity, exact loaded extent, and guest-write generation; prior copies stay stable. | VERIFIED | Public contract in `include/libfuturo/libfuturo.h:136-143,190-203`; real adapter obtains the live span and generation locally and copies it at `src/nesturbator_adapter.c:438-492`; writer assertions compare repeat snapshots and a later guest write at `tests/nesturbator_session.c:2520-2567`. Concurrent use is explicitly unsupported. |
| 2 | Real and synthetic imports accept compatible media after load and before positive guest execution; malformed, wrong identity/extent, and late imports preserve state, while repeats are idempotent and do not count as guest writes. | VERIFIED | Real checks at `tests/nesturbator_session.c:2778-2845`; synthetic public dispatch validates state/identity/extent before copying at `src/synthetic.c:446-467`, and boundary tests exercise successful timing and unchanged-state rejection in `tests/synthetic_boundaries.c`. |
| 3 | A writer exits after committing the generated cartridge's changed save, and two distinct later consumer processes each load/import the same committed envelope and reach the independent expected continuation through the pinned real core. | VERIFIED | `cmake/ExpectNesturbatorSaveRestart.cmake:71-103` runs writer then a committed-envelope restorer as separate `execute_process` calls; lines 105-134 run the injected update then a second restorer. Both require `imported-byte=3 continuation=4`; `build/check/ctest-output.log` records the combined route marker. |
| 4 | The host stages a bounded envelope beside the destination, treats successful rename as its ordinary commit point, acknowledges only the exact persisted payload/generation, and repeated identical commits are byte-identical. | VERIFIED | `tests/nesturbator_session.c:2199-2260` stages through `mkstemp`, writes the envelope and renames; `2263-2365` re-reads and validates the exact file before updating acknowledgment; `2570-2595` checks payload, generation, and byte-identical repeated commit. |
| 5 | A controlled partial write before rename leaves the old file and host acknowledgment unchanged, and a fresh process can restore and continue from that previous commit. | VERIFIED | Failure injection exits before rename and cleans the stage at `tests/nesturbator_session.c:2232-2259`; `2679-2755` compares full prior acknowledgment fields and payload, re-reads the prior envelope, and matches its recovered acknowledgment; the final restorer runs in the CMake driver at lines 121-134. |
| 6 | The save fixture is reproducible from owned source and recorded inputs, with a separate literal save/continuation oracle, digest, rights, and notices. | VERIFIED | Generator inputs/program are in `tests/nesturbator_save_fixture.h:8-67`; expected bytes and digest are separately literal in `tests/nesturbator_save_oracle.h:8-38`; `load_save_fixture` hashes and compares them at `tests/nesturbator_session.c:2433-2448`; the canonical driver independently hashes generated bytes. Provenance and license statements are recorded in `docs/nesturbator-save-fixture.md:30-58`; the maintainer confirmed the authorship and rights statement in `03-UAT.md` test 10. |
| 7 | The required local route fails if the save proof or its exact result markers are missing and includes the existing synthetic and real-core regression checks. | VERIFIED | CMake registers `nesturbator_save_restart` with a 150-second timeout at `CMakeLists.txt:100-110`; the ten-test allowlist and exact required markers are in `scripts/check.sh:171-188,229-280`. The final `./scripts/check.sh` run passed all 10 tests in 5.10 seconds (`build/check/ctest-output.log:38-117`). |
| 8 | Claims remain limited to serialized local save/restart and controlled pre-rename failure; unsupported concurrency and broader recovery/platform behavior are not promised. | VERIFIED | API/profile/seam docs state serialized calls, dynamic loaded extent, local macOS arm64 evidence, and no hosted, hardware, OS-crash, power-loss, post-rename, corruption, multi-writer, cross-core, or broad compatibility claim (`include/libfuturo/libfuturo.h:190-203`, `docs/nesturbator-seams.md:91-117`, `docs/nesturbator-profile.md:108-126`). |

**Score:** 8/8 observable truths verified. The maintainer confirmed both judgment-tier statements in `03-UAT.md` tests 10 and 11.

### Deferred Items

None of the verified Phase 03 must-haves are deferred to a later phase. Installed-consumer acceptance remains Phase 04 scope. The broader CORE-03 parser-input gap remains an existing Phase 02 project limitation and is not claimed as completed here.

### Required Artifacts

All 14 plan-declared artifacts exist and are substantive. The plan artifact verifier passed 5/5 for 03-01, 4/4 for 03-02, and 5/5 for 03-03.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `include/libfuturo/libfuturo.h` | Public bounded media copy/import contract | VERIFIED | Declares exact loaded copy/import, serialized calls, generation meaning, and pointer lifetime. |
| `src/nesturbator_adapter.c` | Exact real writable-span operations | VERIFIED | Validates loaded state, identity and extent, then copies/imports within the adapter. |
| `tests/nesturbator_save_fixture.h` | Owned deterministic MMC1 generator | VERIFIED | Builds the header, PRG/CHR and program from declared source inputs. |
| `tests/nesturbator_save_oracle.h` | Independent save/continuation expectations | VERIFIED | Stores literal bytes, extent and digest separately from the generator. |
| `docs/nesturbator-save-fixture.md` | Inputs, digest, reproduction, rights/notices | VERIFIED | Records all fields; the maintainer confirmed the authorship and rights statement in `03-UAT.md` test 10. |
| `src/synthetic.c` | Bounded synthetic success/import path | VERIFIED | One `LFT1` path; import dispatch validates timing, identity and exact extent. |
| `tests/synthetic_boundaries.c` | Synthetic timing/refusal controls | VERIFIED | Public API tests cover state preservation and successful import behavior. |
| `docs/synthetic-profile.md` | Synthetic media/import contract | VERIFIED | Describes fixed four-byte media and narrow test-only import behavior. |
| `docs/nesturbator-profile.md` | Real profile extent and ownership contract | VERIFIED | Separates dynamic profile extent from the exact loaded span. |
| `tests/nesturbator_session.c` | Host envelope and real save journey | VERIFIED | Contains bounded parser, writer, failure, acknowledgment and restore modes. |
| `cmake/ExpectNesturbatorSaveRestart.cmake` | Ordered process driver | VERIFIED | Requires fixture, writer, both restorers and failed-update markers. |
| `CMakeLists.txt` | Required bounded CTest registration | VERIFIED | Registers the process test and manifest entries; 150-second timeout exceeds 100 seconds of nested budgets. |
| `scripts/check.sh` | Canonical required-test aggregation | VERIFIED | Requires all ten test names, passing results and exact save proof markers. |
| `docs/nesturbator-seams.md` | Measured seam and bounded recovery claim | VERIFIED | Records runtime span, test route and explicit unsupported scope. |

### Key Link Verification

The automatic key-link query could not match file-to-file links because it searches the source file for the target pathname. I traced every link in code and docs:

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Public header | `src/nesturbator_adapter.c` | Public media dispatch | WIRED | `src/synthetic.c:423-467` dispatches real media operations to the Nesturbator adapter. |
| Adapter | `tests/nesturbator_session.c` | Public consumer captures/restores | WIRED | Consumer uses public `lf_copy_media` / `lf_import_media` in writer and restorer modes; see `tests/nesturbator_session.c:2520-2567,2778-2845`. |
| Fixture generator | Literal oracle | Fixture vs expected bytes/digest | WIRED | The consumer calls the generator and checks the separately declared oracle; `tests/nesturbator_session.c:2433-2448`. |
| Real consumer | Canonical route | CTest and required marker | WIRED | CMake invokes process modes; `scripts/check.sh:171-188,271-280` requires the process test and exact marker strings. |
| Synthetic boundary test | `src/synthetic.c` | Public load/import/copy assertions | WIRED | Boundary cases invoke public API and compare bytes/generation before and after rejections. |
| Nesturbator profile docs | Public header | Static/dynamic vs loaded extent | WIRED | The docs describe `media_extent_bytes` and `lf_media_info.extent_bytes` consistently with the header. |
| Real consumer | CMake process driver | Writer/failure/restorer modes | WIRED | Driver starts `--save-writer`, `--save-failed-writer`, and two `--save-restorer` processes. |
| Process driver | CMake test | Required test registration | WIRED | `CMakeLists.txt:100-110` invokes the driver and includes it in the required manifest. |
| CMake required manifest | `scripts/check.sh` | Test and marker aggregation | WIRED | The script checks the ten required tests and exact save markers. |

### Data-Flow Trace (Level 4)

| Artifact | Data | Source → destination | Status |
|---|---|---|---|
| `tests/nesturbator_save_fixture.h` / `tests/nesturbator_session.c` | Cartridge bytes | Owned generator → `lf_load` → pinned core | FLOWING |
| `src/nesturbator_adapter.c` / `tests/nesturbator_session.c` | Save bytes and guest generation | Core span → caller-owned copy → host envelope → file | FLOWING |
| `tests/nesturbator_session.c` | Restored save and continuation | Exact envelope parser → `lf_import_media` → core execution → independent literal comparison | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| All required phase and prior-phase regressions | `./scripts/check.sh`; retained output `build/check/ctest-output.log:38-117` | Configure/build succeeded; 10/10 CTests passed; total test time 5.10 seconds on local macOS 26.6.2 arm64 with Apple Clang 21 and CMake/CTest 4.4.3. | PASS |
| Real save writer, two fresh restorers, and failed-update recovery | `nesturbator_save_restart` CTest in the canonical run | Exact fixture-digest, `writer,committed-fresh-restorer,failed-update,fresh-restorer`, and `old-commit-old-ack-fresh-restorer` markers passed. | PASS |
| Synthetic import boundary | `synthetic_boundaries` CTest in the canonical run | Public boundary test passed. | PASS |

### Probe Execution

| Probe | Command | Result | Status |
|---|---|---|---|
| `tests/nesturbator_probe.c` | `./scripts/check.sh` | Pinned-source lifecycle marker passed as required CTest 5/10. | PASS |

No phase-declared or conventional `scripts/*/tests/probe-*.sh` probe exists.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| SAVE-01 | 03-01 | Stable real-media copy with identity, extent and generation | SATISFIED | Real copy and mutation lifetime assertions pass through the public consumer. |
| SAVE-02 | 03-01, 03-02 | Compatible pre-advance import and rejection before live-media mutation | SATISFIED | Real and synthetic import success, timing, identity/extent, late refusal and unchanged-state checks pass. |
| SAVE-03 | 03-01, 03-03 | Fresh process restores game-written bytes and observes continued progress | SATISFIED | Two independent restorer processes compare the literal continuation. |
| SAVE-04 | 03-03 | Failed host write preserves old commit/ack; successful ack matches payload/generation | SATISFIED for controlled pre-rename failure | Exact payload/generation acknowledgment, byte-identical commit, failure recovery, and final restorer pass. |
| REAL-02 | 03-01, 03-03 | Reproducible owned fixture with source, inputs, identity and rights/notices | SATISFIED | Generator, separate oracle, identity, digest, and provenance are present; the maintainer confirmed the rights/notices statement in `03-UAT.md` test 10. |

All five roadmap-mapped requirement IDs are represented in plans; no Phase 03 requirement is orphaned. This report makes no hosted CI, hardware, other-target, installed-consumer, OS-crash, power-loss, post-rename, corruption, multi-writer, or cross-core claim.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---|---|---|---|---|
| `tests/nesturbator_session.c` | SAVE-01, SAVE-02, SAVE-03, SAVE-04, REAL-02 | Yes | 0 | No | Behavioral/value | PASS |
| `tests/synthetic_boundaries.c` | SAVE-02 | Yes | 0 | No | Behavioral/value and unchanged-state checks | PASS |
| `tests/nesturbator_save_fixture.h` + `tests/nesturbator_save_oracle.h` | REAL-02, SAVE-03 | Yes | 0 | No | Independent literal value oracle | PASS |

**Disabled tests on requirements:** 0. **Circular patterns detected:** 0. **Insufficient assertions:** 0. The test consumer can generate temporary input/output files, but expected save bytes and continuation are separate literals and the fixture digest is also independently checked by the CMake driver.

### Anti-Patterns Found

None. No unreferenced `TBD`, `FIXME`, or `XXX` markers were found in the phase implementation files. The `return NULL` matches are intentional allocation/lookup failure paths, not stubs.

### Decision Coverage

All 9 trackable decisions in `03-CONTEXT.md` are honored by shipped artifacts. This is a non-blocking gate.

### Maintainer UAT

This is a core/API engineering phase with no user-facing UI or visual checks. The two Plan 03-01 judgment-tier checks are complete:

1. **Fixture authorship and rights — confirmed:** The maintainer confirmed the statement in `docs/nesturbator-save-fixture.md`; recorded in `03-UAT.md` test 10.
2. **Public scope claims — confirmed:** The maintainer confirmed the local fixture/profile/pre-rename scope and exclusions in the public docs; recorded in `03-UAT.md` test 11.

## Gaps Summary

No implementation truth, required artifact, key link, required test, decision-coverage item, or maintainer UAT item failed. Phase goal behavior is verified, the code-review follow-up is clean, and the phase status is `passed`. Broader save recovery and compatibility claims are explicitly outside this phase.

---

_Verified: 2026-11-01T13:38:08Z_
_Verifier: the agent (gsd-verifier)_
