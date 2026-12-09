---
id: SEED-261203-lqx
status: dormant
planted: 2026-12-03
planted_during: v1.3 — Linux Profile-Aware Reference Host, Phase 8
trigger_when: when a future milestone considers player media capture or creator workflows
scope: unknown
provenance: Maintainer idea from this conversation on 2026-12-03; captured as future work, not a v1.3 scope change
audit_acknowledged:
  milestone: v1.3
  at: 2026-12-06
  status: dormant
---

# SEED-261203-lqx: Screenshot and video capture in LibFuturo Player

## Idea

Explore screenshot and video capture as capabilities available from LibFuturo Player, with support at the appropriate LibFuturo host boundary where it benefits more than one player.

## Why This Matters

Capture could give players a way to preserve and revisit moments from a session, and could create a useful media workflow around the reference player. The maintainer raised this as a future product idea; no API, file format, sharing behavior, or current-milestone commitment has been chosen.

## When to Surface

**Trigger:** when a future milestone considers player media capture, creator workflows, or a reusable host media-output capability.

During milestone planning, decide whether this belongs only in the player or needs a public host contract, and compare it against the milestone's primary user outcome.

## Scope Estimate

**Unknown.** A screenshot-only player feature may be small; video capture could expand into timing, audio synchronization, encoding, bounded buffering, file output, cancellation, and failure recovery. Estimate after choosing the capture boundary and the required output workflow.

## Questions for Planning

- Does a screenshot capture the core's raw frame, the player's scaled/paletted presentation, or offer both?
- Should video include audio, and how should captured media represent emulation timing versus wall-clock timing?
- Is capture a player-only feature or a reusable host capability? Keep core semantics independent of UI, device, and file APIs unless a concrete consumer proves otherwise.
- Which output formats, duration/size limits, cancellation behavior, and ordinary write-failure recovery does the first user workflow require?
- How will generated fixtures verify exact captured frames and audio without relying on commercial game media?

Treat screenshot/video capture as distinct from persistent game saves and machine-state snapshots. Define ownership, lifetimes, bounds, timing, and failure effects before committing an API or codec dependency.

## Breadcrumbs

- [`include/libfuturo/libfuturo.h`](../../include/libfuturo/libfuturo.h) defines caller-owned frame output and separately exposes machine-state snapshot capture; neither declares player screenshot or video recording.
- [`docs/contract.md`](../../docs/contract.md) records the current host-owned media-buffer and snapshot contracts.
- [`src/macos-host/LFDisplayAdapter.h`](../../src/macos-host/LFDisplayAdapter.h) and [`src/macos-host/LFDisplayAdapter.m`](../../src/macos-host/LFDisplayAdapter.m) are the existing native player presentation boundary to review if this idea is promoted.
- [`workstreams/macos-player/ROADMAP.md`](../workstreams/macos-player/ROADMAP.md) contains the active Linux reference-player milestone; its current phases do not include screenshot/video capture.

## Provenance

Captured from the maintainer's 2026-12-03 message during Phase 8 recovery: “offer the ability to do screenshots and video capture supported inside of LibFuturo, LibFuturo Player.” The maintainer explicitly asked that this be kept as a seed for future milestone work and said it should not interrupt the current Phase 8 effort.
