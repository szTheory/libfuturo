# Playstead Source and Data Model Review

- **Review date:** 2026-11-18
- **Authorization:** Read-only inspection of `$HOME/projects/playstead`
- **Purpose:** Validate the v1.4 additive-runtime recommendation against the current Playstead source and persistence model before scoping the next LibFuturo workstream milestone.

## Reviewed checkout

- Repository: `$HOME/projects/playstead` (monorepo containing `playstead-mac/` and `playstead-server/`).
- Git base: `cf62b19e61517cd149f978ba0f2d63803ba3c4e4`, branch `feat/dev-standup-and-uat7-closure`.
- The checkout had 451 tracked paths with uncommitted changes. The inspected files therefore describe this working-tree snapshot, not a released or clean commit. Relevant changed paths included `AdapterHost.swift`, `AdapterPin.json`, `PinnedQtStateDriver.swift`, `StateSupportMatrix.swift`, `Migrations.swift`, `SaveStore.swift`, and `StateStore.swift`.
- Declared versions: Playstead Mac marketing version `1.0` / build `1`; Phoenix app version `0.1.0`.
- No LibFuturo references were found in the inspected Mac app, server library, or managed-runtime source directories.

## Runtime packages and process paths

Playstead has two distinct mGBA paths in this checkout:

1. The ordinary game path in `playstead-mac/Playstead/Library/GameRowView.swift` calls `AdapterHost.launch(...)`. The pin is mGBA `0.10.5`, system `gba`, with download artifact SHA-256 `443b490ec728293dfcde1cb9db160f73d94c457cb1864f3ce0407e60e174b09c`. `AdapterHost` starts the pinned frontend as a separate process and passes the ROM and save directory.
2. The machine-state path in `playstead-mac/Playstead/Saves/ManualStateCoordinator.swift` creates a private per-session directory, stages a ROM and optional battery-save seed, and calls `AdapterHost.launchManaged(...)`. `PinnedQtStateDriver` starts a separate managed mGBA frontend process and communicates over inherited private pipes. This is an explicit state-validation/load path, not a general new-session runtime selector.

The current managed state target is narrowly qualified for BIOS-free GB MBC1 with 8 KiB plain SRAM, no patch, `mgba-0.10.5` state format, the exact ROM digest, and an exact runtime executable digest. `StateSupportMatrix.swift` binds runtime manifest, source commit, patch, build-inputs digest, executable, protocol, architecture, OS version, and acceptance receipts. The source commit is mGBA `26b7884bc25a5933960f3cdcd98bac1ae14d42e2`. The current controller-capable row contains zero placeholder receipt digests and is marked as a candidate in source; this review makes no production qualification claim for that row.

The accepted LibFuturo architecture in v1.4 links a selected trusted core into the host process. That is a different process topology from both mGBA paths above. The project has already accepted that trust model; this review found no evidence requiring a worker or sandbox.

## Durable record model

### Battery-backed saves

- The local `save_line` identity is `(content_key, save_kind, slot)`; the server's unique identity is `(user_id, content_key, save_kind, slot)`. `content_key` is the ROM SHA-256.
- The server upload boundary accepts only `save_kind` values `battery` and `state`. Adapter ID/version, save format, medium, and capture provenance are revision metadata, not part of the battery line key.
- Therefore two runtimes for the same content currently resolve to the same battery-save line. The current schema does not express two independently owned battery-save namespaces for that content.

### Machine snapshots

- Local `state_revision` rows store content and asset-set identity plus an immutable compatibility envelope. The envelope binds the target, runtime manifest digest, exact source commit, patch digest, build-inputs digest, state-format identifier, and operation flags.
- The local `state_slot` projection has one `manual` selection per `asset_set_id`. The server's state-head selection is keyed by `save_line_id`; the revision envelope carries runtime identity, while the line/head selection does not.
- Different runtime snapshots can be retained as immutable revisions with different envelopes, and a mismatch can be refused. The current per-game manual selection/head projection is not partitioned by runtime, so it does not yet provide independent runtime-owned snapshot namespaces or “latest” selections.
- State load separately records and preserves the selected battery-save revision before applying a snapshot. The source distinguishes game saves from whole-machine state and already has safeguards against silently overwriting a newer game save during rewind.

## Integration implications

The v1.4 additive recommendation remains the best-supported direction: preserve mGBA sessions and records, and offer the exact qualified LibFuturo profile only as an explicit choice for new sessions. The source review confirms existing Playstead entry points and exact GB state identity, but it also identifies two concrete data-model changes needed before that journey can be safe:

1. Add a stable runtime-owned identity to battery-save line selection and synchronization. Do not encode runtime identity into the existing `slot` or overload `save_kind` (`battery` / `state`).
2. Partition machine-state selection/head projections by runtime identity as well as content/game identity, while keeping every revision's exact compatibility envelope and preserving existing mGBA selections.

The first implementation should preserve legacy rows as mGBA-owned, make runtime selection explicit only when creating a new session, and refuse wrong-runtime or wrong-content save/state operations without changing the selected revision or its acknowledgment. Do not convert, alias, or migrate mGBA records. Use the already selected exact DMG MBC1 profile and generated or licensed test content; do not expand the support claim.

## Decision and limits

- **Recommendation:** Scope v1.5 as an additive LibFuturo runtime integration for explicit new sessions, including runtime-scoped battery-save identity and per-runtime snapshot selection. Keep existing mGBA routes intact.
- **Authority:** This review was read-only. It did not edit Playstead, launch either app, run builds/tests, access a database or user save, or inspect private ROM/BIOS/certificate content. A future Playstead implementation still requires explicit authorization for sibling-repository writes and any operational runs outside the standing authorized local test policy.
- **Confidence limit:** The inspected Playstead checkout is heavily uncommitted. Findings should be refreshed against the intended source/ref before a Playstead implementation or release claim. The current source does not prove LibFuturo adoption or interoperability with any mGBA save or snapshot.

## Source pointers

- `playstead-mac/Playstead/Adapter/AdapterPin.json`
- `playstead-mac/Playstead/Adapter/StateSupportMatrix.swift`
- `playstead-mac/Playstead/Adapter/PinnedQtStateDriver.swift`
- `playstead-mac/Playstead/Adapter/AdapterHost.swift`
- `playstead-mac/Playstead/Library/GameRowView.swift`
- `playstead-mac/Playstead/Saves/ManualStateCoordinator.swift`
- `playstead-mac/Playstead/Persistence/SaveStore.swift`
- `playstead-mac/Playstead/Persistence/StateStore.swift`
- `playstead-mac/Playstead/Persistence/Migrations.swift`
- `playstead-server/priv/repo/migrations/20260904000001_create_save_lines_and_revisions.exs`
- `playstead-server/priv/repo/migrations/20261026000004_create_state_head_selections.exs`
- `playstead-server/lib/playstead_web/controllers/api/v1/saves_controller.ex`
