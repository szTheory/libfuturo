# Phase 12: Battery-Backed Snapshot and Save Recovery - Pattern Map

**Mapped:** 2026-11-05
**Files analyzed:** 15 expected existing-file extensions
**Analogs found:** 15 / 15

The full battery snapshot and host-recovery journey is new, but its parts have close analogs: the Nesturbator snapshot adapter, source and installed consumer snapshot tests, and host save transaction. All named paths were verified as git-tracked source.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `src/nesturbator_adapter.c` | service / adapter | request-response | same file | exact |
| `src/synthetic.c` | route / capability dispatch | request-response | same file | exact |
| `include/libfuturo/libfuturo.h` | provider / public API | request-response | same file | exact |
| `docs/contract.md` | utility / contract | request-response, file-I/O | same file | exact |
| `docs/nesturbator-profile.md` | utility / profile contract | request-response | same file | exact |
| `tests/nesturbator_save_fixture.h` | utility / generated fixture | transform | same file | exact |
| `tests/nesturbator_save_oracle.h` | test / independent oracle | transform | same file | exact |
| `tests/nesturbator_session.c` | test / source consumer | request-response, file-I/O | same file | exact |
| `tests/installed-consumer/nesturbator_session.c` | test / installed consumer | request-response, file-I/O | same file | exact |
| `tests/installed-consumer/CMakeLists.txt` | config / installed test registration | batch | same file | exact |
| `tests/installed-consumer/relocate-consumer.sh` | test / relocation runner | file-I/O, batch | same file | exact |
| `cmake/ValidateRequiredResults.cmake` | test / evidence validator | transform | same file | exact |
| `scripts/check.sh` | config / canonical check route | batch | same file | exact |
| `CMakeLists.txt` | config / source test registration | batch | same file | exact |
| `cmake/CheckContract.cmake` | test / contract traceability | transform | same file | exact |

The first ten paths follow RESEARCH.md's recommended structure. The CMake manifests, canonical script and contract checker are inferred supporting edits needed to make the source and relocated consumer evidence required. `cmake/ExpectNesturbatorSaveRestart.cmake` is a save-transaction analog, not a proposed same-session snapshot test.

## Pattern Assignments

### `src/nesturbator_adapter.c` (service / adapter, request-response)

**Analog:** `src/nesturbator_adapter.c:665-696, 767-867, 890-925`

Current extent logic (678-695) returns `LF_UNSUPPORTED` whenever a save span exists. Change this gate only for the qualified Nesturbator battery route. In restore, keep envelope/identity/continuation checks before `nesturbator_load_state`, and commit adapter continuation fields only after the native call succeeds (843-867). `lf_nesturbator_copy_media` already copies the exact span and reports the per-load core generation (913-925); preserve that separation from host acknowledgment.

### `src/synthetic.c` (route / capability dispatch, request-response)

**Analog:** `src/synthetic.c:283-310, 314-338`

```c
      case LF_CAP_SNAPSHOT:
      case LF_CAP_HARDWARE_VIDEO:
      case LF_CAP_CONCURRENT_USE:
        return LF_UNSUPPORTED;
...
    case LF_CAP_SNAPSHOT:
      if (is_nesturbator_profile(profile_id)) {
        *supported = 1U;
        return LF_OK;
      }
      return LF_UNSUPPORTED;
```

Keep capability discovery profile-level and retain unsupported synthetic/Muhtari routes; loaded-content checks belong in the adapter.

### `include/libfuturo/libfuturo.h` (provider / public API, request-response)

**Analog:** `include/libfuturo/libfuturo.h:193-243`

The comments at 196-217 establish opaque caller-owned snapshot spans, same live instance/session, serialized calls and refusal behavior. Update only the battery eligibility text. The `lf_copy_media` contract at 233-241 says generation is not a host revision or durability acknowledgment; keep the exact `+1` behavior out of this shared declaration.

### `docs/contract.md` and `docs/nesturbator-profile.md` (utility / contract docs)

**Analogs:** `docs/contract.md:121-202`; `docs/nesturbator-profile.md:153-196`

The shared contract assigns media persistence, recovery and durable acknowledgment to the host (contract lines 121-140), and snapshot ownership, restore order and refusal effects to the API (142-202). The profile currently limits snapshotting to battery-free content (profile lines 155-163); extend it with the exact generated MMC1 route and profile-specific generation postcondition. Preserve same-process/session scope and state that this is not durable snapshot recovery or crash isolation.

### `tests/nesturbator_save_fixture.h` and `tests/nesturbator_save_oracle.h` (utility/test, transform)

**Analogs:** `tests/nesturbator_save_fixture.h:18-66`; `tests/nesturbator_save_oracle.h:8-39`

Fixture builder excerpt (18-30, 48-66):

```c
    0xADU, 0x00U, 0x60U, 0x18U, 0x69U, 0x01U,
    0x8DU, 0x00U, 0x60U, 0x4CU, 0x0AU, 0x80U
...
destination[6] = 0x12U; /* MMC1 mapper 1 and battery-backed PRG RAM. */
...
memcpy(destination + header_bytes, lf_nesturbator_save_fixture_program,
       sizeof(lf_nesturbator_save_fixture_program));
```

Reuse this project-generated fixture for the positive path. Derive the alternate negative-control fixture in memory with equal size/board and different identity. The save oracle already checks the complete media extent against independent literals; extend the test oracle with independently reviewed progress, video and audio expectations for this fixture.

### `tests/nesturbator_session.c` (test / source consumer, request-response and file-I/O)

**Analog:** `tests/nesturbator_session.c:2200-2367, 2980-3045, 3469-3650`

The existing snapshot replay captures, mutates, restores and compares literal progress/video/audio on one instance (3521-3564, 3629-3636). Its refusal helper resets subject/control to one baseline and compares continuation (2980-3045); extend the pre-call and post-refusal vector with complete battery bytes, generation and host acknowledgment.

The host transaction stages a same-directory temporary file, injects a prefix-write failure before rename, removes the failed stage and publishes acknowledgment only after readback (2233-2262, 2347-2366). Reuse those helpers in the new same-session sequence. After the successful replacement, reopen the selected path and compare the full restored payload before acknowledging it.

### `tests/installed-consumer/nesturbator_session.c` (test / installed consumer, request-response and file-I/O)

**Analog:** `tests/installed-consumer/nesturbator_session.c:1265-1292, 1311-1529`

This is the independent public-API counterpart. It discovers capability, queries size after load, captures/restores and checks replay against a control (1348-1413, 1431-1448). Extend `snapshot_refusal_preserves` (1265-1292) to include the battery/media/acknowledgment vector. Do not depend on source-only adapter controls.

### `tests/installed-consumer/CMakeLists.txt` and `CMakeLists.txt` (config, batch)

**Analogs:** `tests/installed-consumer/CMakeLists.txt:255-260`; `CMakeLists.txt:378-400, 579-612`

Follow the existing bounded CTest registration with a required marker and a wrong-oracle control. Add the installed-consumer invocation as a distinct required result. The root CMake file also writes the installed-consumer required inventory; update that with the source test registrations.

### `tests/installed-consumer/relocate-consumer.sh` and `scripts/check.sh` (test/config, file-I/O and batch)

**Analogs:** `tests/installed-consumer/relocate-consumer.sh:1049-1090`; `scripts/check.sh:214-268, 434-453`

The relocation runner executes the installed snapshot CTest in an isolated stage, checks the exact marker, and records the moved archive and consumer hashes. Extend its report with exact battery fixture and route identity. Add all required source result rows to `scripts/check.sh`'s expected inventory and keep the canonical `./scripts/check.sh` relocation invocation fail-closed.

### `cmake/ValidateRequiredResults.cmake` (test / evidence validator, transform)

**Analog:** `cmake/ValidateRequiredResults.cmake:649-708`

Use the existing positive report assertion plus negative controls for missing result markers, wrong pin/profile/configuration/fixture, absent artifact identities and unsuccessful child status. Bind the battery consumer result to source, core, target, fixture and relocated LibFuturo/core/consumer artifacts.

### `cmake/CheckContract.cmake` (test / contract traceability, transform)

**Analog:** `cmake/CheckContract.cmake:125-155`

```cmake
require_text("docs/contract.md" "LC-SNAPSHOT-01"
  "snapshot ownership and capability contract")
require_text("include/libfuturo/libfuturo.h" "lf_get_snapshot_size"
  "public snapshot declarations")
require_text("docs/nesturbator-profile.md"
  "Machine snapshot capture and restore" "Nesturbator snapshot profile rules")
require_text("tests/nesturbator_session.c"
  "native content identity mismatch" "native snapshot content identity refusal case")
```

Extend these text-to-assertion checks for the general host generation rule, the selected profile's exact generation effect, battery refusal checks and installed-consumer proof.

## Shared Patterns

### Restore preflight and state publication

**Source:** `src/nesturbator_adapter.c:793-867`

Validate the envelope and session before native restore; publish adapter state only after native acceptance. Use a valid same-size foreign-content snapshot to reach native identity refusal separately from malformed/truncated preflight cases.

### Host acknowledgment after transaction success

**Sources:** `tests/nesturbator_session.c:2200-2367`; `cmake/ExpectNesturbatorSaveRestart.cmake:71-143`

Failed prefix staging preserves the previous selected file and acknowledgment. A later commit is acknowledged only after reopen/readback. Reuse the transaction semantics, but not the save-restart harness's fresh-process snapshot sequence.

### Source and relocated consumer evidence

**Sources:** `tests/nesturbator_session.c:3469-3650`; `tests/installed-consumer/nesturbator_session.c:1311-1529`; `tests/installed-consumer/relocate-consumer.sh:1049-1090`

Run the same public behavior in both consumers, with independent literal progress, video, audio and media expectations. The installed report must identify the exact moved artifacts.

## No Analog Found

| File or behavior | Role | Data Flow | Reason |
|---|---|---|---|
| Combined battery snapshot → changed media → failed save replacement → successful same-path replacement | consumer integration | request-response, file-I/O | Current snapshot replay and host save tests are separate. Compose their patterns in a new same-instance journey; do not restore a snapshot across processes. |

## Metadata

**Analog search scope:** `src/`, `include/libfuturo/`, `docs/`, `tests/`, `cmake/`, `scripts/` and root `CMakeLists.txt`.
**Files scanned:** 15 primary paths plus the save-restart transaction/report and contract-traceability seams.
**Pattern extraction date:** 2026-11-05.
**Tracked-source gate:** Every named source analog was confirmed by `git ls-files`. No tests or builds were run.
