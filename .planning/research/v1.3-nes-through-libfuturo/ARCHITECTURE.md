# Architecture Research

**Domain:** Released emulator-core package integrated through an SDK and host
**Researched:** 2026-11-03
**Confidence:** MEDIUM

## Standard Architecture

### System Overview

```text
Nesturbator-owned release boundary                 LibFuturo-owned proof
┌──────────────────────────────┐                   ┌─────────────────────────┐
│ Immutable package + receipt  │ ── exact inputs ─>│ Installed LibFuturo SDK  │
│ profile + licensed scenario  │                   │ and thin adapter        │
│ required upstream CI results│                   └────────────┬────────────┘
└──────────────────────────────┘                                │ public lf_* API
                                                                v
                                                  ┌─────────────────────────┐
                                                  │ LibFuturo native host   │
                                                  │ input / load / advance  │
                                                  │ output / ordered close  │
                                                  └────────────┬────────────┘
                                                               │ observations
                                                               v
                                                  ┌─────────────────────────┐
                                                  │ Independent scenario   │
                                                  │ oracle + evidence gate  │
                                                  └─────────────────────────┘
```

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| Release receipt | Names exact package/source/build, profile fields, licensed scenario and upstream CI evidence | Consume a published machine-readable or otherwise auditable receipt; exact schema is not yet known. |
| Package acquisition | Verifies and installs the selected released library | Use the release's immutable asset digest and declared package mechanism; do not fetch a sibling worktree as a substitute. |
| LibFuturo adapter | Maps the released profile into the public `lf_*` contract | Keep one canonical machine implementation and thin adapter; report only profile-declared values. |
| Native host | Owns content loading, physical input, guest-call serialization, output handling and teardown | Reuse generic v1.2 lifecycle/content code after removing Muhtari-only format/cadence assumptions. |
| Oracle/evidence gate | Checks observable scenario result and binds it to the exact run inputs | Independent expected values, immutable identities, failure controls and process cleanup evidence. |

## Data Flow

1. Validate the hard entry receipt and required upstream result identities.
2. Select the exact released library package and verify its digest and declared source/build identity.
3. Install LibFuturo and the selected dependency into a staging prefix, relocate it, then build the separate consumer/host against that installation.
4. Load only the receipt's licensed scenario; send the defined logical input sequence through `lf_*`; observe guest progress and output at the host boundary.
5. Compare observations against an independent oracle, verify ordered cleanup, and publish a result only when identities and required evidence match.

The upstream CI results are prerequisites supplied by Nesturbator's release process. The LibFuturo route must consume that evidence and must not trigger upstream CI.

## Architectural Patterns

### Receipt-gated integration

**What:** Keep package/profile-specific code behind a verified release identity.
**When to use:** Before any v1.3 version-specific pin or claim.
**Trade-offs:** Work can wait on an external dependency; candidate-independent consumer and oracle design can proceed without inventing profile details.

### Relocated consumer boundary

**What:** Build and run a separate consumer from moved installed artifacts while the original checkout/build/stage are inaccessible.
**When to use:** The acceptance claim concerns released package consumption.
**Trade-offs:** More harness work than an in-tree link, but it detects undeclared path and package-resolution dependencies.

### Independent scenario oracle

**What:** Keep expected inputs/results separate from the core's own runner and from generated fixture construction.
**When to use:** When a correctness claim depends on gameplay progress/output.
**Trade-offs:** Needs a stable scenario, licensing terms and expected observation supplied or checked independently.

## Internal Boundaries

| Boundary | Communication | Notes |
|----------|----------------|-------|
| Released Nesturbator package ↔ adapter | C library API described by the released package/profile | Verify API, behavior and build identity from the receipt; do not reuse current source's fields by assumption. |
| Adapter ↔ LibFuturo host | Public synchronous `lf_*` calls | Keep ownership, guest units, limits and error postconditions explicit. |
| Host ↔ platform input/output | Existing macOS services for the selected native target | Core calls remain off event/audio callbacks; process and resource teardown stay ordered. |
| Host ↔ oracle/evidence | Structured observed values and exact artifact identities | Reject absent, stale, substituted, malformed or inconsistent results. |

## Anti-Patterns

- Building the selected profile from a mutable branch or local sibling checkout and calling it a released-package proof.
- Treating a release tag or asset checksum as a substitute for the profile, licensed scenario and upstream CI receipt.
- Reusing `muhtari-ntsc-v1` output or cadence in the Nesturbator host.
- Letting an upstream runner define its own expected result and then treating that same result as independent confirmation.
- Claiming real-time pacing from the word “NTSC” when the selected profile provides no cadence.

## Sources

- [Official Nesturbator release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest) — published package assets and release-level identity fields.
- `.planning/PROJECT.md` — accepted trust, API and host boundaries.
- `src/nesturbator_adapter.c`, `docs/nesturbator-profile.md` — existing profile semantics and limits.
- `tests/installed-consumer/relocate-consumer.sh` — relocation and evidence-path patterns.
- `tests/installed-macos-host/LFHostSession.m` — v1.2 host lifecycle and Muhtari-only assumptions.

---
*Architecture research for: v1.3 NES Through LibFuturo*
*Researched: 2026-11-03*
