---
phase: 04-gabbaboy-dmg-consumer-qualification
verified: 2026-11-20T01:37:55Z
status: passed
score: 4/4 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-01-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/source-route.json"
  - "CMakeLists.txt"
  - "cmake/ValidateGabbaBoyResults.cmake"
  - "scripts/source-worktree-fingerprint.sh"
  - "tests/gabbaboy_result_controls.cmake"
  - "tests/installed-consumer/CMakeLists.txt"
  - "tests/installed-consumer/gabbaboy_fixture.h"
  - "tests/installed-consumer/gabbaboy_oracle.h"
  - "tests/installed-consumer/gabbaboy_session.c"
  - "tests/installed-consumer/relocate-gabbaboy.sh"
covered_digest: "v4:sha256:3b793a1133d7d69d1a9e1872df229675d46bd1e9b1847bdd504c39e4959ffad4"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 4: GabbaBoy DMG Consumer Qualification Verification

**Phase Goal:** A LibFuturo adopter can reproduce the exact selected DMG route on the current tree, including from a relocated SDK installation. A passing result is required before DMG app integration starts.

**Verified:** 2026-11-20T01:37:55Z
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A fresh run binds GabbaBoy 0.3.0 at the selected revision, the exact LibFuturo commit and effective source fingerprint, and the DMG profile/configuration to the fixture, package, two consumer binaries, and results. | VERIFIED | Route record and installed report agree on source commit `5eab7771844b69a6e20b3a369df676e8f8d1054e`, fingerprint `0b36867114712f43a2322f7dd36c16171e9b8c2f25a52f9a7f23f1853c9fe429`, GabbaBoy pin/profile/configuration, and build ID. The source and installed consumer hashes are distinct. Recomputing the current effective input fingerprint produced the same value. |
| 2 | The generated DMG MBC1 battery image has the specified independent header/extent, and the source and installed public consumers pass literal input, video, stereo PCM, and battery observations. | VERIFIED | The retained verifier independently checked 32,768 bytes, header `00/03/00/02`, and SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`. Source CTest inventory/JUnit/log record 3/3 positive cases; the installed report and nested JUnit/log record the corresponding public consumer checks. `gabbaboy_oracle.h` supplies literal observations independently of the consumer output. |
| 3 | The relocated consumer uses the moved SDK while checkout, source build, and original staging reads are denied; exact installed results and negative controls reject mismatches. | VERIFIED | The installed report records outside reads passed and child reads denied for all three paths. The independent validation checked the report marker and digest, package/binary hashes, exact 41-case inventory/results, process facts, and path denials. Four focused fault-control cases passed. |
| 4 | A failed or incomplete proof cannot close the Phase 4 gate or permit Phase 5. | VERIFIED | The result validator and manifest checker reject missing/substituted evidence and identity/oracle mismatches; both manifest mutation checks returned nonzero. The scoped roadmap makes Phase 5 dependent on Phase 4 passing, and the qualification requirements were completed only after the recorded PASS. |

**Score:** 4/4 truths verified (0 present, behavior-unverified)

### Deferred Items

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `04-QUALIFICATION.md` | Fresh qualification procedure, result, identities, scope | VERIFIED | Substantive report; its attempt start now matches the retained toolchain and source-route timestamp. |
| `evidence/source-route.json` | Focused source/installed identities and observations | VERIFIED | Records exact profile, fixture, each source fixture/observation, package and installed isolation. |
| `evidence/qualification-manifest.json` | Hash-bound evidence inventory | VERIFIED | 62 unique expected artifact paths; all hashes and identities validated. |

The scoped GSD artifact check passed all 3 declared artifacts.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `scripts/source-worktree-fingerprint.sh` | `tests/installed-consumer/relocate-gabbaboy.sh` | Captured commit/fingerprint environment values | WIRED | The runner sources the fingerprint helper, checks the expected commit and fingerprint before the route, then recomputes and checks both before accepting its report. |
| `tests/installed-consumer/gabbaboy_session.c` | `evidence/source-route.json` | Consumer observations and focused CTest evidence | WIRED | Public API calls and literal assertions produce the markers captured in the source log; the retained route record names each fixture and observation. The final manifest verifier checks those claims against inventory, JUnit and log evidence. The consumer does not write the JSON directly. |
| `tests/installed-consumer/relocate-gabbaboy.sh` | `04-QUALIFICATION.md` | Successful run marker, installed report, isolation and artifact identities | WIRED | The runner emits the report path and digest; the retained CMake validator accepted the actual report, and the report documents the same package, result and isolation facts. |

The generic GSD key-link matcher returned three lexical “target not referenced” results. Manual tracing confirmed the indirect source-log/report handoffs above; no unconnected evidence path was found.

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| Public consumer checks | Video, PCM, logical input, battery RAM | Fresh GabbaBoy guest execution through LibFuturo public APIs | Yes; compared with literal oracle values and checkpoints | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Fresh source consumer | Retained source CTest inventory, JUnit and verbose log; exit 0 | 3/3 positives passed | PASS |
| Fault rejection | Retained focused control inventory, JUnit and verbose log; exit 0 | 4/4 controls passed | PASS |
| Relocated SDK consumer | Retained outer CTest result and nested installed inventory/JUnit/log | Outer route passed; all 41 installed cases passed | PASS |
| Evidence integrity and actual report acceptance | `python3 build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/verify-qualification.py .planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json`; `cmake -P build/macos-player-qualification/libfuturo-macos-player-04.kvV03vgb/validate-installed.cmake` | Both passed in this verification | PASS |

### Probe Execution

No `scripts/*/tests/probe-*.sh` probes are declared by this phase. The phase’s CTest checks and evidence validators are recorded above.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| QUAL-01 | 04-01-PLAN.md | Reproducible exact-source/profile qualification with package, fixture, consumer and result identities | SATISFIED | Current-tree fingerprint matches both route identities; manifest and report validators pass. |
| VERIFY-04 | 04-01-PLAN.md | Independent battery fixture and input/video/stereo-audio proof through source and relocated installed consumers | SATISFIED | Independently decoded fixture, literal source observations, corresponding installed observations, oracle controls and isolation proof pass. |

No Phase 4 requirements are orphaned.

### Test Quality Audit

| Test File | Linked Requirement | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---|---|---|
| `tests/installed-consumer/gabbaboy_session.c` with `gabbaboy_oracle.h` | VERIFY-04 | Yes | 0 | No | Behavioral and literal-value | PASS |
| Source/installed CTest registrations and relocation runner | QUAL-01, VERIFY-04 | Yes | 0 | No | Identity, process, inventory and behavioral | PASS |
| `tests/gabbaboy_result_controls.cmake` and package/result controls | QUAL-01 | Yes | 0 | No | Rejection behavior | PASS |

No disabled requirement-linked tests or circular expected-value generation were found. The expected video/audio/input/media observations are literal oracles, separate from the consumer’s measured output.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No unresolved TODO/FIXME/TBD/XXX markers, stubs, or disabled linked tests found | — | — |

### Human Verification Required

N/A — this is a qualification/foundation phase with no user-facing application flow. All phase criteria are verified by the fresh consumer runs and retained evidence.

### Verification Notes

- The qualification report initially used the manifest creation timestamp, `01:20:05Z`, as the attempt start. I corrected it to `00:54:44Z`, matching both the retained toolchain and source-route records. The manifest does not hash the Markdown report; its SHA-256 remains `9b7cc90aa8e010fc6a310df574f1d2bce36a4b123a79f4a6217c7e2ffe35dba0`, and the manifest and installed-report validators still pass.
- Scope is the generated DMG software route on macOS arm64. This does not establish named-game compatibility, hardware behavior, other platforms, or release readiness.
- Decision coverage was skipped because the phase CONTEXT has no trackable decisions.

### Gaps Summary

None. All three roadmap success criteria and both Phase 4 requirements are satisfied. Phase 5’s roadmap dependency is clear to advance after this verification is recorded.

---

_Verified: 2026-11-20T01:37:55Z_
_Verifier: gsd-verifier_
