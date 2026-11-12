# Phase 1: DMG Public Consumer Qualification - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-12
**Phase:** 1-DMG Public Consumer Qualification
**Areas discussed:** Dependency activation, audio count units, frame/input timing, fixture/oracle, verification and release scope

---

## Dependency activation

| Option | Description | Selected |
|--------|-------------|----------|
| Required/default-on | Put GabbaBoy in every default build and installed package. | |
| Optional/default-off | Match Muhtari's existing opt-in policy and enable GabbaBoy only in the qualification route. | ✓ |

**Autonomous choice:** Optional/default-off, following the project's accepted default-off dependency policy and preference for a small base dependency graph.
**Notes:** The new local profile remains available in explicitly enabled builds. This requires both enabled and disabled package behavior to be checked; it does not change the existing workflow/job topology.

---

## Audio count units

| Option | Description | Selected |
|--------|-------------|----------|
| Scalar channel values | Counts measure `int16_t` values in the interleaved buffer; frame counts are values divided by channel count. | ✓ |
| Sample frames | Counts measure one time sample across all channels. | |

**Autonomous choice:** Scalar channel values, preserving the current buffer type, copy lengths, and mono behavior.
**Notes:** GabbaBoy's source API counts stereo frames. Its adapter must convert units explicitly and preserve complete channel groups. The independent review calculated a conservative maximum of 804 stereo frames / 1,608 scalar values for one 140,448-half-dot budget. Tests must catch short allocation and double-duration interpretations.

---

## Frame/input timing and STOP

| Option | Description | Selected |
|--------|-------------|----------|
| Expose GabbaBoy half-dots/timestamped events | Add core-specific clock values and sub-frame event scheduling to the public surface. | |
| Keep the current frame contract | One full DMG frame budget, `LF_TIME_FRAME`, and explicit input translation at advance start. | ✓ |

**Autonomous choice:** Keep the established frame contract and preserve LibFuturo's current logical button order.
**Notes:** Source review found a bootless first VBlank after 131,328 half-dots and a steady budget of 140,448 half-dots (262,144/4,389 frames per second). The first exact-source probe must verify consumption and frame-generation behavior. GabbaBoy models STOP_WAKE separately from button changes; queue press edges first and a wake event last at the current guest time. A STOPPED result must remain resumable.

---

## Fixture and consumer oracle

| Option | Description | Selected |
|--------|-------------|----------|
| Use an upstream game/ROM fixture | Depend on external content rights and a specific game's expected behavior. | |
| Generate a project-authored ROM-only fixture | Keep the fixture lawful, reproducible, and small, with separate literal output expectations. | ✓ |

**Autonomous choice:** Generate a 32 KiB project-authored ROM-only fixture; prove input visibly changes shade output and exercise STOP wake.
**Notes:** Source consumers and relocated installed consumers use public APIs. Keep fixture builder, literal oracle, result artifact identities, and core implementation independent. Commercial ROM/BIOS bytes are excluded.

---

## Verification and release scope

| Option | Description | Selected |
|--------|-------------|----------|
| Local qualification in current check path | Add recurring checks to existing canonical local validation and retain current job topology. | ✓ |
| Add hosted workflow/release now | Expand qualification or publication scope beyond this local milestone. | |

**Autonomous choice:** Local macOS arm64 source and relocated installed proof, integrated into current canonical checks. No new hosted job or release.
**Notes:** Hosted checks remain pending exact tested-source/ref/workflow binding. The milestone does not produce a software release artifact, and OpenGSD milestone versions are not software versions.

---

## the agent's Discretion

- Internal adapter layout, test-file split, deterministic ROM instruction organization, and report format under the locked observable behavior and scope.
- Run focused development checks first, then current canonical checks after the final change. No user-run verification is needed.

## Source execution finding — D-12

The pinned DMG core can return `GBB_STOP_BUDGET` with `consumed_half_dots` smaller than its requested budget: it preflights whole instructions and leaves the next instruction unstarted when it cannot fit. The authored input fixture showed calls consuming 140,448, 140,440, and 140,440 half-dots while completed frame timestamps remained exactly 140,448 apart. Across 2,048 requested frame intervals, a carry-forward probe kept maximum and final debt at 16 half-dots, with no overshoot; cumulative consumed time plus pending debt equaled the nominal target. The pinned DMG instruction table's largest normal instruction cost is 48 half-dots.

**Decision:** D-04 and D-06 now define the public work unit cumulatively. The adapter carries a private residual under 48 half-dots into the next request, accepts only `GBB_STOP_BUDGET`, and publishes only after a fresh frame advances by exactly 140,448 half-dots. It never rounds up consumed time. STOPPED and OUTPUT_FULL remain separate. This is a source-backed correction to an overly strict per-call assumption, not a new capability claim.

**Evidence:** `gabbaboy_feasibility` passed in 0.60 seconds after a direct `<48` debt assertion was added. The 2,048-interval audio phase sweep reported 1,645,875 stereo frames (717 intervals of 803 and 1,331 of 804); the 2,048-interval carry sweep reported max debt 16, final debt 16, consumed 287,637,488 half-dots, and 1,645,874 emitted audio frames. Both loops run under the existing 30-second process bound. Fixture identities and the precise route are in `01-FEASIBILITY.md` and `tests/fixtures/gabbaboy/README.md`.

## Deferred Ideas

- CGB, new public sub-frame/half-dot APIs, battery and snapshot support, RTC wall-clock behavior, other targets, hosted qualification, hardware claims, and software publication.
