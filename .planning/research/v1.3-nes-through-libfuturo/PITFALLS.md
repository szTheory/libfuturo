# Pitfalls Research

**Domain:** Released native emulator-core package and gameplay-route qualification
**Researched:** 2026-11-03
**Confidence:** MEDIUM

## Critical Pitfalls

### 1. Mistaking an existing release for the gated candidate

**What goes wrong:** The current public release is selected because it has downloadable libraries, even though the required candidate profile, licensed scenario or CI receipt has not been shown.

**Why it happens:** A release tag and asset digests look like sufficient provenance at a glance.

**How to avoid:** Treat the v0.1.12 release record only as a baseline. Require the exact candidate package/source/build identity, profile, scenario digest/terms and exact-candidate plus resulting-main CI evidence before a version-specific pin.

**Warning signs:** A requirement or plan names the candidate tag without linking the complete receipt; a green local build is described as satisfying upstream CI.

**Phase to address:** Candidate-independent gate definition first; integration only after the gate is evidenced.

### 2. Conflating source revision, package digest and profile identity

**What goes wrong:** The report names one commit but actually runs another archive or profile, so the claimed behavior cannot be reproduced from the release identity.

**Why it happens:** The current adapter uses a source revision string as its build ID, while a released package adds separately identifiable bytes and build metadata.

**How to avoid:** Record and verify the release tag, source/build identity, asset digest, profile ID/revisions and scenario digest as separate values. Do not infer artifact provenance from `target_commitish` alone.

**Warning signs:** Evidence contains only a branch/tag or only a local build ID; no downloaded asset digest is checked.

**Phase to address:** Receipt and package validation before consumer execution.

### 3. Reusing the current Nesturbator profile's timing assumptions

**What goes wrong:** The host invents wall-clock cadence or carries old frame/video/audio fields into a newer profile.

**Why it happens:** `nesturbator-ntsc-v1` is already supported in source, and “NTSC” suggests familiar values.

**How to avoid:** Read fields from the accepted released profile. If cadence is absent, keep execution manually stepped or leave pacing unresolved. Treat current adapter fields as old implementation evidence only.

**Warning signs:** Hard-coded old profile ID, pixel format, rate, API/behavior revision or guest-tick interpretation appears in a v1.3 plan before receipt review.

**Phase to address:** Profile discussion and adapter integration after gate.

### 4. Using the core or upstream runner as its own oracle

**What goes wrong:** A successful runner exit or self-reported game state is accepted as proof that the LibFuturo input/output route is correct.

**Why it happens:** The runner is readily available and may share code or assumptions with the emulator under test.

**How to avoid:** The receipt identifies the licensed scenario; a separate LibFuturo-owned oracle specifies the input sequence and expected observable progress/output. Calibrate it with a deliberate wrong-result control.

**Warning signs:** Expected values are parsed from the same run being judged, or only an exit code/frame count is checked.

**Phase to address:** Oracle design and consumer acceptance.

### 5. Losing the installed-consumer boundary

**What goes wrong:** The consumer accidentally links a build-tree library, source path or staged file while passing on the developer machine.

**Why it happens:** CMake package discovery and runtime search paths can find ambient artifacts.

**How to avoid:** Reuse the relocation harness: assert package config, headers and libraries resolve under the moved prefix; make the original source/build/stage inaccessible during the consumer run; reject unexpected dependencies.

**Warning signs:** The report omits resolved paths or the original checkout remains readable during runtime proof.

**Phase to address:** Installed-consumer proof.

### 6. Treating fixture access as permission

**What goes wrong:** A binary is copied into source, tests or release evidence without the rights needed to redistribute it.

**Why it happens:** A scenario can be available to the core maintainer without being available for public test redistribution.

**How to avoid:** Require exact fixture digest, license/permission terms and notices in the release receipt. Store only what those terms permit; do not replace the selected fixture with a commercial ROM.

**Warning signs:** License fields are missing, the package and scenario identities are separate, or notices cannot be traced to the tested bytes.

**Phase to address:** Gate review before any fixture is downloaded or tracked.

## “Looks Done But Isn’t” Checklist

- [ ] A release exists — verify it is the selected release and includes the required profile/scenario receipt.
- [ ] A package archive has a checksum — verify the exact downloaded bytes and link them to source/build/profile identities.
- [ ] A runner passes — verify the independent LibFuturo gameplay oracle and wrong-result control.
- [ ] A consumer runs — verify it ran from the relocated install without checkout, build or stage access.
- [ ] The host closes — verify orderly teardown and child process exit on success and failure paths.

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| Gate bypass / wrong package | Candidate-independent gate phase; repeat at integration entry | Receipt validator rejects missing or mismatched identity and missing upstream results. |
| Profile assumption drift | Released-profile integration phase | Test outputs, limits and timing against receipt values; absent cadence cannot generate timed pacing. |
| Oracle dependence | Gameplay proof phase | Normal run passes; a changed expected result is rejected by the same comparator. |
| Relocation leakage | Installed-consumer phase | Resolved paths stay under the moved prefix while original paths are inaccessible. |
| Fixture licensing mismatch | Before fixture acquisition/use | Receipt terms and fixture digest match the tested bytes and tracked notices. |

## Sources

- [Official latest-release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest) — release metadata baseline; not evidence of the candidate gate.
- `cmake/NesturbatorProbe.cmake` — existing source revision/worktree checks.
- `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/CMakeLists.txt` — existing relocation checks.
- `docs/nesturbator-profile.md` and `tests/installed-consumer/nesturbator_session.c` — current profile and generated diagnostic oracle.
- Accepted gate and evidence requirements, now recorded in `.planning/PROJECT.md` and `.planning/PRODUCT-ROADMAP.md`.

---
*Pitfalls research for: v1.3 NES Through LibFuturo*
*Researched: 2026-11-03*
