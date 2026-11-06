# Phase 13: Battery-Free Fresh-Process Snapshot Restore - Context

**Gathered:** 2026-11-05
**Status:** Ready for planning

<domain>
## Phase Boundary

A LibFuturo host can capture battery-free state, successfully write and close a host-managed checkpoint, orderly stop Process A, then start Process B and restore the checkpoint into a fresh instance. The same generated content, effective configuration, LibFuturo build, and Nesturbator build must be used. Process B must match independent literal continuation expectations.

Qualification is limited to Nesturbator release v0.1.12 / source commit 2338608ab184f040620a30d17756f5e06a42d4e3, profile nesturbator-ntsc-v1, configuration nesturbator-default, generated battery-free content, and local macOS arm64. Both the source consumer and relocated installed LibFuturo consumer must complete the workflow through the public lf_* API. Identity mismatches, different same-length content, corrupt/truncated checkpoints, and missing or mismatched evidence must fail without changing the receiving machine.

The host owns checkpoint file I/O. Acceptance covers successful write/close and orderly shutdown/start only; it makes no crash, abrupt-termination, power-loss, fsync, or broader durability claim. Do not change or depend on the separate blocked v1.3 gameplay gate.
</domain>

<decisions>
## Implementation Decisions

### Stable cross-process identity
- **D-01:** A versioned LibFuturo snapshot envelope must bind envelope version, a deterministic LibFuturo build identity, exact Nesturbator build and native state format, profile, effective configuration/options, and a cryptographic digest of the exact loaded content. Reject identity mismatches before native restore. The successful-load epoch remains a same-instance stale-state guard only; it is not cross-process identity.
- **D-02:** Compute SHA-256 over the exact content bytes accepted by successful load and retain the digest with adapter state for comparison during restore. The public LibFuturo restore path enforces this identity; a host-only wrapper is not a substitute. Prefer a small, auditable owned helper with recorded provenance/license and independent known-answer coverage; add no external runtime crypto dependency unless concrete evidence shows the owned helper is unsuitable.
- **D-03:** Do not treat the current short Git revision plus generic -dirty suffix as a sufficient exact LibFuturo build identity: separate dirty builds can share that value. Strengthen the deterministic build fingerprint and bind actual library/core artifact hashes in qualification evidence. This is an exact-build guard for this route, not a cross-build portability promise.
- **D-04:** SHA-256 and the existing native CRC are integrity/identity checks, not authentication. Do not claim that an unkeyed digest prevents deliberate checkpoint rewriting or that the in-process trusted core is isolated.

### Refusal safety
- **D-05:** Validate envelope version, extent, identity, and bounds before calling the native loader. For this exact pinned Nesturbator route, rely on its documented validate-before-apply state-load behavior to reject corrupt native payloads without changing the receiver; commit LibFuturo continuation bookkeeping only after native restore succeeds.
- **D-06:** Exercise truncated envelope input and corrupted native payload separately. After each refusal, prove the receiver is unchanged with independent literal continuation. Do not add a duplicate envelope checksum or staged clone/rollback path unless review or evidence invalidates the pinned loader's rejection guarantee.

### Process lifecycle and qualification evidence
- **D-07:** Use one shared shell supervisor around public consumer capture/restore modes for Process A and Process B. A must capture, successfully write and close the checkpoint, destroy its instance, and exit orderly. The supervisor must wait for A's successful status and close marker before it starts B. B must reopen and verify the exact checkpoint bytes, create a fresh instance, load the matching content/configuration, restore, and match independent literal frame/tick/video/audio expectations.
- **D-08:** Run the same lifecycle supervisor for source and relocated installed consumers. Use run-scoped scratch artifacts and bind ordered process events, statuses, route, exact core/profile/configuration/content identity, LibFuturo/core builds, target, checkpoint digest, and consumer/package artifact hashes. Fail closed on missing close evidence, nonzero/timeout/cancelled children, incorrect event order, byte/identity mismatch, or missing required evidence. The installed route must not depend on checkout, build, or staging paths.
- **D-09:** Keep all acceptance within the roadmap's local macOS arm64 boundary. Preserve the existing exact fixture and independent oracles; do not add crash durability, portability, another profile/core, hosted CI, hardware, release, publication, or sibling-repository work.

### the agent's Discretion

Choose the private envelope field layout and encoding, the deterministic LibFuturo build-fingerprint inputs, helper boundaries, subprocess mode names, run-manifest format, and required-result row names. Preserve the exact identity and refusal postconditions above. A fingerprint must distinguish builds rather than merely report that a checkout is dirty; artifact hashes in the report do not replace runtime envelope checks. Keep the implementation dependency-light and document copied helper provenance and license.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope, accepted decisions, and project rules
- `.planning/workstreams/machine-state/ROADMAP.md` — Phase 13 goal, exact qualification boundary, success criteria, decisive evidence, and deferrals.
- `.planning/workstreams/machine-state/REQUIREMENTS.md` — SNAP-09 through SNAP-13, QUAL-02, and DOC-02 acceptance requirements.
- `.planning/workstreams/machine-state/STATE.md` — accepted v1.6 decisions, preserved blockers, and current workstream position.
- `.planning/WORKFLOW.md` — bounded research, recommendation feedback, agent-owned verification, and evidence-led checks.
- `.planning/PROJECT.md` — trust model, ownership boundaries, dependency/license policy, and cross-project authority.
- `.planning/PRODUCT-ROADMAP.md` — wider priority order; Phase 13 does not reorder it.
- `.planning/notes/machine-state-knowledge.md` — prior identity findings, release-pin facts, and limits.

### Phase 11 and 12 contract history
- `.planning/workstreams/machine-state/milestones/v1.4-phases/11-in-process-snapshot-capture-and-restore/11-CONTEXT.md` — public snapshot ownership, same-instance envelope, and prior refusal decisions.
- `.planning/workstreams/machine-state/milestones/v1.4-phases/11-in-process-snapshot-capture-and-restore/11-VERIFICATION.md` — accepted source and relocated-consumer proof boundary.
- `.planning/workstreams/machine-state/milestones/v1.5-phases/12-battery-backed-snapshot-and-save-recovery/12-CONTEXT.md` — battery-backed limits and host-owned storage policy.
- `.planning/workstreams/machine-state/milestones/v1.5-phases/12-battery-backed-snapshot-and-save-recovery/12-VERIFICATION.md` — exact source/installed route and evidence precedent.

### Public contract and implementation seams
- `include/libfuturo/libfuturo.h` — caller-owned snapshot API, serialized calls, ownership, and refusal postconditions.
- `docs/contract.md` — shared snapshot, host storage, and ownership obligations.
- `docs/nesturbator-profile.md` — selected profile, effective configuration, native state format, and exact pin behavior.
- `docs/nesturbator-seams.md` — generated content identity and existing source-level observations.
- `docs/bootstrap/architecture.md` — separation of machine snapshots, persistent media, and host-managed durable state.
- `docs/bootstrap/verification.md` — refusal preservation and consumer-boundary evidence principles.
- `src/nesturbator_adapter.c`, `src/libfuturo_internal.h`, and `src/synthetic.c` — current envelope, successful-load epoch, adapter bookkeeping, and dispatch seams.
- `CMakeLists.txt` — current compile-time LibFuturo build ID and canonical test registration.

### Consumer and report patterns
- `tests/nesturbator_session.c` — generated battery-free session, snapshot replay, and independent literal oracle patterns.
- `tests/installed-consumer/nesturbator_session.c` — public installed-artifact consumer patterns.
- `tests/installed-consumer/relocate-consumer.sh` and `tests/installed-consumer/CMakeLists.txt` — relocated package boundary, isolation, and artifact identity.
- `cmake/ExpectNesturbatorSaveRestart.cmake` — existing checkpoint lifecycle and host-owned file handling patterns.
- `cmake/ValidateRequiredResults.cmake` and `scripts/check.sh` — fail-closed required evidence aggregation and canonical local check route.

### Primary external sources
- [Nesturbator state API at the exact pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h) — native state ownership and rejection contract.
- [Nesturbator state loader at the exact pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/state.c) — validates state metadata and checksum before applying restored state.
- [NIST FIPS 180-4](https://csrc.nist.gov/pubs/fips/180-4/upd1/final) — SHA-256 definition and known-answer basis; this does not make a digest an authentication mechanism.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lf_get_snapshot_size`, `lf_capture_snapshot`, and `lf_restore_snapshot` already provide the public caller-owned snapshot path.
- `src/nesturbator_adapter.c` has a versioned envelope, identity preflight, native restore call, and adapter-state commit-after-success pattern.
- Existing source and installed consumers contain generated fixtures, fixed continuation oracles, refusal checks, public API calls, and artifact-binding infrastructure.
- The existing relocation stage and required-result validator provide a foundation for running both fresh-process routes and checking their reports.

### Established Patterns
- The host owns snapshot bytes and file I/O; snapshots are distinct from battery media and durable save acknowledgments.
- The current envelope is same-instance: it includes a per-instance load epoch and content extent but not exact content digest or LibFuturo build identity.
- `CMakeLists.txt` derives `LF_BUILD_ID` from a short commit and appends a generic dirty suffix; this must not be the only exact-build guard for Phase 13.
- The pinned Nesturbator loader validates native state before its non-failing apply pass. The adapter rejects short extents before native entry and commits its continuation bookkeeping only after native success.
- Qualification already fails closed when required markers, identities, artifact hashes, or consumer results are absent or mismatched.

### Integration Points
- Cache stable content identity only after a successful `lf_load`, then compare it during envelope preflight before native restore.
- Extend the envelope and public/profile contract without making a stable shared snapshot format or portability promise.
- Add separate Process A and Process B public-consumer modes under a supervisor and bind their ordered lifecycle evidence in source and relocated routes.
- Extend independent literal replay and refusal-preservation evidence in the same two consumer routes; keep the canonical `./scripts/check.sh` route authoritative.
</code_context>

<specifics>
## Specific Ideas

The maintainer asked for broad but relevant role-aware research, primary sources where useful, an adversarial pass, and a concise recommendation package that can be followed when it stays inside approved scope. The maintainer prefers a smaller, flatter dependency tree and an owned, understandable helper over an unnecessary dependency, while allowing a dependency when concrete evidence shows it is the safer choice. The three recommendations in this context follow that direction. No new runtime dependency, platform, durability claim, or external operation was selected.

</specifics>

<deferred>
## Deferred Ideas

No new ideas were added during discussion. Existing roadmap deferrals remain: battery-backed fresh-process restore and save-revision recovery, crash/power-loss durability, cross-build/core/platform portability, other profiles/cores, browser or hardware qualification, rewind/rollback/netplay, and shared ABI or snapshot-format standardization.

</deferred>

---

*Phase: 13-battery-free-fresh-process-snapshot-restore*
*Context gathered: 2026-11-05*
