# Phase 6: Durable Muhtari Progress and Verification - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in `06-CONTEXT.md` — this log preserves the alternatives considered.

**Date:** 2026-11-02
**Phase:** 6-Durable Muhtari Progress and Verification
**Areas discussed:** battery diagnostic configuration, media identity, host commit boundary, canonical verification route

---

## Battery diagnostic configuration

| Option | Description | Selected |
|--------|-------------|----------|
| Add one narrowly scoped battery-diagnostic configuration under the existing `muhtari-ntsc-v1` profile and expose its effective input/capability metadata | Preserves the exact approved HSC-plus-SaveKey fixture and one-profile boundary; keeps Phase 5's default two-joystick configuration unchanged | ✓ |
| Replace the fixture with a project-owned HSC-only diagnostic | Keeps two joystick ports but changes the accepted fixture and drops SaveKey progress coverage | |
| Add a separate public profile ID | Can describe the alternate port map directly but expands the approved profile scope | |

**User's choice:** Per the maintainer's instruction to research all relevant areas and automatically follow the coherent recommendations, use one named battery configuration under the existing profile ID with configuration-specific public metadata.
**Notes:** The pinned fixture declares HSC and SaveKey. Phase 5's explicit two-joystick/HSC-off default suppresses those battery devices, so the save proof requires a narrowly scoped alternate configuration; the second port's SaveKey must not be advertised as a joystick in that configuration.

---

## Media identity

| Option | Description | Selected |
|--------|-------------|----------|
| One stable aggregate media-kind identity plus exact loaded extent; bind content/configuration in the host envelope | Matches Muhtari's contiguous layout-v1 span and shared generation while keeping media kind separate from content identity | ✓ |
| Topology-specific media identities | Adds variants but does not encode every placement or firmware distinction by itself | |
| Separate HSC and EEPROM media slots | Requires a broader public enumeration/import contract despite one native span and generation | |

**User's choice:** Follow the recommended stable aggregate identity and exact-extent validation, with content and effective configuration held separately by the host.
**Notes:** The selected diagnostic's combined extent is 34,816 bytes. Relevant topology/firmware data remains separate compatibility metadata, not part of a conflated media identity.

---

## Host commit boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Same-directory temporary file, partial-write fault before rename, and acknowledgment only after rename | Carries forward Phase 3's tested ordinary local commit boundary and preserves the last committed file on the controlled failure | ✓ |
| In-place overwrite | A partial write can destroy the previous save | |
| Journal/two-generation store and crash/power-loss qualification | Adds guarantees and scope explicitly deferred by the roadmap | |

**User's choice:** Carry forward the accepted Phase 3 host commit and failure policy.
**Notes:** Verify a fresh process can restore the previous bytes/progress after the failed update; do not claim OS-crash or power-loss durability.

---

## Canonical verification route

| Option | Description | Selected |
|--------|-------------|----------|
| Reuse the existing relocated installed-consumer pass with a distinct required Muhtari save/restart result | Avoids duplicate package setup while keeping session and persistence evidence independently visible | ✓ |
| Fold save/restart into one composite Muhtari session result | Fewer rows but risks obscuring a missing save stage | |
| Run another full relocation/setup invocation | More isolated reports but duplicates package setup and identity checks | |

**User's choice:** Follow the separate-required-result recommendation within the existing relocated consumer and `./scripts/check.sh` route.
**Notes:** The raw deliberate oracle-mismatch run must fail, while the negative-control wrapper confirms the canonical route detects it. Missing, skipped/cancelled, failed, unsupported, and incomplete required evidence cannot count as a required pass.

---

## the agent's Discretion

Choose the smallest public configuration-metadata query, exact configuration identifier, save-envelope encoding, temporary-file naming, driver details, and result-row names that preserve the recorded semantics.

## Deferred Ideas

None added; all existing Phase 6 scope and platform/authority deferrals remain in force.
