---
phase: 04-gabbaboy-dmg-consumer-qualification
verified: 2026-11-20T23:37:58Z
status: passed
score: 4/4 must-haves verified
covered_files:
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-01-PLAN.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-01-SUMMARY.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-POST-PHASE6-REFRESH.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json"
  - ".planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/source-route.json"
  - "CMakeLists.txt"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/controls.inventory.json"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/controls.junit.xml"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/controls.log"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/manifest-validation-results.json"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/relocation-reports/libfuturo-gabbaboy-relocate.KSKsgrpi/installed-consumer.inventory.json"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/relocation-reports/libfuturo-gabbaboy-relocate.KSKsgrpi/installed-consumer.junit.xml"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/relocation-reports/libfuturo-gabbaboy-relocate.KSKsgrpi/installed-consumer.log"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/relocation-reports/libfuturo-gabbaboy-relocate.KSKsgrpi/installed-route.report"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/relocation-retry.junit.xml"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/relocation-retry.log"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/source.inventory.json"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/source.junit.xml"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/source.log"
  - "build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/verify-qualification.py"
  - "cmake/ValidateGabbaBoyResults.cmake"
  - "scripts/source-worktree-fingerprint.sh"
  - "tests/gabbaboy_result_controls.cmake"
  - "tests/installed-consumer/CMakeLists.txt"
  - "tests/installed-consumer/gabbaboy_session.c"
  - "tests/installed-consumer/relocate-gabbaboy.sh"
covered_digest: "v4:sha256:af8af324a5ca79aa3cad3349bad94bb3a899f8e4bb9d6c4c792f4f625e54f446"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 3/3
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 4: GabbaBoy DMG Consumer Qualification Verification

**Phase Goal:** A LibFuturo adopter can reproduce the exact selected DMG route on the current tree, including from a relocated SDK installation. A passing result is required before DMG app integration starts.

**Verified:** 2026-11-20T23:37:58Z

**Status:** passed
**Re-verification:** Current-source refresh after Phase 6; the prior report had no open gaps.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | A fresh run identifies the exact LibFuturo source and GabbaBoy `v0.3.0` revision `a3f3390451f9a893aa47475f15a722ada86daaa6`, with `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, and binds them to the fixture, installed package, both consumer binaries and both results. | ✓ VERIFIED | Current run `libfuturo-macos-player-04.v20261120T230904Z` records commit `cef893e39ad5e4c5aa9b09bf37059b12bf1f2883`, effective-input fingerprint `4006eba6c44fddd76e58eadd4824028b8e8db7a936e49a1e21ce544ac2e9fe5a`, toolchain, profile, package and build ID. The current source-route record and 82-row manifest bind both distinct arm64 executable hashes, fixture digest, installed package archive, report hash and route results. The independent manifest verifier recomputed the source identity and passed against the live tree. |
| 2 | The generated DMG MBC1 image independently matches the expected 32 KiB/type `$03`/ROM `$00`/RAM `$02` fixture with 8 KiB battery RAM and no RTC; public source and installed consumers pass independent input, 160×144 video, stereo S16 PCM and battery observations. | ✓ VERIFIED | Fixture bytes hash to `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`, matching the fixture README and canonical CMake expected value; the independent byte record confirms header `00/03/00/02`. The exact-source CTest evidence is 3/3, with the four oracle/package/result controls 4/4. The moved installed consumer records 41/41 passing cases; its required DMG cases contain the same literal input, video, stereo-audio and RAM markers. |
| 3 | An independent consumer builds and runs from the relocated SDK with checkout, source-build and original-stage reads denied to its child. | ✓ VERIFIED | The installed route report and its sidecar match the manifest. `outside_read=passed,passed,passed` and `child_read=denied,denied,denied` cover checkout, build and original staging. The retained downstream package-resolution record points to the moved package; the installed report validator accepts its identity, hashes, process facts, inventory and outcomes. |
| 4 | Wrong source/package/fixture identity, mismatched oracles, substituted artifacts, or missing required evidence cannot pass the gate; Phase 5 depends on a passing Phase 4 result. | ✓ VERIFIED | The runner and canonical validator reject wrong core origin/revision, source override, dirty checkout, package/config/archive faults and malformed route evidence. The current controls passed wrong-oracle and battery identity cases. The standard-library manifest verifier checks the expected fixture digest, exact 82-artifact inventory, all hashes and current source identity. Retained mutation controls show a changed digest and removed required source-route row both exit 1. The roadmap explicitly makes Phase 5 depend on fresh passing Phase 4 evidence; the gate passed. |

**Score:** 4/4 must-haves verified (0 present, behavior-unverified)

### Deferred Items

None.

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `04-QUALIFICATION.md` and `04-POST-PHASE6-REFRESH.md` | Procedure, current result, identity and scope | ✓ VERIFIED | The current refresh identifies the run, exact pin/source/toolchain, fixture, both consumer results, isolation, validation and limits. The original qualification remains historical context. |
| `evidence/source-route.json` | Current source and installed route identities and observations | ✓ VERIFIED | Run ID, fixture, profile, source identity, both consumer hashes, literal source cases, installed report and three denied paths agree with the retained run. |
| `evidence/qualification-manifest.json` | Hash-bound current evidence inventory | ✓ VERIFIED | Exact inventory and all 82 artifact hashes passed the current verifier; required digest and missing-row mutations were rejected. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `scripts/source-worktree-fingerprint.sh` | `tests/installed-consumer/relocate-gabbaboy.sh` | Captured commit/fingerprint environment values | WIRED | The attempt exports expected identities; the runner recomputes both before acceptance and refuses mismatch. The exact values agree in retained identity records and the current tree. |
| `tests/installed-consumer/gabbaboy_session.c` | `evidence/source-route.json` | Public-API observations, CTest markers and results | WIRED | The source consumer emits the named input/video/audio/battery observations. The route record's markers and cases match the retained source log and JUnit; the verifier also requires the tracked route JSON to match its retained copy. |
| `tests/installed-consumer/relocate-gabbaboy.sh` | `04-QUALIFICATION.md` | Route report, hash sidecar, isolation, package and test results | WIRED | The runner produces the installed report and sidecar; the canonical validator and manifest bind those outputs to the qualification and its artifact inventory. The generic GSD key-link matcher returned false for all three document handoffs because targets are generated outputs rather than literal source references; manual tracing confirmed the complete flow. |

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| Source and relocated consumer results | Guest input effects, indexed video, stereo signed-16 PCM, MBC1 RAM checkpoints | Pinned GabbaBoy execution through LibFuturo public SDK calls, compared with independent fixture/oracle expectations | Yes; exact current inventories, JUnit and literal markers agree | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Evidence / command | Result | Status |
|---|---|---|---|
| Source route and oracle controls | Retained current-run inventories, JUnit and logs; validated by `python3 build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/verify-qualification.py .../qualification-manifest.json` | 3/3 positives and 4/4 controls passed; source binary is arm64, SHA-256 `c0698c11da4277ad59b820dc2af93e73ddb30f89c8d3b5d476264e8627bfd234` | ✓ PASS |
| Relocated installed consumer | Retained installed inventory, JUnit, log and process facts | 41/41 passed; installed binary is arm64, SHA-256 `6bd68271f74df3a66d39f7c3ef7a9b415dfcc9c4a7251dc3fbff8d5847e1106f`; child reads denied for all three paths | ✓ PASS |
| Installed report and evidence identity | `cmake -P build/macos-player-qualification/libfuturo-macos-player-04.v20261120T230904Z/validate-installed.cmake` | `installed report accepted`; manifest verifier independently passed current source identity and all referenced hashes | ✓ PASS |
| Refusal controls | Retained `manifest-validation-results.json` | Altered digest and removed required route row each exited 1; exact fixture digest and CMake route identity checks are enforced | ✓ PASS |

No consumer suite was rerun during this verification refresh. Current-run evidence is tied to the exact source fingerprint and was revalidated with the fast manifest and installed-report validators.

### Probe Execution

No phase-declared or conventional Phase 4 probe scripts were found.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| QUAL-01 | 04-01-PLAN.md | Reproducible exact-source/profile qualification binds package, fixture, consumers and results and refuses mismatches | ✓ SATISFIED | Current source route, 82-artifact manifest, identity controls and successful rehash validation. |
| VERIFY-04 | 04-01-PLAN.md | Independently checked generated DMG MBC1 battery fixture and input/video/stereo proof through source and relocated installed consumers | ✓ SATISFIED | Expected bytes/header/digest; 3/3 source and 41/41 installed results; current installed isolation evidence. |

No Phase 4 requirements are orphaned.

### Anti-Patterns Found

None. No product source files were changed by the Phase 4 qualification plan; the inspected qualification paths contain no unresolved debt markers, stubs or placeholder implementations.

### Human Verification Required

None. This is a headless consumer qualification. GUI behavior, physical hardware, named-game compatibility, other platforms and release readiness are outside this phase's scope.

### Gaps Summary

None. The three roadmap success criteria and both assigned requirements pass for the generated DMG software route on macOS arm64. This evidence does not qualify CGB behavior, other platforms, physical hardware, app GUI behavior or release readiness.

The first installed-consumer attempt failed before the downstream child ran because the outer command sandbox refused nested `sandbox-exec` (`sandbox_apply: Operation not permitted`). A denied-read probe reproduced that wrapper limitation. The same retained profile was then run with the outer wrapper lifted; the consumer's own child sandbox denied checkout, source-build and original-stage reads, and all 41 installed cases passed. This is a diagnosed runner-environment restriction, not an unresolved product gap.

---

_Verified: 2026-11-20T23:37:58Z_
_Verifier: the agent (gsd-verifier)_
