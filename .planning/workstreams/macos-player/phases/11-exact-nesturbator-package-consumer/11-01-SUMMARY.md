---
phase: 11-exact-nesturbator-package-consumer
plan: '01'
subsystem: build
tags: [cmake, macos, nesturbator, package-consumer]

# Dependency graph
requires: []
provides:
  - Exact digest-pinned Nesturbator v0.1.15 macOS arm64 package build route.
  - Relocated installed public consumer with identity and substitution refusal checks.
  - Sanitized local evidence for the follow-on macOS player phase.
affects: [macos-player-phase-12, nesturbator-package-adoption]

# Actuals measured from the persisted plan ledger and realized task commits.
actuals:
  tokens: 24540
  tasks: 3
  commits: 3
commits: 3
plan_head_before: 9ad46cfb0afac96f12111b810333a8da8b02e0e9
plan_head_after: 81cf9b7c94bf78512b532b8a117f691abf69a648

# Tech tracking
tech-stack:
  added: []
  patterns: [digest-pinned native package import, isolated relocated CMake consumer]
key-files:
  created:
    - cmake/NesturbatorReleasePackage.cmake
    - scripts/check-nesturbator-archive-architecture.sh
    - scripts/check-nesturbator-package.sh
    - tests/installed-consumer/nesturbator-package/CMakeLists.txt
    - tests/installed-consumer/nesturbator-package/session.c
    - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/evidence/exact-package-consumer.json
  modified:
    - CMakeLists.txt
    - cmake/libfuturoConfig.cmake.in
    - docs/nesturbator-profile.md
key-decisions:
  - "Keep the v0.1.15 macOS arm64 route experimental; formal NES support still requires a later receipt-bearing immutable release and independent LibFuturo qualification."
  - "Use only system tools and the public CMake consumer boundary; add no package dependencies or upstream changes."
patterns-established:
  - "Verify the exact archive before extraction and rehash a private copy before CMake consumes it."
  - "Publish sanitized evidence only after positive and negative controls pass and task scratch is cleaned."
requirements-completed: [PKG-01, PKG-02]

# Coverage metadata
coverage:
  - id: D1
    description: "The exact v0.1.15 archive builds and installs for native macOS arm64 with provider files and imported archive bound to the pinned identity."
    requirement: PKG-01
    verification:
      - kind: integration
        ref: "scripts/check-nesturbator-package.sh --verify; archive SHA-256, size, tag commit, layout, and arm64 checks"
        status: pass
    human_judgment: false
  - id: D2
    description: "A fresh public consumer links and runs from the moved prefix, while wrong identity, architecture, replacement, foreign-target, and stale-path controls refuse at their intended stages."
    requirement: PKG-02
    verification:
      - kind: integration
        ref: "scripts/check-nesturbator-package.sh --verify --evidence <fresh path>; canonical record at evidence/exact-package-consumer.json"
        status: pass
    human_judgment: false

# Metrics
duration: 64min
completed: 2026-12-07
status: complete
---

# Phase 11 Plan 01: Exact Nesturbator Package Consumer Summary

**The exact Nesturbator v0.1.15 package now builds through an experimental macOS arm64 route and passes a relocated public LibFuturo consumer.**

## Performance

- **Duration:** 64 minutes
- **Started:** 2026-12-07T02:08:26Z
- **Completed:** 2026-12-07T03:12:51Z
- **Tasks:** 3
- **Files modified or created:** 9

## Accomplishments

- Pinned the Nesturbator v0.1.15 macOS arm64 ZIP at 126,460 bytes and SHA-256 `886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c`; checked the v0.1.15 tag commit, exact package layout, and arm64 archive architecture before use.
- Added an explicit experimental CMake package route and installed-prefix checks for provider files, package metadata, and both imported archives.
- Built a generated 24,592-byte Apache-2.0 NROM in the consumer process and ran it through the installed public API after moving the prefix and denying checkout, build-tree, and original-stage access.
- Recorded the verified profile and output facts in [the sanitized evidence record](evidence/exact-package-consumer.json) and documented the v0.1.15 route in [the profile guide](../../../../../docs/nesturbator-profile.md).

## Verification

The final command, `bash scripts/check-nesturbator-package.sh --verify --evidence <fresh evidence path>`, passed after the task commits. Its result was atomically refreshed into the canonical evidence file only after the full route succeeded and temporary scratch was removed. The command verified:

- The relocated consumer loaded the generated NROM, sampled input, advanced four complete frames, and observed the expected input-dependent RGB24 colors and 798-sample silent PCM output. The RGB row padding and unused audio tail stayed unchanged.
- The installed profile reports API 1, behavior revision 10, state format 4, maximum content of 64 MiB, frame work quantum 1, input mask `0x0000ffff`, and undeclared `0/0` host cadence. The package's declared NTSC rate is 39,375,000/655,171 frames per second.
- The moved prefix supplied both `libfuturo::libfuturo` and `nesturbator::nesturbator` archives. The isolation probes denied the checkout, package build directory, and original stage to the consumer.
- Every deliberate control passed: modified exact-named ZIP, native arm64 architecture positive, synthetic x86_64 architecture refusal, altered provider metadata, replaced colocated provider archive, legacy LibFuturo config, foreign preloaded target, and stale imported location. Ambient and redirected provider configs were not selected.
- `bash -n`, embedded Python syntax checks, and the task-owned whitespace checks passed. The final driver cleanup removed its private run directory and temporary evidence file.

The standard code review found two warnings, both fixed in follow-up commits: evidence destinations are now canonicalized and checked before directory creation (`7f243e9`), and the public consumer asserts that cumulative frame units advance on every successful frame (`2e23de0`). The escaped-path control refused before creating an out-of-tree directory. The full package and relocated-consumer gate passed again after both fixes; [refreshed evidence](evidence/exact-package-consumer.json) binds that run to commit `2e23de023c70fc2dde1811e13545bfb1482c94e2`. The follow-up standard review is clean; see [review](11-REVIEW.md) and [fix report](11-REVIEW-FIX.md).

## Task Commits

1. **Task 1: Add exact package route** — `cb005b3` (`feat`)
2. **Task 2: Verify relocated consumer and refusal controls** — `171651e` (`test`)
3. **Task 3: Record package profile and evidence** — `81cf9b7` (`docs`)

## Files Created or Modified

- `CMakeLists.txt` and `cmake/NesturbatorReleasePackage.cmake` — opt-in exact package route, digest/layout/architecture checks, and native import.
- `cmake/libfuturoConfig.cmake.in` — validates installed package identity, pinned provider files, and colocated target paths.
- `scripts/check-nesturbator-package.sh` and `scripts/check-nesturbator-archive-architecture.sh` — bounded acquisition, relocation, refusal controls, attestation check, and evidence capture.
- `tests/installed-consumer/nesturbator-package/` — generated fixture and consumer assertions through the public API.
- `docs/nesturbator-profile.md` and `evidence/exact-package-consumer.json` — observed profile facts, limits, and sanitized run record.

## Decisions Made

- The archive is digest-pinned for local experimental use. Its source tag resolves to `9bc313fcf4e128fb1655ec2d68759f0f33a82734`, but that does not independently bind the ZIP to the source.
- v0.1.15 declares `candidate-only` qualification and `release_binding=pending`; `docs/provider-ntsc-release.json` is absent. The GitHub CLI verifier returned `unavailable` with `gh-verifier-could-not-confirm`, so no artifact attestation claim is made.
- The source-based v0.1.12 profile and qualification records remain scoped to their existing route. This package experiment does not claim broad NES compatibility or formal NES support.
- No additional dependency, upstream write, player-app change, or ROM file was introduced.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Made refusal matching robust to wrapped CMake diagnostics.**
- **Found during:** Task 2
- **Issue:** CMake wrapped intended refusal text across lines, causing a false negative in the control harness.
- **Fix:** Normalize log whitespace before matching the complete intended reason and reject timeout or cleanup exit codes as control success.
- **Files modified:** `scripts/check-nesturbator-package.sh`
- **Verification:** The final full verification passed every refusal control.
- **Committed in:** `171651e`

**2. [Rule 2 - Evidence integrity] Bound evidence to deterministic consumer and LibFuturo source identities.**
- **Found during:** Task 3
- **Issue:** The first evidence draft conflated the provider tag commit with LibFuturo HEAD, and a consumer source digest included random scratch paths.
- **Fix:** Record provider tag and LibFuturo HEAD separately, hash source contents deterministically including private headers, and publish via a fresh temporary file only after route completion and scratch cleanup.
- **Files modified:** `scripts/check-nesturbator-package.sh`
- **Verification:** Final evidence passed schema/content/privacy checks and records the exact tested source manifest.
- **Committed in:** `171651e`

**3. [Rule 3 - Process limitation] Resolved an evaluation-scope collision with unrelated older workstreams.**
- **Found during:** Task 1
- **Issue:** `evaluation-scope --plan 11-01` found older commits with the same numeric plan ID from unrelated completed workstreams.
- **Fix:** Compared commit dates, subjects, paths, and archived summaries; confirmed this v1.4 Phase 11 had no prior summary or consumer artifacts.
- **Impact:** No product scope changed. The collision is recorded as an execution-process limitation.

**Total deviations:** 3. All remained within the approved package-consumer and evidence scope.

## Issues Encountered

- The default restricted command context could not launch macOS `sandbox-exec`. The exact planned verification ran from the host-capable context while retaining the unchanged child sandbox profile; the child consumer still proved checkout, build-tree, and original-stage denial.
- Phase research was skipped at the maintainer's direction. No research-derived validation was added.
- The working checkout contained unrelated staged and unstaged changes. The task commits used a temporary Git index; the main index was refreshed only for the committed Phase 11 paths. The pre-execution `CMakeLists.txt` snapshot was preserved, and unrelated CMake hunks were excluded from the commit.

## User Setup Required

None.

## Next Phase Readiness

Phase 12 can use the exact package identity and measured public profile in the evidence record. It still owns player-host pacing and host integration. Formal NES support remains gated on a later immutable release with the provider receipt plus independent LibFuturo qualification.

The execution summary is committed. `STATE.md` and `ROADMAP.md` were left unchanged for the parent executor to synchronize, as instructed.

## Self-Check: PASSED

- The phase plan, implementation files, profile guide, and canonical evidence record exist.
- Task commits `cb005b3`, `171651e`, and `81cf9b7` are present in the current branch history.

---
*Phase: 11-exact-nesturbator-package-consumer*
*Completed: 2026-12-07*
