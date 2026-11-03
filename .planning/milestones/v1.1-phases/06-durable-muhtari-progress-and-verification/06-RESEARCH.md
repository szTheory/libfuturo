<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
<!-- DATA_8B143F2A_START -->
## Decisions

### Battery diagnostic configuration and device mapping
- **D-01:** Preserve the existing `muhtari-ntsc-v1` default configuration and Phase 5's two-joystick behavior. Add only the named battery-diagnostic configuration needed to run the accepted pinned fixture: HSC plus SaveKey on Muhtari port 2, with the first joystick available. Keep one public profile ID; do not create a second system/profile matrix. Public profile/capability discovery MUST describe the selected configuration's effective input mask and media support so consumers do not treat the SaveKey port as a joystick. — **Reversibility:** costly — changing configuration discovery affects public declarations, adapter dispatch, profile docs, and installed-consumer assertions.
- **D-02:** Use the permitted MIT battery diagnostic recorded in Phase 5 context, at source commit `4642ded6d026f456acf798a43efb081b76987018` and manifest SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`. It exercises both HSC SRAM and SaveKey EEPROM; keep its fixture provenance separate from independently authored expected bytes and progress.

### Media identity, ownership, and import
- **D-03:** Expose Muhtari's battery storage as the one contiguous aggregate span and one generation value that the pinned core provides. Use a stable media-kind identity such as `muhtari-battery-v1`; report and validate the exact loaded extent (34,816 bytes for the selected HSC-plus-EEPROM diagnostic). Keep loaded-content identity and effective configuration in the host-owned save envelope, separate from media identity. Keep any relevant topology or firmware compatibility fields separate as well.
- **D-04:** Copy the native span into stable host-owned bytes; never expose or retain the core pointer. Validate envelope version, content/configuration identity, media identity, extent, and bounds before importing any byte. Reject incompatible identity or extent without changing active media. Import only after successful load and before the first positive guest advance. Guest generation is a source change token, not a host revision or durable-commit receipt.

### Host commit and restart evidence
- **D-05:** Reuse the accepted host commit boundary: stage the complete save in a temporary file in the destination directory, then treat same-filesystem rename as the ordinary commit point. Inject failure during a partial staging write before rename; preserve the prior file and its acknowledgment exactly, remove the temporary file, and prove recovery in a fresh process. Issue a success acknowledgment only after the commit point for the exact copied payload and generation. Do not claim power-loss, OS-crash, post-rename, damaged-storage, or multi-writer guarantees.
- **D-06:** The normal writer, committed fresh restorer, failed update, and fresh recovery processes must use the installed public artifacts and compare copied bytes plus continued diagnostic progress against independent literal expectations. Invalid identity/extent attempts must leave the live save unchanged and allow a valid continuation.

### Canonical verification
- **D-07:** Extend the existing relocated installed-consumer path and `./scripts/check.sh`; do not introduce another verification framework or duplicate package setup. Keep Muhtari session and Muhtari save/restart evidence as separate required results so a session pass cannot hide missing persistence proof. Bind reports to the exact installed executable/core artifacts and source pin.
- **D-08:** Keep the ordinary proof passing and calibrate a deliberate save/progress-oracle mismatch through the same independent comparator. The raw mismatched consumer must fail; the canonical route's negative-control wrapper must require that failure. Missing, disabled, skipped, cancelled, failed, unsupported, and incomplete required evidence must remain distinguishable, and none may count as a required pass. Retain existing unrelated result controls.
- **D-09:** Keep dependency and evidence scope flat: use the existing C17/CMake/CTest route and existing hashing/identity helpers where suitable; add no runtime storage or crypto dependency without a concrete need. Qualification remains the selected local macOS arm64 profile. Existing hosted allowance and sibling-project safety stops remain in force.
<!-- DATA_8B143F2A_END -->

### the agent's Discretion
<!-- DATA_E7C2A91F_START -->
## the agent's Discretion
Choose the exact configuration identifier and smallest public metadata-query extension, C record/function names, save-envelope byte layout, temporary-file naming, process-driver details, and result-row names. Preserve the decisions above, the Phase 5 default behavior, bounded ownership rules, and the trusted in-process model.
<!-- DATA_E7C2A91F_END -->

### Deferred Ideas (OUT OF SCOPE)
<!-- DATA_46D1B9A0_START -->
## Deferred Ideas

No new ideas were promoted. Preserve the existing deferrals: power-loss/OS-crash or post-rename recovery, journaling/two-generation storage, corruption repair, multi-writer/cloud synchronization, portable saves, snapshots, additional device/region profiles, browser/native player hosts, other-platform or hosted qualification, sibling operations, release, and publication.
<!-- DATA_46D1B9A0_END -->
</user_constraints>

<phase_requirements>
## Phase Requirements

<!-- DATA_75A1E903_START -->
| ID | Description | Research Support |
|---|---|---|
| SAVE-05 | A host can identify, copy, and import the selected profile's battery-backed media for the loaded content; incompatible identity or extent is rejected before changing active save data. | Config-aware discovery, owned aggregate copy, envelope validation, and pre-advance import through the installed consumer. [VERIFIED: .planning/REQUIREMENTS.md:20] |
| SAVE-06 | A fresh host process can restore the prior process's committed battery bytes and verify continued diagnostic progress; a failed host commit preserves the previous durable save. | Writer/restorer/failure/recovery process sequence reusing the current staged-rename save harness. [VERIFIED: .planning/REQUIREMENTS.md:21] |
| AUTO-04 | The canonical local verification route includes the Muhtari installed-consumer and save/restart proof, distinguishes missing, skipped, failed, and unsupported results, and demonstrates that a deliberate output mismatch fails the independent oracle. | Separate required result rows, artifact-bound reports, missing/outcome controls, and a save/progress oracle mismatch control in `./scripts/check.sh`. [VERIFIED: .planning/REQUIREMENTS.md:26] |
<!-- DATA_75A1E903_END -->
</phase_requirements>

# Phase 6: Durable Muhtari Progress and Verification — Research

**Researched:** 2026-11-02  
**Domain:** C17 emulator adapter, host-owned battery persistence, relocated installed-consumer verification  
**Confidence:** MEDIUM

## Summary

Keep the one `muhtari-ntsc-v1` profile and add one diagnostic-only load configuration. The current public load request already selects a configuration, but the profile and capability queries do not; make those existing queries configuration-aware, with a null selector retaining the Phase 5 default. Report port-0 joystick inputs only for the battery configuration and media-copy support for that configuration. Keep exact media extent content-specific until load/copy. [VERIFIED: include/libfuturo/libfuturo.h:91-93,191-193; src/muhtari_adapter.c:19-22,109-141]

Expose Muhtari's native battery span only through the existing copy/import calls. Copy the single aggregate span into caller-owned storage, identify the media kind independently from content/configuration, and reject all incompatible save envelopes before import. Reuse the existing same-directory temporary-file/rename commit boundary, four-process save journey, relocated package isolation, and fail-closed result validator. The pinned diagnostic provides independent progress checkpoints of HSC/EEPROM counters 1/1 and then 2/2, with all 34,816 bytes compared. [CITED: pinned Muhtari embedding contract](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md); [CITED: pinned Muhtari test expectations](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/testing.md); [VERIFIED: tests/installed-consumer/nesturbator_session.c:415-476,562-581,895-991]

**Primary recommendation:** use one config selector consistently for profile discovery, capability discovery, and loading; extend the existing relocated consumer with a distinct Muhtari save/restart result and a negative control that corrupts an expected save/progress literal in the same comparator used by the normal proof. [VERIFIED: include/libfuturo/libfuturo.h:91-93,191-193; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-01,D-07,D-08]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Select effective joystick/battery configuration and expose Muhtari media | API / Backend | — | The adapter owns native configuration and public capability dispatch. [VERIFIED: src/muhtari_adapter.c:263-317; src/synthetic.c:263-307,508-522] |
| Save envelope, persistence, commit receipt, and restore rejection | API / Backend (host consumer) | Database / Storage (filesystem) | The host owns identity association, serialization, file I/O, recovery, and durable acknowledgment; the core supplies in-memory media only. [VERIFIED: docs/contract.md:121-130; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-03-D-05] |
| Relocated artifact and required-result proof | API / Backend (consumer) | Build / CI | The installed consumer exercises public artifacts; CMake/CTest and the canonical shell route aggregate evidence. [VERIFIED: scripts/check.sh:290-305,416-435; CMakeLists.txt:522-531] |

## Standard Stack

### Core

| Library/tool | Version | Purpose | Why Standard |
|---|---|---|---|
| C | C17, extensions off | Public API and installed consumer | Already the required project language. [VERIFIED: CMakeLists.txt:1-8] |
| CMake / CTest | Existing project route; local probe found 4.4.3 / 4.4.3 | Build, register required checks, run tests | Phase 5 and the canonical check script already use them. [VERIFIED: CMakeLists.txt:1-8; scripts/check.sh:330-354; command probes this session] |
| Muhtari | Exact Phase 5 source pin `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | Real core linked into the public consumer | Keep it optional in the base package and use the same pinned dependency already resolved by the existing build. [VERIFIED: docs/muhtari-profile.md:1-4; CMakeLists.txt:10-14,65-71] |

### Supporting

| Library/tool | Version | Purpose | When to Use |
|---|---|---|---|
| POSIX file APIs | Existing platform APIs | Stage save bytes and commit by rename | In the test host only; retain the already tested same-directory temporary file pattern. [VERIFIED: tests/installed-consumer/nesturbator_session.c:415-476] |
| Existing SHA-256/identity helper | In-repo test helper | Identify fixture/content bytes and report artifact identities | Reuse the current helper where suitable; do not represent an unkeyed digest as authentication. [VERIFIED: tests/installed-consumer/nesturbator_session.c:649-674; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-09] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|---|---|---|
| One profile with a named diagnostic configuration | A second public profile ID | Rejected by D-01; a second profile creates another public profile matrix and duplicates profile documentation/assertions. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-01] |
| Existing CMake/CTest/relocation path | A new persistence test framework or package setup | Rejected by D-07/D-09; duplicated setup increases maintenance without a new evidence boundary. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-07,D-09] |

**Installation:** no new external package. Keep Muhtari optional and use the existing opt-in build. [VERIFIED: docs/muhtari-profile.md:33-37; CMakeLists.txt:10-14]

## Project Constraints (from AGENTS.md)

- Preserve the selected project name and one canonical core implementation with a thin adapter; this phase must not imply stable ABI, plugin isolation, or broader support. [VERIFIED: AGENTS.md, Product and architecture]
- Use only the approved Muhtari source/fixture pin and project-owned verification. Do not edit, build, run tests in, or otherwise operate on sibling repositories. No Muhtari build/test/runner execution is part of this research. [VERIFIED: AGENTS.md, Product and architecture; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-02,D-09]
- Keep persistent game media distinct from machine snapshots and host revisions; specify ownership, import timing, errors, limits, and side effects. [VERIFIED: AGENTS.md, Product and architecture]
- Use the installed C17/CMake/CTest route, independent lawful fixtures, and the shipped consumer boundary. Keep raw saves and ROM/BIOS bytes out of tracked files. [VERIFIED: AGENTS.md, Quality and workflow]
- Continue no further than this phase; do not dispatch hosted CI, hardware, release, publication, or sibling operations. The previous hosted allowance and upstream stops remain in force. [VERIFIED: .planning/STATE.md, Blockers/Concerns; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-09]

## Architecture Patterns

### System Architecture Diagram

~~~text
Pinned MIT diagnostic + exact source pin
                 |
                 v
Relocated installed consumer ---> config-aware public C API
                 |                         |
                 |                         v
                 |                 Muhtari battery span
                 |                 (copy/import only)
                 v                         |
Independent byte/progress oracle <---------+
                 |
                 v
Host envelope -> same-directory stage -> rename commit -> fresh process restore
                 |
                 v
Separate required session and save/restart rows -> fail-closed result validator
~~~

The diagram traces the save proof through installed artifacts and the host-owned storage boundary; no file/database format is delegated to the core. [VERIFIED: docs/contract.md:121-130; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-03-D-08]

### Recommended Project Structure

~~~text
include/libfuturo/libfuturo.h             # config-aware profile/capability query contract
src/muhtari_adapter.c                     # config selection, aggregate media bridge
src/synthetic.c                           # shared profile/capability/media dispatch
docs/contract.md                          # ownership and host commit semantics
docs/muhtari-profile.md                   # default and battery config values
tests/installed-consumer/muhtari_save.c   # writer/restorer/failure process modes
tests/installed-consumer/muhtari_save_fixture.h  # fixture pin/provenance helper
tests/installed-consumer/muhtari_save_oracle.h   # independent literal progress/media expectations
tests/installed-consumer/relocate-consumer.sh   # moved-prefix process/report integration
CMakeLists.txt; cmake/ValidateRequiredResults.cmake; scripts/check.sh
~~~

Names for the new consumer/oracle files are recommendations; alternatively extend the existing Muhtari consumer if that keeps the process modes clearer. Do not couple the fixture generator to the expected-byte oracle. [VERIFIED: tests/installed-consumer/muhtari_fixture.h; tests/installed-consumer/muhtari_oracle.h; tests/installed-consumer/nesturbator_session.c:649-704]

### Pattern 1: Configuration-aware metadata with unchanged default

**What:** Add an optional configuration selector to the existing profile and capability queries and resolve null through the same default used by loading. Recommend the discrete ID `muhtari-ntsc-battery-diagnostic`; retain `muhtari-ntsc-v1` as the profile and `muhtari-ntsc-joystick-default` as the default configuration. [VERIFIED: src/muhtari_adapter.c:19-22,281-301; RECOMMENDATION: phase discretion]

<!-- DATA_65AF3D20_START -->
> static const char k_profile_id[] = "muhtari-ntsc-v1";
> static const char k_configuration_id[] = "muhtari-ntsc-joystick-default";
<!-- DATA_65AF3D20_END -->
[VERIFIED: src/muhtari_adapter.c:19-22]

**When to use:** Before a consumer chooses controls or relies on media support, so discovery describes the same effective configuration it will load. The default reports its two-joystick mask and media unsupported; the diagnostic configuration reports only the first joystick's input bits and media support. Exact loaded extent remains dynamic and is returned from a successful copy. [VERIFIED: include/libfuturo/libfuturo.h:154-188; src/muhtari_adapter.c:11,109-141,292-301; src/synthetic.c:273-285,508-522]

<!-- DATA_F8136A90_START -->
> /* muhtari-ntsc-v1 uses bit 0 and bits 4-7 for
>    port 0 (Button 1, Up, Down, Left, Right) and bits 8, 12-15 for port 1. */
<!-- DATA_F8136A90_END -->
[VERIFIED: include/libfuturo/libfuturo.h:78-85]

**Smallest seam:** Keep one profile ID and reuse the selector already present on `lf_load_request`. Change `lf_get_profile` and `lf_get_capability` to take that same optional selector. This is a source/API change but the project has no stable ABI promise; it avoids a parallel config registry or a new generic options structure. Make all existing callers pass null/default and assert the old Phase 5 values unchanged. [VERIFIED: include/libfuturo/libfuturo.h:91-93,191-193; docs/muhtari-profile.md:161-165]

### Pattern 2: Aggregate copy and validate-before-import

**What:** After successful load, call Muhtari's battery query, verify its size record/layout/topology/extent, copy its span into the caller's buffer, and publish the stable media-kind identity and native generation. Never return or keep the core's data pointer. Import uses the same one span and identity; reject wrong identity or any extent mismatch without writing one byte. [CITED: pinned Muhtari public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h); [CITED: pinned Muhtari embedding contract](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md); [VERIFIED: include/libfuturo/libfuturo.h:145-152,209-226]

**Battery geometry quote:**

<!-- DATA_B4C8E612_START -->
> Both | 34,816 | HSC SRAM followed by EEPROM
<!-- DATA_B4C8E612_END -->

The pinned layout is one raw span, not separate HSC and EEPROM slots. The battery configuration should use `muhtari-battery-v1` as media-kind identity; loaded-content SHA-256 and effective configuration remain envelope fields. [CITED: pinned Muhtari embedding contract](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md); [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-03]

**Import order:** read and decode the envelope; verify format/version/header length/file length, bounded exact extent, NUL-terminated identities, content identity, configuration identity, and media-kind identity; only then call public import after successful load and before first positive advance. After each rejected identity/extent case, copy live media and prove it is byte-identical, then perform a valid import and continuation. [VERIFIED: include/libfuturo/libfuturo.h:220-226; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-04,D-06]

### Pattern 3: Host commit and restart proof

**What:** Reuse the Nesturbator save test's envelope, explicit encoding, full readback, same-directory stage, pre-rename partial-write injection, cleanup, and acknowledgment checks. Keep this code in the host consumer; do not put file I/O in `src/muhtari_adapter.c`. [VERIFIED: tests/installed-consumer/nesturbator_session.c:23-55,260-413,415-476,479-581; docs/contract.md:121-130]

**Four-process journey:** (1) writer loads the pinned diagnostic using the battery configuration, advances to 1/1, copies/compares the entire expected media, then commits exactly those bytes and generation; (2) committed fresh restorer loads, validates envelope, imports before guest work, proves 1/1 immediately after import and advances to 2/2; (3) failed-update process starts from committed 1/1, advances in memory to 2/2, injects a partial staging write before rename, and verifies old file and old acknowledgment remain exact plus temporary cleanup; (4) a fresh recovery process imports the prior 1/1 commit and again reaches expected 2/2. Keep the committed-restorer and failure-recovery invocations distinct. [CITED: pinned Muhtari test expectations](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/testing.md); [VERIFIED: tests/installed-consumer/relocate-consumer.sh:665-744; tests/installed-consumer/nesturbator_session.c:895-1052]

**Commit rule:** acknowledgment is created only after successful close+rename and exact committed-file readback for the copied payload/generation. A copied payload or changed generation alone is not a commit. [VERIFIED: tests/installed-consumer/nesturbator_session.c:415-476,479-581; include/libfuturo/libfuturo.h:209-226]

### Independent oracle details

Use the pinned MIT binary only as the diagnostic fixture. Keep its manifest entry/pin/digest report separate from expected bytes and progress; do not copy the upstream test implementation. The expected media can be built from the documented FF-filled fresh baseline and reviewed diagnostic writes, then checked across all bytes plus a fixed digest. [CITED: pinned Muhtari fixture manifest](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt); [CITED: pinned Muhtari battery diagnostic](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.s); [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-02,D-06]

The assembly reads/writes HSC addresses `$1100/$1101`; HSC SRAM starts at `$1000`, so those are the low/high counter bytes at aggregate offsets `0x100/0x101`. For SaveKey, the diagnostic sends address bytes `$60`, then `$00` (address `$6000`) and writes low then high; the EEPROM follows the first 2,048 HSC bytes, yielding aggregate offsets `0x6800/0x6801`. A fresh load fills battery storage with `0xFF`; the diagnostic rolls the initial `0xFFFF` counters to 1/1, and the imported continuation reaches 2/2. Compare all other bytes to the independently expected unchanged `0xFF` fill. This byte-index derivation is an inference from the pinned memory map and diagnostic assembly, not executed evidence. [CITED: pinned HSC memory map](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/hardware/cartridge.md); [CITED: pinned SaveKey address protocol](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/hardware/controllers.md); [CITED: pinned battery diagnostic](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.s)

The fixture provenance to assert is source commit `4642ded6d026f456acf798a43efb081b76987018`, MIT, manifest SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`. Keep the raw ROM under ignored build output and verify its digest before consumer execution. [CITED: pinned Muhtari fixture manifest](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt); [VERIFIED: .planning/phases/05-installed-muhtari-session/05-CONTEXT.md D-13]

### Installed-consumer and result pattern

Extend `tests/installed-consumer/relocate-consumer.sh` with a Muhtari save/restart mode or equivalent separate invocation. Keep the existing relocated-prefix checks and use the installed public header, libfuturo archive, and Muhtari archive; make checkout/build paths unavailable at configure/build/run as today. Add the Muhtari save result as its own required route row beside `installed_muhtari_session`, and validate a distinct report marker, source pin, executable digest, and installed archive identities. [VERIFIED: tests/installed-consumer/relocate-consumer.sh:647-665,811-860; scripts/check.sh:290-305,416-435; CMakeLists.txt:522-531]

<!-- DATA_64BC270E_START -->
> file(APPEND "${_required_route_results}"
>   "consumer|installed_consumer_save_restart|required\n"
>   "consumer|installed_consumer_load_refusal|required\n"
>   "consumer|installed_muhtari_session|required\n"
<!-- DATA_64BC270E_END -->
[VERIFIED: CMakeLists.txt:526-531]

Add one save/progress oracle negative control using the same media/progress comparator as normal acceptance: the unmodified consumer passes; a deliberately wrong expected byte or counter makes the raw consumer exit as an ordinary assertion failure; the wrapper succeeds only when it sees that exact mismatch. Keep the existing indexed-output control. Extend validator self-controls so missing save marker/row, missing artifact hash, wrong source pin, disabled/skipped/cancelled, unsupported, timeout, and nonzero child evidence cannot become a required pass. Preserve advisory and existing Nesturbator controls. [VERIFIED: cmake/ExpectMuhtariOracleFailure.cmake:1-53; cmake/ValidateRequiredResults.cmake:130-215,280-390; scripts/check.sh:227-310,438-463]

### Anti-Patterns to Avoid

- Treating SaveKey port 2 as an input joystick, or exposing the default two-port input mask under the diagnostic config. The exact effective mask must follow the selected device topology. [VERIFIED: include/libfuturo/libfuturo.h:48-55; src/muhtari_adapter.c:11,297-300]
- Returning or retaining Muhtari's native battery pointer, or importing before validating the entire envelope. Copy and validate first. [CITED: pinned Muhtari embedding contract](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md); [VERIFIED: include/libfuturo/libfuturo.h:209-226]
- Treating generation as a host revision, commit receipt, or monotonic write count. It is only the core's equality/change token. [VERIFIED: include/libfuturo/libfuturo.h:209-217; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-04,D-05]
- Comparing only counter fields or a sample of media bytes. Compare full span and fixed expectations, including untouched FF bytes, before/after import and after failure recovery. [CITED: pinned Muhtari test expectations](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/testing.md)
- Letting the normal writer and oracle mismatch use different comparison paths, or aggregating session and persistence into one required row. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-07,D-08]
- Claiming crash/power-loss safety from rename, or claiming a digest provides authenticity. Keep the evidence to same-filesystem pre-rename failure and exact byte identity. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-05,D-09]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Core battery persistence | Core-side file handling or a new battery format | Muhtari's aggregate battery API plus existing libfuturo copy/import contract | Host owns files and commit semantics; core span is only in-memory media. [VERIFIED: docs/contract.md:121-130] |
| Commit/recovery | A new journal, two-generation store, or persistence framework | Existing temporary-file/rename and prior-commit recovery helper | It already tests the accepted pre-rename failure boundary. [VERIFIED: tests/installed-consumer/nesturbator_session.c:415-476,895-991] |
| Hashing/package identity | New crypto or storage dependency | Existing SHA-256/test identity helper and installed artifact hashing | D-09 keeps dependencies flat; unkeyed SHA-256 identifies exact bytes but does not authenticate them. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-09; scripts/check.sh:416-435] |

**Key insight:** Core media bytes, content/config identity, guest generation, and host durable acknowledgment are different facts. Keep each in its existing owner and join them only in the host envelope/report. [VERIFIED: docs/contract.md:121-130; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-03-D-05]

## Common Pitfalls

### Configuration metadata goes stale

**What goes wrong:** consumers see two joystick ports or no battery capability when loading the battery diagnostic, or assume a profile-global mask. **Why:** current metadata queries accept only a profile ID and adapter load is hard-coded to HSC off/two joysticks. **How to avoid:** use the same optional configuration selector for discovery and load; keep null/default behavior unchanged; test both configs. **Warning signs:** a SaveKey input bit is accepted or a config query reports an effective ID different from load result. [VERIFIED: include/libfuturo/libfuturo.h:91-93,191-193; src/muhtari_adapter.c:19-22,281-301]

### Import partially mutates active save

**What goes wrong:** a malformed or wrong-content save changes some live bytes before rejection. **Why:** host trusts payload identity/length or calls import before checking it. **How to avoid:** decode and validate all bounds and identities before the single public import, then prove rejected calls leave a fresh baseline unchanged and permit valid import. **Warning signs:** any changed media byte or generation after an invalid attempt. [VERIFIED: include/libfuturo/libfuturo.h:220-226; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-04,D-06]

### Restorer runs guest work too early

**What goes wrong:** reset code advances counters from the fresh baseline before saved bytes are imported. **Why:** import is delayed until after a positive advance. **How to avoid:** successful load, then validate/import, then first positive guest work. Assert 1/1 immediately after import and 2/2 only after continuation. [CITED: pinned Muhtari embedding contract](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md); [VERIFIED: include/libfuturo/libfuturo.h:220-226]

### SaveKey data is compared before programming completes

**What goes wrong:** expected counter bytes or generation are checked while EEPROM write-cycle work is pending. **Why:** the diagnostic must poll the device after STOP before readback. **How to avoid:** run the pinned routine through its ready poll and compare committed battery bytes only at its reported completed point. **Warning signs:** mailbox says progress but SaveKey byte remains stale. [CITED: pinned Muhtari battery diagnostic](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.s); [CITED: pinned Muhtari controller documentation](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/hardware/controllers.md)

### Failed staging write is mistaken for lost prior commit

**What goes wrong:** failure handling updates the host acknowledgment before rename or leaves a partial temporary file. **Why:** the attempted generation is confused with committed state. **How to avoid:** seed the previous acknowledgment, inject before rename, compare old final bytes/header/ack, and assert staging cleanup; then recover in a fresh process. **Warning signs:** report acknowledges attempted generation, old file differs, or scratch remains. [VERIFIED: tests/installed-consumer/nesturbator_session.c:415-476,895-991; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-05]

### Persistence evidence is hidden by session pass

**What goes wrong:** the canonical route is green without save/restart evidence or accepts a broken save oracle. **Why:** one result row aggregates unrelated evidence, or the negative wrapper tests a different comparator. **How to avoid:** distinct required session and save/restart rows, reports tied to executable/core hashes and source pin, plus a raw wrong-save/progress invocation that must fail ordinarily. **Warning signs:** missing row/marker/hash or wrong child exit still yields overall pass. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-07,D-08; cmake/ValidateRequiredResults.cmake:130-215]

## Code Examples

The load request already selects a configuration. The proposed metadata-query change should accept that same optional selector and keep its null/default behavior aligned with loading; the current query declarations remain profile-wide:

<!-- DATA_3E29B5F1_START -->
> /* Existing lf_load_request field; NULL selects the profile default. */
> const char *configuration_id;
> lf_status lf_get_profile(const char *profile_id, lf_profile *out);
> lf_status lf_get_capability(const char *profile_id, lf_capability capability,
>                             uint32_t *supported);
<!-- DATA_3E29B5F1_END -->
[VERIFIED: include/libfuturo/libfuturo.h:91-93,191-193]

<!-- DATA_A1C74F08_START -->
> static const char k_profile_id[] = "muhtari-ntsc-v1";
> static const char k_configuration_id[] = "muhtari-ntsc-joystick-default";
<!-- DATA_A1C74F08_END -->
[VERIFIED: src/muhtari_adapter.c:19-22]

<!-- DATA_F5D80C21_START -->
> media.hsc_mode = MUHTARI_HSC_OFF;
> media.port[0] = MUHTARI_PORT_JOYSTICK;
> media.port[1] = MUHTARI_PORT_JOYSTICK;
> media.expansion = MUHTARI_EXPANSION_OFF;
<!-- DATA_F5D80C21_END -->
[VERIFIED: src/muhtari_adapter.c:292-301]

The default branch preserves those existing load fields. The alternate branch selects HSC and a SaveKey on the second physical port while leaving the first joystick available. Muhtari's pinned public declarations define the selectors as follows:

<!-- DATA_2A9F410C_START -->
> enum { MUHTARI_HSC_AUTO = 0, MUHTARI_HSC_ON = 1, MUHTARI_HSC_OFF = 2 };
> MUHTARI_PORT_JOYSTICK = 5,
> MUHTARI_PORT_SAVEKEY = 257
<!-- DATA_2A9F410C_END -->
[CITED: pinned Muhtari public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h)

### Diagnostic expectation evidence

<!-- DATA_C19E06B7_START -->
> The driver first requires independent HSC and EEPROM counts 1/1 then 2/2; its media judge checks all 34,816 bytes, untouched FF bytes included.
<!-- DATA_C19E06B7_END -->
[CITED: pinned Muhtari test expectations](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/testing.md)

The source fixture pins are distinct from that oracle:

<!-- DATA_90DA14FC_START -->
> tests/diag/battery.a78    this-repo    4642ded6d026f456acf798a43efb081b76987018    MIT    10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4    -
<!-- DATA_90DA14FC_END -->
[CITED: pinned Muhtari fixture manifest](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt)

## State of the Art

| Current approach | Phase 6 approach | When Changed | Impact |
|---|---|---|---|
| Profile-wide discovery; Muhtari copy dispatch returns unsupported | Config-aware profile/capability discovery; battery copy/import for the diagnostic configuration | This phase | Keeps one profile while making controller/media claims match the selected load configuration. [VERIFIED: include/libfuturo/libfuturo.h:191-193; src/synthetic.c:273-285,508-522] |
| Nesturbator supplies the only installed save/restart proof | Add a separate Muhtari installed save/restart result through the same relocation route | This phase | Adds second-core save evidence without making the session row stand in for persistence. [VERIFIED: scripts/check.sh:290-305,416-435] |

## Risk and Limits

- This qualifies only the selected local macOS arm64 profile and the exact source/fixture pins; it does not establish general Atari 7800 compatibility, other platforms, hosted CI, hardware, or browser support. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-09; .planning/ROADMAP.md, Phase 6 Scope and Evidence Limits]
- The selected core remains trusted and in-process. This route does not add crash isolation. [VERIFIED: AGENTS.md, Product and architecture; docs/muhtari-profile.md:1-8]
- Evidence covers a controlled pre-rename staging failure and same-filesystem rename as ordinary commit point only. It does not establish power-loss/OS-crash durability, post-rename failure recovery, damaged-storage repair, or multi-writer conflict handling. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-05 and Deferred Ideas]
- A fixture/source digest and executable/archive SHA-256 bind evidence to bytes; they do not authenticate the origin or establish reproducible builds. [VERIFIED: scripts/check.sh:416-435; tests/installed-consumer/relocate-consumer.sh:811-860]
- This research inspected pinned source and local declarations only; no Muhtari build, test, emulator run, sibling operation, or hosted action was performed. Runtime acceptance remains for the planned phase execution. [VERIFIED: .planning/STATE.md, Session Continuity and Blockers/Concerns]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | The recommended alternate configuration identifier is `muhtari-ntsc-battery-diagnostic`. This is a discretionary name, not an upstream or existing API value. | Architecture Patterns | Renaming it is a coordinated source/docs/consumer edit; no compatibility promise exists yet. [ASSUMED] |

## Open Questions

None for planning. The configuration identifier is a reversible naming recommendation; the selected aggregate span, fixture, commit boundary, consumer boundary, and limits are fixed in CONTEXT.md. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|---|---|---|---|---|
| macOS arm64 / Apple Clang | Canonical local check and installed consumer | ✓ | Darwin arm64; Apple clang 21.0.0 | None for selected qualification profile. [VERIFIED: uname/clang probes this session] |
| CMake / CTest | Existing build/test route | ✓ | 4.4.3 / 4.4.3 | None required. [VERIFIED: command probes this session] |
| SHA-256 utility | Fixture and artifact identity | ✓ | shasum 6.02 | Existing project helper for C-side identity. [VERIFIED: command probe this session] |
| Muhtari source/artifact | Optional installed consumer | Existing opt-in pinned dependency path | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | No default-package dependency; canonical route explicitly enables it. [VERIFIED: CMakeLists.txt:10-14,65-71; docs/muhtari-profile.md:33-37] |

**Missing dependencies with no fallback:** none identified. No build or test was run as part of research.

## Validation Architecture

### Test Framework

| Property | Value |
|---|---|
| Framework | C17 tests registered with CTest; local CMake/CTest 4.4.3 is available. [VERIFIED: CMakeLists.txt:1-8; command probes this session] |
| Config file | CMakeLists.txt; tests and required target/result manifests are generated at configure time. [VERIFIED: CMakeLists.txt:10-18,510-531] |
| Quick run command | `ctest --test-dir build/check --output-on-failure -R '^(conformance|muhtari_session|muhtari_media_contract|muhtari_oracle_negative_control|required_result_controls)$'` after the matching build; `muhtari_media_contract` is a proposed Wave 0 test. [VERIFIED: scripts/check.sh:330-354; RECOMMENDATION: validation plan] |
| Full suite command | `./scripts/check.sh` (canonical build, CTest, relocated consumers, result aggregation). [VERIFIED: .planning/config.json workflow.test_command; scripts/check.sh:1-20,330-354,416-488] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|---|---|---|---|---|
| SAVE-05 | Both configuration queries describe the selected effective input mask/media capability; copied aggregate bytes are stable/owned; wrong content/config/media/extent is rejected without live mutation; valid import works before positive advance. | API contract + installed consumer | `ctest --test-dir build/check --output-on-failure -R '^(conformance|muhtari_session|muhtari_media_contract)$'` then `./scripts/check.sh` | Existing adapter/API/conformance files; new Muhtari media assertions and save consumer required. [VERIFIED: src/muhtari_adapter.c; src/synthetic.c:243-307,508-565; tests/installed-consumer/muhtari_session.c] |
| SAVE-06 | Separate writer, committed fresh restorer, failed staging update, and fresh recovery prove exact bytes, commit receipt, and 1/1→2/2 progress. | Installed multi-process integration | `./scripts/check.sh` (relocation script gains a Muhtari save/restart mode). | Nesturbator save/restart harness exists; Muhtari battery consumer/oracle and distinct report row are gaps. [VERIFIED: tests/installed-consumer/relocate-consumer.sh:665-744; scripts/check.sh:416-435] |
| AUTO-04 | Canonical route requires distinct session/save rows, rejects absent/incomplete states, and calibrates a wrong save/progress expectation through the same comparator. | Result-validator self-control + end-to-end route | `ctest --test-dir build/check --output-on-failure -R '^(required_result_controls|muhtari_save_oracle_negative_control)$'` then `./scripts/check.sh` | Result aggregation exists; add save row, markers, artifact/source validation, and save-oracle control. [VERIFIED: CMakeLists.txt:486-490,522-531; cmake/ValidateRequiredResults.cmake; scripts/check.sh:227-310,438-488] |

### Sampling Rate

- **Per task commit:** run targeted CTest cases after the matching configure/build for changed API or comparator code; do not treat this as installed-consumer proof. [VERIFIED: scripts/check.sh:330-354; RECOMMENDATION: validation plan]
- **Per wave merge:** run `./scripts/check.sh` so package relocation, fresh processes, required-row aggregation, and negative controls exercise the same canonical route. [VERIFIED: .planning/WORKFLOW.md, Plan verification early; scripts/check.sh:416-488]
- **Phase gate:** full route green on local macOS arm64; retain unrun hosted/hardware/platform profiles as unsupported or unqualified. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-09; .planning/ROADMAP.md, Phase 6 Scope and Evidence Limits]

### Wave 0 Gaps

- [ ] Add config-aware public profile/capability query assertions for default and battery diagnostic, preserving the Phase 5 default.
- [ ] Implement Muhtari aggregate copy/import and save-envelope mismatch/non-mutation assertions.
- [ ] Add the pinned fixture provenance/digest path and an independent full-span byte/progress oracle.
- [ ] Add four fresh-process save modes, failed-stage control, relocated report fields, and the distinct required Muhtari save/restart row.
- [ ] Add negative controls for wrong expected battery/progress values and missing/incomplete save evidence in the existing result validator.

No new framework or package installation is needed. [VERIFIED: CMakeLists.txt; .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-07,D-09]

## Security Domain

Security enforcement is enabled in `.planning/config.json`; the scope is untrusted or malformed local save-envelope bytes crossing into live in-process media. The accepted in-process core remains trusted and is not sandboxed. [VERIFIED: .planning/config.json workflow.security_enforcement; AGENTS.md, Product and architecture]

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---|---|---|
| V2 Authentication | No | No account or user authentication path is introduced. [VERIFIED: Phase 6 boundary in .planning/ROADMAP.md] |
| V3 Session Management | No | No web session or token lifecycle is introduced. [VERIFIED: Phase 6 boundary in .planning/ROADMAP.md] |
| V4 Access Control | No | No multi-user authorization or cross-user storage is introduced. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md Deferred Ideas] |
| V5 Input Validation | Yes | Validate every envelope field, exact file/payload length, identity, supported configuration, buffer bound, and arithmetic before import. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-04; tests/installed-consumer/nesturbator_session.c:584-646] |
| V6 Cryptography | No new cryptographic control | SHA-256 is an identity/digest check only; there is no key, secret, authenticity, or encryption requirement. Do not add a crypto dependency. [VERIFIED: .planning/phases/06-durable-muhtari-progress-and-verification/06-CONTEXT.md D-09] |

### Known Threat Patterns for C/POSIX Save Handling

| Pattern | STRIDE | Standard Mitigation |
|---|---|---|
| Truncated, oversized, or malformed envelope | Tampering / Denial of Service | Check header before allocation; use checked size arithmetic; require exact file length and exact loaded extent. [VERIFIED: tests/installed-consumer/nesturbator_session.c:584-646] |
| Cross-content/config/media save import | Tampering | Compare each independently stored identity before calling import; verify unchanged active bytes after rejection. [VERIFIED: docs/contract.md:121-130; CONTEXT D-04,D-06] |
| Partial host write replaces usable save | Denial of Service | Stage in destination directory; only rename after complete write/close; inject failure before rename and remove staging file. [VERIFIED: tests/installed-consumer/nesturbator_session.c:415-476] |
| False commit acknowledgment | Repudiation | Acknowledge only the exact read-back payload after rename; record payload extent and guest generation together. [VERIFIED: tests/installed-consumer/nesturbator_session.c:479-581] |

## Sources

### Primary (HIGH confidence)

- Local public API and adapter source opened directly: `include/libfuturo/libfuturo.h`, `src/muhtari_adapter.c`, `src/synthetic.c`, `docs/contract.md`, `CMakeLists.txt`, `scripts/check.sh`, and installed-consumer/result files. Exact claims are cited at source locations above. [VERIFIED: listed files]

### Primary (MEDIUM confidence)

- [Pinned Muhtari public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h) — battery metadata fields and device selectors. [CITED]
- [Pinned Muhtari embedding contract](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md) — aggregate layout, ownership, generation, import timing. [CITED]
- [Pinned battery fixture/config](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.cfg), [diagnostic](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.s), and [fixture manifest](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt) — fixture topology, progress behavior, MIT pin and digest. [CITED]
- [Pinned Muhtari test expectations](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/testing.md) — independent counter checkpoints and complete battery-span comparison. [CITED]
- [Pinned HSC memory map](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/hardware/cartridge.md) and [SaveKey protocol](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/hardware/controllers.md) — byte-offset inference for the diagnostic oracle. [CITED]

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — read from current CMake and canonical script; no package selection required.
- Architecture: MEDIUM — local public seam and host-save precedent are direct; upstream battery behavior was inspected at the supplied exact pin but not executed.
- Pitfalls: MEDIUM — grounded in existing host-save tests, locked Phase 6 context, and pinned upstream documentation.

**Research date:** 2026-11-02  
**Valid until:** 2026-12-02 for project architecture and the pinned upstream contracts; recheck if source pins or public declarations change.
