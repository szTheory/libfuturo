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
- Bind LibFuturo records to the exact core/build, LibFuturo package, profile/effective configuration, content digest, and relevant save or snapshot format identity. Do not infer compatibility from a console label, byte extent, revision provenance alone, or the `slot`/`save_kind` values.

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
- Keep implementation and operational work in the Playstead checkout paused until the user explicitly authorizes that scope.

### Deferred Ideas (OUT OF SCOPE)
- Explicit LibFuturo selection for new sessions and the exact relocated installed consumer journey are Phase 14 work.
- mGBA conversion, aliasing, or migration; worker/sandbox isolation; other profiles, systems, platforms, hardware; power-loss guarantees; and broad compatibility claims are out of scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| RUNTIME-02 | Existing sessions continue to resolve to their existing mGBA runtime and records unless the user explicitly creates a new LibFuturo session. | Preserve the legacy resolver path and add owner scope only for new LibFuturo-owned persistence; test the existing-session route without changing its selected IDs or bytes. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:6] |
| RUNTIME-03 | Each LibFuturo record is bound to the exact core/build, LibFuturo package, profile/effective configuration, content digest, and relevant save or snapshot format identity. | Keep owner namespace separate from the full immutable compatibility identity; reject any mismatch before selection or acknowledgment changes. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:7] |
| RECORD-01 | Battery-save line identity distinguishes the runtime owner for the same content while retaining the existing mGBA line and all of its revisions and acknowledgments. | Add a runtime owner dimension to local and synchronized line resolution while preserving the existing mGBA keys, revision IDs, and acknowledgments. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11] |
| RECORD-02 | Machine-state history and manual head/slot selection distinguish the runtime owner while retaining existing mGBA state revisions and selections. | Scope local manual selection and synchronized head resolution by the same owner used for state revision validation. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:12] |
| RECORD-03 | Battery-backed game saves and whole-machine snapshots remain separate records with independent capture, persistence, selection, and recovery behavior. | Use separate persistence records and acknowledgments; LibFuturo restore changes machine state but not host save files or their acknowledgment. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:13; include/libfuturo/libfuturo.h:309-312] |
| RECORD-04 | A wrong-runtime, wrong-content, or unsupported-profile save/state operation is refused before the selected durable record or its acknowledgment changes. | Validate owner, content, profile/configuration, build/package, and format before entering a mutation path; test each refusal with before/after state comparisons. [VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:14] |
</phase_requirements>

## Project Constraints (from AGENTS.md)

- Keep all planning commands scoped to `--ws playstead-integration`; sibling-repository work has its own authority boundary. [VERIFIED: AGENTS.md:13-18; .planning/workstreams/playstead-integration/STATE.md:98-100]
- Do not write to, build, test, launch, or operate Playstead until separate authorization is given; the current source review is read-only and applies to a dirty checkout snapshot. [VERIFIED: AGENTS.md:14,40; .planning/workstreams/playstead-integration/STATE.md:98-99]
- Preserve the trusted in-process core model. Do not introduce worker/sandbox isolation or treat ordinary error handling as containment. [VERIFIED: AGENTS.md:29-31]
- Preserve the distinction between battery saves, machine snapshots, and host-managed durable revisions; make ownership, compatibility, refusal, limits, and side effects explicit. [VERIFIED: AGENTS.md:30; docs/bootstrap/architecture.md:49-62]
- Use only generated or licensed test content; keep commercial ROM/BIOS bytes, credentials, PII, and confidential records out of tracked fixtures and logs. [VERIFIED: AGENTS.md:41; .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md:36-39]
- Automate the meaningful positive, negative, and boundary checks at the consumer boundary, and report unrun or unsupported evidence honestly. [VERIFIED: AGENTS.md:37-39; .planning/WORKFLOW.md:51-60,71-79]
- Prefer a small dependency surface. This phase has no identified need for a new package; exact target dependencies must be refreshed only after Playstead work is authorized. [VERIFIED: AGENTS.md:32; ASSUMED]

## Summary

Phase 13 is a persistence identity and selection change. The authorized review found that the local battery line key is `(content_key, save_kind, slot)` and the server key is `(user_id, content_key, save_kind, slot)`; runtime identity is currently revision metadata rather than a line key. It also found that local manual state selection is one `manual` slot per `asset_set_id`, while the server head is keyed by `save_line_id`. These are observations from the reviewed, heavily uncommitted Playstead snapshot, not claims about a released revision. [CITED: .planning/workstreams/playstead-integration/research/v1.5-playstead-source-review/SOURCE-REVIEW.md:7-13,26-39,50-55]

**Primary recommendation:** Add an explicit runtime-owner dimension to new battery-line identity and to local snapshot selection; keep server snapshot heads tied to an owner-scoped line (or an equivalent explicit owner key). Preserve old mGBA records on their present keys, do not rewrite their payloads or revision metadata, and validate exact compatibility before any durable selection or acknowledgment can change. [VERIFIED: .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md:19-34; CITED: .planning/workstreams/playstead-integration/research/v1.5-playstead-source-review/SOURCE-REVIEW.md:41-48]

Keep the phase boundary narrow: Phase 13 owns durable record ownership and selection. New-session selection and the exact relocated installed consumer journey belong to Phase 14. Implementation and operational work in Playstead remain gated on explicit authorization. [VERIFIED: .planning/workstreams/playstead-integration/phases/13-runtime-owned-saves-and-snapshot-selections/13-CONTEXT.md:8-12,75-79; .planning/workstreams/playstead-integration/REQUIREMENTS.md:18-27]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Existing session to runtime/record resolution | Native client / local host | Local persistence | Phase 13 preserves the runtime an existing session already owns; it does not introduce the Phase 14 new-session selector. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:8-12; CITED: SOURCE-REVIEW.md:17-24] |
| Battery-save line ownership and local selection | Local persistence | Native client / local host | The store must resolve a line by content and runtime owner; the host stages and commits the bytes and acknowledgment. [CITED: SOURCE-REVIEW.md:28-32; VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51] |
| Snapshot history and manual selection | Local persistence | Native client / local host | Immutable snapshot revisions can carry compatibility identity, but the selected head/slot must also be owner-scoped. [CITED: SOURCE-REVIEW.md:34-39,45-48] |
| Synchronized line/head ownership | API / backend | Database / storage | The server must authorize the request for the user and the same runtime owner as the referenced line/revision before updating its selected head. [CITED: SOURCE-REVIEW.md:28-39; VERIFIED: .planning/workstreams/playstead-integration/REQUIREMENTS.md:11-14] |
| Snapshot restore vs durable battery save | Core/runtime plus local host | Local persistence | The core restores machine state; the host owns file staging, commit/readback, selection, and acknowledgment. [VERIFIED: include/libfuturo/libfuturo.h:309-312; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73] |
| Compatibility refusal | Native client / local host and API / backend | Database / storage | Validate the incoming runtime/content/profile/format against the selected revision before storage mutation; repeat the boundary check at synchronization. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34; docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-46] |

## Standard Stack

### Core

| Library / layer | Version | Purpose | Why Standard |
|-----------------|---------|---------|--------------|
| Existing Playstead local persistence stores and migrations | Not revalidated | Local battery lines, state revisions, and manual selection | Extend the existing owner and selection paths identified in the read-only review; preserve current store responsibilities. [CITED: SOURCE-REVIEW.md:26-39,56-66] |
| Existing Playstead server API and persistence migrations | Not revalidated | Synchronized save lines, revisions, and state heads | Keep the current authenticated sync and state-head path; modify its identity predicates without introducing another service. [CITED: SOURCE-REVIEW.md:28-39,67-69] |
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
Validate runtime owner + exact compatibility identity + content + format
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
| Bind an already-selected session to its runtime owner and compatibility identity | Native session/adapter boundary |
| Resolve and commit battery lines and save acknowledgments | Local save store; server save API/repository |
| Persist immutable snapshot revisions and owner-scoped local manual selection | Local state store |
| Synchronize snapshot head selection under the same owner as its battery line | Server state-head persistence/API |
| Create schema support while preserving legacy row values | Local and server migration layers |
| Prove preservation, isolation, and refusal | Focused local store/API tests using generated or licensed content |

The review lists `SaveStore.swift`, `StateStore.swift`, `Migrations.swift`, server migrations, and a save controller as relevant pointers in the dirty snapshot. Do not assume those paths or code remain unchanged when Playstead implementation is separately authorized. [CITED: SOURCE-REVIEW.md:7-13,56-69]

### Pattern 1: Separate owner namespace from compatibility identity

**What:** Use a stable owner key to partition lines and selections, and keep a separate immutable compatibility descriptor for the exact core/build, LibFuturo package, profile/effective configuration, content digest, and save/state format. [ASSUMED: recommended schema/API shape derived from locked identity requirements]

**When to use:** For every local lookup, server upload/head update, and restore path that can select or mutate a durable record. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34]

**Example:**

```text
owner = session.runtime_owner
compatibility = exact_identity(session.runtime, session.profile,
                               session.configuration, loaded_content,
                               operation_format)
candidate = resolve_record(owner, content_digest, record_kind, slot)

if candidate.owner != owner or candidate.compatibility != compatibility:
    refuse_without_mutation()
else:
    persist_revision_and_select_within_owner(candidate, owner)
```

This is a planning sketch, not an existing Playstead API. Keep the stored owner key separate from `slot` and `save_kind`. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-26; CITED: SOURCE-REVIEW.md:41-48]

### Pattern 2: Preserve the legacy key path and add owner-aware uniqueness

**What:** Leave existing mGBA records and identifiers untouched. Extend uniqueness and lookup so legacy mGBA rows continue to use their present key while new LibFuturo lines use the explicit owner plus the existing content/kind/slot dimensions. Scope local manual selections by owner; keep synchronized state heads tied to an owner-scoped save line or an equivalently explicit owner key. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-26,41-45; CITED: SOURCE-REVIEW.md:28-48]

**When to use:** During the local/server schema change. Select DB-specific nullability, index, and transactional migration mechanics only after the authorized target reveals its actual database engines and versions. Ecto and SQLite documentation describe different migration/locking constraints, so don't transplant one adapter's recipe into another. [CITED: https://ecto-sql.hexdocs.pm/3.14.0/safe_migrations.html; https://www.sqlite.org/lang_altertable.html; https://www.sqlite.org/lang_transaction.html]

### Pattern 3: Refuse before entering the mutation transaction

**What:** Validate owner, content digest, profile/configuration, core/build, package, format identity, and supported operation before staging a replacement, changing a selected head, or advancing an acknowledgment. For a successful durable replacement, stage, commit, reopen/read back the exact record, then advance its owner-scoped selection/acknowledgment. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34; docs/support/gabbaboy-dmg-mbc1-snapshot.md:63-73]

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
read the active session's owner and exact runtime/profile identity
resolve content digest and the operation-specific save/state format
load the candidate revision under that owner scope
compare every required identity field
if any comparison fails, return refusal before opening the mutation path
otherwise stage and persist only that owner's revision/selection
read back the durable result before advancing its acknowledgment
```

The sequence follows the locked refusal rule and the existing LibFuturo host contract, where a rejected restore leaves active machine/media unchanged and restore itself does not alter host save files or acknowledgments. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:23-34; include/libfuturo/libfuturo.h:309-312; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73]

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
| One content/kind/slot line and one per-game manual/head selection | Owner-scoped line and selection plus exact compatibility metadata | Required by v1.5 Phase 13 decisions | The same content can keep independent mGBA and LibFuturo saves and state selections without rewriting legacy payloads. [CITED: SOURCE-REVIEW.md:28-48; VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-34] |
| Treat snapshot guest media as the durable save record | Preserve host battery revision/ack until an explicit successful commit and readback | Already established in the LibFuturo snapshot contract | Snapshot restore cannot silently replace newer durable progress. [VERIFIED: docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51,63-73] |

**Deprecated/outdated:** No project API or storage schema is being deprecated by this research. Do not remove the legacy mGBA key path during this phase. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-21]

## Assumptions Log

> These items need confirmation against the authorized implementation target before the planner treats them as locked schema details.

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The refreshed target supports an additive translation of the chosen owner contract to its storage schema. [ASSUMED] | Architecture Patterns / Implementation Preconditions | If it cannot preserve legacy rows and partition durable selection, stop before any schema change. |
| A2 | The authorized target can bind the LibFuturo artifact actually consumed by the host to its own digest. [ASSUMED] | Implementation Preconditions | Block identity-dependent implementation if artifact provenance is missing. |
| A3 | The authorized target provides an isolated local and server migration test mechanism. [ASSUMED] | Implementation Preconditions / Validation Architecture | Block migration edits if a bounded fixture and a recovery check cannot be established. |
| A4 | No new third-party package is needed to add owner keys and selection checks to existing persistence layers. [ASSUMED] | Standard Stack | If the actual implementation has a missing persistence capability, the plan must account for it after review. |

## Planning Resolutions and Implementation Preconditions

All three research questions have a planning resolution. Wave 0 checks whether the authorized target can realize these contracts and records the evidence in `13-WAVE0.md` before any Playstead edit.

| Research item | Planning resolution | Blocking execution precondition |
|---------------|---------------------|---------------------------------|
| Owner key and legacy mGBA resolution | Resolve an existing mGBA session through its original key and records. Give new LibFuturo records an explicit stable runtime owner, separate from build and package identity. Use owner and existing identity dimensions for battery-line uniqueness and persist independent local snapshot histories and manual selections by owner, asset set and slot as applicable. Apply the same logical owner to synchronized operations. [CITED: SOURCE-REVIEW.md:28-48; VERIFIED: 13-CONTEXT.md] | Record the target schema constraints and the additive local/server schema mechanics that support this contract without converting or rewriting mGBA rows. Stop before migration edits if either store cannot preserve both owners through its recovery path. |
| Exact installed package identity | Store a separately validated SHA-256 digest identifying the LibFuturo package artifact consumed by the host, sourced from the exact artifact itself or verified package metadata bound to the artifact that the host actually links. Archived LibFuturo installed qualification records distinct archive, package config and build identities, establishing the evidence pattern. [VERIFIED: ../../milestones/v1.3-phases/11-relocated-installed-snapshot-qualification/11-QUALIFICATION.md, “Relocated installed result”] | Record the artifact source, consumption binding and digest extraction and validation method from the authorized Playstead target. Require a supported identity source before identity-dependent edits. Core/build, profile/configuration, and source revision remain separate fields. Phase 14 runs the installed end-to-end journey. |
| Target storage and verification | Use the refreshed target's existing storage and test conventions with isolated generated or licensed fixtures. Upgrade a legacy-only fixture, create new-owner records, then test recovery from a compatible checkpoint that contains both record sets. Compare IDs, bytes, histories, selections and acknowledgments in the fixture without retaining raw payloads in tracked files or logs. [CITED: SOURCE-REVIEW.md:50-69; VERIFIED: 13-VALIDATION.md] | Record actual target paths, engine and adapter versions, migration and recovery mechanisms, and canonical focused and full commands for both stores. Stop before implementation if safe target identity or an applicable test mechanism is unavailable. LibFuturo's suite does not establish Playstead behavior. |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| Playstead implementation checkout | Local/server owner-key changes | Planning only; implementation and operational use remain gated | Read-only review base `cf62b19e61517cd149f978ba0f2d63803ba3c4e4` plus dirty working tree | No fallback for actual implementation; obtain separate authorization and refresh the intended target. [CITED: SOURCE-REVIEW.md:7-13,50-55; VERIFIED: STATE.md:98-100] |
| Local and server databases | Schema migration and persistence tests | Not probed; no database was opened | Unknown | No fallback; select adapter-specific migration after authorized target review. [CITED: SOURCE-REVIEW.md:50-54] |
| Test runner / service runtimes | Local and sync acceptance checks | Not probed; no app, build, test, or runtime was launched | Unknown | No substitute command can establish Playstead behavior. [CITED: SOURCE-REVIEW.md:50-54] |
| Third-party package installation | None currently identified | Not needed for this research | — | Keep existing persistence stack. [ASSUMED] |

**Missing dependencies with no fallback:** Playstead write/operational authority is the gating condition, not an environment failure; implementation tasks must not start before that separate authorization. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:12,41-45; STATE.md:98-100]

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Playstead local and server test frameworks; names/versions not recorded in the permitted source review. [CITED: SOURCE-REVIEW.md:50-55] |
| Config file | Unknown from permitted evidence; inventory after separate implementation authorization. [ASSUMED] |
| Quick run command | Not established; do not substitute LibFuturo's root `./scripts/check.sh`. [ASSUMED] |
| Full suite command | Not established; resolve from the authorized Playstead target before implementation. [ASSUMED] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| RUNTIME-02 | Existing sessions still resolve to the mGBA runtime and same existing line/revisions/selection/ack. [VERIFIED: REQUIREMENTS.md:6; CONTEXT.md:19-21] | Integration | Target-specific command unknown until authorization | Unknown |
| RUNTIME-03 | New records persist exact runtime/core/build, installed package, profile/configuration, content digest, and save/state format identity; mutate each identity field in negative controls. [VERIFIED: REQUIREMENTS.md:7; CONTEXT.md:23-26] | Unit + persistence integration | Target-specific command unknown until authorization | Unknown |
| RECORD-01 | Same content under mGBA and LibFuturo resolves to separate battery lines; changing one line leaves the other bytes, revisions, and ack unchanged. [VERIFIED: REQUIREMENTS.md:11] | Persistence integration | Target-specific command unknown until authorization | Unknown |
| RECORD-02 | Local manual selection and synchronized state head/history resolve under the same owner, with mGBA selection preserved. [VERIFIED: REQUIREMENTS.md:12; CITED: SOURCE-REVIEW.md:34-39] | Persistence/API integration | Target-specific command unknown until authorization | Unknown |
| RECORD-03 | Snapshot capture/restore and battery-save capture/commit/select remain separate; restoring an earlier snapshot preserves the newer host save and ack. [VERIFIED: REQUIREMENTS.md:13; docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-73] | Integration | Target-specific command unknown until authorization | Unknown |
| RECORD-04 | Wrong owner, wrong content, and unsupported profile each refuse before any selected record bytes, head/slot, or ack changes. [VERIFIED: REQUIREMENTS.md:14; CONTEXT.md:32-34] | Negative control + persistence integration | Target-specific command unknown until authorization | Unknown |

### Sampling Rate

- **Per task commit:** Use the focused local/store or API test once the authorized Playstead target identifies its canonical command. [ASSUMED]
- **Per wave merge:** Run both relevant local persistence and server sync suites; include migration-upgrade coverage from a pre-feature database. [ASSUMED]
- **Phase gate:** Run the complete relevant Playstead suites and all refusal/preservation controls only after separate write/operational authorization. This plan does not authorize those runs. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:12,41-45]

### Wave 0 Gaps

- [ ] After separate Playstead authorization, refresh source identity, confirm local/server database engines and versions, and inventory test configurations and canonical commands. [VERIFIED: .planning/workstreams/playstead-integration/STATE.md:98-100]
- [ ] Build a bounded pre-feature fixture/database containing an existing mGBA save line, state history, manual selection, and acknowledgments; compare those exact records before and after migration and refusal cases. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:19-21,32-34]
- [ ] Add a generated/licensed content fixture for same-content cross-runtime tests; do not use private commercial ROM/BIOS material. [VERIFIED: .planning/workstreams/playstead-integration/13-CONTEXT.md:36-39]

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
- `.planning/workstreams/playstead-integration/REQUIREMENTS.md` — exact six requirements assigned to Phase 13. [VERIFIED]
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
