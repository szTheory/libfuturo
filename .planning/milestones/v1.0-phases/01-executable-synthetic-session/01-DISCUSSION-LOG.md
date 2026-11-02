# Phase 1: Executable Synthetic Session - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in `01-CONTEXT.md` — this log preserves the alternatives considered.

**Date:** 2026-10-31
**Phase:** 1-Executable Synthetic Session
**Areas discussed:** Initial native profile, software output policy, buffer failure behavior, guest time/input, synthetic oracle, CI and public repository timing

---

## Initial native qualification profile

| Option | Description | Selected |
|--------|-------------|----------|
| macOS arm64 only | Match the practical first native candidate and maintain one required target row. | ✓ |
| Linux x64 only | Prioritize a headless Linux profile, leaving the macOS candidate unqualified. | |
| macOS arm64 and Linux x64 | Require and maintain both platform rows from the first phase. | |

**User's choice:** “Yeah, we can follow your recommendations.” The accepted recommendation was macOS arm64 as the sole initial required profile.
**Notes:** CI provider and runner/toolchain pins remain planning choices. Do not claim other profiles without separate evidence.

---

## Software audio/video format policy

| Option | Description | Selected |
|--------|-------------|----------|
| Per-profile descriptors | Declare formats/layouts per profile and support only the formats needed by the selected profile. | ✓ |
| One canonical format set | Normalize every core to one globally promised video/audio format set. | |

**User's choice:** Follow the recommendation for explicit per-profile descriptors and no universal format promise.
**Notes:** Use bounded host-owned buffers. Exact byte formats, capacities, and layout details are planning/research decisions.

---

## Undersized output buffer behavior

| Option | Description | Selected |
|--------|-------------|----------|
| Preflight rejection | Reject before guest work and preserve progress/state. | ✓ |
| Partial progress | Allow work before discovering output pressure and report partial progress. | |

**User's choice:** Follow the recommendation for preflight rejection with no guest progress.
**Notes:** Any operation that legitimately stops partway must report actual progress and a stop reason.

---

## Guest time, input, and synthetic proof

**User's choice:** Follow the recommendation to retain per-profile guest-time units and input sample points, and use one deterministic synthetic session with independent expected values, controlled partial-init cleanup, representative invalid/boundary cases, and a calibrated assertion.
**Notes:** Synthetic media remains an in-memory result. Durable storage and restart belong to Phase 3. The first real profile remains frame-oriented; do not imply universal frames/cycles or wall-time guarantees.

---

## CI and public repository timing

**User's choice:** Use GH CLI to create and upload the public `szTheory/libfuturo` repository when Phase 1 code and CI configuration are ready for review; do not publish during this discussion.
**Notes:** No public remote was created. CI provider and runner cost remain unselected until planning has a concrete workflow.

## the agent's Discretion

Exact deterministic fixture values, test-unit naming, representative invalid request, descriptor layout, error names, and build/test tooling remain implementation/planning decisions within the scope and constraints recorded in `01-CONTEXT.md`.

## Deferred Ideas

- Complete real-core behavior, durable save/restart, and installed/relocated consumer acceptance remain in Phases 2–4.
- Public repository creation/upload is deferred until code and CI configuration are ready for review.
