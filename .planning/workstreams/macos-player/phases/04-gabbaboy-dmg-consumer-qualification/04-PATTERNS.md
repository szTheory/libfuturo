# Phase 4: GabbaBoy DMG Consumer Qualification - Pattern Map

**Mapped:** 2026-11-19  
**Files analyzed:** 2 planned artifact groups; no product implementation files  
**Analogs found:** 2 / 2

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md` | qualification report | batch / evidence record | `.planning/workstreams/gabbaboy/milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md` | exact |
| `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/` (generated fixture, route reports, identity and CTest outputs) | qualification evidence artifacts | file-I/O / batch | `tests/installed-consumer/relocate-gabbaboy.sh` | exact |

The phase context and research do not plan a new check runner or product code. Reuse the existing focused CTest registrations and `relocate-gabbaboy.sh`; the phase report and compact evidence set are the new deliverables.

## Pattern Assignments

### `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/04-QUALIFICATION.md` (qualification report, batch / evidence record)

**Analog:** `.planning/workstreams/gabbaboy/milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md`

Use this recent GabbaBoy consumer qualification as the report structure. It records narrow scope, exact source/core/profile/fixture identities, required routes with evidence references, and limits. Replace all values with the fresh Phase 4 run; historical reports do not qualify the current source.

**Scope and identity pattern** (lines 10-28):

```markdown
## Scope

This record qualifies one generated DMG MBC5 type `$1B` cartridge with 32 KiB ROM and 8 KiB battery RAM through the public source and relocated installed consumers. The result is local macOS arm64 software evidence for GabbaBoy v0.3.0; it is not a broad MBC5, hardware, release, or crash-durability claim.

## Bound source and fixture

| Identity | Qualified value |
|---|---|
| LibFuturo source | Commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2` |
| Tracked source fingerprint | `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76` |
| Target | Darwin / arm64 |
| GabbaBoy core | v0.3.0, revision `a3f3390451f9a893aa47475f15a722ada86daaa6` |
| Profile/configuration | `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` |
```

For Phase 4, retain both `git rev-parse HEAD` and the effective source-tree fingerprint, plus the selected core revision, profile/configuration, generated DMG MBC1 fixture length/digest/header tuple, and hashes for each consumer binary and route report. The existing Phase 1 qualification is a secondary pattern for report hashes and toolchain identity (`.planning/workstreams/gabbaboy/milestones/v1.0-phases/01-dmg-public-consumer-qualification/01-QUALIFICATION.md`, lines 5-10, 24-39).

**Route evidence and limits pattern** (lines 30-54):

```markdown
## Required routes

| Route | Result | Evidence |
|---|---|---|
| MBC5 relocated preflight | Pass | Exact committed source; media and save/restart cases passed with checkout/build denied to the downstream consumer. No live path permissions changed. |
| `bash scripts/check.sh` | Pass: 64/64 CTests and 77/77 required evidence rows. | canonical evidence |

## Limits and deferred evidence

Qualification is limited to this generated fixture, the selected GabbaBoy v0.3.0 pin, local Darwin/arm64, and orderly save replacement. Other platforms and hardware are not qualified.
```

List only Phase 4's focused source and relocated installed routes, exact commands, actual results, and links/hashes to retained machine outputs. State that app integration, other platforms, hardware, game compatibility, and release readiness are outside this result.

---

### `.planning/workstreams/macos-player/phases/04-gabbaboy-dmg-consumer-qualification/evidence/` (generated evidence artifacts, file-I/O / batch)

**Analog:** `tests/installed-consumer/relocate-gabbaboy.sh`

The route runner already writes the machine evidence Phase 4 needs. Keep new retained evidence phase-local and compact, and identify every copied artifact from its producer report. Do not change the runner merely to package these outputs.

**Captured identity and fail-if-source-moved pattern** (lines 626-646):

```sh
current_source_commit=$(git -C "$root_dir" rev-parse HEAD)
current_source_worktree=$(source_worktree_fingerprint "$root_dir")
if [ "$current_source_commit" != "$expected_source_commit" ] ||
   [ "$current_source_worktree" != "$expected_source_worktree" ]; then
  echo 'gabbaboy relocation: LibFuturo source changed during package qualification' >&2
  exit 5
fi
printf 'format=libfuturo-gabbaboy-installed-route-v1\nrun_id=%s\n' \
  "$run_id" > "$report_tmp"
printf 'source_commit=%s\nsource_worktree_fingerprint=sha256:%s\n' \
  "$source_commit" "$source_worktree" >> "$report_tmp"
printf 'core_origin=%s\ncore_version=0.3.0\ncore_revision=%s\n' \
  "$core_origin" "$core_revision" >> "$report_tmp"
printf 'profile=gabbaboy-dmg-v1\nconfiguration=gabbaboy-dmg-default\n' \
  >> "$report_tmp"
printf 'fixture_bytes=%s\nfixture_sha256=sha256:%s\n' \
  "$fixture_bytes" "$fixture_sha" >> "$report_tmp"
```

Capture the source identity before configure/build and pass it to both route runs, as `scripts/check.sh` does at lines 44-46. Recheck the same identity at route completion. Generate and independently inspect the fixture bytes; `tests/fixtures/gabbaboy/README.md` lines 7-10 and 31-40 provide the project-authored fixture provenance and independent-oracle convention. The historical fixture digest is provenance, not a substitute for the fresh run's digest.

**Retained-output inventory and report hash pattern** (lines 1026-1080):

```sh
for evidence_file in installed-consumer.log installed-consumer.junit.xml \
    installed-consumer.inventory.json installed-consumer.process-facts.txt \
    package-resolution.txt gabbaboy_installed_consumer \
    gabbaboy_installed_link_check liblibfuturo.a libgabbaboy_core.a; do
  digest=$(shasum -a 256 "$evidence_root/$evidence_file" | awk '{print $1}')
  printf 'evidence=%s|sha256:%s\n' "$evidence_file" "$digest" \
    >> "$report_tmp"
done
cp "$report_tmp" "$evidence_root/installed-route.report"
report_sha=$(shasum -a 256 "$evidence_root/installed-route.report" | awk '{print $1}')
printf 'report_sha256=sha256:%s\n' "$report_sha" \
  > "$evidence_root/installed-route-report-identity.txt"
```

Retain the generated fixture (or the agreed compact fixture evidence), fixture digest/header check, source and installed route reports, CTest inventory/log/JUnit, CMake cache identity, and source fingerprint. Bind the source and installed consumer binaries to the route reports by hash. The concrete inventory should match the exact items retained, with relative artifact references and no missing or duplicate identity fields.

**Isolation pattern** (lines 237-279, 337-375):

```sh
printf '(version 1)\n(allow default)\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n' \
  "$ROOT_DIR" "$ROOT_DIR" "$BUILD_DIR" "$BUILD_DIR" \
  "$stage_prefix" "$stage_prefix" > "$SANDBOX_PROFILE"
...
"$SANDBOX_EXEC" -f "$SANDBOX_PROFILE" /bin/sh -c '...'
mv "$stage_prefix" "$moved_prefix"
```

Preserve the per-process macOS sandbox route and prove checkout/build/staging reads fail inside the consumer while the denial sentinels remain readable outside it. Do not use chmod on shared checkout/build paths.

---

## Shared Patterns

### Source and build identity

**Sources:** `scripts/check.sh` (lines 44-46), `scripts/source-worktree-fingerprint.sh` (lines 5-65, 122-145), `tests/installed-consumer/relocate-gabbaboy.sh` (lines 626-646)

Capture commit plus the effective build-input fingerprint before configuration, pass those expected values into the existing route, and reject a source tree that changes while the package is being qualified. Keep scratch files in the established temporary/build locations.

### Independent fixture and consumer oracle

**Sources:** `tests/fixtures/gabbaboy/README.md` (lines 7-10, 31-40), `tests/installed-consumer/gabbaboy_session.c` (lines 6992-7010, 8990-9019)

Use the project-authored fixture emitter and separate literal oracle. Check the generated bytes, 32 KiB length, MBC1 battery type `$03`, ROM-size code `$00`, RAM-size code `$02` (8 KiB), and no RTC. The public source consumer reports its pinned revision/profile/configuration and verifies frame, video, and stereo PCM behavior; apply the same oracle expectations at the relocated installed consumer boundary.

### Fail-closed evidence

**Sources:** `cmake/ValidateGabbaBoyResults.cmake` (lines 1-37, 256-358), `tests/gabbaboy_result_controls.cmake`, `CMakeLists.txt` (lines 835-840, 1259-1269, 1300-1309)

Reports alone do not prove a route. Existing validation requires unique expected identity values, hashes for safe relative artifacts, exact evidence inventory, and matching CTest/JUnit/process facts. Reuse the existing `gabbaboy_result_controls` and `gabbaboy_package_controls` checks and reject stale pin, identity mismatch, oracle mismatch, missing artifacts, and isolation failures.

### Existing focused routes; no new runner

**Sources:** `CMakeLists.txt` (lines 835-840, 1259-1269), `tests/installed-consumer/CMakeLists.txt` (lines 403-423), `tests/installed-consumer/relocate-gabbaboy.sh` (lines 600-640)

Use the existing `gabbaboy_source_session` and `gabbaboy_installed_consumer` CTest routes. Follow Phase 4 RESEARCH.md's focused source/control test set and avoid running the full `scripts/check.sh` route for this phase because it includes macOS player integration checks outside the Phase 4 boundary.

## No Analog Found

No new product code or check runner is planned, so there is no unrepresented implementation role. The only new files are the qualification report and its retained evidence artifacts.

## Metadata

**Analog search scope:** `.planning/workstreams/gabbaboy/milestones/v1.0-phases/01-dmg-public-consumer-qualification/`, `.planning/workstreams/gabbaboy/milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/`, `tests/installed-consumer/`, `tests/fixtures/gabbaboy/`, `scripts/`, `cmake/`, and CTest registrations in `CMakeLists.txt`.  
**Tracked-source check:** Every named analog path was confirmed by `git ls-files`; no capability/runtime mirror paths are used. Several source analogs are modified in the shared worktree; this map is read-only and records the checkout pattern without attributing those edits to Phase 4.  
**Pattern extraction date:** 2026-11-19
