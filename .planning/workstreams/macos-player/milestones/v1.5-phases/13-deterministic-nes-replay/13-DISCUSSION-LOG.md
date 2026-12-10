# Phase 13: Deterministic NES Replay - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-07
**Phase:** 13-Deterministic NES Replay
**Areas discussed:** Replay harness, Evidence contract, Verification boundaries

## Replay harness

| Option | Description | Selected |
|--------|-------------|----------|
| Reuse the generated NROM consumer and native smoke paths | Keep the existing fixture and verify both relocated consumer and installed player. | ✓ |
| Create a separate emulator or player automation service | Adds a second execution path and a new control surface. | |

**User's choice:** No prompt; selected autonomously as a reversible implementation choice.
**Notes:** The installed host smoke already supports generated NES playback and interaction with bounded process supervision.

## Evidence contract

| Option | Description | Selected |
|--------|-------------|----------|
| Versioned structured bundle for local test artifacts | Records identities, fixture, input script, expected checkpoints, and outcome for later profile reuse. | ✓ |
| Unversioned text markers or a public SDK report API | Either cannot support stable reuse or would add an unnecessary public contract. | |

**User's choice:** No prompt; selected autonomously because the format remains a local test artifact rather than public API/ABI.
**Notes:** Phase 14 and Phase 15 can extend the same versioned evidence boundary.

## Verification boundaries

| Option | Description | Selected |
|--------|-------------|----------|
| Generated NROM through relocated consumer and installed player | Uses the accepted exact release/profile and independent generated-fixture expectations. | ✓ |
| Retail content, checkout-linked consumer, or broad title support | Introduces rights, provenance, and compatibility assumptions outside the approved scope. | |

**User's choice:** No prompt; the generated NROM and exact installed boundaries are fixed by the approved requirements.
**Notes:** The fixture oracle determines correctness; visual evidence remains diagnostic.

## Decided autonomously

[auto] [Replay harness] — Q: "Should Phase 13 add a separate runner or reuse existing fixtures and host smoke paths?" → Selected: "Reuse the generated NROM fixture, relocated consumer, and native smoke paths" (reversible technical — reusing the existing test boundary avoids duplicating coverage).
[auto] [Evidence contract] — Q: "How should the reusable result be represented?" → Selected: "A compact versioned structured bundle containing run identities, script, expected checkpoints, and outcome" (reversible technical — this is an internal test artifact, not a public API).
[auto] [Verification boundary] — Q: "Which content and player boundary should the first replay exercise?" → Selected: "The generated NROM fixture through the relocated public consumer and installed macOS player" (reversible technical — it is the already-approved exact scope).

## the agent's Discretion

- Choose report filenames, fixture/script descriptor layout, test names, and internal helper boundaries while preserving the versioned format and attributable consumer/app results.
- Select deterministic output checkpoints and failure controls from existing fixture behavior.

## Deferred Ideas

- Phase 14 timing and frame artifacts and CI failure retention.
- Phase 15 user-triggered local diagnostics and partial-session recovery.
- System-level window capture, encoded video, another core, and live player control.
