# Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof - Discussion Log

> **Audit trail only.** Decisions are captured in `15-CONTEXT.md`; this log preserves the alternatives considered.

**Date:** 2026-11-08
**Phase:** 15-Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof
**Areas discussed:** API 8 package identity, fixture and pending SaveKey boundary, consumer proof and verification placement

---

## API 8 package identity

| Option | Description | Selected |
|--------|-------------|----------|
| Separate API 8 build/install prefix with explicit revision metadata | Preserves API 7 and default-off behavior; stable target names; requires strict prefix and artifact checks. | ✓ |
| Replace API 7 behind existing option | Smaller CMake surface but changes the existing route and its qualification identity. | |
| Install both versions side by side with namespaced packages/targets | Allows co-installation but adds package/header/archive collision machinery outside this one-profile need. | |

**Choice:** Recommended option selected automatically under the maintainer's request to synthesize and follow recommendations for this milestone.
**Notes:** Use an explicit API selector. API 7 remains the existing/default selection. API 8 is built and installed separately, with package metadata and consumer results bound to the exact pin.

## Fixture and pending SaveKey boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Pending page write at a deterministic public boundary | Covers API 8 pending device state; requires an early public-call timing check and full-span literal oracle. | ✓ |
| Stable completed-write checkpoints only | Easier timing but leaves pending SaveKey page restore unclaimed. | |
| Mirror Muhtari private-state test | Smaller upstream-only test but does not qualify the public LibFuturo consumer boundary. | |

**Choice:** Prefer the recommended public pending-page route; fall back to completed-write checkpoints if no stable public frame boundary exists.
**Notes:** `0x5A` at SaveKey address 3 / aggregate offset 2051 is a source-backed candidate, not yet a locked oracle. Verify against the project-generated fixture before adoption; no private Muhtari state is used for qualification.

## Consumer proof and verification placement

| Option | Description | Selected |
|--------|-------------|----------|
| Shared complete public-consumer suite through both routes, local API 8 qualification | Reduces duplicated oracle logic while proving separate source and moved installed artifacts; stays within the approved local scope. | ✓ |
| Duplicate complete matrices for each route | Separates debugging but risks duplicated expectations and drift. | |
| Full source route with installed smoke test only | Faster but does not satisfy installed A/B snapshot, refusal, and save-custody proof. | |

**Choice:** Recommended option selected automatically under the maintainer's request to synthesize and follow recommendations for this milestone.
**Notes:** Keep envelope refusals distinct from checksum-valid native semantic-invalid state. Capture a result per route bound to its own package/core/executable/fixture/checkpoint. No hosted CI run or CI workflow change is in this milestone scope; no measured CI optimization is claimed.

## the agent's Discretion

- Internal code factoring and file layout within existing adapter, CMake, consumer, and supervisor patterns.
- Exact fixture program/oracle after public-call evidence is produced.
- Use the completed-write fallback only if a pending-page boundary cannot be tested deterministically through public calls.

## Deferred Ideas

None beyond the limits already in the approved Phase 15 scope.
