# Phase 16: Muhtari API 8 Linux Qualification - Pattern Map

**Mapped:** 2026-11-11  
**Files analyzed:** 18 anticipated production, test, workflow, and documentation files  
**Analogs found:** 18 / 18 (role matches for the new dedicated workflow contract)

Phase 16 has no `16-RESEARCH.md` yet. Its locked target and boundaries come from `16-CONTEXT.md`, `ROADMAP.md`, and `REQUIREMENTS.md`. The table names likely implementation seams; the new Linux workflow/checker test filenames remain a planner choice.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `src/muhtari_adapter.c` | adapter | request-response / state transform | `src/nesturbator_adapter.c` feature macro and clock use | role-match |
| `CMakeLists.txt` | config | build graph / batch tests | existing API 8 target, manifest, and CTest registrations | exact |
| `cmake/MuhtariProbe.cmake` | config | dependency acquisition / identity validation | same file's API 7/8 pin selection | exact, API 8 pin is stale |
| `tests/installed-consumer/muhtari_snapshot.c` | test consumer | request-response / file I/O | existing public A/B consumer | exact; preserve its behavior and literals |
| `tests/installed-consumer/CMakeLists.txt` | test config | package resolution / test registration | API 8 installed consumer target and suite | exact |
| `cmake/ExpectMuhtariApi8Package.cmake` | test config | package resolution / negative controls | separate API 7/API 8 package-mode check | exact |
| `tests/installed-consumer/relocate-muhtari-api8.sh` | test supervisor | package relocation / process and file I/O | existing API 8 moved-prefix route | exact, currently Darwin-only |
| `tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh` | test helper | package resolution / downstream build | current API 8 consumer staging | exact, currently passes Apple-only settings |
| `scripts/check-muhtari-api8.sh` | script | batch build / validation | current complete API 8 runner | exact, currently Darwin-only |
| `cmake/ValidateMuhtariApi8Results.cmake` | validator | batch evidence transform | source/installed pair and artifact validator | exact, currently pins Darwin and v0.11.1 |
| `tests/muhtari_api8_result_controls.cmake` | test | batch evidence mutation | production-validator negative controls | exact |
| `.github/workflows/muhtari-api8-linux.yml` (new; suggested name) | config | hosted batch | `.github/workflows/browser.yml` | role-match |
| `cmake/CheckMuhtariApi8Workflow.cmake` (new; suggested name) | test/config | workflow contract validation | `cmake/CheckWorkflow.cmake` | role-match; keep separate from native/browser contracts |
| `tests/muhtari-api8-workflow-contract.cmake` (new; suggested name) | test | workflow mutation controls | `tests/browser/workflow-contract.test.mjs` | role-match |
| `docs/muhtari-profile.md` | documentation | evidence-to-guidance transform | API 8 profile qualification section | exact, current target/version claims are stale |
| `cmake/ValidateMuhtariDocs.cmake` | test/contract | documentation validation | API 8 scoped claim list | exact, current pin/platform assertions are stale |
| Phase 16 summary/verification and evidence references | planning/evidence | batch evidence record | Phase 15 `15-VERIFICATION.md`, `15-VALIDATION.md`, and plan summaries | role-match |
| Docker-local Linux invocation (extend API 8 checker or add a helper) | script | containerized build / evidence return | `scripts/check-browser-package.sh` | role-match only; it qualifies a different package/runtime |

## Pattern Assignments

### `src/muhtari_adapter.c` and strict C17 build

**Analogs:** `src/nesturbator_adapter.c`, `src/muhtari_adapter.c`, `CMakeLists.txt`

`src/nesturbator_adapter.c:1-11` places the POSIX feature macro before every project/system header and then includes `<time.h>`:

```c
#define _POSIX_C_SOURCE 200809L

#include "libfuturo_internal.h"
#include "sha256.h"

#include <nesturbator.h>
#include <time.h>
```

Copy the placement and monotonic-clock convention, not its unconditional definition. Phase 16 locks the macro to Linux and requires an incompatible prior definition to fail clearly. The Muhtari adapter already has a platform-specific feature guard before includes at `src/muhtari_adapter.c:1-8`; place the Linux guard there. Keep the compile mode unchanged: `CMakeLists.txt:1-7` sets required C17 and disables extensions globally. Do not add a target-wide or public `_POSIX_C_SOURCE` definition.

### Dependency pin, API 8 registration, and API 7 regression

**Analogs:** `cmake/MuhtariProbe.cmake`, `CMakeLists.txt`, `cmake/ExpectMuhtariApi8Package.cmake`, `scripts/check.sh`

`cmake/MuhtariProbe.cmake:3-13` uses a closed API selector and binds each API to one source commit/version. API 7 remains v0.10.0; API 8 currently remains v0.11.1. Change the native API 8 identity only to the phase-selected v0.12.0 commit, keeping the clean-origin, exact-HEAD, clean-worktree, and header-version checks below the selector.

`CMakeLists.txt:627-752` is the authoritative API 8 source suite: one public consumer, named required tests, result-manifest entries, lifecycle/oracle controls, and a serial relocated route. Its profile marker at `:639-645` embeds the old source/version and must be changed with the pin. The package-mode tests at `:754-787` retain explicit API 7 package checks. `tests/installed-consumer/CMakeLists.txt:415-478` mirrors the public consumer suite for the downstream package; keep its API 8 profile marker and installed test inventory synchronized.

`cmake/ExpectMuhtariApi8Package.cmake:160-175, 186-221` deliberately checks API 7 and API 8 as separate installed identities, then rejects foreign configs and archives. Update only the API 8 expectation. Keep `scripts/check.sh:8-18, 186-203` as the existing Darwin/arm64 canonical regression; it configures the default API 7 selection and is not a Linux qualification path.

### Public A/B consumer and relocated installed route

**Analogs:** `tests/installed-consumer/muhtari_snapshot.c`, `tests/installed-consumer/muhtari_snapshot_host.h`, `tests/muhtari_fresh_process_supervisor.sh`, `tests/installed-consumer/relocate-muhtari-api8.sh`

`tests/installed-consumer/muhtari_snapshot.c:~1000-1660` owns the public `lf_*` API route and its Process A/Process B modes; `:1648-1680` dispatches the explicit test modes. The host helper owns checkpoint/save encoding, atomic replacement, close/readback and acknowledgment. Reuse these behaviors and the established full-span media, frame, video, audio, generation, and refusal oracles unchanged. The profile marker near `:1771` is source identity metadata and will need the selected release identity; do not regenerate expected replay values from a Linux run.

The source supervisor `tests/muhtari_fresh_process_supervisor.sh:168-219, 260-338` accepts A only after successful checkpoint close, exact checkpoint hash, selected R3 custody and orderly exit; B must reopen/import before positive work, restore R2, preserve refusal state, and acknowledge only after exact save readback. The installed route in `tests/installed-consumer/relocate-muhtari-api8.sh:11-25` currently rejects every host except Darwin/arm64, and `:273-320` writes the installed report. Add the selected Linux/x86_64 target while retaining macOS arm64; keep staging, moved-prefix-only package lookup, actual archive/config/executable hashes, run identity, and the separate installed report.

`tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh:17-47` is the package-conflict and downstream-consumer pattern, but passes `CMAKE_OSX_ARCHITECTURES`/`CMAKE_OSX_SYSROOT` unconditionally and embeds the old API 8 pin. Make platform-specific CMake arguments conditional while preserving the consumer's outside-tree build, explicit moved prefix, no ambient fallback, exact metadata, and source/build path exclusions.

### Canonical checker, local Docker, and report contracts

**Analogs:** `scripts/check-muhtari-api8.sh`, `scripts/check-browser-package.sh`, `cmake/ValidateMuhtariApi8Results.cmake`, `tests/muhtari_api8_result_controls.cmake`

`scripts/check-muhtari-api8.sh:13-28` makes no-argument execution the complete suite and allows focused modes only as sampling. Keep that distinction and its required-test manifest (`:95-123`). Its current target selection at `:30-40` requires Darwin/arm64 and `xcrun`; the configure section also always supplies Apple architecture/sysroot flags. Branch on the two accepted native targets and keep the canonical no-filter command identical for local and CI. Source report creation already records exact route artifacts; update its old pin and target fields in lockstep with the installed report producer.

For a local Linux container path, `scripts/check-browser-package.sh:212-240` is the only close Docker mechanics analog: it verifies the resolved image platform, invokes `docker run --rm --platform`, and explicitly passes observed source and platform identity into the container. Reuse only those container-boundary mechanics if needed. It builds an Emscripten package and has browser-specific timing/evidence; do not copy that report schema, host workflow, SDK identity, or scenario parser into native API 8 qualification. Hosted Linux CI should run the same canonical API 8 command directly on `ubuntu-24.04`.

`cmake/ValidateMuhtariApi8Results.cmake:82-145` requires each key exactly once, checks the report is under its evidence root, and validates identity/status. Its current target and release pairs at `:99-126` are hard-coded as Darwin/arm64 and v0.11.1. `:171-215` hashes referenced artifacts beneath the evidence root; `:217-257` rejects incomplete, skipped, failed, or timed-out CTest evidence; `:258-327` checks required registrations and pass state; `:585-615` requires source and installed reports to match on source/build/run/target/core/fixture/oracle identity. Keep those fail-closed properties, but restrict accepted target tuples to the two selected environments and update source identity. The smoke report generator at `:621-747` and `tests/muhtari_api8_result_controls.cmake:8-20, 54-95, 120-192` must use matching report schemas and positive target fixtures so negative controls still reject missing, duplicate, stale, skipped, canceled/failed, wrong-oracle, or changed-artifact evidence.

The report format currently uses separate `source-route.report` and `installed-route.report` files with `platform`, `architecture`, API/ABI/behavior/state-format, Muhtari version/source, profile/configuration, fixture/checkpoint digests, executable/library references and hashes, CTest evidence, and ordered lifecycle events (`cmake/ValidateMuhtariApi8Results.cmake:99-126, 171-215`; source fields in `scripts/check-muhtari-api8.sh`; installed fields in `relocate-muhtari-api8.sh:273-320`). Update all producers, smoke fixtures, validators, and mutation baselines together. Never allow a historical Darwin/v0.11.1 report or a focused-mode run to qualify the v0.12.0 Linux route.

### Dedicated Linux workflow and structural contract

**Analogs:** `.github/workflows/browser.yml:3-24`, `cmake/CheckWorkflow.cmake:63-123`, `tests/browser/workflow-contract.test.mjs:80-130`

Use a separate workflow for API 8. The browser workflow provides the concrete recurring contract: pull requests, `main` pushes, manual dispatch, merge queue, fixed `ubuntu-24.04`, read-only `contents: read`, reviewed checkout SHA, `persist-credentials: false`, and one unmasked canonical check. The native workflow at `.github/workflows/native.yml:3-28` supplies the same security settings for its macOS route.

Add a dedicated structural checker/test seam for the new workflow rather than adding a third job mode to `cmake/CheckWorkflow.cmake` or changing `tests/browser/workflow-contract.test.mjs`: the existing contracts assert exact one-job files, and browser evidence parsing is separate. The new contract should reject changed/missing triggers, runner, checkout pin, permissions, credential persistence, command, added conditions, retries, and success masking. It should prove workflow structure only. CI-01 still needs an actual hosted pass bound to the exact source commit; a local Docker/CTest report or a passing structural test does not establish hosted evidence.

### Profile guidance and planning/evidence records

**Analogs:** `docs/muhtari-profile.md:174-238`, `docs/muhtari-snapshot-fixture.md:9-73, 91-115`, `cmake/ValidateMuhtariDocs.cmake:164-192`, Phase 15 verification artifacts

Update only the native API 8 profile section in `docs/muhtari-profile.md`: it currently says v0.11.1 and limits evidence to local macOS arm64. State v0.12.0, Linux/x86_64 Ubuntu 24.04 and the separately retained macOS arm64 result, plus the API 7/default-off regression and narrow qualification limits. Preserve its explicit orderly-restart, host-custody and non-authentication/non-portability boundaries. The independent browser section at `:240-260` remains a separate route and must keep its own identity.

`docs/muhtari-snapshot-fixture.md:39-50` is the source for the exact R2/R3 literal vector and `:91-115` for the A/B custody contract. Preserve those bytes and limits. Its line 21 v0.11.1 reference is fixture protocol provenance from the historical upstream test helper, not the selected qualified release; do not mass-rewrite it unless fixture provenance itself changes. `cmake/ValidateMuhtariDocs.cmake:164-192` scopes required identity and platform phrases to the API 8 section; update that claim list with the profile text and keep the API 7/browser claims isolated.

Use Phase 15's `15-VERIFICATION.md`, `15-VALIDATION.md`, and plan summaries as structure for the Phase 16 summary/verification and evidence links. Record source and relocated-installed reports separately, their exact artifacts/target, and the hosted run's source commit and URL/status once it exists. The active machine-state roadmap/STATE and rolling product roadmap are workflow-owned records at phase transitions; preserve the accepted scope and do not mark CI-01 or Linux qualification complete from local evidence.

## Shared Patterns

- **Feature visibility:** set feature-test macros in the one source file before every include. Keep C17 strict, keep the macro private, and reject a conflicting predefinition.
- **Core/package identity:** check exact public origin, revision, API, version, installed package config/archive realpaths, and hashes. Names and configure claims are insufficient.
- **Two independent consumers:** preserve distinct source and moved-installed reports, and bind each to the actual tested libraries, consumer binary, fixture, profile/configuration, checkpoint and target.
- **Fail-closed qualification:** a report must be unique, current, successful and complete; failed, skipped, disabled, timed-out, canceled or wrong-oracle controls fail the route. Do not retry scenarios or reuse old evidence.
- **Compatibility:** keep `./scripts/check.sh` on macOS arm64 and its API 7/default-off route unchanged. Phase 16's Linux support is limited to the selected native API 8 route.
- **Browser identity boundary:** `CMakeLists.txt:55-66` routes `LIBFUTURO_BUILD_WEB` through the same `cmake/MuhtariProbe.cmake` used by native API 8. A global API 8 pin change would also change the browser build's selected Muhtari bytes. Current web identity is independently enforced by `tests/web-package/CMakeLists.txt:115-128`, `scripts/check-browser-package.sh:410-424, 519-523`, `tests/browser/qualification.mjs`, `tests/browser/qualification-fixtures.mjs`, `tests/browser/cdp.mjs`, `tests/browser/browser-docs-contract.test.mjs`, and `docs/browser-host.md`; these currently expect v0.11.1/source `d58f125...`. Preserve that browser route and its existing single-job workflow/evidence contract. The planner must keep native API 8 v0.12.0 selection route-scoped in the shared probe/package metadata, or identify a scope decision before changing those web expectations. Do not update browser validators merely to make a shared global pin pass.

## No Analog Found

| File/Concern | Role | Data Flow | Reason |
|---|---|---|---|
| Native Muhtari API 8 Docker qualification route | script | containerized build / evidence | Browser's Docker runner is only an infrastructure analog; no existing Linux native API 8 container route exists. Keep the container wrapper thin and make it invoke the canonical checker. |

## Metadata

**Analog search scope:** `src/`, root `CMakeLists.txt`, `cmake/`, `scripts/`, `tests/`, `.github/workflows/`, `docs/`, and prior machine-state Phase 15 artifacts.  
**Tracked-source check:** every code/document analog named above is tracked by this checkout.  
**Files scanned:** 18 primary anticipated files plus 12 supporting analogs and scoped identity checks.  
**Pattern extraction date:** 2026-11-11.
