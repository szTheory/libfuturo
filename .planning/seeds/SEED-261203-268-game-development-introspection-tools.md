---
id: SEED-261203-268
status: dormant
planted: 2026-12-03
planted_during: v1.3 — Linux Profile-Aware Reference Host, Phase 8
trigger_when: when scoping game-development tools or system-specific introspection for a supported core
scope: unknown
provenance: Maintainer idea from this conversation on 2026-12-03; captured as future work, not a v1.3 scope change
audit_acknowledged:
  milestone: v1.3
  at: 2026-12-06
  status: dormant
---

# SEED-261203-268: Game-development introspection tools

## Idea

Explore tools that help people build and debug homebrew for systems supported by LibFuturo. The product might be a separate developer tool, a player mode, or a set of stable hooks that other tools can build on. For NES homebrew, examples include a hex viewer and a sprite/tile viewer; other systems may need different, system-specific views.

## Why This Matters

System-aware development tools could make it easier for homebrew developers to inspect their own content and understand what the emulator is doing. The maintainer raised the value and the scope-creep risk together: a universal debugger could grow around data and semantics that differ by system. Keep this as an option to explore, not a commitment to broaden the basic reference player.

## When to Surface

**Trigger:** when planning a developer-tools milestone, a named homebrew workflow, or a stable introspection surface for one or more supported cores.

Start from one real user and one concrete system. Decide whether the useful deliverable is a standalone tool, core-provided read-only observations, an extension hook, or a combination before proposing a universal debugger.

## Scope Estimate

**Unknown.** A single-system viewer could be a focused tool. A cross-system environment may need versioned core/profile descriptors, separate visualization modules, capability discovery, and a public extension contract. Estimate after prototyping one named homebrew workflow and checking whether a second system shares the same facts.

## Questions for Planning

- Should the first experience live in LibFuturo Player, a separate developer app, or a tool built by a downstream project?
- For the first NES homebrew workflow, which exact views are useful: raw hex, sprite/tile data, or other named structures? Which facts must the core expose to produce trustworthy views?
- Which observations can be common across systems, and which need versioned system/profile-specific descriptors or plugins?
- How should unsupported views and missing core data be reported without guessing from ROM bytes or presenting false machine facts?
- Should the initial tools be read-only? Any mutation, breakpoint, memory-write, or tool-assisted action needs its own permissions, audit, sequencing, and recovery contract.
- How will the tools stay outside the lean local-player workflow unless a real consumer shows that they belong there?

## Related Seeds

- [Screenshot and video capture](SEED-261203-lqx-player-screenshot-video-capture.md) could support useful visual debugging workflows, but does not define introspection.
- [Agent control of a running player](SEED-261203-ddq-agent-control-of-running-player.md) could provide automation for these tools, but does not define which system facts are safe and useful to expose.

## Breadcrumbs

- [`docs/research/upstream-2026-10-31/05-progress-replay-and-tools.md`](../../docs/research/upstream-2026-10-31/05-progress-replay-and-tools.md) already discusses an AI/tool surface: start with bounded read-only observations, separate core facts, versioned game profiles, and hypotheses, and promote writes only for an identified workflow with explicit permissions and rollback-safe effects.
- [`docs/bootstrap/decisions.md`](../../docs/bootstrap/decisions.md) says capabilities should expose stable facts, units, bounds, explicit unsupported results, and opt-in traces; it cautions against embedding a universal debugger/AI interface before a real tool uses common facts.
- [`include/libfuturo/libfuturo.h`](../../include/libfuturo/libfuturo.h) is the current public core boundary and a starting point for checking which profile/frame facts exist today.
- [`workstreams/macos-player/ROADMAP.md`](../workstreams/macos-player/ROADMAP.md) defines the active v1.3 player scope; this idea is deferred from Phases 8–10.

## Provenance

Captured from the maintainer's 2026-12-03 message during Phase 8 recovery. The maintainer asked whether this belongs in the player or another tool, described system-specific homebrew development support, and used an NES hex viewer and sprite viewer as examples. The maintainer also questioned whether a universal environment would be scope creep. This record preserves that uncertainty for a future milestone discussion.
