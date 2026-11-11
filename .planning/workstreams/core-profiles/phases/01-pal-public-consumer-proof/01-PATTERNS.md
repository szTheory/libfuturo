# Phase 1: PAL Public Consumer Proof — Pattern Map

**Mapped:** 2026-11-11  
**Scope:** Read-only mapping from the selected PAL requirements to tracked LibFuturo implementation and test patterns. No tests were run.

## File Classification

| Planned file | Role / data flow | Existing analog | Reuse |
|---|---|---|---|
| `src/libfuturo_internal.h` | Internal model and request/response declarations | Existing Muhtari configuration and adapter declarations, lines 6–15 and 61–94 | Extend internal profile selection/types only as needed; public `lf_*` ABI stays unchanged. |
| `src/synthetic.c` | Public dispatcher; request/response routing | Muhtari profile checks and dispatch, lines 30–35, 89–96, 261–287, 290–337, 368–431 | Route API 8 PAL separately; keep API 7 NTSC selection intact. Pass the chosen profile into adapter creation/query paths. |
| `src/muhtari_adapter.c` | Core adapter; media load, frame streaming, buffer I/O | Profile validation/query, lines 251–346; allocation, lines 376–445; load, lines 456–547; frame metadata and advance, lines 566–710; snapshot gate, lines 949–965 | Carry profile-specific region, dimensions, cadence, and sample capacity through one adapter. Keep snapshot qualification restricted to the existing NTSC battery route. |
| `tests/installed-consumer/muhtari_snapshot.c` | Public consumer; streaming and snapshot lifecycle | API 8 profile/load/advance path, lines 1684–1760; fixture boundary path, lines 39–80 | Reuse the public API call structure and result assertions. Its current macros, fixture assertions, and battery oracle are NTSC-specific; do not reuse those expected values as PAL expectations. |
| `tests/installed-consumer/muhtari_session.c` | Public consumer; streaming and refusal controls | Profile contract, lines 33–112; guarded frame/oracle checks, lines 114–253; failed-load continuation pattern, lines 350–490 | Reuse the metadata assertion shape, canary checks, and subject/control comparison. This is an API 7 NTSC analog, not PAL oracle data. |
| `tests/installed-consumer/muhtari_fixture.h` | Generated fixture; byte construction | A78 fixture builder, lines 46–80 | Reuse the project-owned generated program where suitable. Derive PAL expectations independently and let selected profile/configuration control region; verify any fixture region flags against the pinned core contract. |
| `CMakeLists.txt` | Build/test registration and required-test manifest | API 8 source registration, lines 627–751; API 7 regression registrations, lines 835–860 | Register PAL as a required API 8 source test; preserve existing NTSC tests and API 7 tests. |
| `tests/installed-consumer/CMakeLists.txt` | Relocated consumer test registration | API 8 installed suite, lines 415–478 | Register the same PAL consumer behavior against the moved installed package. |
| `tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh` | Installed suite inventory and execution | Expected test inventory, lines 67–80 | Add PAL to the explicit downstream inventory and execution selection so omission cannot pass. |
| `tests/installed-consumer/relocate-muhtari-api8.sh` | Installed artifact/evidence collection | Report construction, lines 355–405 | Bind PAL consumer source, executable, fixture identity, and passing test result in the installed report. |
| `scripts/check-muhtari-api8.sh` | Canonical API 8 source route and evidence | Required source test list, lines 187–219; route report fields, lines 425–457 | Include PAL in the unfiltered required route and evidence. Focus mode is sampling only. |
| `cmake/ValidateMuhtariApi8Results.cmake` | Evidence validator; artifact and test-result checks | Required route tests and fixture/log checks, lines 525–616 | Require PAL test registration, execution, pass result, and source/installed consistency. Keep fixture identity checks tied to actual CTest output. |
| `tests/muhtari_api8_result_controls.cmake` | Validator negative controls | Evidence mutation tests, including wrong profile/configuration | Add mutation controls for missing or mismatched PAL identity and results if the report schema is extended. |

## Shared Patterns

### Keep profile selection explicit through internal routing

`src/synthetic.c` currently recognizes one Muhtari profile, while `lf_muhtari_create()` receives no profile identifier. Add API 8 PAL selection through the existing public profile/configuration arguments and pass enough internal identity to select profile-specific behavior. Avoid treating PAL as a cosmetic metadata variant: `media.region`, info validation, allocation sizes, run metadata, and configuration validation all currently assume NTSC in `src/muhtari_adapter.c`.

### Bound caller writes before advancing the core

The existing adapter validates video extent and audio capacity before calling `muhtari_run_frame()` (`src/muhtari_adapter.c:610–679`). Preserve this ordering for the larger PAL video buffer and 962-sample capacity. Public consumer analogs initialize buffers with sentinels and verify padding/tails remain unchanged (`tests/installed-consumer/muhtari_session.c:114–253`).

### Preserve the live session on rejected loads

`muhtari_session.c:350–490` records refusal status/load metadata, protects candidate bytes, then compares subsequent subject output against a control instance. Reuse this pattern for cross-profile/unknown configuration and failed PAL replacement loads. Keep PAL snapshots unsupported and existing NTSC snapshot tests intact (`src/muhtari_adapter.c:949–965`).

### Make source and installed proof use the same acceptance behavior

The API 8 route already pairs source and relocated installed consumer tests, then binds test inventory, logs, binaries and reports. Add PAL to both route inventories and the validator; do not build a separate PAL-only infrastructure or weaken the existing exact-source/artifact checks.

## Suggested implementation sequence

1. Introduce profile-aware internal dispatch and adapter state without changing the public ABI; retain API 7 and NTSC selectors.
2. Add PAL profile metadata, PAL region selection, and profile-sized video/audio storage and validation.
3. Add independent PAL public-consumer expectations for metadata, full-height video, first partial audio, steady 961/962 sample carry, undersized-buffer refusal, rejected-load continuation, and unsupported snapshots.
4. Register and require that consumer in source and relocated installed API 8 routes; update evidence collection and mutation controls consistently.
5. Run focused development checks, then the unfiltered API 8 route and API 7/default-off regression.

## Verification commands

- Focused API 8 profile iteration: `./scripts/check-muhtari-api8.sh --focus profile`
- Complete source and relocated installed API 8 qualification: `./scripts/check-muhtari-api8.sh`
- API 7/default-off regression: `./scripts/check.sh`

Focused mode does not qualify the route; the unfiltered API 8 run remains required. These commands were identified from existing scripts and were not run during this mapping.
