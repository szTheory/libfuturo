# Phase 3: Game Progress Across Process Restart - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-01
**Phase:** 3-game-progress-across-process-restart
**Areas discussed:** Persistent-media identity and import; host save commit and failure boundary; generated fixture and fresh-process oracle

---

## Persistent-media identity and import

**Question:** Where should game/content identity and media compatibility identity live?

| Option | Description | Selected |
|--------|-------------|----------|
| Media type and size only | Minimal SDK fields; every host associates the save with the correct game. | |
| Nesturbator CRC-32 plus board/region | Reuses core metadata but does not provide exact content identity. | |
| SDK-enforced content digest | Gives hosts a shared wrong-game check but adds digest and format policy to the SDK. | |
| Host-owned content/configuration envelope plus SDK media identity/geometry | Host binds bytes to the loaded content; SDK reports media kind, exact extent, and guest generation without adding a hash dependency. | ✓ |

**Question:** How should save bytes cross the live-core boundary?

| Option | Description | Selected |
|--------|-------------|----------|
| Expose or retain the mutable core span | Avoids a copy but leaks lifetime and mutation hazards through the SDK. | |
| Bounded copy-out and validated import | Host owns copies; import validates identity/extent and is allowed after load but before guest execution. | ✓ |
| Keep media unsupported for this profile | Avoids the new contract but cannot meet Phase 3 acceptance. | |

**User's choice:** The maintainer asked to consider all material areas and follow the coherent recommendations. The host owns content identity; the SDK owns media identity/geometry and stable-copy/import semantics. Treat guest generation as session-local and never as a durable host revision.
**Notes:** Research covered SDK/adapter, host, security/lifetime, and exact-pin source perspectives. Nesturbator's host imports do not increment its guest save-generation counter. The pinned 32-bit ROM CRC is not treated as an exact content identity.

---

## Host save commit and failure boundary

**Question:** What storage operation should the reference host use to preserve the previous save on a controlled failure?

| Option | Description | Selected |
|--------|-------------|----------|
| Overwrite the committed file in place | Smallest code path, but a partial write can corrupt the prior save. | |
| Stage a same-directory temporary file and rename | Complete staging before same-filesystem rename; inject the tested failure before rename. | ✓ |
| Retain two generations with a manifest/journal | Supports stronger crash/recovery cases but adds format, sync, cleanup, and recovery rules beyond this phase. | |

**Question:** What does the phase's successful acknowledgment prove?

| Option | Description | Selected |
|--------|-------------|----------|
| Serialization or dirty flag | Reports in-memory observation only. | |
| Exact payload and captured guest generation at the tested commit point | Acknowledge only after replacement succeeds; keep any host revision separate. | ✓ |
| Power-loss-safe durability | Requires stronger platform-specific flush/order guarantees and additional failure evidence. | |

**User's choice:** Follow the staged-file recommendation. Rename is the tested commit point; a partial write before rename must leave the prior file and acknowledgment intact and recoverable by a fresh process.
**Notes:** The guarantee is limited to ordinary process exit/relaunch on the selected local profile. Post-rename errors, OS crash, sudden power loss, and corruption recovery remain outside this phase. Apple documents rename and synchronization as distinct operations with different guarantees.

---

## Generated fixture and fresh-process oracle

**Question:** Which generated real-core fixture best proves guest-written persistent progress?

| Option | Description | Selected |
|--------|-------------|----------|
| Reuse the current non-battery NROM | Simple, but does not prove real guest writes to persistent media. | |
| Add battery behavior to NROM | Potentially smaller but requires exact-pin evidence and a fixture that actually writes the span. | |
| Generate a project-owned MMC1 battery-backed cartridge | Matches the pinned source's save-test precedent and exercises real guest writes without an upstream helper. | ✓ |

**User's choice:** Follow the MMC1 fixture recommendation. Use a generated cartridge and authored program, separate literal expected bytes from the generator, and run writer/restorer as separate host processes.
**Notes:** The pinned upstream test is source evidence only; it is not run and does not substitute for the libfuturo public-consumer proof. No ROM/save binary or extra runtime dependency is introduced.

---

## the agent's Discretion

- API identifiers and exact record layout within the accepted media identity, extent, guest-generation, and bounded import rules.
- Exact generated program, literal oracle values, local host envelope, temporary-file naming, cleanup, and pre-rename failure-injection mechanics.
- Small owned helper code where it remains simpler and maintainable than a dependency.

## Deferred Ideas

- Power-loss or OS-crash recovery, redundant generations/journals, corruption recovery, multi-writer conflict handling, cloud synchronization, and portable cross-core saves.
- Machine snapshot support remains separate from persistent game media.
- The open CORE-03 parser-input coverage gap remains a separate bounded follow-up before milestone close.

## Research and review

Three focused decision researchers compared the save API, host commit, and fixture/oracle choices; an independent adversarial pass challenged identity, generation, storage, and scope. The research relied on the exact pinned Nesturbator source/API and official Apple filesystem documentation. No source was modified, and no upstream or hosted workflow was run.
