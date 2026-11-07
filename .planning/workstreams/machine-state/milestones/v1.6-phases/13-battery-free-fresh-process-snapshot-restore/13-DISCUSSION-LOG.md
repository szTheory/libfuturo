# Phase 13: Battery-Free Fresh-Process Snapshot Restore - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-05
**Phase:** 13-Battery-Free Fresh-Process Snapshot Restore
**Areas discussed:** Stable snapshot identity, corrupt/truncated refusal safety, fresh-process and relocated-consumer evidence

---

## Stable snapshot identity

| Option | Description | Selected |
|--------|-------------|----------|
| Adapter-computed digest and build identity in the public envelope | Bind the exact loaded bytes and LibFuturo/core builds where the public restore can enforce it. | ✓ |
| Host-owned identity wrapper | Host records identity outside the opaque API snapshot; each consumer must enforce it before restore. | |
| Platform/library crypto provider | Reuse a maintained SHA-256 implementation but add a provider dependency or platform-specific backend. | |

**User's choice:** Follow the adapter-envelope recommendation, use SHA-256, and prefer a small auditable owned helper without a new runtime dependency unless evidence makes that choice unsuitable. Strengthen the LibFuturo build fingerprint; the current short commit plus generic dirty marker is not sufficient by itself.
**Notes:** The public API must enforce identity; host-only metadata would not guarantee refusal through `lf_restore_snapshot`. SHA-256 is not authentication, and exact-build evidence must separately bind package artifacts.

---

## Corrupt and truncated refusal safety

| Option | Description | Selected |
|--------|-------------|----------|
| Envelope preflight plus pinned native validate-before-apply | Reject bad lengths/identity before native entry and rely on the exact core's validated atomic apply behavior for damaged payloads. | ✓ |
| Add a checksum over the whole envelope | Detect payload changes before native entry, duplicating the pinned native checksum. | |
| Stage a cloned receiver and swap on success | Keep the live receiver separate while a candidate restore is attempted; adds clone/swap ownership complexity. | |

**User's choice:** Follow the preflight plus pinned-loader recommendation. Add distinct truncation and native-payload corruption controls, then prove independent continuation after each refusal.
**Notes:** The exact pinned loader validates size, identity, CRC-32, and fields before applying state; CRC detects accidental damage, not deliberate rewriting. Do not claim security isolation or crash containment.

---

## Fresh-process and relocated-consumer evidence

| Option | Description | Selected |
|--------|-------------|----------|
| Shared shell supervisor around public consumer modes | Launch A, wait for successful close/orderly exit, then launch B; share the same lifecycle gate across source and relocated package routes. | ✓ |
| CTest fixture setup and restore tests | Let CTest order producer/restorer processes, then aggregate their separate evidence. | |
| C test driver using posix_spawn and waitpid | Put process supervision and reporting in native test code. | |

**User's choice:** Follow the shared shell supervisor recommendation for both consumer routes.
**Notes:** Use run-scoped files, exact byte verification, ordered process/status evidence, artifact identity, and fail-closed controls for missing close evidence, failed children, wrong ordering, or mismatched bytes/artifacts.

---

## the agent's Discretion

Private envelope layout, deterministic build-fingerprint inputs, helper boundaries, consumer mode names, run manifest format, and required-result row names remain for research/planning. They must implement the identity and refusal postconditions recorded in 13-CONTEXT.md.

## Deferred Ideas

None raised beyond the scope and deferrals already listed in the machine-state roadmap.
