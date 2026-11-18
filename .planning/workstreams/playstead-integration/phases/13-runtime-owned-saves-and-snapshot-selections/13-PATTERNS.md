# Phase 13: Runtime-Owned Saves and Snapshot Selections - Pattern Map

- **Mapped:** 2026-11-18
- **Files analyzed:** 6 named Playstead implementation touchpoints; test paths remain unidentified
- **Analogs found:** 3 partial contract/test matches / 6

> Scope and access boundary: this phase plans runtime-owned persistence records and selection only. Phase 14 owns selecting LibFuturo for new sessions and the exact installed consumer journey. Playstead implementation paths below are based only on the saved `SOURCE-REVIEW.md`; refresh them against the intended Playstead source after separate implementation authorization. No Playstead checkout files were read. Keep the accepted trusted in-process core model and the exact `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` DMG MBC1 `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC/rumble, local macOS arm64 boundary.

## File Classification

| New/Modified File or Touchpoint | Role | Data Flow | Closest LibFuturo Analog | Match Quality |
|---|---|---|---|---|
| `playstead-mac/Playstead/Persistence/SaveStore.swift` | service / persistence store | CRUD | `tests/installed-consumer/muhtari_save.c` | partial: host save commit/readback semantics only; no app store or database |
| `playstead-mac/Playstead/Persistence/StateStore.swift` | service / persistence store | CRUD | `tests/installed-consumer/muhtari_snapshot.c` | partial: snapshot restore and independent save-selection contract only |
| `playstead-mac/Playstead/Persistence/Migrations.swift` | migration | batch / transform | None | none: LibFuturo has no application database schema/migrations |
| `playstead-mac/Playstead/Saves/ManualStateCoordinator.swift` | coordinator / controller | request-response | `tests/installed-consumer/muhtari_snapshot.c` | partial: host orchestration contract, not a UI/session coordinator |
| `playstead-server/lib/playstead_web/controllers/api/v1/saves_controller.ex` | controller | request-response | None | none: no local HTTP API/backend implementation |
| `playstead-server/priv/repo/migrations/<new additive runtime-owner migration>.exs` | migration | batch / transform | None | none: no local Ecto persistence layer |

The existing Playstead migration paths in the review (`20260904000001_create_save_lines_and_revisions.exs` and `20261026000004_create_state_head_selections.exs`) are schema-history references. Treat owner scoping as an additive migration after refreshing the authorized target; do not assume those historical migrations should be edited. The review did not identify the local/server test file paths, so tests are intentionally not assigned invented paths.

Every Playstead path in this section is an **external target path requiring source refresh after separate implementation authorization**. The source review describes a dirty snapshot and is not evidence that these files remain current. Its useful evidence is the model summary: the battery line keys omit runtime identity, the local manual slot is keyed by `asset_set_id`, and the server state head is keyed by `save_line_id` while revisions carry compatibility metadata (`SOURCE-REVIEW.md:28-39`).

## Pattern Assignments

### `playstead-mac/Playstead/Persistence/SaveStore.swift` (service/store, CRUD)

**Target status:** External Playstead path; refresh after separate implementation authorization. The permitted review says the local battery line is currently keyed by `(content_key, save_kind, slot)` and that runtime identity is revision metadata rather than part of the line identity (`SOURCE-REVIEW.md:26-32`).

**Closest analog:** `tests/installed-consumer/muhtari_save.c` — partial semantic analog only. It is a LibFuturo consumer test that models host-owned file persistence, not a production store, database, or synchronized record service.

**Commit/readback/ack pattern** (`tests/installed-consumer/muhtari_save.c:488-498`):

```c
  if (rename(temporary_path, path) != 0 ||
      !read_save_file(path, &readback, &readback_size) ||
      readback_size != total_size ||
      memcmp(readback, expected, total_size) != 0 ||
      !acknowledge_committed_file(path, expected, total_size,
                                  &next_acknowledgment)) {
    goto cleanup;
  }
  next_acknowledgment.payload = media;
  *acknowledgment = next_acknowledgment;
  result = SAVE_COMMIT_COMMITTED;
```

Use the ordering principle: only advance the selected durable revision/ack after successful persistence and verification. Do not copy this file/rename mechanism into the Playstead database; use the target's transaction and storage conventions after refresh. The test's acknowledgment fields are explicitly separate from `guest_generation` (`muhtari_save.c:27-38`; public contract `include/libfuturo/libfuturo.h:155-165`).

**No direct pattern for:** runtime-owner line uniqueness, legacy mGBA row resolution, server synchronization, authorization, or database transaction structure. Preserve the established `battery`/`state` and slot meanings; add owner as an independent key dimension. Keep exact compatibility identity separate from owner namespace.

### `playstead-mac/Playstead/Persistence/StateStore.swift` (service/store, CRUD)

**Target status:** External Playstead path; refresh after separate implementation authorization. The permitted review reports immutable state revisions with compatibility envelopes but an unpartitioned local `manual` selection per `asset_set_id` (`SOURCE-REVIEW.md:34-39`).

**Closest analog:** `tests/installed-consumer/muhtari_snapshot.c` — partial consumer-contract analog; it has no persistent revision catalog or manual selection store.

**Restore leaves host save selection untouched** (`tests/installed-consumer/muhtari_snapshot.c:1496-1524`):

```c
  status = lf_restore_snapshot(instance, checkpoint, snapshot_bytes);
  if (status != LF_OK ||
      !fresh_process_media_is(instance, expected_r2, &media_info,
                              &restored_generation) ||
      restored_generation != before_restore_generation + 1U) {
    goto cleanup;
  }
  {
    uint8_t *check_media = NULL;
    uint64_t check_generation = 0U;
    char check_digest[65] = {0};
    if (!lf_muhtari_host_read_save(save_path, ack_path, checkpoint,
                                   snapshot_bytes, expected_r3, &check_media,
                                   &check_generation, check_digest) ||
        check_generation != r3_file_generation ||
        strcmp(check_digest, r3_digest) != 0) {
      free(check_media);
      goto cleanup;
    }
    free(check_media);
  }
```

Copy the invariant, not the C test helper: after restoring machine state, the previously selected host save revision and acknowledgment remain unchanged until a separate successful save commit. Owner-scope the mutable manual/head selection as well as revision lookup; metadata on immutable revisions alone does not partition selection.

**Compatibility/validation pattern** (`include/libfuturo/libfuturo.h:214-236, 309-314`): snapshots are opaque and valid only against the exact profile/configuration, core build, native state format, and load session; rejected restore leaves live state unchanged and restore does not change host-managed save files or acknowledgments. That is a core API contract, not an implementation of Playstead selection or persistence.

### `playstead-mac/Playstead/Persistence/Migrations.swift` (migration, batch / transform)

**Target status:** External Playstead path; refresh after separate implementation authorization. No relevant local migration analog exists.

**Migration guidance:** Keep existing mGBA keys, bytes, revision IDs, selections, history, and acknowledgments intact. Add owner-aware lookup/uniqueness and selection support without converting or backfilling legacy mGBA records. Confirm the target database engine and current migration conventions before choosing column nullability, indexes, or table rebuild mechanics. The source review did not expose schema code or migration behavior in sufficient detail to prescribe a concrete DDL shape.

### `playstead-mac/Playstead/Saves/ManualStateCoordinator.swift` (coordinator, request-response)

**Target status:** External Playstead path; refresh after separate implementation authorization. The review identifies this coordinator as the explicit managed state path, but Phase 13 does not add new-session runtime selection.

**Closest analog:** `tests/installed-consumer/muhtari_snapshot.c` — partial orchestration contract only. The test establishes the order: retain selected save R3, restore snapshot media R2, verify R3 and its acknowledgment remain selected, then explicitly commit/read back R2 before acknowledging it (`muhtari_snapshot.c:1317-1327, 1496-1524`; `docs/support/gabbaboy-dmg-mbc1-snapshot.md:63-73`).

**Boundary:** Keep the coordinator's existing mGBA route and selected records intact. Any LibFuturo owner identity must reach the persistence operation from an already-selected runtime; Phase 14 owns exposing that runtime choice to new sessions. The review does not establish the precise owner-propagation API.

### `playstead-server/lib/playstead_web/controllers/api/v1/saves_controller.ex` (controller, request-response)

**Target status:** External Playstead path; refresh after separate implementation authorization. The review reports the server battery key as `(user_id, content_key, save_kind, slot)` and the state-head selection as keyed by `save_line_id` (`SOURCE-REVIEW.md:28-39`).

**Closest analog:** None. LibFuturo has no server controller, authenticated API, or server-side persistence layer. Do not invent an authentication or response-format pattern from the core API.

**Implementation invariant:** Carry the same owner scope through upload, revision validation, and state-head selection. Reject wrong owner, content, profile/configuration, build/package, or operation format before changing selected head or acknowledgment. Preserve the legacy mGBA path and identifiers. Reconfirm controller authentication and error conventions from the authorized Playstead source before planning exact edits.

### `playstead-server/priv/repo/migrations/<new additive runtime-owner migration>.exs` (migration, batch / transform)

**Target status:** External Playstead path; filename and schema changes require refresh after separate implementation authorization. No local Ecto migration analog exists.

**Schema references from the permitted review:** `20260904000001_create_save_lines_and_revisions.exs` and `20261026000004_create_state_head_selections.exs` are existing Playstead schema paths, not local files and not a recommendation to rewrite historical migrations. Check existing unique indexes and the actual Ecto/database versions first. Preserve current legacy rows and values; add owner scope without a bulk data rewrite.

## Shared Patterns

### Keep game saves and machine snapshots as separate durable records

**Source:** `docs/bootstrap/architecture.md:39-40, 53`; `include/libfuturo/libfuturo.h:309-312`; `docs/support/gabbaboy-dmg-mbc1-snapshot.md:48-51`.

```c
/* Rejected restore preserves machine/media state. Restore does not change
   host-managed save files or acknowledgments. */
lf_status lf_restore_snapshot(lf_instance *instance, const uint8_t *source,
                              size_t extent_bytes);
```

Apply to local restore, synchronized head changes, and save acknowledgments. A snapshot can rewind guest media without selecting or acknowledging an older host battery-save revision.

### Validate exact compatibility before mutating selection or acknowledgment

**Source:** `include/libfuturo/libfuturo.h:214-236`; `docs/support/gabbaboy-dmg-mbc1-snapshot.md:40-46, 63-73`.

The local API binds snapshots to exact core/build, profile/effective configuration, native state format, and content/load identity. Phase 13 adds Playstead's runtime owner and package identity to its own durable selection model; the local API does not provide an owner-scoped database key. Refuse mismatches before any durable bytes, selected ID/head, or acknowledgment changes.

### Preserve the legacy mGBA namespace

**Source:** `13-CONTEXT.md` decisions; `SOURCE-REVIEW.md:28-48`.

Retain existing mGBA records on the existing path with their IDs and values. Add a distinct LibFuturo owner dimension; do not encode it in `slot` or `save_kind`, infer it from revision metadata, or migrate old rows.

### Preserve the accepted trust and qualification boundary

The selected core remains linked into the host process. Do not add a worker/sandbox, additional profile/system/platform support, or a broader compatibility claim. This planning phase is limited to `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble, local macOS arm64, using generated or licensed test content.

## No Analog Found

| Target concern | Reason |
|---|---|
| Local/server persistence store and owner-scoped uniqueness | LibFuturo has no application persistence database or runtime-owner record namespace. |
| Local or server database migrations | LibFuturo has no schema migration layer; database/adapter details must be refreshed from Playstead after authorization. |
| Authenticated server controller and authorization | LibFuturo is a core/host library, not an HTTP service. |
| Playstead store/controller test paths | The permitted source review does not identify test files. Identify them from the authorized target before planning exact tests. |

## Metadata

- **Analog search scope:** tracked LibFuturo `include/`, `src/`, `docs/`, and `tests/` paths, focused on runtime identity, snapshots, battery media, host persistence, and refusal semantics.
- **Files scanned:** 5 focused tracked analog files plus the permitted Playstead source review.
- **Tracked-source gate:** each named local code/document analog was verified with `git ls-files`; no `.gsd/capabilities` mirror paths are referenced.
- **Pattern extraction date:** 2026-11-18
