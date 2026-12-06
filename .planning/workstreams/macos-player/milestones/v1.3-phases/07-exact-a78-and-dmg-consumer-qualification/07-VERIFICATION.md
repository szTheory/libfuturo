---
phase: 07-exact-a78-and-dmg-consumer-qualification
verified: 2026-12-06T17:34:46Z
status: passed
score: 4/4 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-01-PLAN.md
  - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-02-PLAN.md
  - .planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification/07-02-SUMMARY.md
  - CMakeLists.txt
  - cmake/ExpectMuhtariOracleFailure.cmake
  - scripts/check-linux-api7-profile-consumers.sh
  - scripts/source-worktree-fingerprint.sh
  - scripts/validate-linux-api7-qualification.py
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/relocate-linux-denied-stage.sh
covered_digest: "v4:sha256:a2c8bba253a89824fdb1abfa165e6257de615552d939cb841b08f36c4ba0d946"
behavior_unverified: 0
overrides_applied: 0
human_verification: []
decision_coverage:
  total: 0
  honored: 0
  not_honored: []
---

# Phase 7: Exact A78 and DMG Consumer Qualification Verification

**Phase Goal:** A host author can install and use the exact public LibFuturo package for both selected profiles without relying on the source or build tree.
**Verified:** 2026-12-06T17:34:46Z
**Status:** passed
**Re-verification:** December 6 local working-tree refresh

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Fresh source and relocated builds identify the pinned Muhtari 0.10.0/API 7 A78 profile and GabbaBoy 0.3.0 DMG profile at their recorded core revisions. | ✓ VERIFIED | [Qualification report](07-QUALIFICATION.json) binds working-tree base revision `621411def5e40d03318d14dd1509221a468978ec`, current selected-input fingerprint, core revisions, profile/configuration tuples, package metadata and archives to the final A78/DMG runs. |
| 2 | The relocated installed consumers exercise generated fixtures against independent input, guest-progress, video and audio oracles and report only profile-supported persistence behavior. | ✓ VERIFIED | The final [A78 JUnit reports](evidence/linux-api7-a78-20261206T172720Z-33327/) contain four passing source and four passing relocated tests; [DMG reports](evidence/linux-api7-dmg-20261206T172804Z-72100/) contain seven and seven. Fixture digests match across each route. A78 default media copy/import return unsupported without output mutation; DMG in-memory media is scoped to the generated 32 KiB cartridge and 8 KiB extent. No save-file lifecycle is claimed. |
| 3 | Profile/configuration, malformed or unsupported content, contradictory result, and original-prefix access controls are rejected without using fixture labels as identity. | ✓ VERIFIED | Exact refusal and boundary CTests pass in both routes. The relocated probes read only moved package/fixture inputs and deny checkout, source build, and original stage. Ten validator mutation controls reject source, fingerprint, profile, package, fixture, binary, target, result, and latest-attempt contradictions. The latest-attempt negative control gives an older passing run a later filesystem mtime; UTC run-start ordering still selects and rejects the newer unsupported attempt. |
| 4 | The machine report binds both profiles' source, package, fixture, consumer binaries, toolchain, target, tests and outcomes. | ✓ VERIFIED | [Machine report](07-QUALIFICATION.json) carries source commit and recomputed selected-input fingerprint; exact core and profile identities; fixture and builder/oracle digests; source/relocated package metadata, archive maps and binary hashes; target/toolchain/preflight; run-bound test inventories and results. The validator passed after both final runs. |

**Score:** 4/4 truths verified (0 behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `scripts/check-linux-api7-profile-consumers.sh` | Exact isolated source and relocated routes, run inventory and evidence capture | ✓ VERIFIED | Contains profile-specific routes, strict CTest/JUnit inventories, path checks and run records. Fresh selected A78 and DMG invocations passed. |
| `tests/installed-consumer/relocate-linux-denied-stage.sh` | Relocated consumer path-denial boundary | ✓ VERIFIED | The route log records positive package/fixture reads and denied checkout/build/original-stage reads. |
| `scripts/validate-linux-api7-qualification.py` | Contradiction-resistant report validator | ✓ VERIFIED | Recomputes source fingerprint, binds run and preflight IDs, orders attempts by UTC run-start IDs, and rejects the late-finishing older-pass control. Python 3.8 compatibility was reviewed. |
| `tests/installed-consumer/muhtari_session.c` and `gabbaboy_session.c` | API 7 consumer behavior, expected outcomes and refusals | ✓ VERIFIED | Fresh source and relocated JUnit inventories prove the exact selected scenarios; the A78 default-media refusal is exercised in both routes. |
| `07-QUALIFICATION.json`, `07-QUALIFICATION.md`, `07-COVERAGE.md` | Auditable evidence and 11-row API coverage | ✓ VERIFIED | Final report and coverage entries preserve unsupported, unrun, and profile-scoped results. |
| `07-REVIEW.md` | Scoped code review | ✓ VERIFIED | The review found an emulation-only validator guard. The fix passed focused re-review and the final emulated checks. |

The GSD `verify.artifacts`/`verify.key-links` helpers returned an empty `must_haves` parse for the plan files, so this report checks the declared paths and wiring directly instead of treating that empty tool result as a pass.

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `CMakeLists.txt` and pinned core probe configuration | API 7 source consumer targets | Fresh source build and exact target/test selection | ✓ VERIFIED | The current reports identify exact Muhtari/GabbaBoy revisions and source CTest inventories. |
| Installed LibFuturo CMake package | Relocated A78/DMG consumer | Move package, fixture allowlist, deny original prefixes, configure/build/run | ✓ VERIFIED | Both run records preserve matching package/archive identities and successful relocated test results. |
| `muhtari_session.c` / `gabbaboy_session.c` | Independent fixtures and oracles | Generated fixture inputs, literal/derived output checks, exact refusal tests | ✓ VERIFIED | Fixture builder/oracle source digests are bound by report; test sources implement the checks. |
| Route evidence and run-scoped preflight | `07-QUALIFICATION.json` | Validator identity checks, current fingerprint recomputation, mutation controls | ✓ VERIFIED | Report status is `passed`; run IDs, preflight IDs and target fields match; all ten controls are rejected. |

### Data-Flow Trace

| Artifact | Data variable | Source | Produces real data | Status |
|---|---|---|---|---|
| A78 consumer route | Generated A78 bytes | Project-owned fixture builder, also materialized as a run-owned fixture | Yes; exact 16,512-byte digest is matched across both routes | ✓ FLOWING |
| DMG consumer route | Generated DMG ROM and battery extent | Project-owned generated fixture plus independent oracle expectations | Yes; exact 32,768-byte fixture and 8,192-byte media extent are checked | ✓ FLOWING |
| Consumer outputs | Progress, indexed video, PCM/audio, and media results | Pinned core through the public installed API | Yes; tests compare expected values and exact result fields | ✓ FLOWING |
| Machine qualification report | Core/package/toolchain/test identities and route outcomes | Run manifests, JUnit/logs, package maps and recomputed source fingerprint | Yes; current report validator cross-checks the chain | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command/evidence | Result | Status |
|---|---|---|---|
| Exact A78 source and relocated consumers | `scripts/check-linux-api7-profile-consumers.sh --profile a78`; final run `linux-api7-a78-20261206T172720Z-33327` | Four source and four relocated JUnit cases passed; fixture and package identities match. | ✓ PASS |
| Exact DMG source and relocated consumers | `scripts/check-linux-api7-profile-consumers.sh --profile dmg`; final run `linux-api7-dmg-20261206T172804Z-72100` | Seven source and seven relocated JUnit cases passed; fixture, battery extent and package identities match. | ✓ PASS |
| Report contradictions and newest-attempt ordering | `scripts/check-linux-api7-profile-consumers.sh --validate-evidence`; validator negative controls | Ten contradiction controls rejected, including newer unsupported attempt when the older passing run has later mtimes. | ✓ PASS |

### Probe Execution

No `probe-*.sh` is declared by the Phase 7 plans and no conventional Phase 7 probe was found. The canonical profile route and its validator provide the executable evidence above.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| QUAL-02 | 07-01, 07-02 | Fresh source and relocated installed consumers qualify exact A78/DMG pins with generated fixtures, independent oracles and recorded identities. | ✓ SATISFIED | Both exact routes passed; see [machine report](07-QUALIFICATION.json) and [coverage matrix](07-COVERAGE.md). |
| VERIFY-06 | 07-01, 07-02 | Reject wrong identity, malformed/unsupported input, stale/original-prefix access and contradictory results without filename-based identity. | ✓ SATISFIED | Refusal tests, relocated path probes and ten report mutation controls pass; see final [review](07-REVIEW.md). |

There are no additional Phase 7 requirements mapped outside the two plans.

### Test Quality Audit

| Test File | Linked Requirement | Active | Skipped | Circular | Assertion Level | Verdict |
|---|---|---:|---:|---:|---|---|
| `tests/installed-consumer/muhtari_session.c` plus A78 oracle/fixture helpers | QUAL-02, VERIFY-06 | 4 source / 4 relocated cases passed | 0 | No; the fixture builder is separate from the LibFuturo consumer and expected output checks use independent oracle values | Behavioral/value | PASS |
| `tests/installed-consumer/gabbaboy_session.c` plus DMG oracle/fixture helpers | QUAL-02, VERIFY-06 | 7 source / 7 relocated cases passed | 0 | No; expected frame, audio, guest progress and battery-byte values are independently derived or literal | Behavioral/value | PASS |

**Disabled tests on requirements:** 0. **Circular expected-value patterns:** 0. **Insufficient assertions:** 0.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK`, or placeholder markers in the reviewed Phase 7 implementation set. | — | No blocker or warning. |

### Human Verification Required

N/A — this is a consumer-qualification and evidence phase with no user-facing interface. Its acceptance criteria are programmatically verifiable. Native Ubuntu desktop checks have separate Phase 8 and Phase 10 records.

### Decision Coverage

The Phase 7 context has no trackable decisions; GSD's decision-coverage check reports `total: 0`, `honored: 0`, and no unhonored items.

### Evidence Limits

The test inputs include working-tree changes. The base revision and selected build-input digest together identify the tested inputs. Copied receipts exercised native Docker metadata acceptance and contradictory-mode rejection. Live consumer execution used emulation. The original receipt remains available for its tested inputs. [November 22 machine report](evidence/07-QUALIFICATION-2026-11-22.json)

This proves local source and relocated package behavior for the selected profiles on Ubuntu 24.04 x86_64 in a pinned local Docker `linux/amd64` image under emulation on the `linux/aarch64` Docker Desktop daemon. It does not prove native Ubuntu desktop behavior, hosted CI, physical hardware, DMG save-file lifecycle, or snapshot lifecycle. These remain explicitly unrun; no broader platform claim follows.

---

_Verified: 2026-12-06T17:34:46Z_  
_Verifier: Codex, using the verifier checkpoint and the saved test receipts_
