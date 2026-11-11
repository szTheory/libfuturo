# Requirements: libfuturo v1.9 Muhtari API 8 Linux Qualification

**Milestone:** v1.9 Muhtari API 8 Linux Qualification  
**Defined:** 2026-11-11  
**Status at selection:** Scope selected from the rolling product roadmap; implementation has not started.  
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Linux/API 8 portability and consumer proof

- [ ] **PORT-01**: The LibFuturo Muhtari API 8 adapter builds in strict C17 on Linux/x86_64 with POSIX `clock_gettime` declarations enabled by a narrow, documented feature-test setting before system headers; the default compiler mode and unrelated targets are not broadened.
- [ ] **SNAP-23**: The source consumer proves the exact Muhtari v0.12.0/API 8 `muhtari-ntsc-v2` battery-backed fresh-process route on Linux/x86_64: Process A captures R2, commits host-selected R3 and closes/exits orderly; fresh Process B validates identity, imports R3 before positive guest work, restores the checkpoint, proves independent continuation, and preserves host save custody through refusals.
- [ ] **SNAP-24**: A consumer built outside the LibFuturo source/build trees against the relocated installed package independently proves the same exact Linux/API 8 route and binds its result to the actual installed LibFuturo and Muhtari artifacts, fixture, profile, configuration and executable.
- [ ] **QUAL-05**: The canonical route and validator bind the exact Muhtari v0.12.0 source commit, API/ABI/behavior/state-format identity, `muhtari-ntsc-v2`, battery configuration, generated HSC/SaveKey fixture, Linux target, source and relocated-installed artifact identities, and required scenario outcomes; missing, mismatched, failed, skipped or cancelled evidence cannot qualify the route, and scenarios are not retried.
- [ ] **CI-01**: A recurring Linux GitHub Actions job runs the canonical LibFuturo API 8 source and relocated-consumer route on the supported Linux/x86_64 environment, using the same command and fail-closed result validation as local checks.

## Compatibility and contract

- [ ] **COMPAT-01**: The existing API 7/default-off canonical regression remains passing, and the selected API 8 route on macOS arm64 remains passing with the exact v0.12.0 source identity; the new Linux selection does not change public signatures, API/ABI/state format, or the default profile.
- [x] **DOC-05**: Public package and profile guidance identifies the exact v0.12.0 API 8 Linux qualification and retained macOS/API 7 regression boundary, and does not imply broad Linux support, other profiles/cores, portable snapshot bytes, crash/power-loss durability, authentication, hardware qualification, or software release.

## Future requirements

- Additional cores, profiles, Linux architectures, operating systems or cross-build combinations require a distinct released identity and their own consumer evidence.
- Crash/power-loss recovery, post-rename recovery, authenticated checkpoints and a stable portable snapshot format require an explicit host failure model and separate compatibility commitment.

## Out of scope

- The Nesturbator v1.3 gameplay release gate and all Nesturbator repository writes or CI operations.
- Other Muhtari profiles, core/API versions, CPU architectures, hardware, browser routes and broad Linux support.
- Changing the public LibFuturo API/ABI, snapshot envelope or machine-state semantics.
- Crash containment, crash or power-loss durability, filesystem `fsync` guarantees, post-rename recovery, checkpoint authentication, or cross-build/cross-core snapshot portability.
- New production dependencies, software tags, releases or publication.

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| PORT-01 | Phase 16 | Pending |
| SNAP-23 | Phase 16 | Pending |
| SNAP-24 | Phase 16 | Pending |
| QUAL-05 | Phase 16 | Pending |
| CI-01 | Phase 16 | Pending |
| COMPAT-01 | Phase 16 | Pending |
| DOC-05 | Phase 16 | Complete |

**Coverage:** 7 v1.9 requirements; 7 mapped exactly once to Phase 16; 0 unmapped. All remain pending implementation and verification.
