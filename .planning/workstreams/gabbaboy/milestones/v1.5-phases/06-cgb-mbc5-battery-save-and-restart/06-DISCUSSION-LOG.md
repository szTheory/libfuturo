# Phase 6: CGB MBC5 Battery Save and Restart - Discussion Log

> **Audit trail only.** Decisions for downstream agents are in `06-CONTEXT.md`.

**Date:** 2026-11-15  
**Phase:** 6 — CGB MBC5 Battery Save and Restart  
**Areas discussed:** exact cartridge boundary, media identity, save/restart and refusal, consumer evidence, compatibility and claims

The `--auto` discussion mode selected the documented recommended defaults under the maintainer's explicit rolling-work authorization. No new scope question was introduced; choices below carry forward the accepted v1.5 research and roadmap.

---

## Cartridge boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Exact native-CGB `$1B` / 32 KiB / 8 KiB fixture | Reject other topology and compatibility-mode battery content before guest replacement | ✓ Recommended default |
| Generic CGB battery admission | Admit a wider set of mapper, size, and mode combinations | |

**Resolution:** Exact generated topology only.

---

## Media identity and public contract

| Option | Description | Selected |
|--------|-------------|----------|
| Reuse the public copy/import API with CGB-specific identity | Keep 8,192-byte caller-owned media, existing generation semantics, and increment CGB behavior revision | ✓ Recommended default |
| Share the DMG identity or add a new public save API | Treat profile media as interchangeable or broaden the public contract | |

**Resolution:** Unique CGB MBC5 identity, behavior revision 2, unchanged API/ABI.

---

## Save/restart and failure handling

| Option | Description | Selected |
|--------|-------------|----------|
| Reuse host-owned envelope and controlled replacement flow | Fresh-process import before advance; validate before mutation; preserve prior complete save on controlled pre-rename failure | ✓ Recommended default |
| Add core-owned filesystem persistence or claim crash recovery | Move host responsibility into LibFuturo or broaden durability guarantees | |

**Resolution:** Keep save storage and acknowledgment with the host; make only the tested orderly-restart/replacement claims.

---

## Consumer evidence

| Option | Description | Selected |
|--------|-------------|----------|
| Same source and relocated-installed consumer route on local macOS arm64 | Bind exact source/core/fixture/package reports and deny checkout/build access in the installed process | ✓ Recommended default |
| Source-only or new platform/hosted route | Reduce consumer-boundary coverage or widen target scope | |

**Resolution:** Source and installed evidence on the selected local target; no hosted or other-platform claim.

---

## Compatibility, isolation, and CI

| Option | Description | Selected |
|--------|-------------|----------|
| Preserve prior profiles and CI topology; run cheap preflights first | Keep optional/default-off and existing DMG/API 7/API 8 results; do not change live permissions | ✓ Recommended default |
| Add CI topology/caching changes or change shared-tree permissions | Increase infrastructure scope or mutate live checkout/build access | |

**Resolution:** Keep the existing route and path-denial mechanism; change CI only with measured benefit.

---

## The agent's Discretion

Fixture bytecode, independent literals, helper organization, report schema details, and focused preflight implementation remain with the implementation agent as long as acceptance criteria and existing patterns are preserved.

## Deferred Ideas

Other CGB battery topologies, peripherals, snapshots, stronger durability, new platforms, and publication are deferred to separate evidence-backed scope.
