# Phase 10 source coverage and execution audit

Planning mode: standard, source-consumer only. Discovery level 0: every planned behavior uses existing public snapshot/media calls, tracked consumer save helpers, CMake supervisors and the canonical source gate. No dependency, production API/ABI/core change, separate revision service or new file format is needed. Research and pattern artifacts supply sufficient local evidence; no tests were run while planning.

## Decision traceability aliases

10-CONTEXT.md contains nine locked bullets without canonical decision numbers. These plan-local aliases preserve their exact order and meaning; they do not add decisions or modify context.

| Alias | Locked context bullet | Implemented by |
|---|---|---|
| D-01 | Capture machine R2, select/record newer R3, orderly producer exit | 10-01 Task 1 |
| D-02 | Distinct same-identity fresh process imports R3/restores R2 before first positive advance and reaches literal checkpoint | 10-01 Task 1 |
| D-03 | Live R2 coexists with unchanged selected R3 and acknowledgment; restore does not save/ack | 10-01 Tasks 1–2; 10-02 Task 1 |
| D-04 | Keep R3 until explicit successful R2 commit is reopened/verified before acknowledgment | 10-01 Tasks 1–2 |
| D-05 | Exact Phase 9 generated macOS arm64 DMG MBC1 route, same pinned core/build/profile/config/content | 10-01 Task 1; 10-02 Task 2; 10-03 Task 2 |
| D-06 | Preserve public API/ABI and compatibility identity; snapshots and durable saves stay separate | 10-01 Task 1; 10-03 Task 1 |
| D-07 | Host owns serialization/files/selection/ack; generated fixtures and independent literal expectations | 10-01 Tasks 1–2; 10-02 Task 1 |
| D-08 | SHA-256 detects corruption without authenticating provenance | 10-03 Task 2 |
| D-09 | Source-consumer proof only; relocated installed proof/adopter guidance belong to Phase 11 | all plans; 10-03 Task 2 records limit |

Discretion: use existing frame-2 progress 0x01 as R2 and frame-3 progress 0x02 as R3; separate snapshot path from selected-save-only storage; reuse existing envelope and stage/rename/readback-before-ack helper. A dedicated supervisor follows the tracked save supervisor to avoid modifying its unrelated modes. Existing source script receives fresh-process focused/full modes rather than a duplicate pipeline.

The host_revision field is process-local and absent from the envelope. R2/R3 are exact independently observed full media payload/envelope identities. The fresh process reconstructs R3 acknowledgment from the validated record and compares all logical fields around restore/failure. It never claims continuity of a durable counter.

## Multi-source coverage

| Source | ID/item | Description | Plan/task | Status |
|---|---|---|---|---|
| GOAL | Phase 10 | Resume after orderly restart with newer host save independent of rewound RAM | 01/1–2; 02/1–2; 03/1–2 | COVERED |
| GOAL | Success 1 | Capture R2 then select R3 before normal producer exit | 01/1 | COVERED |
| GOAL | Success 2 | Fresh same-identity import/restore and literal continuation | 01/1 | COVERED |
| GOAL | Success 3 | Restored R2, selected R3 and acknowledgment unchanged | 01/1–2 | COVERED |
| GOAL | Success 4 | Explicit successful R2 replacement reopened before acknowledgment | 01/1–2 | COVERED |
| GOAL | Success 5 | Complete public source journey, refusals and independent expectations; failures remain failures | 02/1–2; 03/1–2 | COVERED |
| REQ | SNAP-03 | Same qualified snapshot in fresh process and literal checkpoint | 01/1; 03/2 | COVERED |
| REQ | SAVE-01 | Restore never selects or acknowledges host saves | 01/1–2; 02/1 | COVERED |
| REQ | SAVE-02 | Complete R2/R3/import/restore/preservation/explicit verified commit | 01/1–2; 02/1 | COVERED |
| REQ | CONS-01 | Source public consumer with refusals and literal continuation | 01/1–2; 02/1–2; 03/1–2 | COVERED |
| RESEARCH | Existing combined public route | Reuse tracked MBC1 fixture/save/snapshot helpers | 01/1–2 | COVERED |
| RESEARCH | Revision identity | Full-span media and exact envelope; no persisted counter | 01/1–2; 03/1–2 | COVERED |
| RESEARCH | Fresh acknowledgment | Validate selected R3, import, reconstruct then retain local ack | 01/1 | COVERED |
| RESEARCH | Producer checkpoint | Snapshot R2 then select R3 with same local acknowledgment object | 01/1 | COVERED |
| RESEARCH | Bounded handoff | Unique private scratch, exact file extents, normal exits and unequal PIDs | 01/1; 02/1 | COVERED |
| RESEARCH | Exact fixture | Independent literal SHA-256 for same internally loaded generated 32 KiB ROM | 01/1; 03/2 | COVERED |
| RESEARCH | Restore ordering | R3 import then R2 restore before first positive advance | 01/1 | COVERED |
| RESEARCH | No restore save effects | Full R2 guest media; byte-identical selected R3 and local ack | 01/1; 02/1 | COVERED |
| RESEARCH | Failed replacement | Existing injected prefix failure before rename, R3/live-state/ack preservation and stage cleanup | 01/2 | COVERED |
| RESEARCH | Verified explicit replacement | Fresh stage, rename, same-path reopen/exact decode and ack last | 01/1–2 | COVERED |
| RESEARCH | Literal continuation | Restored frame 2 continues to independent frame-3 output/full media | 01/1–2; 02/1 | COVERED |
| RESEARCH | Class-specific failure | Ordinary exit 1, exact mismatch class and no normal marker | 02/1 | COVERED |
| RESEARCH | Required registration | Exact CTest inventory/target-map/result marker/JUnit, no skips | 01/1; 02/1–2 | COVERED |
| RESEARCH | Feedback then final | Exact consumer object/link preflight, focused tests, reviewed final canonical source gate | 01/1–2; 02/1–2; 03/1–2 | COVERED |
| RESEARCH | Compatibility inputs | New shared consumer/root CMake/script inputs receive current full source/default-off/API 8 checks | 02/2; 03/2 | COVERED |
| RESEARCH | Evidence truth | Source fingerprint, build/core/fixture/PID and result identities; old qualification remains historical | 02/2; 03/2 | COVERED |
| RESEARCH | Source boundary and checksum limit | No installed proof, revision format or provenance/durability expansion | 03/1–2 | COVERED |
| CONTEXT | D-01 through D-09 | Every locked bullet mapped above | 01–03 | COVERED |

Excluded by accepted scope: relocated installed route/adopter public guidance (Phase 11), Playstead edits/cutover, mGBA interop, alternate cartridge/profile/platform, crash/power-loss recovery, revision service, hardware, hosted CI/release/publication. No deferred idea is implemented.

## Dependency and wave graph

| Task | Needs | Creates/refines | Checkpoint |
|---|---|---|---|
| 10-01/1 tracer | Phase 9 public snapshot contract, existing generated fixture/save helpers | One full producer → file handoff → fresh restorer → verified R2 save → literal continuation source test | none |
| 10-01/2 expansion | Tracer roles and separate save storage | Controlled pre-rename failure with exact R3/live-R2/ack preservation and fresh accepted restage | none |
| 10-02/1 expansion | Complete positive journey | Four real wrong-expectation controls and required aggregate CTest | none |
| 10-02/2 expansion | Registered positive/control tests and existing source gate | Focused ten-test mode and final full-source mode with exact membership/fingerprint | none |
| 10-03/1 review | Complete implementation/focused modes | Resolved scoped findings and focused current-source evidence | none |
| 10-03/2 qualify | Final review/fixes | Final canonical evidence, qualification/security/validation and structured summary | none |

Plan 01 is wave 1; Plan 02 depends on 10-01 in wave 2; Plan 03 depends on 10-02 in wave 3. Shared consumer/CMake/script files require sequential waves, so parallel plans would create unnecessary conflicts. Each plan has two tasks and no task changes more than five files. No user setup is required. The leading phase task is a real end-to-end tracer; later tasks expand failure detection and qualification.

## Estimates and grounded verification

estimate-calibration returned factor 1, sample_count 0, confidence low. Raw projections are 32000 / 24000 / 24000 tokens, calibrated identically. No external docs/dependencies are required; no package install or legitimacy checkpoint is introduced.

Prior commands ground build/gabbaboy-snapshot-phase9 and scripts/check-gabbaboy-snapshot.sh. Existing --preflight-only compiles the actual changed consumer object; link the source consumer before each CTest. New focused/full modes are created in Plan 02 before their verifies are invoked. No grep/count-based acceptance gate was authored, so no match baseline is needed. Every runnable automated tag is immediately followed by its observable fails_when signal.

Planning validation is limited to frontmatter, plan structure, task-tag/failure-signal completeness and file tails; native builds/tests are reserved for execution. No user-facing test handoff is required.

