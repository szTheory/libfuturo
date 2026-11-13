# Phase 2: CGB Public Consumer Qualification - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in `02-CONTEXT.md` — this log preserves the alternatives considered.

**Date:** 2026-11-13
**Phase:** 2-CGB Public Consumer Qualification
**Areas discussed:** content admission and execution mode, RGB555-to-RGB24 output, CGB timing/audio bounds, source/installed verification and CI efficiency

---

## Content admission and execution mode

| Option | Description | Selected |
|--------|-------------|----------|
| Full core matrix | Admit GabbaBoy's broader supported mapper and ROM-size set; would need explicit save semantics for battery media. | |
| Generated ROM-only fixtures | Admit only generated 32 KiB ROM-only fixtures without external RAM, battery or RTC. | ✓ |
| Selected mapper subset | Add individual mapper-backed cartridges with additional support and boundary cases. | |

**Auto-selected choice:** Generated 32 KiB ROM-only fixtures. The source matrix is broader than the evidence and LibFuturo has no save-persistence contract here.

| Option | Description | Selected |
|--------|-------------|----------|
| Header-selected | The ROM header chooses native CGB or DMG-compatibility mode in the core. | ✓ |
| Host toggle | A separate LibFuturo setting overrides the cartridge header. | |
| Native only | Reject all DMG-compatible content. | |

**Auto-selected choice:** Follow header-selected modes and reject unsupported PGB headers before replacing a loaded session.

## RGB555-to-RGB24 output

| Option | Description | Selected |
|--------|-------------|----------|
| Aligned scratch | Use per-instance aligned RGB555 storage, then convert each row to R/G/B bytes. | ✓ |
| Stack frame | Use a large aligned stack image before converting. | |
| In-place caller conversion | Require caller alignment and pitch to meet native RGB555 constraints. | |

**Auto-selected choice:** Aligned scratch preserves the byte-oriented public API and arbitrary legal RGB24 stride.

## CGB timing and stereo output bounds

| Option | Description | Selected |
|--------|-------------|----------|
| Reuse all DMG constants | Assume CGB mode has the same instruction tail and audio bound. | |
| Verify CGB bounds | Keep 140,448 master-half-dot frame work but establish speed-switch, tail and audio bounds from the pinned CGB profile. | ✓ |
| Expose half-dots | Add finer core timing to the public API. | |

**Auto-selected choice:** Preserve the current frame contract and verify CGB-specific bounds before reusing DMG maxima.

## Source/installed verification and CI efficiency

| Option | Description | Selected |
|--------|-------------|----------|
| Extend current route | Add distinct CGB results to existing source and relocated consumer/validator while retaining DMG controls. | ✓ |
| Duplicate route | Create a second consumer, package staging route and validator. | |
| New CI job | Isolate CGB in a new recurring job. | |

**Auto-selected choice:** Extend the existing route; timing data shows no recurring setup or job bottleneck warranting duplication.

| Option | Description | Selected |
|--------|-------------|----------|
| Full run after each change | Repeat the complete canonical route for every edit. | |
| Focused then final | Run focused checks while iterating, one final canonical route, and the existing API 8 compatibility route. | ✓ |
| Add optimization first | Add cache or parallel jobs before measuring a specific bottleneck. | |

**Auto-selected choice:** Focused checks plus one final full route; no unmeasured workflow change.

## the agent's Discretion

- Fixture instruction layout, helper factoring, report field names and focused test decomposition within the locked mode, identity, buffer and compatibility requirements.

## Deferred Ideas

- CGB game-level or physical-hardware proof, battery saves/RTC catch-up, snapshots, broader mapper support and a CGB player remain separate outcomes.
