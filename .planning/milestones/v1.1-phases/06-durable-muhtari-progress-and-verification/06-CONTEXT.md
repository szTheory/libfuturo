# Phase 6: Durable Muhtari Progress and Verification - Context

**Gathered:** 2026-11-02
**Status:** Ready for planning

<domain>
## Phase Boundary

Extend the Phase 5 relocated installed consumer so the selected Muhtari NTSC profile can expose and restore its content's battery-backed media through the public C boundary. Prove game-written progress across fresh processes, preserve the previous host commit after a controlled failed commit, and make the canonical local verification route report honest, fail-closed evidence.

Keep the Phase 5 default joystick configuration and its two-port input behavior intact. Phase 6 may add one narrowly scoped battery-diagnostic configuration needed by the approved fixture, with truthful configuration-specific metadata. This does not add a controller/region matrix or broaden platform support.

Out of scope: snapshots, rewind, power-loss/OS-crash durability, post-rename failure recovery, multi-writer conflict resolution, cross-core/version save portability, other profiles or platforms, hosted dispatch, hardware, browser/native player delivery, sibling repository operations, publication, and software release.
</domain>

<decisions>
## Implementation Decisions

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

### the agent's Discretion
Choose the exact configuration identifier and smallest public metadata-query extension, C record/function names, save-envelope byte layout, temporary-file naming, process-driver details, and result-row names. Preserve the decisions above, the Phase 5 default behavior, bounded ownership rules, and the trusted in-process model.
</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase boundary, accepted requirements, and workflow
- `.planning/ROADMAP.md` § Phase 6 — goal, SAVE-05/SAVE-06/AUTO-04 success criteria, required seams, and explicit evidence limits.
- `.planning/REQUIREMENTS.md` — SAVE-05, SAVE-06, and AUTO-04.
- `.planning/PROJECT.md` — host/core ownership, trusted in-process model, experimental API policy, and dependency preference.
- `.planning/WORKFLOW.md` — research, verification, failure handling, and CI authority defaults.
- `.planning/STATE.md` — current milestone status and preserved hosted/sibling-operation stops.
- `.planning/PRODUCT-ROADMAP.md` — Phase 6 boundary and later capability promotion triggers.

### Decisions carried forward
- `.planning/milestones/v1.0-phases/03-game-progress-across-process-restart/03-CONTEXT.md` — media/content identity separation, import timing, copy ownership, generation semantics, pre-rename failure boundary, and independent save oracle.
- `.planning/milestones/v1.0-phases/03-game-progress-across-process-restart/03-RESEARCH.md` — prior save-envelope and fresh-process patterns, Apple filesystem limits, and Phase 3 scope.
- `.planning/phases/05-installed-muhtari-session/05-CONTEXT.md` — exact Muhtari pin, Phase 5 default configuration, approved battery diagnostic pin, and profile/scope decisions.
- `.planning/phases/05-installed-muhtari-session/05-RESEARCH.md` — pinned Muhtari API behavior and owned diagnostic source review.
- `.planning/research/v1.1-options.md` — selected second-core outcome and v1.1 evidence boundary.

### Public contract, profile, and reusable implementation
- `include/libfuturo/libfuturo.h` — current configuration, capability, media-copy/import, and ownership declarations.
- `docs/contract.md` — LC-OWN-01 and LC-HOST-01 persistent-media and host durability rules.
- `docs/muhtari-profile.md` — selected profile values and current Phase 5 configuration behavior; update it with the Phase 6 battery configuration.
- `docs/muhtari-session-fixture.md` — Phase 5 fixture provenance and independent-oracle conventions.
- `docs/nesturbator-save-fixture.md` — existing host-owned save identity and fixture pattern; its core-specific format is not a Muhtari compatibility claim.
- `src/muhtari_adapter.c` and `src/synthetic.c` — adapter behavior and shared public dispatch/capability routing.
- `docs/bootstrap/architecture.md` — separation of game media, machine snapshots, and host-managed durable revisions.

### Installed consumer and fail-closed checks
- `tests/installed-consumer/muhtari_session.c`, `muhtari_fixture.h`, and `muhtari_oracle.h` — installed Phase 5 consumer, fixture, and separate literal A/V expectations.
- `tests/installed-consumer/relocate-consumer.sh` — relocated package isolation and consumer process/report pattern.
- `tests/installed-consumer/nesturbator_session.c`, `nesturbator_save_fixture.h`, and `nesturbator_save_oracle.h` — existing fresh-process save test patterns, not a substitute for Muhtari proof.
- `CMakeLists.txt` — required test/target/result manifests and consumer registration.
- `cmake/ValidateRequiredResults.cmake` — required-result classification, evidence validation, and negative controls.
- `cmake/ExpectMuhtariOracleFailure.cmake` — existing Muhtari wrong-output oracle control.
- `scripts/check.sh` — canonical local verification command and result aggregation.
- `docs/bootstrap/verification.md` — independent oracles, negative controls, consumer boundaries, and evidence limits.

### Primary pinned upstream sources
- `https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h` — pinned public battery metadata and single aggregate-span API.
- `https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md` — layout-v1 sizes/order, HSC/SaveKey attachment rules, import timing, generation, and ownership.
- `https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.cfg` — exact diagnostic device declarations.
- `https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/diag/battery.s` — HSC and SaveKey progress behavior.
- `https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt` — exact fixture commit, license, and digest.
- `https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/testing.md` — upstream diagnostic's independent expected progress and aggregate bytes; source precedent only, not libfuturo execution evidence.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lf_copy_media` and `lf_import_media` already define bounded host-owned copies and pre-advance imports; Muhtari currently reports media unsupported.
- `src/muhtari_adapter.c` owns the selected pin, fixed load configuration, and public profile dispatch; `src/synthetic.c` routes common capabilities and operations.
- `tests/installed-consumer/relocate-consumer.sh` and the existing Nesturbator save consumer demonstrate moved-prefix, fresh-process, previous-commit recovery, and artifact-identity checks.
- `cmake/ValidateRequiredResults.cmake` and `scripts/check.sh` already distinguish required results and exercise missing, skipped/cancelled, failed, unsupported, and negative-control cases.

### Established Patterns
- Public media results contain a stable identity and exact extent; bytes and buffers are caller-owned, and operations on one instance are serialized.
- Content/configuration identity stays in the host envelope; media identity names the media kind/slot. Guest generation is separate from a host commit revision and acknowledgment.
- Host persistence belongs in the consumer, not the core adapter. A copied media span or generation change alone does not establish durable commit.
- CMake required manifests and the single `./scripts/check.sh` command are the canonical local/CI route; installed artifact identity must match the consumer report.

### Integration Points
- Extend the public media/profile discovery boundary, `src/muhtari_adapter.c`, shared dispatch, the Muhtari profile/contract docs, and public conformance assertions.
- Add the pinned battery diagnostic to an installed Muhtari writer/restorer/failure consumer with literal expected media/progress separate from fixture code.
- Extend the existing relocated-consumer report, CMake required results and controls, and `scripts/check.sh` without making Muhtari mandatory in the default SDK install.
</code_context>

<specifics>
## Specific Ideas

- The maintainer asked for broad but phase-relevant role reviews, primary sources, an adversarial pass, and automatic use of the coherent recommendation package. Three GSD advisor reviews covered device mapping, media identity, and verification routing; a follow-up caught and corrected the diagnostic/profile interaction before recording this context.
- The exact battery diagnostic asks for HSC plus SaveKey. The Phase 5 default deliberately disables HSC and explicitly selects two joysticks, which suppresses SaveKey attachment. The recommended narrow alternate configuration keeps the profile ID and Phase 5 default, but reports configuration-specific input/capability metadata accurately.
- The pinned Muhtari API presents layout-v1 battery media as one contiguous span with one generation: 2,048 HSC bytes followed by 32,768 EEPROM bytes when both are attached. Its media identity should remain a stable kind/version; content and effective configuration bind the save envelope.
- The exact pinned diagnostic's expected 16-bit HSC/EEPROM counters and byte layout are independent acceptance values only after the installed libfuturo consumer executes the fixture. Upstream test documentation is not a substitute for this phase's run.
</specifics>

<deferred>
## Deferred Ideas

No new ideas were promoted. Preserve the existing deferrals: power-loss/OS-crash or post-rename recovery, journaling/two-generation storage, corruption repair, multi-writer/cloud synchronization, portable saves, snapshots, additional device/region profiles, browser/native player hosts, other-platform or hosted qualification, sibling operations, release, and publication.
</deferred>

---

*Phase: 06-durable-muhtari-progress-and-verification*
*Context gathered: 2026-11-02*
