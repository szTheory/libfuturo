# Architecture Research: Playstead Runtime and State Boundary

**Domain:** Integrating a second emulator runtime into an existing game library/player
**Researched:** 2026-11-17
**Confidence:** High on state-identity and trust-boundary constraints; medium on Playstead-specific implementation details, which were not inspected in a sibling checkout.

## Executive Recommendation

Keep mGBA's current runtime and state identity for existing sessions. If Playstead adopts LibFuturo, introduce it as a separately named runtime for new sessions, with its own compatibility identity and save/snapshot namespace. Do not imply mGBA save-state migration or same-size battery-save interoperability. This additive path protects existing user data and gives the adopter a reversible comparison, at the cost of maintaining two runtime paths.

The first milestone should select and document that policy, supported user journey, ownership boundary, and decision evidence. It should not implement a runtime cutover or edit Playstead. If later work chooses in-process LibFuturo linking, carry forward the existing trusted in-process model: this supplies no crash containment or sandboxing. A separate LibFuturo worker process is a different architecture that needs its own IPC, lifecycle, failure, and package-integrity contract.

## Evidence and Assumptions

- **Accepted LibFuturo boundary:** selected trusted core libraries are linked into the host process. The project explicitly defers independently installable plugins and crash isolation. A native API or an OS test-path denial is not a sandbox. See [project architecture](../../../../../docs/bootstrap/architecture.md) and [maintainer workflow](../../../../WORKFLOW.md).
- **v1.3 qualification limit:** the completed milestone qualifies one generated GabbaBoy DMG MBC1 tuple on Darwin/arm64 and orderly close/exit. It expressly does not establish Playstead cutover, mGBA interchange, a portable state format, crash durability, or another target. See the [v1.3 audit](../../milestones/v1.3-MILESTONE-AUDIT.md) and [requirements](../../milestones/v1.3-REQUIREMENTS.md).
- **mGBA state is implementation-specific:** the official mGBA Game Boy serializer records a state-version magic, ROM CRC, machine timing/model, CPU, memory, BIOS, video, timer, audio, and other device state. This is a machine checkpoint for mGBA's implementation, not a format contract for another emulator. See [mGBA's serializer](https://github.com/mgba-emu/mgba/blob/master/src/gb/serialize.c) and [state structure](https://github.com/mgba-emu/mgba/blob/master/include/mgba/internal/gb/serialize.h).
- **mGBA exposes separate core state and savedata APIs:** its public core header has `stateSize`, `saveState`, and `loadState`, as well as distinct `savedataClone` and `savedataRestore` operations. This demonstrates mGBA-specific state and save seams; it does not create cross-core compatibility. See [mGBA core API](https://github.com/mgba-emu/mgba/blob/master/include/mgba/core/core.h).
- **Frontend serialization remains core-owned:** Libretro documents serialization as an optional snapshot of a core's internal state, with size queried for that loaded core. RetroArch documents that save states are bound to the libretro implementation and may be invalidated by another implementation. See [Libretro serialization guidance](https://docs.libretro.com/development/cores/developing-cores/) and [RetroArch save-state note](https://github.com/libretro/RetroArch/blob/master/docs/retroarch.6).
- **Playstead-specific inference:** the product roadmap says Playstead currently owns its library, imports/content custody, offline cache, durable save history, and cross-device continuity, while its GB workflow expects exact runtime/content binding and independence between game-save revisions and snapshots. The v1.3 evidence is a matching LibFuturo SDK capability, not proof that Playstead has integrated it.

No Playstead sibling checkout was inspected. Current concrete choices about its launch process, core package, state schema, and existing records remain to be verified inside the authorized project boundary before implementation planning.

## Options

| Option | Benefits | Costs and risks | Fit |
|---|---|---|---|
| **1. Keep mGBA as the only runtime** | Preserves current state/runtime identity and avoids a second backend. | Does not exercise the newly qualified LibFuturo capability in Playstead. | Safest if no concrete adopter need remains. |
| **2. Add a distinct LibFuturo runtime for new sessions** | Preserves existing mGBA sessions and records; enables a reversible adopter trial with separate identity and reporting. | Adds runtime selection, duplicate integration/maintenance paths, and explicit save/snapshot namespaces. It does not migrate old states. | **Recommended next implementation direction**, if the decision milestone confirms a user need and exact Playstead boundary. |
| **3. Replace mGBA or migrate existing sessions/state** | Could converge on one backend if full behavior and continuity are proven. | Highest compatibility and data-loss risk. mGBA machine snapshots encode mGBA internals; no common format or importer/exporter contract is established. Battery RAM equivalence cannot be inferred from byte count. A cutover could strand old checkpoints or silently alter progress. | Defer unless a named requirement makes migration necessary and the migration can be independently validated. |

The process model is a separate axis from runtime selection:

- **In-process LibFuturo:** smallest path consistent with LibFuturo's current selected deployment. The host owns lifecycle and calls a trusted native core directly. A core fault can affect Playstead; process separation and OS sandboxing are not implied.
- **Separate LibFuturo worker:** can establish a process failure boundary only after the OS and IPC design define what is isolated. It adds versioned messages, bounded serialization, child startup/shutdown, crash/restart policy, resource limits, diagnostics redaction, package trust, and cross-process save/snapshot ownership. This is not supplied by v1.3 and must not be described as “sandboxed” without a real OS policy and evidence.

Do not select a worker process solely to preserve the current mGBA process boundary. First establish why that boundary exists (e.g., crash containment, independent update cadence, or permissions) and whether the new core actually needs the same property. If separation is a requirement, define it as a distinct trust-boundary decision.

## Recommended Boundaries

```text
Playstead library/content identity
        |
        +-- existing runtime ID: mGBA + its build/profile/state format
        |       +-- existing mGBA saves and snapshots remain attached here
        |
        +-- new runtime ID: LibFuturo + exact core build/profile/content tuple
                +-- new save and snapshot records remain attached here
```

The library may present one game entry with multiple explicit runtime records, but selection, launch configuration, and persistence must remain bound to the chosen runtime identity. Do not reuse an existing mGBA record merely because its ROM digest or serialized byte length matches a LibFuturo record. No cross-runtime state import is implied.

The decision record should cover:

1. **Runtime identity:** engine/core, exact build, profile/configuration, content hash and compatibility format. Existing and new identities cannot alias.
2. **Persistence ownership:** distinguish cartridge/battery save data from whole-machine snapshots. Each record names its runtime and content identity; failed or unsupported migration preserves the source record and acknowledgment.
3. **Launch process:** in-process versus worker, explicit trust/failure assumptions, exit/cleanup guarantees, and any resource or privilege boundary required by Playstead.
4. **User flow:** whether LibFuturo is offered for new play only, selectable per session, or eventually proposed as a default. Avoid a silent backend switch.
5. **Promotion gate:** a named profile and generated/legal fixture, installed-consumer proof, fresh-process save/snapshot journey, mismatch controls, and the exact behavior required before expanding beyond the first GB MBC1 path.

## Patterns and Anti-Patterns

### Follow: additive runtime identity

Persist the runtime ID with each save and checkpoint. Keep mGBA records readable and selected by the mGBA path. A newly launched LibFuturo session starts its own records. This supports rollback of the new route without reinterpreting user data.

### Follow: fail-closed state migration

If migration is later selected, treat it as a separate versioned conversion with a source identity, target identity, independent oracle, refusal behavior, retained source copy, and explicit user-visible result. Test both a successful conversion and malformed/wrong-runtime inputs before changing the active record.

### Avoid: aliasing by size or console label

The same “Game Boy” label or 8 KiB RAM extent proves neither matching mapper semantics nor matching save identity. Exact source/profile/content and data semantics are required.

### Avoid: calling an in-process adapter isolated

API opacity, library boundaries, or `sandbox-exec` around a test consumer do not contain a native core loaded by the production host. If the desired property is crash containment, test an actual separate process and its OS restrictions.

### Avoid: replacing the current backend before continuity evidence

Changing the default runtime can change which save/checkpoint is opened even when game content is identical. Keep a reversible explicit selector until the new path passes the agreed adoption and continuity checks.

## Decision Criteria and Cheapest Decisive Evidence

1. Read the Playstead architecture and data model through an explicitly authorized, read-only inspection before implementation planning; confirm how mGBA runtime IDs, saves, and snapshots are actually keyed.
2. Identify the user outcome the first LibFuturo route is meant to improve. If no outcome is named, retain mGBA and keep LibFuturo qualification as an SDK capability.
3. Decide whether Playstead requires process-level failure containment. If yes, model and test a worker; otherwise evaluate in-process linking against the accepted trust model.
4. Exercise one generated profile/content tuple in a disposable consumer. Verify that mGBA and LibFuturo records remain separate and that wrong-runtime restore/migration leaves the selected record unchanged. Do not use private saves or commercial ROMs as fixtures.
5. Only then decide whether migration is needed. If no evidence demonstrates a user requirement and a safe converter, preserve the legacy mGBA boundary and add new sessions separately.

The cheapest useful next milestone output is a reviewed architecture decision record with a simple identity/data-flow diagram, an explicit list of preserved and unsupported user records, a process/trust decision, and entry criteria for any later code milestone. A prototype is warranted only if the read-only source review cannot establish the process/API seam or an executable save/state behavior.

## Open Questions

- What exact Playstead version and current mGBA core/build/state identifiers own its existing GB records?
- Are snapshots, battery saves, and cross-device revisions stored and versioned independently today, and what source evidence proves it?
- Does Playstead require an emulator process boundary for crash containment or only a child-process UI/lifecycle boundary?
- Is the intended first LibFuturo use limited to new sessions on the qualified DMG MBC1 profile, or is a broader runtime/product claim expected?
- Is any conversion requirement actually needed, or can old mGBA sessions remain available under their original backend indefinitely?

## Sources

- [LibFuturo bootstrap architecture](../../../../../docs/bootstrap/architecture.md) — accepted in-process trust and identity principles.
- [Playstead v1.3 audit](../../milestones/v1.3-MILESTONE-AUDIT.md) and [requirements](../../milestones/v1.3-REQUIREMENTS.md) — exact LibFuturo qualification and explicit non-claims.
- [mGBA Game Boy serializer](https://github.com/mgba-emu/mgba/blob/master/src/gb/serialize.c) and [serialized-state definition](https://github.com/mgba-emu/mgba/blob/master/include/mgba/internal/gb/serialize.h) — implementation-specific state contents and version checks.
- [mGBA core API](https://github.com/mgba-emu/mgba/blob/master/include/mgba/core/core.h) — mGBA-specific state-size/read/write interface.
- [Libretro core serialization guidance](https://docs.libretro.com/development/cores/developing-cores/) — state is owned by each core's serializer and size contract.
- [RetroArch save-state documentation](https://github.com/libretro/RetroArch/blob/master/docs/retroarch.6) — compatibility is bound to the libretro implementation.
