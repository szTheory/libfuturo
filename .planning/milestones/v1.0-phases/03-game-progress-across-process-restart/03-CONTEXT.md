# Phase 3: Game Progress Across Process Restart - Context

**Gathered:** 2026-11-01
**Status:** Ready for planning

<domain>
## Phase Boundary

Prove that the selected real Nesturbator profile can expose game-written battery-backed bytes as stable host-owned copies, accept compatible saved bytes after content load but before guest execution, and continue expected progress in a fresh host process. The reference host also proves that a controlled save-file staging failure leaves the previous committed file recoverable and that a successful acknowledgment matches the exact copied payload and guest generation.

Keep storage and content association in the host. The public SDK describes the profile's media kind, geometry, and guest-change generation; it does not expose a live core pointer, own files, or turn a guest generation into a durable host revision. This is a generated-fixture proof for the selected local macOS arm64 profile, not a cross-game save format, cross-core compatibility, power-loss recovery, machine snapshot, or broader platform-support claim. Phase 4 retains the relocated installed-consumer journey and complete baseline conformance/automation acceptance.
</domain>

<decisions>
## Implementation Decisions

### Persistent-media identity and import
- **D-01:** Add bounded public media import for compatible loaded media and keep copy-out as a stable host-owned copy. The Nesturbator adapter validates the media identity and exact byte extent before copying into its writable span. Import is allowed only after a successful content load and before the first positive guest advance. Rejection leaves live media unchanged. No mutable core pointer crosses the SDK boundary. — **Reversibility:** costly — changing the experimental source contract later would touch SDK declarations, adapters, examples, tests, and normative docs; no stable binary ABI is promised.
- **D-02:** Separate **media identity** from **loaded content identity**. Media metadata names the writable media kind/slot and exact extent. The host's save envelope binds those bytes to the content and effective configuration already held by the host. Do not treat Nesturbator's 32-bit ROM CRC as an exact content identity, add a content-hash dependency to the SDK, or promise cross-core/cross-version save compatibility in this phase.
- **D-03:** Expose the core's guest-change generation with copied bytes. For Nesturbator, host imports do not count as guest writes. Treat this generation as session-local change information, not a globally monotonic host revision or proof of durability. The host acknowledgment must refer to the generation and exact payload it committed; any future host-managed revision remains a separate concept.
- **D-04:** Reject wrong media identity, wrong extent, and over-limit or malformed save-envelope input before changing live media. Host validation of the saved content/configuration identity happens before calling the public import operation. No invalid import may partially overwrite the live save span.

### Host commit and failure boundary
- **D-05:** The reference host stages a complete save in a temporary file in the destination directory and treats same-filesystem rename as the commit point. A controlled partial staging-write failure is injected before rename; the old file and its prior acknowledgment remain unchanged and are restored by a fresh process. In-place overwrite does not meet this postcondition; a journal or two-generation store is unnecessary for this phase.
- **D-06:** Emit a successful acknowledgment only after the replacement reaches the tested commit point, and associate it with the captured guest generation and exact payload written. Do not acknowledge a dirty flag or serialization alone. The test establishes ordinary process-exit/relaunch recovery on the selected local profile; it does not claim recovery from an OS crash, sudden power loss, post-rename error, or damaged storage. A failure after rename can have an uncertain outcome and is outside this controlled failure case.

### Generated fixture and restart oracle
- **D-07:** Use a project-owned generated MMC1 battery-backed cartridge with a small authored program that changes battery-backed bytes. The current generated NROM is not a battery-save fixture. Do not use Nesturbator's non-installed upstream test helper, copy upstream fixture code, or track ROM/save binaries.
- **D-08:** Keep the fixture generator separate from literal expected save bytes and expected continuation. The first fresh process runs the generated guest and commits its copied media; a second process regenerates the same content, loads/imports the saved envelope before execution, then checks the independently expected continuation and bytes. Record the generator inputs, fixture identity/digest, rights, and notices.
- **D-09:** Exercise wrong media identity and size, import timing, stable-copy lifetime, guest generation changes, successful exact-payload acknowledgment, and the controlled pre-commit write failure through the public consumer and the existing `./scripts/check.sh` route. Keep tests deterministic and local; do not dispatch hosted CI or run upstream project workflows as part of this phase.

### the agent's Discretion
- Choose exact API record/function names and fields while preserving the decisions above and the existing `struct_size`, status, ownership, and bounded-buffer patterns.
- Choose the generated cartridge bytes/program, its literal continuation oracle, the small host envelope representation, temporary-file naming/cleanup, and exact controlled write-failure injection point before rename.
- Keep the SDK/runtime dependency surface flat. Prefer a small owned helper where it is understandable and maintainable; any copied code still needs provenance, license, tests, and an update owner.
- Keep the new save semantics aligned across the public declaration, focused specification/profile docs, generated fixture, public consumer, and required-result checks. Phase 4 owns the complete v1 specification/conformance/automation acceptance.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope and workflow
- `.planning/PROJECT.md` — project boundaries, storage ownership, compatibility limits, dependency preference, and selected profile.
- `.planning/REQUIREMENTS.md` — SAVE-01–04 and REAL-02 acceptance.
- `.planning/ROADMAP.md` — Phase 3 success criteria, Phase 4 boundary, canonical local verification route, and evidence limits.
- `.planning/WORKFLOW.md` — due diligence, agent-owned verification, and bounded implementation/CI practices.
- `.planning/phases/01-executable-synthetic-session/01-CONTEXT.md` — accepted public C, bounded-copy, independent-oracle, and dependency decisions carried forward.
- `.planning/phases/02-real-core-session-and-defined-failures/02-RESEARCH.md` — exact-pin behavior, adapter ownership, and Phase 2 evidence limits.
- `.planning/phases/02-real-core-session-and-defined-failures/02-PATTERNS.md` — current C/API, public consumer, fixture, and failure-control patterns.

### Media contract and adapter
- `include/libfuturo/libfuturo.h` — current experimental media metadata, profile, load, status, ownership, and copy declarations.
- `src/nesturbator_adapter.c` — selected real profile and current explicit unsupported media behavior.
- `src/synthetic.c` — common profile dispatch and host-owned media-copy pattern.
- `docs/nesturbator-seams.md` — exact source pin, public save-span lifetime, and unverified persistence boundary.
- `docs/nesturbator-profile.md` — measured selected-profile contract and limits.
- `docs/synthetic-profile.md` — existing copied-media semantics and public error/lifetime pattern.
- `docs/bootstrap/architecture.md` — separation of persistent game media, snapshots, and host-managed commits/revisions.
- `docs/research/upstream-2026-10-31/09-nesturbator-integration.md` — read-only source review of the pinned save API and its identity limitations.

### Fixture, consumer, and verification
- `tests/nesturbator_session.c` — real public consumer, generated NROM and independent literal output assertions; not yet a save fixture.
- `tests/synthetic_boundaries.c` — controlled failures, same-history controls, canaries, and public-boundary state checks.
- `tests/synthetic_oracle.h` — independent literal expected values.
- `CMakeLists.txt` — required consumer target/test registration and bounded test pattern.
- `scripts/check.sh` — canonical local required-check route and truthful result aggregation.
- `docs/bootstrap/verification.md` — fresh-process, failure, identity, and negative-control principles.

### Primary source references
- `https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h` — exact pinned public memory-span lifetime and save-generation contract.
- `https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/tests/core/test_save.c` — source precedent for an authored MMC1 battery-backed fixture; source inspection is not executed proof.
- [Apple `rename(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/rename.2.html) — same-filesystem rename semantics relevant to the selected local profile.
- [Apple `fsync(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fsync.2.html) and [Apple `fcntl(2)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fcntl.2.html) — macOS synchronization limits; do not imply power-loss durability from a successful ordinary write or `fsync`.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lf_media_info` and `lf_copy_media` already define metadata plus bounded host-owned byte copying. Synthetic media verifies copy lifetime after later calls and instance destruction.
- `src/nesturbator_adapter.c` contains the real-profile boundary; its media path currently returns `LF_UNSUPPORTED`.
- `tests/nesturbator_session.c` runs the selected pin through the public consumer and already owns a generated non-battery NROM fixture and literal A/V expectations.
- `tests/synthetic_boundaries.c` provides controlled failure and unchanged-state patterns, while CMake and `./scripts/check.sh` register/aggregate required consumers without another build or test framework.

### Established Patterns
- Public records use `struct_size`; buffers are caller-owned and bounded; unsupported operations are explicit; invalid operations preserve documented state.
- The project uses C17, CMake/CTest, independent literal oracles, and a canonical local verification command. The current macOS arm64 profile is the only executed target profile.
- The pinned core exposes a mutable save span with a bounded lifetime, so the adapter must validate then copy/import without leaking the pointer. The source counter describes guest writes; host import is not a guest write.

### Integration Points
- Extend the public SDK and its dispatch in `src/synthetic.c`, implement real span mapping in `src/nesturbator_adapter.c`, and update the focused profile/seam documentation.
- Add a project-owned save-capable fixture and a host consumer invoked in distinct writer/restorer processes. Keep host file serialization and commit policy in that consumer/test layer, not in the core semantics.
- Add the save consumers to the existing CMake required-test manifests and canonical check script; do not create a second verification route.

</code_context>

<specifics>
## Specific Ideas

- The maintainer explicitly asked for all material Phase 3 decision areas to be researched across relevant engineering perspectives, challenged adversarially, and resolved by following the coherent recommendations. This context records that recommended package.
- Keep dependency trees small. A small understandable helper may be owned by the project; avoid adding a hash or storage dependency to the SDK unless a concrete consumer requires it.
- Separate media kind/geometry from game/content identity, and guest write generation from host commit revision. Do not overstate the generated-fixture result as general save compatibility.

</specifics>

<deferred>
## Deferred Ideas

- Power-loss/OS-crash recovery, dual-generation files or journals, corruption recovery, multi-writer conflicts, cloud synchronization, and cross-core/cross-version save portability remain outside Phase 3.
- Machine snapshots and their restore guarantees remain separate and optional; this phase proves persistent game media only.
- The open CORE-03 broad parser-input gap is not folded into this save phase; it still needs an explicit bounded follow-up before milestone close.

</deferred>

---

*Phase: 3-game-progress-across-process-restart*
*Context gathered: 2026-11-01*
