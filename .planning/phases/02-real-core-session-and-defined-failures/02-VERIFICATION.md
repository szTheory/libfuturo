---
phase: 02-real-core-session-and-defined-failures
verified: 2026-11-01T18:06:01Z
status: gaps_found
score: 17/18 must-haves verified
covered_files:
  - .github/workflows/native.yml
  - .planning/phases/02-real-core-session-and-defined-failures/02-01-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-01-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-02-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-02-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-03-PLAN.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-03-SUMMARY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-PATTERNS.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-RESEARCH.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-REVIEW-DISPOSITION.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-REVIEW-FIX.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-REVIEW.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-SECURITY.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-SOURCE-AUDIT.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-UAT.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-UI-REVIEW.md
  - .planning/phases/02-real-core-session-and-defined-failures/02-VALIDATION.md
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/refresh-check.log
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/refresh-ctest-inventory.json
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/refresh-ctest-process-facts.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/refresh-ctest.junit.xml
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/refresh-identity.txt
  - .planning/phases/02-real-core-session-and-defined-failures/evidence/refresh-required-results.tsv
  - CMakeLists.txt
  - README.md
  - cmake/ExpectNesturbatorOracleFailure.cmake
  - cmake/NesturbatorProbe.cmake
  - docs/development.md
  - docs/nesturbator-profile.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - examples/synthetic/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - scripts/process-tree-cleanup.sh
  - src/libfuturo_internal.h
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/nesturbator_probe.c
  - tests/nesturbator_session.c
  - tests/synthetic_boundaries.c
covered_digest: "v4:sha256:3ad52020de51cdac61d348b116523d2f7c2bda44b698da3baa3cf258d5991fca"
behavior_unverified: 0
overrides_applied: 0
gaps:
  - truth: "CORE-03 is verified for the broad bounded parser-input space, including preservation of the prior usable session on refused validation."
    status: partial
    reason: "The current consumer proves preservation for its named malformed, unsupported, empty/short, size-boundary, configuration, and allocation-refusal cases. REQUIREMENTS.md still marks CORE-03 pending for broader parser-input coverage, and no broader corpus or equivalent evidence is present."
    artifacts:
      - path: tests/nesturbator_session.c
        issue: "The load-failure mode is a finite set of named cases; it does not establish the tracked broad parser-input acceptance scope."
      - path: .planning/REQUIREMENTS.md
        issue: "CORE-03 remains unchecked and pending for broad parser-input coverage."
    missing:
      - "Define and pass agent-run broad parser-input coverage for CORE-03, or explicitly revise the accepted requirement scope."

---

# Phase 2: Real-Core Session and Defined Failures Verification Report

**Phase Goal:** As a host integrator, I want to run a real NES core through libfuturo, so that I can observe defined failure behavior.
**Verified:** 2026-11-01T18:06:01Z
**Status:** gaps_found
**Re-verification:** No — the previous report had no `gaps:` section. This is a current-source refresh using preserved evidence; plans were not re-executed.

## User Flow Coverage

User story: “As a host integrator, I want to run a real NES core through libfuturo, so that I can observe defined failure behavior.” The roadmap goal passes the selected local profile and tested failure classes. The broader CORE-03 acceptance gap remains open below; it is engineering coverage work, not a manual user-flow check.

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Run a public C consumer | The consumer creates a real-core instance, loads its generated cartridge, submits input, advances, reads A/V, and closes. | `tests/nesturbator_session.c:14,2892-2894`; current CTest evidence in `evidence/refresh-ctest.junit.xml` reports the pinned real session passed. | ✓ |
| Observe a completed session | The selected core produces the documented input sampling, RGB24 frame, PCM audio, and guest progress through the public API. | `tests/nesturbator_session.c:3050-3178`; profile contract in `docs/nesturbator-profile.md:96-112`; preserved result reports 8 frames, 5,718,168 ticks, and 799 final samples. | ✓ |
| Trigger defined failures | Refused real loads and frame failures return their documented classes without changing the named prior history or publishing incomplete output. | `tests/nesturbator_session.c:1593-1970,853-1115`; current CTest evidence reports `nesturbator_load_failures` and `nesturbator_frame_failures` passed. | ✓ for named cases |
| Observe the promised outcome | A host integrator can distinguish the tested failure classes and determine whether the prior session remains usable. | `evidence/refresh-check.log` and `evidence/refresh-required-results.tsv`; the current route passed the required checks. CORE-03's broader parser-input coverage remains pending. | ✓ for scoped behavior; CORE-03 gap remains |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A public-only C consumer creates, loads owned generated NROM content, submits input, advances, reads literal A/V results, and closes the selected Nesturbator core. | ✓ VERIFIED | Consumer includes the public header at `tests/nesturbator_session.c:14`; the preserved CTest result carries the exact pin/profile/session marker. |
| 2 | The real profile accepts zero work as a no-op, one frame as its positive quantum, and rejects two or more requested frames before guest execution. | ✓ VERIFIED | Public consumer assertions at `tests/nesturbator_session.c:1301-1425`; `nesturbator_session` passed in the current CTest report. |
| 3 | A completed frame reports actual frame progress, frame-start input, RGB byte order, 256 × 240 video, and bounded 48,000/1 Hz signed-16 mono audio. | ✓ VERIFIED | `tests/nesturbator_session.c:3050-3110` checks metadata and literal colors/audio; profile details are in `docs/nesturbator-profile.md:96-106`. |
| 4 | Completed frame counts and cumulative half-master-clock ticks have separate fields and validity; guest units are not wall-clock deadlines. | ✓ VERIFIED | Public units are in `include/libfuturo/libfuturo.h:33-39,107-134`; adapter publication is in `src/nesturbator_adapter.c:421-434`; current real-session and JAM tests passed. |
| 5 | Only the exact pinned upstream machine performs NES execution; the consumer uses no upstream/private headers or sibling paths. | ✓ VERIFIED | Exact origin/revision/clean-source checks are in `cmake/NesturbatorProbe.cmake:3-15,35-94`; `CMakeLists.txt:53-55` privately links the static target; the consumer includes the public SDK header. |
| 6 | Named invalid, refused, unsupported-configuration, over-limit, and allocation-failed loads preserve active session history, pending input, metadata, and caller storage against a same-history control. | ✓ VERIFIED | `tests/nesturbator_session.c:675-724,1520-1590,1593-1970`; current `nesturbator_load_failures` passed. This verifies the named cases only. |
| 7 | Content-size admission distinguishes empty, below-limit, exact 64 MiB, and one-over-limit extents before parser/core work where required. | ✓ VERIFIED | `tests/nesturbator_session.c:1672-1795`; CTest reports the real load-failure mode passed. |
| 8 | Unknown configuration is `LF_UNSUPPORTED`; malformed or outside-profile content is reported as `LF_INVALID_ARGUMENT`. | ✓ VERIFIED | `src/nesturbator_adapter.c:255-273`; consumer checks at `tests/nesturbator_session.c:1728-1757`; current load-failure test passed. |
| 9 | Short/exact/over output capacities and `SIZE_MAX` stride cases do not advance state or touch caller buffers on rejection. | ✓ VERIFIED | `tests/nesturbator_session.c:727-740,1301-1425`; `nesturbator_frame_failures` passed in the preserved run. |
| 10 | JAM reports a halted stop with no completed current frame or valid partial A/V/tick result, stays halted, and recovers only after successful load. | ✓ VERIFIED | `tests/nesturbator_session.c:853-1115`; current frame-failure CTest passed with JAM latch/reload markers. |
| 11 | Frame/audio/byte extents use checked arithmetic; successful cumulative ticks are not per-call work or a partial JAM measurement. | ✓ VERIFIED | Checked arithmetic and publication paths are in `src/nesturbator_adapter.c:42-55,342-356,376-434`; frame/JAM boundary checks passed. Near-lifetime counter maxima remain unqualified. |
| 12 | Synthetic public-boundary cases distinguish invalid, unsupported, over-limit, buffer, and controlled resource failures without game-dependent faults. | ✓ VERIFIED | `tests/synthetic_boundaries.c:336-417,598-660`; current `synthetic_boundaries` CTest passed. |
| 13 | Synthetic exact/short/excess capacities, bounded-output pressure, and allocation failures verify buffer effects and unchanged continuation. | ✓ VERIFIED | `tests/synthetic_boundaries.c:598-924`; the same-history, canary, and allocation assertions ran in the passing current CTest. |
| 14 | Calls are synchronous and serialized per instance; concurrent use is explicitly unsupported, with independent instances checked only by sequential interleaving. | ✓ VERIFIED | `tests/nesturbator_session.c:2961-2970,3140-3167`; the documented contract makes no concurrent-use claim. |
| 15 | The real-session literal oracle passes normally and rejects one deliberately wrong expected RGB byte with the exact mismatch. | ✓ VERIFIED | `cmake/ExpectNesturbatorOracleFailure.cmake:11-52` invokes the same consumer twice and checks exit 1 plus the exact diagnostic; its CTest passed. |
| 16 | The canonical local command requires the scoped real/synthetic checks and negative controls; missing, skipped, or failed required checks cannot pass. | ✓ VERIFIED | `scripts/check.sh:171-269` validates the required inventory and result markers; preserved execution passed all current required results. |
| 17 | Current profile evidence is limited to local macOS arm64; no hosted run or other target is claimed. | ✓ VERIFIED | `evidence/refresh-identity.txt` records Darwin/arm64 and dirty source identity; current hosted result is explicitly unsupported in `refresh-required-results.tsv`; workflow remains manual-only and was not dispatched. |
| 18 | CORE-03 is verified for its broader bounded parser-input acceptance scope. | ✗ FAILED — BLOCKER | The requirement and `02-VALIDATION.md` explicitly leave broad parser-input coverage pending. The named cases above pass, but they do not establish that broader scope. See the structured gap. |

**Score:** 17/18 truths verified (0 present, behavior-unverified).

### Required Artifacts

GSD artifact checks passed for all seven plan-declared artifacts (Plan 01: 3/3; Plan 02: 2/2; Plan 03: 2/2). The artifact helper reported existence and substantive checks; wiring below was also inspected manually.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `tests/nesturbator_session.c` | Generated real-core fixture and public C session/failure consumer | ✓ VERIFIED | Substantive session, named refusal controls, literal output assertions, JAM and replacement-load checks; compiled and run as required CTests. |
| `src/nesturbator_adapter.c` | Thin owned backend over pinned public API | ✓ VERIFIED | Performs request checks, invokes the pinned core, stages native A/V, and publishes complete frames only. |
| `src/libfuturo_internal.h` | Private adapter contract excluded from consumer API | ✓ VERIFIED | Implementation-only declaration; public consumer imports `libfuturo/libfuturo.h`. |
| `docs/nesturbator-profile.md` | Selected profile, limits, ownership, and error postconditions | ✓ VERIFIED | Documents actual profile limits and disclaims unqualified behavior/containment. |
| `cmake/ExpectNesturbatorOracleFailure.cmake` | Positive and deliberately wrong real-oracle calibration | ✓ VERIFIED | Checks normal success then the exact wrong-RGB mismatch and exit code. |
| `scripts/check.sh` | Canonical required local route | ✓ VERIFIED | Freezes required test inventory, checks execution/result evidence, and runs the relocated consumer route. |
| `tests/synthetic_boundaries.c` | Deterministic synthetic failure/buffer controls | ✓ VERIFIED | Public-boundary status, pressure, allocation, canary, and continuation checks are wired into required CTest. |

### Key Link Verification

The automatic key-link helper could not resolve links whose source was a function/target name or whose destination was a public-header/API spelling. Direct source and build wiring checks resolve them:

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `tests/nesturbator_session.c` | `include/libfuturo/libfuturo.h` | Public `lf_create/load/set_input/advance/destroy` calls | ✓ WIRED | Public include at line 14; test invokes the complete host path. |
| `src/nesturbator_adapter.c` | `nesturbator::nesturbator` | Exact-pin static target and public C calls | ✓ WIRED | CMake private link at `CMakeLists.txt:53-55`; the adapter calls public `nesturbator_*` APIs. |
| `scripts/check.sh` | `nesturbator_session` and required failures | Required inventory and markers | ✓ WIRED | The current expected names include both failure modes and oracle controls; they are in the passing CTest/JUnit results. |
| `lf_load` | `nesturbator_load_cartridge` | Admission before load; publish metadata after success | ✓ WIRED | `src/nesturbator_adapter.c:255-283`; same-history tests cover the named refused cases. |
| `lf_advance` | Caller-owned A/V buffers | Scratch-to-host copy after complete core frame | ✓ WIRED | `src/nesturbator_adapter.c:372-434`; JAM returns before copying, and failure cases check canaries/history. |
| `nesturbator_oracle_negative_control` | Same real consumer literal comparison | Normal and wrong-expectation invocations | ✓ WIRED | `cmake/ExpectNesturbatorOracleFailure.cmake:11-52` calls the same executable in both modes. |
| `.github/workflows/native.yml` | `scripts/check.sh` | Existing activation-gated manual workflow | ✓ WIRED | Workflow invokes the same command; no current hosted run was authorized or claimed. |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| `src/nesturbator_adapter.c` | Native video → caller video | Pinned core `nesturbator_run_frame` fills adapter scratch; palette conversion copies RGB24 after a complete frame | Yes | ✓ FLOWING |
| `src/nesturbator_adapter.c` | Native audio → caller audio | Pinned core frame result fills bounded signed-16 scratch and reports produced samples | Yes | ✓ FLOWING |
| `tests/synthetic_boundaries.c` | Expected outputs/state | Project synthetic backend with literal boundary/control expectations | Yes, test-controlled | ✓ FLOWING |

### Behavioral Spot-Checks

No second suite run was needed. The following results are from the preserved current-source `./scripts/check.sh` execution, after the final README/seam documentation edits. The recorded source commit is `ec8e22b20adc9db1acd4cfcb2aeb953fc779ae60`, worktree dirty for documentation/evidence; no production source changed in this refresh.

| Behavior | Command | Result | Status |
|---|---|---|---|
| Exact-pin real NROM session and literal A/V | `./scripts/check.sh` (preserved run) | CTest marker: exact source `2338608ab184f040620a30d17756f5e06a42d4e3`, 8 frames, 5,718,168 ticks, 799 final audio samples | ✓ PASS |
| Refused real loads and forwarded allocation failure | `./scripts/check.sh` (preserved run) | `nesturbator_load_failures`: 13 refused cases and one injected allocation failure passed | ✓ PASS for named cases |
| Capacity rejection, JAM latch, and reload recovery | `./scripts/check.sh` (preserved run) | `nesturbator_frame_failures` passed | ✓ PASS |
| Synthetic boundaries and wrong-answer controls | `./scripts/check.sh` (preserved run) | `synthetic_boundaries`, `oracle_negative_control`, and `nesturbator_oracle_negative_control` passed | ✓ PASS |
| Full current local route and relocated consumer | `./scripts/check.sh` (preserved run) | CTest JUnit: 14 tests, 0 failures/skips; required-result manifest: 15/15; separate relocated consumer save/restart passed | ✓ PASS |

Machine facts in `evidence/refresh-ctest-process-facts.txt` record exit 0, no signal, no timeout, and no sanitizer diagnostics. The actual relocation report also records isolated installed-consumer build/run, exact installed-file hashes, generated fixture provenance, and fresh-process save recovery. This is local macOS 26.6.2 arm64 evidence only. The earlier Phase 01 hosted run remains bound to its original source identity; there was no hosted dispatch here.

### Probe Execution

| Probe | Command | Result | Status |
|---|---|---|---|
| Registered exact-pin lifecycle probe (`nesturbator_probe`) | `./scripts/check.sh` (preserved CTest process) | JUnit marker reports exact source revision, create/destroy lifecycle, and pass | PASS |

No `scripts/*/tests/probe-*.sh` file or phase-declared shell probe path exists. The lifecycle CTest is not treated as proof of the full real session; the separate session/failure tests above establish that behavior.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| CORE-03 | 02-01, 02-02 | Load bounded content/configuration and preserve the prior usable session on refused validation/allocation. | BLOCKED — partial | Named refused loads and allocator failures pass same-history controls. Broad parser-input acceptance is still pending in `REQUIREMENTS.md` and `02-VALIDATION.md`; no later milestone criterion explicitly covers that gap. |
| CORE-08 | 02-01, 02-02, 02-03 | Distinguish status classes and state effects without counting incomplete work as success. | SATISFIED for documented Phase 02 scope | Real and synthetic status, capacity, checked-extent, frame, and JAM tests pass. Near-lifetime real frame/tick maxima remain unqualified. |
| CONF-02 | 02-03 | Exercise deterministic invalid/unsupported, buffer, output-pressure, and controlled resource failures through the synthetic public boundary. | SATISFIED | Required `synthetic_boundaries` test passes with canaries and same-history continuation. |
| REAL-01 | 02-01, 02-02, 02-03 | Run the exact public Nesturbator pin through a thin adapter and public C consumer. | SATISFIED for selected local profile | Exact-pin real session and calibrated literal oracle pass on macOS arm64; this is not a general compatibility or accuracy claim. |

All four Phase 02 requirement IDs occur in plan frontmatter; there are no orphaned Phase 02 requirement mappings. Phase 3 and Phase 4 do not explicitly schedule the broad CORE-03 parser-input gap, so it is not deferred.

### Test Quality Audit

| Test File | Linked Requirement | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---|---|---|---|---|
| `tests/nesturbator_session.c` | REAL-01, CORE-03, CORE-08 | Yes | 0 | No | Behavioral and literal-value | PASS for named cases |
| `tests/synthetic_boundaries.c` | CONF-02, CORE-08 | Yes | 0 | No | Behavioral and literal-value | PASS |
| `tests/nesturbator_probe.c` | Exact-pin source/lifecycle | Yes | 0 | No | Identity and lifecycle | PASS; lifecycle-only |
| `cmake/ExpectNesturbatorOracleFailure.cmake` | REAL-01 oracle calibration | Yes | 0 | No | Behavioral, exact diagnostic | PASS |

No disabled requirement-linked tests were found. The C fixture writers create generated input content, not expected oracle values; RGB/PCM expectations remain independent literals, and the negative control changes one literal expected byte.

### Prohibition Checks

| Prohibition | Status | Evidence |
|---|---|---|
| Do not present synthetic success, route agreement, or lifecycle-only probing as real-session completion or independent NES accuracy. | VERIFIED | The real public consumer and literal oracle passed; current README/profile/seam docs make only the selected-pin local claim. |
| Do not describe errors or staged output as crash containment or exact partial-JAM measurement. | VERIFIED | `docs/nesturbator-profile.md:102-112` documents the core tick semantics, complete-frame publication, and absence of an isolation boundary. |
| Do not renew hosted allowance, run upstream campaigns, touch sibling repositories, or broaden the profile. | VERIFIED | Preserved identity/results show only local macOS arm64 execution; workflow was not dispatched and selected source remained the exact public pin. |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|
| — | — | None in the implementation/test/doc files reviewed | — | No unresolved debt markers, stubs, hollow outputs, or console-only implementations. Grep's `XXXXXX` hits are `mkstemp` templates, not placeholders. |

### Decision Coverage

No phase `CONTEXT.md` exists, so the decision-coverage gate skipped with “No CONTEXT.md - nothing to check.” This does not affect phase status.

### Hook and Evidence Status

- The ASVS level 1 mitigation register is closed (`threats_open: 0`); it explicitly does not claim broad parser safety or close CORE-03.
- Standard code review found no implementation defects. Its two documentation warnings were fixed in README and `docs/nesturbator-seams.md` and recorded in the disposition; the earlier synthetic-load finding is also recorded fixed. Current local regression evidence was captured after the final documentation edits.
- UI review is not applicable to this native headless core/library phase.
- Validation audit is recorded as run, but `nyquist_compliant: false`: CORE-03 remains partial, and the historical Wave 0 preparation item was not run. Neither is represented as passing evidence.
- `02-UAT.md` contains an older nine-test snapshot and already lists CORE-03 as a known limit. It is not used as current execution evidence; the current preserved run is the 14-test/15-result refresh evidence above.

### Human Verification Required

None. The selected profile's observable core behavior is covered by agent-run public-consumer checks. The remaining CORE-03 item is a missing engineering coverage obligation, recorded as a gap for planning; it is not user-run UAT or an accepted risk.

### Gaps Summary

The real-core session, defined named failure cases, synthetic boundary failures, exact-pin wiring, and calibrated oracle are present and passed on the selected local profile. The completed-phase claim still cannot be green because CORE-03 remains pending for broader parser-input coverage, with no later phase assigned to close it. No code defect was found, and no current hosted, hardware, or other-target qualification is claimed. The phase should return to planning for this one engineering gap; do not route it to manual UAT or infer risk acceptance.

---

_Verified: 2026-11-01T18:06:01Z_
_Verifier: gsd-verifier_
