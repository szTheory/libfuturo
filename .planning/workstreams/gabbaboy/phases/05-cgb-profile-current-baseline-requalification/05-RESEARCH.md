# Phase 5: CGB Profile Current-Baseline Requalification - Research

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** Keep the accepted profile/configuration identifiers and pinned GabbaBoy v0.3.0 CGB-CPU-E software model. The ROM header alone selects native CGB or DMG-compatibility behavior; do not add a host mode toggle.
- **D-02:** Use project-owned generated fixtures only: one native CGB ROM-only fixture and one DMG-compatibility fixture. Check fixture-derived frame/input/audio behavior and the deterministic RGB555-to-RGB24 expansion with independent literals and boundary controls.
- **D-03:** Limit the claim to the selected software model and local macOS arm64 consumer evidence. Do not infer game-library, hardware, or perceptual accuracy.
- **D-04:** Preserve the public API/ABI/enums, pinned dependency, optional/default-off packaging, and existing DMG ROM-only/MBC1/MBC5 battery-save behavior. Keep API 7/default-off and Muhtari API 8 NTSC/PAL regressions in the canonical route.
- **D-05:** Preserve relocated-consumer path isolation and bind reports to the current LibFuturo source, pinned core, fixtures, installed package, and consumer. Never change live checkout/build permissions to prove isolation.
- **D-06:** Reuse the existing CI job topology. Current timing evidence does not justify caching, sharding, a new job, or other CI changes.
- **D-07:** Treat the source CGB tests and MBC5 preflight already run on this dirty tree as short preliminary checks only. The full source/installed CGB route and canonical evidence still need to run against the final phase source.

### The agent's Discretion
- Keep the consumer and save-test helpers organized around existing patterns, provided both MBC1 and MBC5 save routes remain covered alongside the CGB checks.
- Use the cheapest exact-source fixture/consumer preflight before the full canonical route; do not repeat broad checks without new evidence.

### Deferred Ideas (OUT OF SCOPE)
No new ideas were raised. CGB battery saves, RTC, snapshots, retail-game/hardware/perceptual qualification, browser/other-platform support, hosted runs, and publication remain outside this phase.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| PROFILE-09 | A consumer can select `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` from the current LibFuturo source and installed package and query the pinned core/build identity, frame/input semantics, RGB24 video, native stereo audio, cadence, bounds, and supported operations without a public ABI or enum change. | Source CGB session plus relocated installed CGB session; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:20]` |
| CONTENT-03 | The ROM header selects native CGB or DMG-compatibility behavior within the CGB profile; the consumer has no separate mode switch, and unsupported mode/content or failed replacement preserves the previously loaded guest. | Refusal scenario for native/compat modes; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:21]` |
| OUTPUT-04 | Generated fixtures produce the expected frame progress, logical input response, bounded complete stereo samples, and deterministic RGB555-to-RGB24 channel expansion; independent literal checks cover row stride, output capacity, and relevant arithmetic boundaries. | Session and boundary scenarios with literal RGB24 expectations; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:25]` |
| REFUSAL-01 | Invalid output spans, unsupported media/snapshot operations, and rejected content return the documented status before mutation and preserve caller spans and the selected guest wherever the public contract promises preservation. | Refusal and boundary scenarios; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:26]` |
| CONS-05 | Source and relocated installed consumers pass the native-CGB and DMG-compatibility scenarios with evidence bound to the current LibFuturo source, pinned GabbaBoy source, generated fixtures, installed artifacts, and consumer results; the relocated process cannot read or write checkout/build paths. | Canonical source/installed reports and per-process isolation; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:30]` |
| COMPAT-05 | The CGB profile remains optional/default-off; existing DMG ROM-only, MBC1 and MBC5 battery-save behavior, API 7/default-off, and Muhtari API 8 NTSC/PAL regressions pass without a public API/ABI change or dependency-pin change. | Full canonical route, retaining existing DMG/MBC1/MBC5 and Muhtari/API 7 rows; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:31]` |
| CHECK-01 | The canonical local `scripts/check.sh` route requires the CGB source and installed results, validates current source/fixture/package identities and negative controls, and keeps the existing CI job topology. | Existing check manifest and route validator; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:35]` |
| DOC-05 | The GabbaBoy profile guide and support ledger describe the selected CGB-CPU-E software model, generated fixtures, RGB24 mapping, local macOS arm64 evidence, and explicit limits without implying retail-game, hardware, perceptual, persistence, browser, or other-platform support. | Update the two existing guidance files as a planned doc task; `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:36]` |
</phase_requirements>

## Summary

This is a current-source requalification, not evidence carried forward from v1.1: committed HEAD is DMG-only while the selected CGB adapter, consumer, CMake, and check-script changes are dirty. Preserve this distinction in reports. `[VERIFIED: .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:9-11; .planning/workstreams/gabbaboy/REQUIREMENTS.md:10-14; scoped git status]`

Use the existing C adapter and public source/installed consumers for the pinned CGB-CPU-E model. Keep ROM-header mode selection, generated fixtures, independent RGB24 checks, and the existing DMG ROM-only/MBC1/MBC5 save routes. Repair the installed-count marker below, then run the source preflight and canonical route against the final worktree. No new dependency or CI topology change is needed. `[VERIFIED: src/gabbaboy_adapter.c:143-182, 198-250; .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:24-31]`

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Profile and header-based mode selection | Native core adapter | Public consumer | Probe and validate content before load. `[VERIFIED: src/gabbaboy_adapter.c:143-182, 347-395]` |
| Frame, input, timing, audio | Native core adapter | Source/installed consumer | Exercise the same API through both routes. `[VERIFIED: CMakeLists.txt:937-956; tests/installed-consumer/CMakeLists.txt:447-464]` |
| Relocation and evidence | Consumer harness | Result validator | Deny checkout/build access per process and validate paired reports. `[VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:105-140; cmake/ValidateGabbaBoyResults.cmake:623-645, 1026-1038]` |

## Project Constraints (from AGENTS.md)

- Keep one canonical core implementation and thin adapters; preserve the public consumer boundary and dependency pin.
- Use generated/licensed fixtures only. Keep commercial ROM/BIOS bytes and raw saves out of tracked files and logs.
- Keep per-process path isolation; do not change checkout/build permissions. Do not inspect or modify sibling repositories.

## Standard Stack

| Component | Version / identity | Purpose |
|-----------|-------------------|---------|
| C | C17 | Existing adapter and public consumer. `[VERIFIED: tests/installed-consumer/CMakeLists.txt:5-7]` |
| CMake / CTest | Local 4.4.3 / 4.4.3 | Existing configure, build, source, and installed-consumer route. `[VERIFIED: environment probe; scripts/check.sh:190-199, 413-441]` |
| Xcode Clang / SDK | Darwin/arm64; SDK 26.5 | Required qualification target, available locally. `[VERIFIED: environment probe; scripts/check.sh:9-27]` |
| GabbaBoy | `0.3.0`, revision `a3f3390451f9a893aa47475f15a722ada86daaa6` | Existing pin; keep unchanged. Script asserts `'LIBFUTURO_GABBABOY_CONFIGURED_VERSION:INTERNAL=0.3.0'` and `'LIBFUTURO_GABBABOY_CONFIGURED_SOURCE_REVISION:INTERNAL=a3f3390451f9a893aa47475f15a722ada86daaa6'`. `[VERIFIED: scripts/check.sh:209-215]` |

No new package or pin is proposed. `[VERIFIED: .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:19, 24]`

## Architecture Patterns

- Select the core profile from the profile ID; let the ROM header choose `GBB_MODE_CGB` or `GBB_MODE_CGB_DMG_COMPAT`. Do not add a host mode switch. `[VERIFIED: src/gabbaboy_adapter.c:151-182; .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:19]`
- Keep 160×144 RGB24, RGB byte order, minimum stride 480, and independent RGB555 literals; exercise stride 479/480 and arithmetic boundaries. `[VERIFIED: .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:95; CMakeLists.txt:951-956]`
- Reuse pre-probe replacement handling and the consumer refusal checks; do not create a second ROM decoder or color oracle. `[VERIFIED: src/gabbaboy_adapter.c:347-395; .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:75-77]`

## Common Pitfalls

1. **Archived evidence:** v1.1 does not prove current HEAD supports CGB. Bind final evidence to current commit and worktree fingerprint. `[VERIFIED: .planning/workstreams/gabbaboy/REQUIREMENTS.md:10-14; scripts/check.sh:39-41, 660-665]`
2. **Save regressions:** retain both MBC1 and MBC5 routes; their current identities are `gabbaboy-dmg-mbc1-battery-v1` and `gabbaboy-dmg-mbc5-battery-v1`. `[VERIFIED: src/gabbaboy_adapter.c:40-42, 159-175]`
3. **Installed count mismatch:** `scripts/check.sh:798` expects `"gabbaboy_installed_consumer: route=installed tests=16 result=pass"`, but CMake and the relocation script require/emit `"gabbaboy_installed_consumer: route=installed tests=19 result=pass"`. Reconcile before the full route. `[VERIFIED: scripts/check.sh:798; CMakeLists.txt:1020-1030; tests/installed-consumer/relocate-gabbaboy.sh:582]`
4. **Isolation:** keep per-process deny rules; never change checkout/build permissions. `[VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:105-140]`

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Fixture frame/color expectations | Shared derived output logic | Existing independent literal oracle and generated fixtures | Avoids sharing the adapter's conversion logic. `[VERIFIED: .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:74-77]` |
| Relocated package proof | Permission changes or a second ad hoc harness | Existing relocation script and paired-result validator | Retains path denial and source/package identity checks. `[VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:105-140; cmake/ValidateGabbaBoyResults.cmake:1026-1038]` |

## Environment Availability

| Dependency | Available | Version / evidence |
|------------|-----------|--------------------|
| macOS arm64 and Xcode SDK | Yes | Darwin/arm64; `xcrun` resolves Clang and SDK 26.5. |
| CMake / CTest | Yes | 4.4.3 / 4.4.3. |
| Pinned GabbaBoy source | Not independently re-fetched during research | Canonical configure asserts the selected version and revision; configure/build is the availability check. `[VERIFIED: scripts/check.sh:190-216]` |

## Validation Architecture

**Test framework:** CMake/CTest; Nyquist validation is enabled. The canonical route configures Muhtari and GabbaBoy, runs required tests, and validates reports. `[VERIFIED: .planning/config.json; scripts/check.sh:190-199, 244-350, 435-441]`

**Cheap source preflight** (builds the current worktree and runs only the three source CGB scenarios):

```bash
cmake -S . -B build/check \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_C_COMPILER="$(xcrun --find clang)" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_SYSROOT="$(xcrun --show-sdk-path)" \
  -DFETCHCONTENT_QUIET=OFF \
  -DLIBFUTURO_ENABLE_MUHTARI=ON \
  -DLIBFUTURO_ENABLE_GABBABOY=ON &&
cmake --build build/check --target gabbaboy_source_consumer --parallel 2 &&
ctest --test-dir build/check --output-on-failure --no-tests=error \
  -R '^gabbaboy_cgb_source_(session|refusals|boundaries)$'
```

The command follows `BUILD_DIR="$ROOT_DIR/build/check"` and the canonical configure flags; build path and options are sourced from the check script. `[VERIFIED: scripts/check.sh:38-41, 190-199, 435-441; tests/installed-consumer/relocate-gabbaboy.sh:317-319]`

The required names are `gabbaboy_cgb_source_session`, `gabbaboy_cgb_source_refusals`, and `gabbaboy_cgb_source_boundaries`. Their expected oracles cover profile/configuration and fixture identity, RGB24/input/stereo output, native/compat refusal preservation, stride 479/480, audio 1607/1608, extents, overflow, and speed switching. `[VERIFIED: CMakeLists.txt:937-956]` Any nonzero configure/build/CTest result or missing selected tests fails. This behavior preflight does not replace paired identity evidence.

**Final canonical command:**

```bash
./scripts/check.sh
```

Expected result: source and relocated CGB scenarios pass with matching current source/core/fixture/package identities and path-denial evidence; MBC1/MBC5, API 7/default-off, and Muhtari API 8 NTSC/PAL remain in the canonical route. A nonzero exit, missing/failed test or marker, invalid report pair, or missing checkout/build denial is failure. `[VERIFIED: scripts/check.sh:277-295, 435-441, 660-670, 785-801; cmake/ValidateGabbaBoyResults.cmake:562-605, 623-645; tests/installed-consumer/relocate-gabbaboy.sh:470-482, 507-527, 582]`

## Security Domain

Security enforcement is enabled. Focus on content/output validation and per-process path denial; keep state and caller spans unchanged on refusal. `[VERIFIED: .planning/config.json; src/gabbaboy_adapter.c:347-395, 693-705; tests/installed-consumer/relocate-gabbaboy.sh:105-140]`

| ASVS area | Applies | Phase control |
|-----------|---------|---------------|
| V2 Authentication / V3 Session Management | No phase surface | No account/session feature is planned. `[ASSUMED]` |
| V4 Access Control | Limited | Per-process checkout/build denial in relocation. `[VERIFIED: tests/installed-consumer/relocate-gabbaboy.sh:105-140]` |
| V5 Input Validation | Yes | Validate profile/content and output spans; cover refusal and arithmetic boundaries. `[VERIFIED: src/gabbaboy_adapter.c:151-182, 347-395, 693-705; CMakeLists.txt:944-956]` |
| V6 Cryptography | No new crypto | SHA-256 binds evidence identity; it is not a security boundary. `[VERIFIED: scripts/check.sh:600-605, 663-670]` |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Authentication/session controls do not apply to the scoped local core and consumer work. | Security Domain | Low; revisit only if the phase adds a network/account surface. |

## Sources

- `.planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md` — locked choices, current baseline, test and evidence scope.
- `.planning/workstreams/gabbaboy/REQUIREMENTS.md` and `ROADMAP.md` — requirements, success criteria, and explicit limits.
- `.planning/WORKFLOW.md` and `.planning/skills/libfuturo-workflow/SKILL.md` — preflight, isolation, route, and CI constraints.
- `src/gabbaboy_adapter.c`, `src/libfuturo_internal.h`, `tests/installed-consumer/gabbaboy_session.c`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-gabbaboy.sh`, `CMakeLists.txt`, `scripts/check.sh`, `cmake/ValidateGabbaBoyResults.cmake`, `tests/gabbaboy_result_controls.cmake` — selected implementation, CTest oracles, route validation, and observed marker mismatch.

**Confidence:** HIGH for requirements, source/test wiring, and local tool availability. No external domain research is needed for this already-defined behavior. `[VERIFIED: .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-CONTEXT.md:68]`
**Research date:** 2026-11-14  
**Validation status:** Research only; no tests were run.
