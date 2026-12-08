---
phase: 07-exact-a78-and-dmg-consumer-qualification
verified: 2026-12-08T17:48:07Z
status: passed
score: 8/8 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/milestones/v1.3-phases/07-exact-a78-and-dmg-consumer-qualification/07-01-PLAN.md
  - .planning/workstreams/macos-player/milestones/v1.3-phases/07-exact-a78-and-dmg-consumer-qualification/07-01-SUMMARY.md
  - .planning/workstreams/macos-player/milestones/v1.3-phases/07-exact-a78-and-dmg-consumer-qualification/07-02-PLAN.md
  - .planning/workstreams/macos-player/milestones/v1.3-phases/07-exact-a78-and-dmg-consumer-qualification/07-02-SUMMARY.md
  - CMakeLists.txt
  - cmake/ExpectGabbaBoyOracleFailure.cmake
  - cmake/ExpectMuhtariOracleFailure.cmake
  - scripts/check-linux-api7-profile-consumers.sh
  - scripts/source-worktree-fingerprint.sh
  - scripts/validate-linux-api7-qualification.py
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/gabbaboy_session.c
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/relocate-linux-denied-stage.sh
covered_digest: "v4:sha256:327ae613ea59e5295a30eaf96c59af3d507650a7917b6a2f0f6baaf3e352e506"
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

**Verified:** 2026-12-08T17:48:07Z
**Status:** passed
**Refresh mode:** Initial-mode verification refresh; the previous passed report had no `gaps:` section.

## Goal Achievement

Acceptance is evaluated against the archived [v1.3 roadmap](../v1.3-ROADMAP.md) and [v1.3 requirements](../v1.3-REQUIREMENTS.md). The December 6 qualification is preserved as historical evidence for the exact source and toolchain it records. This refresh did not run tests or native applications, and it does not claim that Phase 13 freshly requalified Phase 07.

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A fresh build identifies Muhtari 0.10.0/API 7 and GabbaBoy 0.3.0 at the selected source revisions. | ✓ VERIFIED | The archived [qualification report](07-QUALIFICATION.json) records source commit `621411def5e40d03318d14dd1509221a468978ec`, selected-input fingerprint `cec338fe013184455d1cd5dae18fd8fc29908a92625f7655258d19142d678e51`, Muhtari commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, and GabbaBoy commit `a3f3390451f9a893aa47475f15a722ada86daaa6`. Both route reports bind API 7 and the expected profile/configuration tuple. |
| 2 | Source and relocated installed consumers exercise generated fixtures against independent behavior oracles. | ✓ VERIFIED | The saved [A78 route evidence](evidence/linux-api7-a78-20261206T172720Z-33327/) records 4/4 source and 4/4 relocated tests. The saved [DMG route evidence](evidence/linux-api7-dmg-20261206T172804Z-72100/) records 7/7 in both routes. The qualification report binds each fixture digest across source and relocated consumers. |
| 3 | Wrong profile/configuration, malformed or unsupported content, contradictory results, and original-prefix access are refused without filename-based identity. | ✓ VERIFIED | The saved route logs and JUnit reports contain the selected refusal and boundary cases. The relocated adapter checks moved package/fixture access and denied checkout, source-build, and original-stage paths. The report validator cross-checks route identities and rejects contradictory evidence; these are recorded outcomes, not reruns in this refresh. |
| 4 | The report binds source, package, fixture, consumer binaries, toolchain, target, tests, and both profile outcomes. | ✓ VERIFIED | `07-QUALIFICATION.json` binds those identities for both runs. The records identify Ubuntu 24.04 x86_64 under local `linux/amd64` Docker emulation, with toolchain image `sha256:41af4faa1fb80ece04cf401bb607c70b906f75b1bed2e04035ef57d1b7d46d91`. |
| 5 | The Linux target and path-denial boundary are proven before pinned-source fetch/build; unsupported targets stop the route. | ✓ VERIFIED | The qualification driver’s preflight precedes source work. The saved per-run preflight records show the selected local Docker context, target, and path controls; the relocation adapter applies network-disabled, read-only, dropped-capability constraints. |
| 6 | A78 source and relocated consumers use the same run-owned fixture bytes and independent oracle, without treating its label as identity. | ✓ VERIFIED | The A78 report records a 16,512-byte fixture with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`, matched across both routes. Current source still wires the optional fixture path through the API 7 test target and installed consumer. |
| 7 | A78 makes no media/battery save claim; DMG media support is limited to the selected generated cartridge and exact battery extent, with save-file lifecycle unclaimed. | ✓ VERIFIED | The saved A78 result reports default media copy/import unsupported with no output mutation. The DMG report records the selected 32,768-byte fixture and 8,192-byte media extent. It does not claim save-file lifecycle behavior. |
| 8 | All 11 approved public C API coverage rows link to tests or retain explicit unsupported/unrun status. | ✓ VERIFIED | The archived [coverage matrix](07-COVERAGE.md) records the 11 rows and their supporting cases or explicit result status. |

**Score:** 8/8 must-haves verified against the archived v1.3 acceptance baseline.

## Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `scripts/check-linux-api7-profile-consumers.sh` | Exact A78/DMG source and relocated routes, with bounded preflight and identity capture | ✓ VERIFIED | Current script contains the profile-specific selection, source pins, fixture comparison, and saved-evidence capture paths. Historical results are in the two dated evidence directories. |
| `tests/installed-consumer/relocate-linux-denied-stage.sh` | Installed-package consumer isolated from source/build/original staging paths | ✓ VERIFIED | The current adapter positively checks the moved package and fixture, denies original prefixes, and runs the relocated package tests in the restricted container. |
| `scripts/validate-linux-api7-qualification.py` | Cross-check the recorded identities and outcomes | ✓ VERIFIED | The validator checks both profile records, route inventories, fixture/package/archive/binary identities, and source/preflight bindings. The December 6 report records successful validation. |
| `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` | Wire source and installed-consumer tests to the selected profiles | ✓ VERIFIED | API 7 source tests remain registered; the installed consumer selects the pinned core version and revision. The current shared CMake files have additional changes, including optional A78 fixture input; those current inputs were not requalified by the historical run. |
| `tests/installed-consumer/muhtari_session.c`, `gabbaboy_session.c` | Public API consumers, fixture checks, independent oracles and expected refusals | ✓ VERIFIED | Both implementations contain the profile checks, generated fixture/oracle paths, and refusal cases. Historical result records identify the exact tested source. |
| `07-QUALIFICATION.json`, `07-QUALIFICATION.md`, `07-COVERAGE.md` | Machine-readable identity chain, readable qualification record, and C API coverage | ✓ VERIFIED | The JSON and linked route evidence preserve the December 6 identities and outcomes; the coverage matrix remains aligned with the archived contract. |

## Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| Pinned core selection | API 7 source consumers | CMake version/revision checks and source route | ✓ VERIFIED | The saved A78 and DMG records bind the expected commits, profile IDs, configuration IDs, and API revision. |
| Installed LibFuturo package | Relocated consumer | Move package, mount fixture allowlist, deny original prefixes, configure/build/test | ✓ VERIFIED | Both dated route records preserve package metadata, linked archive identities, and passing relocated inventories. |
| Fixture builders and independent oracles | Public API consumer outputs | Generated fixture bytes, API input/advance/video/audio/media assertions | ✓ VERIFIED | Fixture source hashes, matched route fixture digests, and recorded consumer results are present in the reports. |
| Route and preflight evidence | `07-QUALIFICATION.json` | Identity and result validator | ✓ VERIFIED | The final report contains matching run IDs, source identities, route statuses, and target/toolchain data. |

## Data-Flow Trace

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| A78 route | 16,512-byte generated fixture | Project fixture builder and run-owned fixture | Yes; matching digest recorded across source/relocated routes | ✓ FLOWING |
| DMG route | 32,768-byte generated cartridge fixture | Project fixture builder and run-owned fixture | Yes; matching digest and 8,192-byte selected battery extent recorded | ✓ FLOWING |
| Consumer results | Guest progress, video/audio output, media capability | Pinned cores through public LibFuturo APIs | Yes; historical CTest/JUnit and logs record test outcomes | ✓ FLOWING |
| Qualification report | Package, core, fixture, binary, toolchain, and run identities | Saved manifests, logs, JUnit, archive maps, source fingerprint | Yes; report validator bound these fields for both profiles | ✓ FLOWING |

## Behavioral Spot-Checks

| Behavior | Evidence | Result | Status |
|---|---|---|---|
| A78 source and relocated consumers | Saved December 6 CTest/JUnit evidence; 4/4 per route | Passed in the historical run; not rerun during this refresh | ✓ PASS (historical) |
| DMG source and relocated consumers | Saved December 6 CTest/JUnit evidence; 7/7 per route | Passed in the historical run; not rerun during this refresh | ✓ PASS (historical) |
| Contradictory identity/result controls | Saved December 6 qualification/validation records | Recorded as rejected; not rerun during this refresh | ✓ PASS (historical) |

## Probe Execution

No `probe-*.sh` is declared by the Phase 07 plans. No probe or test was run during this report refresh.

## Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| QUAL-02 | 07-01, 07-02 | Qualify pinned Muhtari API 7 A78 and GabbaBoy DMG through source and relocated public consumers using generated fixtures, independent oracles, and recorded identities. | ✓ SATISFIED | Historical source and relocated results plus identities are bound in [07-QUALIFICATION.json](07-QUALIFICATION.json). |
| VERIFY-06 | 07-01, 07-02 | Detect wrong profile/configuration, malformed or unsupported content, original-prefix access, and contradictory results without filenames or fixture labels as identity. | ✓ SATISFIED | Saved boundary/refusal outcomes and report identity checks; see the dated route evidence and [07-QUALIFICATION.md](07-QUALIFICATION.md). |

No additional requirement is mapped to Phase 07 in the archived v1.3 requirements.

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| None | — | No debt markers or stub implementation found in the covered implementation files. The grep hits for `return NULL` are ordinary allocation/error exits; “placeholder” names are sentinel output buffers used by boundary checks. | — | No blocker or warning. |

## Human Verification Required

None. The archived Phase 07 acceptance criteria concern source and installed-consumer qualification and are supported by saved automated evidence. This report makes no claim about current Linux requalification, hosted CI, native desktop, physical hardware, or DMG save-file lifecycle.

## Evidence Limits and Current-Source Boundary

The accepted Phase 07 Linux runs remain bound to source commit `621411def5e40d03318d14dd1509221a468978ec` and selected-input fingerprint `cec338fe013184455d1cd5dae18fd8fc29908a92625f7655258d19142d678e51`. The A78 fixture is 16,512 bytes with digest `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`; the DMG fixture is 32,768 bytes with digest `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`. Each run used local Ubuntu 24.04 x86_64 in a pinned `linux/amd64` Docker image under emulation on a `linux/aarch64` daemon.

The current shared CMake and consumer sources have evolved since those runs. Current-source inspection and the scoped review/audit records found no Phase 07 regression or gap, but the changed current checkout has not been freshly Linux-qualified here. A Phase 13 macOS run is not evidence of a new Linux qualification. Hosted CI, native Linux desktop, hardware, DMG save-file lifecycle, and snapshot lifecycle remain outside Phase 07’s evidence.

---

_Verified: 2026-12-08T17:48:07Z_
_Verifier: Codex, based on archived v1.3 acceptance criteria, current source inspection, and preserved December 6 run evidence_
