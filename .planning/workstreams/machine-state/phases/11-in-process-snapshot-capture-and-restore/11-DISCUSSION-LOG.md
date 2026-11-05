# Phase 11: In-Process Snapshot Capture and Restore - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in 11-CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-05
**Phase:** 11-In-Process Snapshot Capture and Restore
**Areas discussed:** Restore continuation state, Snapshot buffer API, Identity and refusal

---

## Restore continuation state

| Option | Description | Selected |
|--------|-------------|----------|
| Restore full LibFuturo continuation state | Restore native state and adapter state needed for future public-call consistency, including pending logical input and frame/tick history. | ✓ |
| Restore guest state only | Leave LibFuturo session state, including pending input and accounting, host-managed. | |

**User's choice:** Discuss all areas and follow the research-backed recommendations.

**Notes:** Progress counters rewind to the checkpoint. Host-owned telemetry remains separate; scratch audio/video buffers are not snapshot state.

---

## Snapshot buffer API

| Option | Description | Selected |
|--------|-------------|----------|
| Explicit loaded-instance size query | Query the exact required extent after load, then capture and restore through caller-owned byte spans. | ✓ |
| Short-buffer size discovery | Use a too-small capture call as the normal way to learn the required extent. | |

**User's choice:** Discuss all areas and follow the research-backed recommendations.

**Notes:** Preserve the existing profile/configuration capability query for pre-use support discovery. Recheck capacity at capture and leave machine and destination unchanged on insufficient capacity.

---

## Identity and refusal

| Option | Description | Selected |
|--------|-------------|----------|
| Session-bound envelope plus native validation | Bind profile/configuration, exact build/state format, and current instance/load session; validate before restore and rely on the pinned core's identity/checksum checks. | ✓ |
| Cryptographic content digest | Add a digest of the loaded content to the snapshot envelope. | |

**User's choice:** Discuss all areas and follow the research-backed recommendations.

**Notes:** Do not add a cryptographic digest dependency for the ephemeral same-instance scope. This does not claim snapshot authenticity, cross-instance compatibility, or portability.

---

## the agent's Discretion

- Function names and declarations, private envelope layout, and instance/load-session token mechanics.
- Exact status mapping and output-record postconditions, subject to the accepted no-mutation refusal guarantee.
- Existing source and relocated-consumer harness integration details.

## Deferred Ideas

Durable snapshots and process restart; battery-backed restore and save-generation effects; cross-build/core/platform/different-instance portability; additional profiles; rewind, rollback, replay products, and netplay; stable ABI and release qualification.

---
