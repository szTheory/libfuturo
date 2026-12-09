# Phase 13: Runtime-Owned Saves and Snapshot Selections - Research

**Researched:** 2026-11-18
**Domain:** Runtime-scoped persistence ownership and selection across a native client and synchronized save/state service
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Legacy mGBA ownership
- Existing sessions must continue to resolve to their current mGBA runtime and records unless a user explicitly creates a new LibFuturo session.
- Preserve the existing mGBA save and state bytes, revision IDs, selections, history, and acknowledgments. Do not convert, alias, or migrate those records.

### Runtime-owned identity
- Battery-save line identity must distinguish runtime owners for identical content while retaining the existing mGBA line and its revisions and acknowledgments.
- Machine-state history and manual head/slot selection must distinguish runtime owners while retaining existing mGBA revisions and selections.
- Keep runtime ownership separate from compatibility identity. Phase 13 proves generic owner partitioning with synthetic owners and does not create product LibFuturo records. Phase 14 binds those records to the exact core/build, consumed package, profile/effective configuration, content digest, and relevant save or snapshot format. Do not infer compatibility from a console label, byte extent, revision provenance alone, or the `slot`/`save_kind` values.

### Independent persistence lanes
- Battery-backed game saves and whole-machine snapshots remain separate records with independent capture, persistence, selection, and recovery behavior.
- Restoring a machine snapshot must not silently replace or discard a newer selected battery-save revision.

### Refusal before mutation
- Refuse wrong-runtime, wrong-content, and unsupported-profile save/state operations before changing selected durable records, bytes, or acknowledgments.
- Verification must include negative controls for those refusal paths and prove existing mGBA records remain unchanged.

### Fixed qualification boundary
- Keep this phase within `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`: DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, local macOS arm64.
- Keep the accepted trusted in-process LibFuturo model. Do not introduce a worker or sandbox, additional profiles/systems/platforms, migration, or broader compatibility claims.
- Use generated or licensed test content. Do not require private commercial ROM/BIOS material.

### the agent's Discretion
- Select schema/API shapes and migration mechanics that add runtime ownership without rewriting existing mGBA records.
- Choose the smallest suitable local and server-side ownership keys and compatibility checks, provided both local selection and synchronized selection remain runtime-scoped.
- Choose focused tests and bounded database/test-fixture setup needed to demonstrate preservation, independent selection, refusal-before-mutation, and save-versus-snapshot separation.
- Phase 13 Playstead source writes, isolated local/server fixture tests, and migration-recovery runs are authorized. Keep live database, app stand-up, deployment, release, hardware, and Phase 14 product operations out of scope. [VERIFIED: 13-WAVE0.md and ROADMAP.md:17]

### Deferred Ideas (OUT OF SCOPE)
- Explicit LibFuturo selection for new sessions and the exact relocated installed consumer journey are Phase 14 work.
- mGBA conversion, aliasing, or migration; worker/sandbox isolation; other profiles, systems, platforms, hardware; power-loss guarantees; and broad compatibility claims are out of scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| RUNTIME-02 | Existing sessions continue to resolve to their existing mGBA runtime and records unless the user explicitly creates a new LibFuturo session. | Preserve the legacy resolver path and test the existing-session route without changing its selected IDs, bytes, or acknowledgments. Generic owner partitioning is tested with synthetic fixtures; product LibFuturo sessions are Phase 14. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:6 and ROADMAP.md:28-59] |
| RECORD-01 | Battery-save line identity distinguishes the runtime owner for the same content while retaining the existing mGBA line and all of its revisions and acknowledgments. | Add a runtime owner dimension to local and synchronized line resolution while preserving the existing mGBA keys, revision IDs, and acknowledgments. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11] |
| RECORD-02 | Machine-state history and manual head/slot selection distinguish the runtime owner while retaining existing mGBA state revisions and selections. | Scope local manual selection and synchronized head resolution by the same owner used for state revision validation. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:12] |
| RECORD-03 | Battery-backed game saves and whole-machine snapshots remain separate records with independent capture, persistence, selection, and recovery behavior. | Verify the two durable records and selection paths remain independent, including that restoring machine state does not replace a newer save revision or acknowledgment. Use existing host-store behavior and synthetic owner fixtures; no LibFuturo package is needed in Phase 13. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:13; include/libfuturo/libfuturo.h:309-312] |
| RECORD-04 | A wrong-runtime, wrong-content, or unsupported-profile save/state operation is refused before the selected durable record or its acknowledgment changes. | Validate generic owner, content, and supported profile before entering a mutation path; test each refusal with before/after state comparisons. Exact package/core/build/configuration/format binding is Phase 14 work. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:14 and ROADMAP.md:59] |
</phase_requirements>

## Project Constraints (from AGENTS.md)

- Keep all planning commands scoped to `--ws playstead-integration`; sibling-repository work has its own authority boundary. [VERIFIED: AGENTS.md:13-18; .planning/workstreams/playstead-integration/STATE.md:98-100]
- Phase 13 Playstead writes and isolated local/server fixture tests are authorized; live database access, app stand-up, deployment, release, hardware, and Phase 14 operational runs remain outside scope. [VERIFIED: .planning/workstreams/playstead-integration/STATE.md]
- Preserve the trusted in-process core model. Do not introduce worker/sandbox isolation or treat ordinary error handling as containment. [VERIFIED: AGENTS.md:29-31]
- Preserve the distinction between battery saves, machine snapshots, and host-managed durable revisions; make ownership, compatibility, refusal, limits, and side effects explicit. [VERIFIED: AGENTS.md:30; docs/bootstrap/architecture.md:49-62]
- Use only generated or licensed test content; keep commercial ROM/BIOS bytes, credentials, PII, and confidential records out of tracked fixtures and logs. [VERIFIED: AGENTS.md:41; .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md:36-39]
- Automate the meaningful positive, negative, and boundary checks at the consumer boundary, and report unrun or unsupported evidence honestly. [VERIFIED: AGENTS.md:37-39; .planning/WORKFLOW.md:51-60,71-79]
- Prefer a small dependency surface. Wave 0 found no identified need for a new package and refreshed the target dependency/test stack. [VERIFIED: AGENTS.md:32; 13-WAVE0.md]

## Summary

Phase 13 is a generic persistence-owner and selection change. The authorized review found that the local battery line key is `(content_key, save_kind, slot)` and the server key is `(user_id, content_key, save_kind, slot)`; runtime identity is currently revision metadata rather than a line key. It also found that local manual state selection is one `manual` slot per `asset_set_id`, while the server head is keyed by `save_line_id`. These are observations from the reviewed, heavily uncommitted Playstead snapshot, not claims about a released revision. [CITED: .planning/workstreams/playstead-integration/research/v1.5-playstead-source-review/SOURCE-REVIEW.md:7-13,26-39,50-55]

**Primary recommendation:** Add an explicit runtime-owner dimension to battery-line identity and local snapshot selection; keep server snapshot heads tied to an owner-scoped line (or an equivalent explicit owner key). Preserve old mGBA records, payloads, and revision metadata. Prove generic owner separation with synthetic test owners in Phase 13. Bind actual LibFuturo product records to the exact consumed package and full compatibility identity in Phase 14, before any product selection or acknowledgment can change. [VERIFIED: .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md; CITED: .planning/workstreams/playstead-integration/research/v1.5-playstead-source-review/SOURCE-REVIEW.md:41-48]

Keep the phase boundary narrow: Phase 13 owns generic durable record ownership, selection, and mGBA preservation. Actual LibFuturo compatibility binding, new-session selection, and the exact relocated installed consumer journey belong to Phase 14. Phase 13 source changes and isolated fixture checks are authorized; the other operational limits remain in force. [VERIFIED: .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md; .planning/workstreams/playstead-integration/REQUIREMENTS.md]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Existing session to runtime/record resolution | Native client / local host | Local persistence | Phase 13 preserves the runtime an existing session already owns; it does not introduce the Phase 14 new-session selector. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:8-12; CITED: SOURCE-REVIEW.md:17-24] |
| Battery-save line ownership and local selection | Local persistence | Native client / local host | The store must resolve a line by content and runtime owner; the host stages and commits the bytes and acknowledgment. [CITED: SOURCE-REVIEW.md:28-32; VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51] |
| Snapshot history and manual selection | Local persistence | Native client / local host | Immutable snapshot revisions can carry compatibility identity, but the selected head/slot must also be owner-scoped. [CITED: SOURCE-REVIEW.md:34-39,45-48] |
| Synchronized line/head ownership | API / backend | Database / storage | The server must authorize the request for the user and the same runtime owner as the referenced line/revision before updating its selected head. [CITED: SOURCE-REVIEW.md:28-39; VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11-14] |
| Snapshot restore vs durable battery save | Core/runtime plus local host | Local persistence | The core restores machine state; the host owns file staging, commit/readback, selection, and acknowledgment. [VERIFIED: include/libfuturo/libfuturo.h:309-312; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73] |
| Compatibility refusal | Native client / local host and API / backend | Database / storage | Phase 13 validates generic owner/content/supported-profile and mutation ordering; Phase 14 validates the real consumed package, core/build, configuration, and format before product record selection. [VERIFIED: updated 13-CONTEXT.md and REQUIREMENTS.md; docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-46] |

## Standard Stack

### Core

| Library / layer | Version | Purpose | Why Standard |
|-----------------|---------|---------|--------------|
| Existing Playstead local persistence stores and migrations | SQLite; Swift XCTest | Local battery lines, state revisions, manual selection, and isolated migration/recovery | Extend the existing owner and selection paths identified in the read-only review; preserve current store responsibilities. [CITED: SOURCE-REVIEW.md:26-39,56-66; VERIFIED: 13-WAVE0.md] |
| Existing Playstead server API and persistence migrations | Phoenix/Ecto SQL 3.14 over PostgreSQL; ExUnit | Synchronized save lines, revisions, state heads, and isolated migration/recovery | Keep the current authenticated sync and state-head path; modify its owner predicates without introducing another service. [CITED: SOURCE-REVIEW.md:28-39,67-69; VERIFIED: 13-WAVE0.md] |
| LibFuturo public core/host contract | Current selected route is documented; package is not part of Phase 13 installation | Snapshot compatibility and save-media boundary | The host owns save I/O and acknowledgments; snapshot restore does not write host-managed saves. [VERIFIED: include/libfuturo/libfuturo.h:214-236,309-346; docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-51] |

### Supporting

| Library / layer | Version | Purpose | When to Use |
|-----------------|---------|---------|-------------|
| Existing Ecto SQL migration guidance | Current docs page is v3.14.0; target version unknown | Migration pattern reference only | Use only if the authorized Playstead server checkout confirms this is its migration framework; the docs cover indexes/constraints and migration locking/rewrite risks. [CITED: https://ecto-sql.hexdocs.pm/Ecto.Migration.html; https://ecto-sql.hexdocs.pm/3.14.0/safe_migrations.html] |
| SQLite schema and transaction documentation | Current docs; target engine/version unknown | Migration and transaction behavior reference only | Use only if the authorized local store confirms SQLite; validate adapter/version before choosing an index or transaction strategy. [CITED: https://www.sqlite.org/lang_altertable.html; https://www.sqlite.org/lang_transaction.html] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Keep one shared line/head for all runtimes | Add an explicit runtime-owner key | A shared key cannot independently select two owners for the same content, as the reviewed model currently does not express separate runtime namespaces. [CITED: SOURCE-REVIEW.md:30-39] |
| Encode runtime into `slot` or `save_kind` | Keep the existing domain fields and add owner identity | The decisions explicitly prohibit using those fields as a hidden runtime namespace; overloading them would change their meaning and retain ambiguity. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-26; STATE.md:63-65] |
| Rewrite all old mGBA rows into a new normalized identity | Preserve legacy mGBA keys and add owner-aware paths for new records | Row conversion/backfill conflicts with the locked no-migration requirement and creates unnecessary risk to revision IDs and acknowledgments. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-21,36-39] |
| Use revision metadata as the only owner boundary | Partition both line/head lookup and selection by owner, then verify compatibility metadata | Metadata can reject a bad restore but cannot prevent a shared selection key from resolving another runtime's revision. [CITED: SOURCE-REVIEW.md:30-39,45-48] |

**Installation:** None recommended. No external packages are needed for the research or proposed design. [ASSUMED]

**Version verification:** No package versions are prescribed for installation. The authorized source review records paths and a dirty source snapshot, not exact local/server database adapter versions; revalidate these before choosing migration syntax. [CITED: SOURCE-REVIEW.md:7-13,50-55]

## Architecture Patterns

### System Architecture Diagram

```text
Existing mGBA session ----------------------> legacy mGBA save/state path
         |                                     existing keys and records
         |                                     unchanged
         |
Existing/new session owner -----------------> owner-scoped battery line
         |                                     (bytes, revisions, ack)
         |
         +-----------------------------------> owner-scoped snapshot history
                                               local manual slot / server head

Save or restore request
         |
         v
Phase 13: validate generic runtime owner + content + supported profile
Phase 14: validate exact product compatibility identity + content + format
         | mismatch
         +-----------------------------------> refuse; no selected record/ack mutation
         |
         | match
         v
Stage immutable record -> commit -> reopen/read back -> select/ack that owner

Machine snapshot restore -------------------> core machine + guest media state
                                               host battery line and ack unchanged
```

The source review describes the current storage split: local save/state stores and a server save API with independent local and synchronized selection projections. Treat that mapping as a starting point only; source refresh is required before implementation. [CITED: SOURCE-REVIEW.md:26-39,56-69,50-55]

### Recommended Project Structure

Plan by responsibility, then resolve exact files against the authorized implementation checkout:

| Responsibility | Expected owner |
|----------------|----------------|
| Preserve an already-selected session's runtime owner | Native session/adapter boundary |
| Resolve and commit battery lines and save acknowledgments | Local save store; server save API/repository |
| Persist immutable snapshot revisions and owner-scoped local manual selection | Local state store |
| Synchronize snapshot head selection under the same owner as its battery line | Server state-head persistence/API |
| Create schema support while preserving legacy row values | Local and server migration layers |
| Prove preservation, isolation, and refusal | Focused local store/API tests using generated or licensed content |

The review lists `SaveStore.swift`, `StateStore.swift`, `Migrations.swift`, server migrations, and a save controller as relevant pointers in the dirty snapshot. Wave 0 reconfirmed those paths and recorded the extensively dirty checkout. Make narrow additive edits and preserve unrelated work. [CITED: SOURCE-REVIEW.md:7-13,56-69; VERIFIED: 13-WAVE0.md]

### Pattern 1: Separate owner namespace from compatibility identity

**What:** Use a stable owner key to partition lines and selections. Keep product compatibility identity separate; Phase 14 will bind the real consumed core/build, LibFuturo package, profile/effective configuration, content digest, and save/state format. Phase 13 uses synthetic owner fixtures and does not create product LibFuturo records. [VERIFIED: updated 13-CONTEXT.md, REQUIREMENTS.md, and 13-WAVE0.md]

**When to use:** For every local lookup, server upload/head update, and restore path that can select or mutate a durable record. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34]

**Example:**

```text
owner = record.runtime_owner
content = loaded_content.digest
profile = supported_profile_for_operation
candidate = resolve_record(owner, content_digest, record_kind, slot)

if candidate.owner != owner or candidate.content != content or profile is unsupported:
    refuse_without_mutation()
else:
    persist_revision_and_select_within_owner(candidate, owner)
```

This is a planning sketch, not an existing Playstead API. Keep the stored owner key separate from `slot` and `save_kind`. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-26; CITED: SOURCE-REVIEW.md:41-48]

### Pattern 2: Preserve the legacy key path and add owner-aware uniqueness

**What:** Leave existing mGBA records and identifiers untouched. Extend uniqueness and lookup so legacy mGBA rows continue to use their present key while new generic-owner lines use the explicit owner plus the existing content/kind/slot dimensions. Phase 13's synthetic owner proves this partition without asserting product LibFuturo use. Scope local manual selections by owner; keep synchronized state heads tied to an owner-scoped save line or an equivalently explicit owner key. [VERIFIED: .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md:19-26,41-45; CITED: SOURCE-REVIEW.md:28-48]

**When to use:** During the local/server schema change. Use the confirmed SQLite local store and PostgreSQL/Ecto server conventions recorded in 13-WAVE0.md; keep migrations separate and use each target's own transaction and fixture patterns. Ecto and SQLite documentation describe different migration/locking constraints, so don't transplant one adapter's recipe into another. [CITED: https://ecto-sql.hexdocs.pm/3.14.0/safe_migrations.html; https://www.sqlite.org/lang_altertable.html; https://www.sqlite.org/lang_transaction.html; VERIFIED: 13-WAVE0.md]

### Pattern 3: Refuse before entering the mutation transaction

**What:** In Phase 13, validate owner, content digest, supported profile, and operation before staging a replacement, changing a selected head, or advancing an acknowledgment. For a successful durable replacement, stage, commit, reopen/read back the exact record, then advance its owner-scoped selection/acknowledgment. Exact product package/core/build/configuration/format checks belong to Phase 14. [VERIFIED: updated 13-CONTEXT.md and REQUIREMENTS.md; docs/support/gabbaboy-dmg-mbc1-snapshot.md:63-73]

**When to use:** Save import/commit, snapshot restore, local manual-slot selection, and synchronized head updates. Ensure all validation and owner predicates are carried through the database transaction boundary. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11-14]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Machine snapshot format or payload compatibility parser | A Playstead-specific decoder for LibFuturo's opaque native payload | LibFuturo's snapshot APIs and documented compatibility identity | The API calls snapshot spans opaque and requires exact identity; a separate parser can drift from the core's format rules. [VERIFIED: include/libfuturo/libfuturo.h:214-236,309-314; docs/support/gabbaboy-dmg-mbc1-snapshot.md:33-46] |
| Save revision / acknowledgment semantics | Treat guest media generation or snapshot revision as a durable host acknowledgment | Existing host-managed save revision and commit/readback path | The API says `guest_generation` is guest media change information, not a host revision or durability acknowledgment. [VERIFIED: include/libfuturo/libfuturo.h:330-338] |
| Compatibility by console/extent | Accept by a Game Boy label, byte count, revision provenance, or `slot`/`save_kind` | Exact owner and compatibility identity checks | These shortcuts are explicitly excluded by the accepted decision. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-26] |
| Runtime namespace encoded in an existing domain field | Build hidden prefixes into the slot or change save-kind meaning | A dedicated runtime owner dimension | The existing key already uses these fields as save semantics; the user decisions reserve them and prohibit overloading. [CITED: SOURCE-REVIEW.md:30-32; VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-26] |

**Key insight:** Revision metadata can preserve exact compatibility facts, but only owner-scoped lookup and selection prevent the wrong runtime's line or head from being selected. A snapshot restore may rewind guest media while the host still owns a newer save revision and acknowledgment. [CITED: SOURCE-REVIEW.md:34-48; VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73]

## Runtime State Inventory

> This is a persistence-schema migration, not a rename. Only stored-data structure was described by the permitted source review; no live Playstead service or database was inspected.

| Category | Items Found | Action Required |
|----------|-------------|-----------------|
| Stored data | Reviewed model includes local `save_line`, `state_revision`, `state_slot`, and server save-line/revision/state-head records. Exact live rows and bytes were not inspected. [CITED: SOURCE-REVIEW.md:28-39] | Add owner-aware schema/selection semantics without rewriting existing mGBA rows, revision IDs, selection, bytes, or acknowledgments. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-34] |
| Live service config | Not inspected; the read-only review did not operate services or databases. [CITED: SOURCE-REVIEW.md:50-54] | No live configuration edits in this phase plan; inventory only if the authorized implementation demonstrates a service-side setting is required. |
| OS-registered state | Not inspected; no runtime installation or launch registration is in Phase 13 scope. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:8-12] | No registration change is planned; do not infer that none exists. |
| Secrets/env vars | Not inspected; no secret or environment-variable change is specified. [CITED: SOURCE-REVIEW.md:50-54; VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:8-12] | No key rotation or secret edit is planned; confirm only if implementation evidence shows a new setting is required. |
| Build artifacts / installed packages | No Playstead artifacts were built or inspected. [CITED: SOURCE-REVIEW.md:50-54] | Phase 13 is not the installed consumer journey; package identity capture must be proven with the installed route in Phase 14. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:8-12,75-79] |

## Common Pitfalls

### Pitfall 1: Compatibility metadata is present but the selection key is still shared

**What goes wrong:** A runtime may reject a mismatched revision after lookup, but both runtimes still share a mutable battery line or manual/head selection. [CITED: SOURCE-REVIEW.md:30-39]

**Why it happens:** Identity fields were added only to immutable revision metadata, not to the mutable selection projection. [CITED: SOURCE-REVIEW.md:36-48]

**How to avoid:** Include runtime owner in battery line uniqueness and local selection; make synchronized head resolution depend on an owner-scoped line or explicit owner key. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-26,41-44]

**Warning signs:** Selecting a LibFuturo save changes the mGBA line/head, or a “latest” query returns a revision whose owner differs from the active session. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11-14]

### Pitfall 2: Snapshot rewind is treated as a save commit

**What goes wrong:** Restoring an earlier machine snapshot silently replaces a newer selected battery save or its acknowledgment. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:28-34]

**Why it happens:** Guest cartridge media inside the restored machine is conflated with the host's durable save record. [VERIFIED: include/libfuturo/libfuturo.h:309-338; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73]

**How to avoid:** Keep state and battery records separate; snapshot restore may change guest media but only an explicit successful host commit, reopen, and readback changes the selected durable save/ack. [VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:63-73]

**Warning signs:** Restore handler invokes save-line replacement or acknowledges restored media without a separate user/host commit decision. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:28-34]

### Pitfall 3: Migration mechanics rewrite or reclassify legacy rows

**What goes wrong:** A bulk backfill changes old mGBA keys, IDs, selections, or acknowledgments despite the no-migration decision. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-21,36-39]

**Why it happens:** A schema-level owner addition is implemented as a row-conversion project, or an index rewrite is coupled to data updates. [ASSUMED]

**How to avoid:** Preserve legacy record values and key semantics; introduce separate owner-aware constraints for new records. Verify adapter-specific DDL and existing unique constraints before choosing nullable columns, partial indexes, or table rebuilds. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:41-45; CITED: https://ecto-sql.hexdocs.pm/3.14.0/safe_migrations.html; https://www.sqlite.org/lang_altertable.html]

**Warning signs:** Migration includes an UPDATE over every save/state row, rewrites revision IDs, or rewrites acknowledgments. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-21]

### Pitfall 4: One API boundary checks owner but another sync path omits it

**What goes wrong:** Local selection is runtime-scoped while server upload/head selection still resolves only by content or save line. [CITED: SOURCE-REVIEW.md:28-39]

**Why it happens:** Local and server schemas use different identity keys and are changed in separate tasks without cross-boundary contract tests. [CITED: SOURCE-REVIEW.md:30-48]

**How to avoid:** Use one owner/compatibility contract at local restore, upload, revision selection, and head update; test the synchronized route as well as local persistence. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34,41-44]

**Warning signs:** A request supplies a revision ID but not an owner, or a server head changes to a revision from a different runtime. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11-14]

## Code Examples

### Refusal-before-mutation sequence

```text
read the active record's owner and supported profile
resolve content digest and the operation-specific record kind
load the candidate revision under that owner scope
compare every required identity field
if any comparison fails, return refusal before opening the mutation path
otherwise stage and persist only that owner's revision/selection
read back the durable result before advancing its acknowledgment
```

The sequence follows the Phase 13 refusal rule for generic owners and the existing host persistence boundary; exact product compatibility refusal is verified with the Phase 14 consumer. [VERIFIED: updated 13-CONTEXT.md and REQUIREMENTS.md; include/libfuturo/libfuturo.h:309-312; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73]

### Owner-scoped selection invariants

```text
same content + different runtime owner => different battery line
same content + different runtime owner => different snapshot selection
snapshot restore => machine state may change; host save selection/ack unchanged
identity mismatch => no durable bytes, selection, or acknowledgment change
```

These are phase acceptance invariants, not claims that Playstead already implements them. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11-14; .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34]

## State of the Art

| Old approach | Recommended approach | When Changed | Impact |
|--------------|---------------------|--------------|--------|
| One content/kind/slot line and one per-game manual/head selection | Owner-scoped line and selection; exact product compatibility metadata in Phase 14 | Required by v1.5 Phase 13 decisions | The same content can keep independent mGBA and synthetic-owner saves and state selections without rewriting legacy payloads or claiming product LibFuturo adoption. [CITED: SOURCE-REVIEW.md:28-48; VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-34] |
| Treat snapshot guest media as the durable save record | Preserve host battery revision/ack until an explicit successful commit and readback | Already established in the LibFuturo snapshot contract | Snapshot restore cannot silently replace newer durable progress. [VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73] |

**Deprecated/outdated:** No project API or storage schema is being deprecated by this research. Do not remove the legacy mGBA key path during this phase. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-21]

## Assumptions Log

> These items need confirmation against the authorized implementation target before the planner treats them as locked schema details.

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The refreshed target supports an additive translation of the chosen owner contract to its storage schema. [VERIFIED by Wave 0] | Architecture Patterns / Implementation Preconditions | Reconfirm against the dirty target before each migration and preserve all existing rows. |
| A2 | Phase 14 can bind the LibFuturo artifact actually consumed by the host to its own digest. [ASSUMED] | Phase 14 planning precondition only; not required for Phase 13 | Phase 14 must prove package provenance before product LibFuturo records can be created. |
| A3 | The authorized target provides isolated local and server migration test mechanisms. [VERIFIED by Wave 0] | Implementation Preconditions / Validation Architecture | Keep all recovery checks on temporary local fixtures and a unique server test database. |
| A4 | No new third-party package is needed to add owner keys and selection checks to existing persistence layers. [VERIFIED by Wave 0] | Standard Stack | Continue with the existing persistence stacks unless implementation evidence changes. |

## Planning Resolutions and Implementation Preconditions

The research questions have planning resolutions. Wave 0 has already refreshed the authorized target and recorded the evidence in `13-WAVE0.md`; the remaining plan must implement generic owner separation and preservation using those confirmed conventions.

| Research item | Planning resolution | Blocking execution precondition |
|---------------|---------------------|---------------------------------|
| Owner key and legacy mGBA resolution | Resolve an existing mGBA session through its original key and records. Use a distinct synthetic owner in Phase 13 fixtures to prove local/server line and selection partitioning. Resolve the actual LibFuturo owner from the explicit Phase 14 session identity; keep it separate from build and package compatibility fields. Apply the same logical owner to synchronized operations. [CITED: SOURCE-REVIEW.md:28-48; VERIFIED: 13-CONTEXT.md] | Record the target schema constraints and additive local/server mechanics that preserve mGBA IDs and values. Stop before migration edits if either store cannot preserve both owners through its isolated recovery path. |
| Exact installed package identity (Phase 14) | Bind a distinct SHA-256 digest to the LibFuturo package artifact Playstead actually consumes, using the artifact itself or verified metadata bound to it. The archived qualification establishes the evidence pattern but cannot stand in for a Playstead consumer. [VERIFIED: ../../milestones/v1.3-phases/11-relocated-installed-snapshot-qualification/11-QUALIFICATION.md, “Relocated installed result”] | Phase 13 records that no Playstead package consumer exists and does not invent a digest. Phase 14 must identify the consumer binding, extract and validate the digest, and keep core/build, profile/configuration, and source revision as separate fields before creating product LibFuturo records. |
| Target storage and verification | Use the refreshed target's existing storage and test conventions with isolated generated or licensed fixtures. Upgrade a legacy mGBA fixture, create generic synthetic-owner records, then recover a compatible checkpoint containing both owners. Compare IDs, bytes/digests, histories, selections, and acknowledgments without retaining raw payloads in tracked files or logs. [CITED: SOURCE-REVIEW.md:50-69; VERIFIED: 13-VALIDATION.md and 13-WAVE0.md] | Use the confirmed SQLite/Swift XCTest and PostgreSQL/Phoenix ExUnit paths and unique isolated test stores recorded in 13-WAVE0.md. Product LibFuturo identity remains a Phase 14 check. |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| Playstead implementation checkout | Local/server owner-key changes | Authorized for Phase 13 edits and isolated fixture checks; source remains dirty | Branch `feat/dev-standup-and-uat7-closure`, HEAD `cf62b19e61517cd149f978ba0f2d63803ba3c4e4` plus dirty worktree | Preserve current work; use only narrow additive edits. [CITED: SOURCE-REVIEW.md:7-13; VERIFIED: 13-WAVE0.md] |
| Local and server databases | Schema migration and persistence tests | SQLite local store and PostgreSQL test config identified; no DB opened | Swift XCTest / SQLite; Phoenix / Ecto SQL 3.14.0 | Use per-test temporary SQLite roots and a unique `PLAYSTEAD_TEST_DATABASE`; do not use live DBs. [VERIFIED: 13-WAVE0.md] |
| Test runner / service runtimes | Local and sync acceptance checks | Commands and fixture patterns identified; no build/test/runtime launched | macOS verification runner / XCTest; Mix / ExUnit | Focused and full commands recorded in 13-WAVE0.md. [VERIFIED: 13-WAVE0.md] |
| Third-party package installation | None currently identified | Not needed for this research | — | Keep existing persistence stack. [ASSUMED] |

**Phase 13 availability:** No package identity is required to implement generic owner separation with synthetic fixtures. The absence of a Playstead LibFuturo consumer is explicitly deferred to Phase 14; it is not a Phase 13 implementation blocker. [VERIFIED: 13-WAVE0.md and updated REQUIREMENTS.md]

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Playstead local and server test frameworks; names/versions not recorded in the permitted source review. [CITED: SOURCE-REVIEW.md:50-55] |
| Config file | `playstead-server/config/test.exs`, `playstead-server/mix.exs`, and the Playstead Xcode test plan `playstead-mac/TestPlans/Unit.xctestplan`. [VERIFIED: 13-WAVE0.md] |
| Quick run command | Focused macOS verification runner and unique-database `mix test` commands in 13-WAVE0.md. [VERIFIED] |
| Full suite command | `xcodebuild test ... -testPlan Unit` and unique-database `mix precommit` in 13-WAVE0.md. [VERIFIED] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| RUNTIME-02 | Existing sessions still resolve to the mGBA runtime and same existing line/revisions/selection/ack. [VERIFIED: REQUIREMENTS.md:6; CONTEXT.md] | Local + server integration | Focused local save/state tests and server saves-controller tests in 13-WAVE0.md | Existing tests; extend with preservation assertions |
| RECORD-01 | Same content under mGBA and a synthetic second owner resolves to separate battery lines; changing one leaves the other bytes, revisions, and acknowledgments unchanged. [VERIFIED: REQUIREMENTS.md:11; CONTEXT.md] | Local + server persistence integration | Focused `SaveStoreTests` and `saves_controller_test.exs`; see 13-WAVE0.md | Existing tests; extend with generated fixtures |
| RECORD-02 | Local manual selection and synchronized state head/history resolve under the same owner, with mGBA selection preserved. [VERIFIED: REQUIREMENTS.md:12; CITED: SOURCE-REVIEW.md:34-39] | Persistence/API integration | Focused `StateStoreTests` and server saves-state suites; see 13-WAVE0.md | Existing tests; extend with generated fixtures |
| RECORD-03 | Snapshot capture/restore and battery-save capture/commit/select remain separate; restoring an earlier snapshot preserves the newer host save and ack. [VERIFIED: REQUIREMENTS.md:13; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-73] | Local integration | ManualStateRecoveryCaptureIntegrationTests and related local suite in 13-WAVE0.md | Existing integration suite; extend with before/after save assertions |
| RECORD-04 | Wrong owner, wrong content, and unsupported profile each refuse before any selected record bytes, head/slot, or ack changes. Exact package/core/build refusal is Phase 14 coverage. [VERIFIED: REQUIREMENTS.md:14; updated CONTEXT.md] | Local + server negative controls | Focused local and server persistence suites in 13-WAVE0.md | Existing suites; add before/after mutation assertions |

### Sampling Rate

- **Per task commit:** Use the focused local/store or API test recorded in 13-WAVE0.md. [VERIFIED]
- **Per wave merge:** Run both relevant local persistence and server sync suites; include migration-upgrade coverage from a pre-feature database. [ASSUMED]
- **Phase gate:** Run the complete relevant Playstead suites and all refusal/preservation controls under the Phase 13 authorization, using isolated fixtures and a unique server test database. Live database, app stand-up, deployment, release, hardware, and Phase 14 operations remain out of scope. [VERIFIED: 13-WAVE0.md and ROADMAP.md:17]

### Wave 0 Gaps

- [x] Refresh target source identity, confirm local/server persistence and test stacks, and record focused/full commands in 13-WAVE0.md.
- [ ] Build isolated pre-feature fixtures with an existing mGBA save line, state history, manual selection, and acknowledgments; compare those records before and after additive migration/recovery and refusal cases.
- [ ] Use generated or licensed content and a synthetic owner key for same-content cross-runtime tests; do not use private commercial ROM/BIOS material or label the synthetic owner as LibFuturo.

## Security Domain

> Security enforcement is enabled and the workstream config selects ASVS level 1. ASVS is used here to map applicable storage/API controls, not to claim a complete ASVS audit. [VERIFIED: .planning/config.json:50-52; CITED: https://asvs.owasp.org/; https://devguide.owasp.org/en/03-requirements/05-asvs/]

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | Yes, retain existing authenticated user identity on server records; no new auth system is selected. [CITED: https://devguide.owasp.org/en/03-requirements/05-asvs/; SOURCE-REVIEW.md:30-32] | Never resolve a synchronized line using content/owner alone when the authenticated user scope is available. |
| V3 Session Management | Limited; preserve existing session-to-runtime binding; session creation UI is Phase 14. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:8-12; CITED: https://devguide.owasp.org/en/03-requirements/05-asvs/] | Do not silently change runtime ownership for an existing session. |
| V4 Access Control | Yes | Authorize owner-scoped line, revision, and head selection under the authenticated user and active runtime. |
| V5 Validation, Sanitization and Encoding | Yes | Allowlist the supported profile/configuration and validate digest format, format identity, record extent, and owner relationship before mutation. |
| V6 Stored Cryptography | Limited | Use the documented digest for identity/corruption checks only; SHA-256 does not authenticate the package or producer. [VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-46] |
| V7 Error Handling and Logging | Yes | Return a clear refusal without leaking raw save/snapshot bytes or falsely acknowledging a rejected operation. |
| V8 Data Protection | Yes | Keep raw saves, commercial content, credentials, and user records out of fixtures/logs; use generated or licensed content. [VERIFIED: AGENTS.md:41; CONTEXT.md:36-39] |
| V11 Business Logic | Yes | Enforce separate save/snapshot lanes and refusal-before-mutation at every local and synchronized mutation boundary. [VERIFIED: REQUIREMENTS.md:11-14] |
| V13 API and Web Service | Yes for synchronized server operations | Apply the same owner and compatibility predicates to uploads, revisions, and head updates. [CITED: SOURCE-REVIEW.md:28-39; https://devguide.owasp.org/en/03-requirements/05-asvs/] |

### Known Threat Patterns for the reviewed client/server storage boundary

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Cross-runtime record selection or IDOR through an unscoped line/revision ID | Elevation of privilege | Require authenticated user + runtime owner + content/compatibility identity in reads and writes; prove rejection without mutation. [CITED: SOURCE-REVIEW.md:28-48] |
| Malformed or unsupported compatibility metadata reaches a write path | Tampering | Positive validation, schema bounds, and pre-mutation mismatch refusal. [CITED: https://devguide.owasp.org/en/03-requirements/05-asvs/; VERIFIED: REQUIREMENTS.md:14] |
| Snapshot payload is mistaken for authenticated or durable save data | Tampering / repudiation | Keep snapshot bytes opaque; SHA-256 detects byte changes but is not authentication; acknowledge only a host-committed, reopened, verified save. [VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-51,63-73] |

## Sources

### Primary: project decisions and API contracts

- `.planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md` — locked scope, decisions, discretion, and deferrals. [VERIFIED]
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — exact five requirements assigned to Phase 13; exact package identity is assigned to Phase 14. [VERIFIED]
- `.planning/workstreams/playstead-integration/research/v1.5-playstead-source-review/SOURCE-REVIEW.md` — authorized read-only Playstead data-model evidence; applies to the documented dirty working tree only. [CITED]
- `include/libfuturo/libfuturo.h` — snapshot restore/refusal and save-media/acknowledgment boundary. [VERIFIED]
- `docs/support/gabbaboy-dmg-mbc1-snapshot.md` — exact selected route, compatibility identity, independent save acknowledgment, and qualification limits. [VERIFIED]
- `.planning/workstreams/playstead-integration/milestones/v1.3-phases/11-relocated-installed-snapshot-qualification/11-QUALIFICATION.md` — artifact digest evidence for the archived LibFuturo installed route. [VERIFIED]
- `AGENTS.md`, `.planning/WORKFLOW.md`, `.planning/skills/libfuturo-workflow/SKILL.md` — project and workflow constraints. [VERIFIED]

### Secondary: official technical documentation

- [Ecto.Migration](https://ecto-sql.hexdocs.pm/Ecto.Migration.html) and [Safe Ecto Migrations](https://ecto-sql.hexdocs.pm/3.14.0/safe_migrations.html) — migration operations and schema-change risk; applicable only if the authorized server target confirms this stack/version. [CITED]
- [SQLite ALTER TABLE](https://www.sqlite.org/lang_altertable.html) and [SQLite Transactions](https://www.sqlite.org/lang_transaction.html) — add-column constraints and write-transaction behavior; applicable only if the local target confirms SQLite. [CITED]
- [OWASP ASVS](https://asvs.owasp.org/) and [OWASP Developer Guide: ASVS](https://devguide.owasp.org/en/03-requirements/05-asvs/) — current ASVS project and category map. [CITED]

## Metadata

**Confidence breakdown:**
- Standard stack: MEDIUM — current persistence layers are documented by the authorized dirty-tree review, but exact DB/framework versions are not recorded. [CITED: SOURCE-REVIEW.md:7-13,26-39,50-55]
- Architecture: MEDIUM — the core/host save-vs-snapshot contract is directly documented; Playstead ownership gaps are from the reviewed dirty snapshot. [VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-73; CITED: SOURCE-REVIEW.md:26-48]
- Pitfalls: HIGH — legacy preservation, owner partitioning, refusal-before-mutation, and save/snapshot independence are explicit accepted decisions; supporting API behavior is documented in the public contract. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-39; include/libfuturo/libfuturo.h:309-338]

**Research date:** 2026-11-18
**Valid until:** Refresh the Playstead source/data model immediately before implementation; the reviewed checkout was heavily uncommitted. Recheck external migration docs when the actual DB/framework versions are identified. [CITED: SOURCE-REVIEW.md:7-13,50-55]
