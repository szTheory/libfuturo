# Runtime Integration Decision: Pitfalls and Failure Boundaries

**Milestone:** v1.4 Playstead Runtime Integration Architecture Decision
**Researched:** 2026-11-17
**Confidence:** High on LibFuturo's recorded trust and qualification limits; medium on Playstead-specific implementation because no Playstead checkout was inspected.

## Main Failure Modes

| Failure mode | Why it matters | Mitigation / decision criterion |
|---|---|---|
| Reusing an mGBA save-state as a GabbaBoy snapshot | mGBA serializes core-specific machine state, ROM identity, and device state. LibFuturo v1.3 exposes an opaque GabbaBoy-native state under its own build/profile/content identity. Equal ROMs or byte extents do not make the formats compatible. | Give every persisted record an explicit runtime/core/build/profile/content identity. Reject cross-runtime restore before mutation. Treat conversion as a separate, versioned feature with an independent oracle and preserved source record. |
| Treating equal battery-RAM sizes as save compatibility | An 8 KiB extent says nothing about mapper banking, address semantics, initialization, or the identity the host uses to associate a save. | Keep mGBA and LibFuturo battery saves in separate namespaces. Never select or acknowledge a record by console label and byte count alone. |
| Switching an existing game to a new runtime silently | The host may open a different save, hide an existing checkpoint, or make the user's current progress appear lost. | Preserve the mGBA runtime association for existing sessions. Make a second runtime an explicit per-session choice and retain the original record unchanged. |
| Two runtimes write one logical save | A background mGBA session and a LibFuturo session can race or overwrite one another if both claim one durable revision. | Assign one owner and revision namespace per runtime identity. Define any explicit export/import separately; require reopen-and-verify before acknowledging a new revision. |
| Calling in-process linking “isolated” | A native core fault can corrupt or terminate the host process. API opacity and filesystem-denial tests do not contain a core. | Decide whether crash containment is a product requirement. If yes, specify a real worker-process and OS policy, bounded IPC, lifecycle, resource limits, and failure tests. Otherwise state the accepted trusted in-process risk plainly. |
| Adding a worker process without an isolation requirement | A process wrapper adds startup/shutdown, serialization, IPC versioning, diagnostics, and recovery failure modes without changing the selected SDK contract by itself. | Select a worker only when a named failure or trust requirement needs it. Do not call a process boundary a sandbox until the OS policy and denied capabilities are proven. |
| Assuming the v1.3 qualification proves a Playstead integration | v1.3 qualifies one generated DMG MBC1 profile on local Darwin/arm64 through LibFuturo consumers. It does not prove Playstead's launch model, app packaging, data schema, compatibility with mGBA, or user experience. | Inspect the actual Playstead boundary read-only under explicit authorization before implementation planning. Keep adopter-specific facts marked unknown until then. |
| Expanding the support claim from one generated profile | The route is one 32 KiB type `$03` cartridge with 8 KiB battery RAM and no RTC; it is not game-level, all-cartridge, cross-platform, or hardware evidence. | Keep any future adopter proof tied to the exact qualified profile and installed consumer. Add another profile or target only with its own acceptance route. |

## Safe Migration Preconditions

If future evidence establishes a user need for migration, require all of the following before changing the selected runtime or durable record:

1. Exact source and target runtime/core/build/profile/content identities and an explicit conversion contract.
2. A generated or licensed fixture with independently specified expected state and save semantics.
3. Tests for valid conversion, wrong source identity, malformed input, unsupported state, and refusal before mutation.
4. Preservation of the original mGBA state/save and its acknowledgment until the converted record is reopened and independently verified.
5. A documented rollback path and user-visible outcome. An unsuccessful conversion must leave the prior runtime and records usable.

The current evidence does not meet these preconditions, so this milestone should recommend no state migration.

## Sources

- [mGBA Game Boy serializer](https://github.com/mgba-emu/mgba/blob/master/src/gb/serialize.c) — implementation-specific state fields and version checks.
- [mGBA core API](https://github.com/mgba-emu/mgba/blob/master/include/mgba/core/core.h) — separate state and savedata APIs.
- [Libretro serialization guidance](https://docs.libretro.com/development/cores/developing-cores/) — each core owns its optional serialization contract.
- [LibFuturo architecture](../../../../../docs/bootstrap/architecture.md) and [v1.3 audit](../../milestones/v1.3-MILESTONE-AUDIT.md) — trusted in-process model and the exact installed route's limits.

