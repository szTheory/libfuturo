---
id: SEED-261203-ddq
status: dormant
planted: 2026-12-03
planted_during: v1.3 — Linux Profile-Aware Reference Host, Phase 8
trigger_when: when scoping a milestone for agent automation or control of a running player
scope: unknown
provenance: Maintainer idea from this conversation on 2026-12-03; captured as future work, not a v1.3 scope change
audit_acknowledged:
  milestone: v1.3
  at: 2026-12-06
  status: dormant
---

# SEED-261203-ddq: Agent control of a running LibFuturo Player

## Idea

Explore a supported way for local tools and AI agents to communicate with and control an already-running LibFuturo Player process. The desired workflows include starting/stopping screen recording, toggling an FPS display, and sending input or frame-step commands for tool-assisted play. Consider a CLI plus a programmatic interface; choose the transport only after the use cases and trust boundary are clear.

## Why This Matters

A live control surface could let an agent automate repeatable play, capture, and diagnostic workflows without taking over the desktop UI. It could also make the player easier to drive from scripts and test harnesses. The maintainer raised this as a future capability; no protocol, network listener, command contract, or current-milestone commitment has been approved.

## When to Surface

**Trigger:** when a future milestone scopes agent automation, live-player tooling, tool-assisted input, or automated media capture.

Plan the smallest concrete consumer workflow first. A CLI and an attach-to-running-process API may be separate surfaces, and the efficient transport depends on whether control is local-only, multi-client, or needed across machines.

## Scope Estimate

**Unknown.** A local CLI may be small. A versioned control API can require command lifecycle, sequencing, request/response errors, process discovery, authentication, concurrency rules, and compatibility. A network-reachable service has a broader security and support cost than local IPC; estimate only after selecting a specific user workflow and trust model.

## Questions for Planning

- Which commands must work against a running process: media recording, FPS/diagnostic overlays, logical input, frame stepping, pause/resume, reset, or content lifecycle?
- Should one client own a session, or can several tools observe/control it concurrently? How are ordering, disconnects, stale commands, and process shutdown represented?
- Is a command-line tool sufficient for the first consumer, or does an attachable API provide a distinct necessary capability?
- Should the first transport be standard input/output, a Unix-domain socket, or something else? Require a concrete cross-machine consumer before introducing a network listener.
- How will local authorization, endpoint discovery, versioning, malformed messages, resource bounds, and unwanted control be handled?
- What deterministic tool-assisted scenarios should CI run against the same interface used by an agent?

## Relationship to Other Capture Work

This is related to, but distinct from, [the screenshot/video capture seed](SEED-261203-lqx-player-screenshot-video-capture.md). The control surface could trigger capture, but media encoding and player capture semantics can be designed independently from process messaging.

## Breadcrumbs

- [`include/libfuturo/libfuturo.h`](../../include/libfuturo/libfuturo.h) is the public core API boundary; it exposes serialized core operations and caller-owned media outputs, not an API for attaching to a live player process.
- [`src/macos-host/LFHostApplication.m`](../../src/macos-host/LFHostApplication.m) owns the current native player event and menu paths. Its CLI arguments are test controls; no product IPC or agent command endpoint was found in the current player paths.
- [`docs/native-macos-host.md`](../../docs/native-macos-host.md) describes the current player controls and lifecycle.
- [`workstreams/macos-player/ROADMAP.md`](../workstreams/macos-player/ROADMAP.md) holds active player milestones; this idea is not part of the current v1.3 Phase 8–10 scope.

## Provenance

Captured from the maintainer's 2026-12-03 message during Phase 8 recovery. The maintainer suggested “other things” or an AI sending messages to a running player, named recording/FPS/tool-assisted input as examples, and left CLI/API/HTTPS/socket choice open. The request was to preserve this for future work while Phase 8 continues.
