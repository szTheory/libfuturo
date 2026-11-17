# Project Research Summary

**Project:** libfuturo — Playstead integration workstream
**Domain:** Emulator runtime integration, save and snapshot identity, host trust boundaries
**Researched:** 2026-11-17
**Confidence:** MEDIUM

## Executive Summary

LibFuturo v1.3 qualifies one generated GabbaBoy DMG MBC1 route through source and relocated installed consumers on Darwin/arm64. That proves a bounded SDK capability; it does not prove Playstead integration, mGBA compatibility, or a migration path. The current Playstead implementation and exact mGBA build were not inspected, so those details remain unknown.

The recommended architecture is to preserve existing Playstead mGBA sessions and their save/state identity. If Playstead adopts LibFuturo, offer it as an explicit additive runtime for selected new sessions, with separate runtime, save, and snapshot namespaces. Do not migrate or alias existing records. The existing LibFuturo model links trusted native cores in-process; a worker process is a separate choice and is warranted only by a demonstrated containment requirement. The current v1.4 milestone should record and review this decision, not implement a cutover.

## Key Findings

### Recommended Stack

Keep C17, CMake, and the installed static `libfuturo` package. The architecture decision requires no new runtime dependency, IPC framework, plugin loader, libretro bridge, or storage service. Playstead remains responsible for its library and durable record policy; LibFuturo exposes caller-owned machine and media operations.

**Core technologies:**
- C17 and CMake: existing LibFuturo SDK and consumer build, already exercised by the installed route.
- Installed static `libfuturo` target: existing consumer boundary; optional core integrations remain opt-in.
- No new storage or IPC technology: neither is justified until a concrete process or migration requirement is established.

See [STACK.md](STACK.md).

### Expected Features

The following are recommendations inferred from accepted project direction, not newly approved Playstead product requirements.

**Must preserve:**
- Existing mGBA saves and snapshots remain associated with the mGBA runtime identity.
- Any LibFuturo session records its core/build/profile/content identity and uses separate saves and snapshots.
- Runtime selection and persistence behavior are explicit; unsupported or mismatched restores fail without changing the selected record.

**Should deliver in this decision milestone:**
- A reviewed architecture decision record comparing mGBA-only, additive LibFuturo, and eventual migration options.
- A clear decision about whether trusted in-process loading is acceptable or whether a separate worker is required.
- Entry criteria and evidence needed before any later implementation milestone.

**Defer:**
- Runtime cutover, migration/conversion of mGBA records, cross-runtime state import, and Playstead-repository implementation.
- Additional profiles or compatibility claims beyond the exact v1.3 qualification.

See [FEATURES.md](FEATURES.md).

### Architecture Approach

Keep two axes separate: runtime choice and process/trust boundary. Existing mGBA sessions retain their current identity. An adopted LibFuturo route is a distinct runtime with its own record namespace. In-process LibFuturo linking follows the current trusted-core model and provides no crash isolation; a worker process would add an IPC, lifecycle, failure, and OS-policy contract.

**Major components:**
1. Runtime identity — binds engine/core, build, profile/configuration, content, and state format.
2. Persistence ownership — keeps battery saves separate from machine snapshots and assigns each to one runtime identity.
3. Launch boundary — states whether the core is in-process or supervised separately, with truthful failure and isolation claims.

See [ARCHITECTURE.md](ARCHITECTURE.md).

### Critical Pitfalls

1. **Cross-runtime state reuse** — mGBA checkpoints serialize mGBA-specific machine state; reject them as GabbaBoy snapshots unless a separately qualified converter exists.
2. **Save aliasing by size or console label** — keep mGBA and LibFuturo battery saves in separate namespaces; byte extent alone proves no semantic compatibility.
3. **Silent runtime switching or dual writers** — preserve the original mGBA record and require explicit runtime choice and single-owner revision rules.
4. **Calling an in-process core isolated** — a loaded native core can affect its host; require a real worker and tested OS policy for crash containment.
5. **Overstating v1.3** — one generated profile on Darwin/arm64 does not qualify Playstead UX, other profiles, targets, or state conversion.

See [PITFALLS.md](PITFALLS.md).

## Implications for Roadmap

Research supports a single decision phase for v1.4, continuing sequential phase numbering after Phase 11.

### Phase 12: Runtime and State-Identity Decision

**Rationale:** The v1.3 SDK route is complete; implementation depends on choosing runtime ownership, record identity, and trust boundary. Resolving those together avoids a premature cutover.

**Delivers:** A reviewed architecture decision record that recommends whether to retain mGBA only, add a LibFuturo runtime for new sessions, or defer adoption; defines separate save/snapshot identity; states the in-process versus worker assumption; and lists gates for any later implementation.

**Addresses:** Existing-session continuity, explicit runtime selection, persistence separation, and an implementation-ready boundary.

**Avoids:** mGBA state import claims, save aliasing by byte size, silent runtime changes, duplicated writers, and unsupported isolation claims.

### Phase Ordering Rationale

- Make the architecture recommendation before planning code because runtime identity and persistence ownership shape every adopter path.
- Keep migration separate: no current evidence justifies a converter or a destructive backend replacement.
- Keep current Playstead implementation details marked unknown until a read-only source review is explicitly authorized for any later implementation planning.

### Research Flags

Phases likely needing deeper research during planning:
- **Phase 12:** Focus on the decision criteria already captured here; deeper Playstead-specific claims require an authorized read-only inspection and exact mGBA version/source identity.

Phases with standard patterns:
- No implementation phase is selected in v1.4. The current milestone is a documentation and architecture-decision outcome.

## Confidence Assessment

| Area | Confidence | Notes |
|---|---|---|
| Stack | HIGH | Current LibFuturo build and package contracts are repository evidence; no dependency change is needed to decide the architecture. |
| Features | MEDIUM | Product direction and v1.3 constraints are documented, but current Playstead behavior and adopter requirements were not inspected. |
| Architecture | MEDIUM | Runtime/state separation and trusted in-process constraints are clear; Playstead's exact launch and record model is unverified. |
| Pitfalls | HIGH | mGBA serialization/API and LibFuturo identity/trust boundaries support the stated non-interoperability and failure risks. |

**Overall confidence:** MEDIUM

### Gaps to Address

- Exact Playstead version, launch process, mGBA core/build, and state identity: keep implementation-specific claims out of the ADR unless supported by an explicitly authorized read-only review.
- Whether a second runtime for new sessions meets the user's intended adoption outcome: preserve it as the recommended option with alternatives and consequences visible in the decision record.
- Whether Playstead needs crash containment: do not infer this from the prior mGBA process boundary; require a stated failure/security need before selecting a worker.
- Whether any existing record needs conversion: default to retaining the mGBA record unchanged; require a separate migration contract and rollback proof before proposing conversion.

## Sources

### Primary (HIGH confidence)
- [mGBA Game Boy serializer](https://github.com/mgba-emu/mgba/blob/master/src/gb/serialize.c) — implementation-specific state fields and version checks.
- [mGBA core API](https://github.com/mgba-emu/mgba/blob/master/include/mgba/core/core.h) — separate state and savedata interfaces.
- [Libretro core serialization guidance](https://docs.libretro.com/development/cores/developing-cores/) — serialization is core-owned and optional.
- [CMake FetchContent documentation](https://cmake.org/cmake/help/latest/module/FetchContent.html) — existing dependency-population patterns.
- [CMake dependency guide](https://cmake.org/cmake/help/latest/guide/using-dependencies/) — package and consumer patterns.

### Project evidence
- [LibFuturo architecture](../../../../../docs/bootstrap/architecture.md) — selected trusted in-process model and deferred crash isolation.
- [Playstead v1.3 audit](../../milestones/v1.3-MILESTONE-AUDIT.md) and [requirements](../../milestones/v1.3-REQUIREMENTS.md) — exact qualification scope and non-claims.
- Detailed research: [STACK](STACK.md), [FEATURES](FEATURES.md), [ARCHITECTURE](ARCHITECTURE.md), and [PITFALLS](PITFALLS.md).

---
*Research completed: 2026-11-17*
*Ready for roadmap: yes*
