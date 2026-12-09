# Phase 13 Wave 0: Playstead target refresh

- **Recorded:** 2026-11-18
- **Target:** `$HOME/projects/playstead`
- **Authorization:** The maintainer explicitly authorized Phase 13 Playstead writes and isolated local/server fixture tests and migration-recovery runs. This does not include a live database, app stand-up, deployment, or release.
- **Discovery result:** Target identity matches the reviewed ref, but Playstead does not consume LibFuturo. The original exact-package identity precondition could not be met; the maintainer later accepted moving exact package binding and product record creation to Phase 14. Phase 13 can proceed with generic owner keys and synthetic fixtures. No Playstead files, databases, or build outputs were changed by Wave 0.
- **Resolution:** The maintainer accepted the phase-boundary recommendation. Phase 13 may implement generic runtime-owner persistence with synthetic owner fixtures and preserve mGBA data; Phase 14 owns binding product records to the exact LibFuturo package Playstead consumes.

## Target identity and working tree

| Check | Refreshed result |
|---|---|
| Repository / branch | `$HOME/projects/playstead`, `feat/dev-standup-and-uat7-closure` |
| `HEAD` | `cf62b19e61517cd149f978ba0f2d63803ba3c4e4` (matches the reviewed commit) |
| Working-tree entries | 2,309 total: 451 tracked paths and 1,858 untracked paths. The prior review described 451 tracked dirty paths; the untracked material was not part of that count. |
| Persistence overlap | All five planned persistence touchpoints are already modified: `Migrations.swift` (+288/-4), `SaveStore.swift` (+149/-16), `StateStore.swift` (+630/-12), `ManualStateCoordinator.swift` (+157/-22), and `saves_controller.ex` (+195/-25). |
| Pending server migrations | Six are untracked: `20261026000001_add_state_custody.exs`, `20261026000003_add_sync_cursor_watermarks.exs`, and `20261026000004` through `20261026000007` for state-head selections, choice commands, export selection, and representation constraints. None was run. |

The five edited persistence files and pending migrations contain substantial ongoing work. The refreshed target still has the pre-existing line and slot keys described in the source review, but Wave 0 cannot establish that the current uncommitted contents are safe to replace or stage as a unit. Any later implementation must make narrow additive edits and preserve all current work. No file was staged, overwritten, or reverted.

## Host consumption and package identity

Searches of `playstead-mac/Playstead`, `playstead-server/lib`, `playstead-server/priv`, and `Playstead.xcodeproj` found no `libfuturo`, `LF_BUILD_ID`, or GabbaBoy consumer reference. The Xcode project declares `swift-snapshot-testing` 1.19.4 for its test target; it does not declare LibFuturo. The current managed-runtime catalog path is `managed-mgba/catalog`.

Playstead's mGBA state records already carry an mGBA `runtimeManifestSHA256` and related executable, source-commit, patch, and build-input identities. Those values identify the current managed mGBA runtime. They do not identify a LibFuturo package, and the source contains no host-consumption binding from which a LibFuturo package digest could be extracted or verified. **No LibFuturo package digest is available.** Do not invent one, substitute the mGBA manifest digest, or create a LibFuturo record from a placeholder. Under the accepted phase split, this absence blocks only Phase 14 product identity binding; it does not block Phase 13 generic owner-schema or synthetic-fixture work.

The original plan exposed a phase-order dependency by requiring exact package consumption in Phase 13 before Phase 14 delivered it. The maintainer accepted resolving it by moving exact package binding and product LibFuturo records to Phase 14; Phase 13 now implements generic ownership and preservation with synthetic fixtures.

## Persistence, migrations, tests, and fixtures

### Local macOS store

- Store: SQLite, initialized through `LocalStore(paths:)` and `Migrations.run(on:)` in `playstead-mac/Playstead/Persistence/Migrations.swift`.
- The current `save_line` uniqueness constraint is `(content_key, save_kind, slot)`. A new owner dimension must change that uniqueness rule; adding an unused column alone would still merge two runtimes for the same content.
- `state_revision` stores immutable compatibility JSON, while `state_slot` currently has primary key `(asset_set_id, slot)` and one manual slot. Independent runtime selections therefore need an owner dimension in the selection key.
- Existing upgrade-test pattern: `PlaysteadTests/SavesTests/SaveStoreTests.swift` builds an old SQLite schema in a per-test temporary `AppPaths` root, inserts generated values, then opens it through the production `LocalStore(paths:)` path so migrations run. `StateStoreTests.swift` also uses per-test temporary roots. The files and values stay out of tracked fixtures.
- Focused command from the repository's macOS verification runner (run from `$HOME/projects/playstead`):

  ```sh
  PLAYSTEAD_CI_BUILD_ROOT=/private/tmp/playstead-phase13-mac \
    playstead-mac/scripts/ci/run-mac-verification.sh --layers unit \
    --only-testing PlaysteadTests/SaveStoreTests PlaysteadTests/StateStoreTests
  ```

- Persistence local regression command: `xcodebuild test -project playstead-mac/Playstead.xcodeproj -scheme Playstead -testPlan Unit -destination 'platform=macOS' -derivedDataPath /private/tmp/playstead-phase13-xcode`. The `Unit` plan selects the `PlaysteadTests` target. Neither command was run during Wave 0.

### Phoenix server

- Store: PostgreSQL through Phoenix/Ecto (`ecto_sql` 3.14.0); ordered migrations live in `playstead-server/priv/repo/migrations`.
- Existing save-line uniqueness is `(user_id, content_key, save_kind, slot)`. Save revisions reference save-line IDs. The untracked state-head migration keys its selection by `save_line_id`; owner validation must resolve through the owner-scoped line and authenticated user.
- Focused test files: `test/playstead_web/controllers/api/v1/saves_controller_test.exs`, `test/playstead/saves_state_choice_test.exs`, and the existing saves-state/limits controller suites. The controller tests use the SQL Sandbox and generated bytes.
- `mix test` invokes `assets.build`, `ecto.create`, and `ecto.migrate` before ExUnit. The canonical full gate is `mix precommit` (warnings-as-errors, formatting, focused safety scripts, then the test alias). The test config uses local PostgreSQL and `PLAYSTEAD_TEST_DATABASE`, falling back to `playstead_test` when unset.
- Environment check returned `DATABASE_URL`, `PLAYSTEAD_TEST_DATABASE`, `MIX_TEST_PARTITION`, `MIX_ENV`, `PLAYSTEAD_TEST_USERNAME`, and `PLAYSTEAD_TEST_PASSWORD` all unset. Do not use the default `playstead_test` database for Phase 13. Use a new, unique `PLAYSTEAD_TEST_DATABASE` name for every authorized isolated test run.
- Planned focused command (from `$HOME/projects/playstead/playstead-server`):

  ```sh
  PLAYSTEAD_TEST_DATABASE=playstead_phase13_<unique> MIX_ENV=test \
    mix test test/playstead_web/controllers/api/v1/saves_controller_test.exs \
    test/playstead/saves_state_choice_test.exs
  ```

- Planned full server gate, with a different unique test database:

  ```sh
  PLAYSTEAD_TEST_DATABASE=playstead_phase13_<unique> MIX_ENV=test mix precommit
  ```

- No migration-upgrade command currently tests the required mixed-owner recovery path. Add an automated fixture test: start from the prior schema in a dedicated test database, insert generated legacy mGBA lines/revisions/selections and acknowledgment metadata, apply the new migration, create a synthetic second-owner record set, then checkpoint/reopen and compare IDs, digests/bytes, revision ancestry, selections, and acknowledgments. The synthetic owner proves generic storage partitioning and is not a LibFuturo product record. The ordinary `mix test` alias performs migrations before ExUnit; the migration test itself must explicitly construct and upgrade its isolated legacy fixture. Do not point migration commands at a developer or live database.

## Additive migration and recovery contract

1. Keep runtime owner as a separate, stable key dimension. Keep core/build, exact consumed package digest, profile/effective configuration, content digest, and save/state format in the compatibility identity. Do not infer owner from slot, `save_kind`, byte length, adapter display name, or console label.
2. Preserve every legacy mGBA line, revision, blob digest/bytes, ID, ancestry, selected manual slot/head, and acknowledgment. The migration may add explicit mGBA ownership metadata but must not convert or alias an mGBA record to LibFuturo.
3. Change local line uniqueness and manual selection uniqueness to include runtime owner. The existing SQLite inline unique key means the migration must use a tested rebuild or an equivalent owner-aware representation that keeps referenced revision IDs intact.
4. Change server line uniqueness to include runtime owner while preserving line IDs and revision foreign keys. Synchronized selection/head resolution must validate both the authenticated user and the owner of the referenced line before mutation.
5. Exercise the recovery sequence in isolated fixtures: upgrade the legacy mGBA store; add an independent synthetic-owner record set without claiming it is a LibFuturo product; checkpoint, close, reopen, and compare both histories and all selections/acknowledgments. Exact identity for product LibFuturo records is Phase 14 work. Generated or licensed bytes may be created in memory or a private temp root; raw payloads must not enter tracked fixtures or logs.

**Execution gate:** Items 1–5 are a migration contract, not implementation evidence. Phase 13 may exercise a synthetic second owner to prove schema and selection mechanics, but must not call it a LibFuturo record or use a placeholder package digest. Exact package binding and product LibFuturo records remain Phase 14 acceptance.

## Probe reconciliation and prohibition accounting

The deterministic source is `13-PROBE-RECONCILIATION.md`. Wave 0 found no evidence that closes an edge. The exact source text is retained there; all 17 source rows are carried forward unchanged below.

| Row | Requirement / category | Status | Wave 0 disposition |
|---|---|---|---|
| E01 | RUNTIME-02 / unclassified | unresolved | Preserve the existing-session resolver and mGBA records; no LibFuturo consumer exists to test. |
| E02 | RUNTIME-03 / boundary | unresolved | Forward to Phase 14; package/profile limits require the actual consumed package. |
| E03 | RUNTIME-03 / adjacency | unresolved | Forward to Phase 14; Phase 13 separately tests generic owner partition under RECORD-01/02. |
| E04 | RUNTIME-03 / empty | unresolved | Forward to Phase 14; empty/null product identity behavior remains unresolved. |
| E05 | RUNTIME-03 / ordering | unresolved | Forward to Phase 14; product revision ordering and tie behavior remain unresolved. |
| E06 | RUNTIME-03 / precision | unresolved | Forward to Phase 14; full package digest comparison remains required and no digest source exists yet. |
| E07 | RUNTIME-03 / idempotency | unresolved | Forward to Phase 14; product retry and acknowledgment behavior remains unresolved. |
| E08 | RUNTIME-03 / concurrency | unresolved | Forward to Phase 14; product transaction/serialization guarantees remain unresolved. |
| E09 | RECORD-01 / adjacency | unresolved | Distinct runtime battery lines are not yet implemented or tested. |
| E10 | RECORD-01 / empty | unresolved | First-line and missing-owner behavior remain unresolved. |
| E11 | RECORD-01 / ordering | unresolved | Target revision ordering and tie behavior remain unresolved. |
| E12 | RECORD-01 / idempotency | unresolved | Retry/duplicate-revision behavior remains unresolved. |
| E13 | RECORD-01 / concurrency | unresolved | Cross-owner isolation under concurrent operations remains untested. |
| E14 | RECORD-02 / unclassified | unresolved | Local/server state history and manual selection ownership remain unimplemented. |
| E15 | RECORD-03 / unclassified | unresolved | Independent save/snapshot recovery remains untested. |
| E16 | RECORD-04 / idempotency | unresolved | Repeated refusal without mutation remains untested. |
| E17 | RECORD-04 / concurrency | unresolved | Refusal-before-mutation under concurrency remains untested. |

**No-silent-drop count:** 17 inputs; 0 resolved; 17 unresolved; 3 unclassified (E01, E14, E15). Phase 13 carries E01 and E09–E17; E02–E08 transfer to Phase 14 with their status unchanged. Source row labels, exact probe text, requirement/category, and original disposition are preserved in `13-PROBE-RECONCILIATION.md`.

| Candidate | Disposition | Wave 0 accounting |
|---|---|---|
| P01 — Existing mGBA sessions/records are silently converted, aliased, reclassified, or rewritten as LibFuturo-owned. | Keep, descriptor-less, flagged-unverified | Preserve as a binding migration constraint; no conversion or aliasing. |
| P02 — Commercial ROM/BIOS bytes or raw save/snapshot payloads enter tracked fixtures or logs. | Keep, descriptor-less, flagged-unverified | Use generated/licensed in-memory or private temporary fixtures only. |
| P03 — Console label, byte extent, or revision provenance alone proves compatibility. | Requirement-owned | Retain under RUNTIME-03 and compatibility tests. |
| P04 — Same-content mGBA and LibFuturo saves share a mutable battery line. | Requirement-owned | Retain under RECORD-01 owner-partition tests. |
| P05 — A machine snapshot is acknowledged/selected as a battery-save revision. | Requirement-owned | Retain under RECORD-03 lane-separation tests. |
| P06 — A rejected mismatch changes bytes, IDs, selected heads, or acknowledgments. | Requirement-owned | Retain under RECORD-04 refusal-before-mutation tests. |
| P07 — A valid retry creates duplicate selected revisions or acknowledgments. | Edge-owned | Retain unresolved under E07/E12/E16. |
| P08 — Concurrent operations mutate another owner's selection. | Edge-owned | Retain unresolved under E08/E13/E17. |
| P09 — A worker/sandbox or extra platform/profile is silently added. | Locked scope fence | Already deferred by `13-CONTEXT.md`; no new scope. |
| P10 — Credentials, PII, or access-control failures enter logs or bypass authorization. | Security-review referral | Covered by project security requirements and `$gsd-secure-phase`; do not duplicate. |

**Prohibition no-silent-drop count:** 10 recalled candidates; 2 retained descriptor-less and flagged-unverified; 7 routed to named requirements/edges/locked scope; 1 referred to security review.

## Commands and checks run

- Read-only source/status/configuration inspection only.
- No Playstead source write, build, test, application launch, database creation/migration, live database access, deployment, or release operation occurred.
- No test command has been run. Run the commands above only after revising the phase dependency and using an isolated test database.
