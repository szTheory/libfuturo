# Phase 12: Experimental NES Playback — Pattern Map

**Mapped:** 2026-12-07  
**Candidate paths analyzed:** 12  
**Tracked analogs found:** 11 of 12 candidate paths have direct or partial matches; installer transaction and schema-v3 receipt validation have no direct tracked analog.

## Refresh Scope

The 2026-12-07 addendum in `12-CONTEXT.md` supersedes the old v0.1.15 package pin and “receipt unavailable” assumptions. Plans and summaries describing the earlier v0.1.15 work remain historical. Research was explicitly skipped; this map uses the updated context and current tracked source only.

## File Classification

| Candidate path | Role | Data flow | Closest tracked analog | Match |
|---|---|---|---|---|
| `cmake/NesturbatorReleasePackage.cmake` | config / package verifier | file I/O, transform | Same release-package gate | Exact structure; all v0.1.15 identity facts are stale |
| `scripts/check-nesturbator-package.sh` | utility / package test | batch | Same package check; archive architecture checker | Strong |
| `tests/installed-consumer/nesturbator-package/CMakeLists.txt` | test / consumer config | request-response | Same relocated consumer | Exact boundary; current identity pins are stale |
| `tests/installed-consumer/nesturbator-package/session.c` | test / public API consumer | request-response, transform | Same generated NROM consumer | Exact behavior harness |
| `src/macos-host/CMakeLists.txt` | config / app packaging | transform | Existing experimental route and notice helper | Strong |
| `src/macos-host/LFHostApplication.m` | controller / AppKit presentation | event-driven, streaming | Existing Experimental NES profile presentation and native test path | Strong; visible release label is stale |
| `tests/installed-macos-host/check-product-boundary.py` | test / artifact verifier | batch, transform | Same product boundary checker | Exact |
| `scripts/check-macos-player.sh` | utility / acceptance orchestrator | batch | Existing experimental build and install sequence | Exact sequence; version and receipt result are stale |
| `docs/native-macos-host.md` | documentation | transform | Existing native host guide profile sections | Strong |
| `docs/nesturbator-profile.md` | documentation | transform | Existing Nesturbator source/package scope sections | Strong |
| Phase 12 `evidence/experimental-nes-native.json` | evidence / data record | batch | Package checker’s JSON evidence emitter | Strong evidence shape |
| `scripts/install-macos-player-local.sh` (existing local target) | utility / installer | file I/O, transaction | No tracked installer analog | No direct match |

## Pattern Assignments

### Exact v0.1.20 receipt and macOS arm64 package gate

**Analogs:** `cmake/NesturbatorReleasePackage.cmake`, `scripts/check-nesturbator-package.sh`, `scripts/check-nesturbator-archive-architecture.sh`.

The CMake module is the closest gate for immutable input identity. It checks the asset basename, byte length and SHA-256 before copying it into private build scratch. It then hashes that private copy again and extracts only after the second digest matches (`NesturbatorReleasePackage.cmake:27-43, 98-117`).

```cmake
get_filename_component(_nesturbator_archive_name
  "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" NAME)
if(NOT _nesturbator_archive_name STREQUAL _nesturbator_package_archive_name)
  _lf_nesturbator_package_fail(
    "archive name differs from the selected release asset")
endif()
file(SIZE "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" _nesturbator_archive_size)
file(SHA256 "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}"
  _nesturbator_archive_sha256)
if(NOT _nesturbator_archive_sha256 STREQUAL
   _nesturbator_package_archive_sha256)
  _lf_nesturbator_package_fail(
    "archive SHA-256 differs from the selected release asset; no fallback is allowed")
endif()
```

The module also enforces native macOS arm64 host and target, exact extracted-tree membership, regular non-symlink members confined to the extraction root, exact profile metadata, header identity, and arm64-only Mach-O archive before it publishes package variables (`NesturbatorReleasePackage.cmake:46-62, 120-156, 158-232, 235-250, 260-305`). Preserve those fail-closed seams while replacing every old v0.1.15 name, size, digest, source revision and metadata assumption with the exact values locked in the updated context.

`scripts/check-nesturbator-package.sh` provides the closest end-to-end checker pattern: bounded acquisition/stages, mutated-archive refusal, architecture controls, moved-prefix consumer execution, and sanitized JSON evidence. Its current `verify_attestation()` uses the supported GitHub artifact attestation verifier (`check-nesturbator-package.sh:428-470`); the evidence emitter currently carries provider qualification data and records the prior receipt limitation (`check-nesturbator-package.sh:665-766`). Reuse its bounded failure reporting and evidence construction, but do not preserve the old “unavailable” result.

The v0.1.20 provider receipt is a separately paired immutable release asset. Validate its exact digest and schema-v3 source/package/profile/compatibility/rights bindings alongside the package. The current CMake module has no schema-v3 receipt parser: it expects the older embedded provider metadata to say `candidate-only` and `release_binding=pending` (`NesturbatorReleasePackage.cmake:158-175`). Do not treat the artifact attestation as a substitute for the receipt’s package-to-source binding. Preserve upstream release-source workflow success as upstream evidence; if the supported local verifier cannot initialize, record that limitation without claiming local signature verification.

### Public relocated-consumer qualification

**Analogs:** `tests/installed-consumer/nesturbator-package/CMakeLists.txt`, `tests/installed-consumer/nesturbator-package/session.c`, driven by `scripts/check-nesturbator-package.sh`.

The consumer CMake project proves it found the installed Release package, checks exported package identity and required targets, and resolves both installed config paths and imported archives inside the relocated prefix (`CMakeLists.txt:4-25, 28-58`). Its current expected version/source/digest and `RELEASE_RECEIPT=unavailable` values are v0.1.15-specific and must be refreshed together.

```cmake
find_package(libfuturo CONFIG REQUIRED)
if(NOT libfuturo_NESTURBATOR_PACKAGE_MODE STREQUAL "release-package" OR
   NOT libfuturo_NESTURBATOR_VERSION STREQUAL "0.1.15" OR
   NOT libfuturo_NESTURBATOR_RELEASE_RECEIPT STREQUAL "unavailable")
  message(FATAL_ERROR
    "the installed LibFuturo config lacks the exact experimental package identity")
endif()
file(REAL_PATH "${libfuturo_DIR}/../../.." _consumer_prefix)
```

The C consumer generates its project-authored NROM in memory, checks literal profile identity and media contract (RGB24 256×240, mono 48 kHz audio, 799-sample capacity and the 64 MiB content limit), then validates public `lf_load`/`lf_advance` behavior, pixels, audio bounds and untouched buffer tails (`session.c:14-33, 63-107, 138-176, 179-229`). Keep it as a moved, installed public-consumer proof; use only generated/licensed fixtures and never add ROM bytes to app resources or evidence.

### AppKit product identity, notices, and acceptance order

**Analogs:** `src/macos-host/CMakeLists.txt`, `src/macos-host/LFHostApplication.m`, `tests/installed-macos-host/check-product-boundary.py`, `scripts/check-macos-player.sh`.

The host CMake helper already gates the experimental profile on the exact package mode, version, source revision, digest, profile ID and arm64 target, then includes Nesturbator’s three package notices and fails if any are absent (`src/macos-host/CMakeLists.txt:41-64, 91-106, 123-131`). Update its release identity in lockstep with the package gate. Keep the bundled `LICENSE`, `THIRD-PARTY-NOTICES.md`, and `DABG-ZLIB-LICENSE.txt` byte-identical to the selected package.

The current AppKit profile presentation is the product-copy pattern. It keeps the visible footer compact, labels the route Experimental NES, and puts the full controls, host-owned nominal pacing, and persistence limits in accessible help (`LFHostApplication.m:1744-1793`). Replace only the old v0.1.15 release text; retain the explicit experimental label and measured-scope wording.

```objective-c
if (_presentationProfileKind == LFHostProfileKindNES) {
  return [NSString stringWithFormat:
      @"Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.15   Arrows/Z/X/↵/⇧   Audio: %@",
      muted ? @"Muted" : @"On"];
}
...
_gameView.accessibilityLabel = @"Experimental NES display";
_gameView.accessibilityHelp =
    @"Experimental NES uses nesturbator-ntsc-v1 from Nesturbator v0.1.15. ...";
```

`check-product-boundary.py` checks bundle identity and executable type, required notices, absence of test harnesses and game content, allowed resource inventory, signed bundle integrity, compile-time test-surface exclusion, and the explicit NES compile flag (`check-product-boundary.py:245-353, 379-422`). Its mutation controls copy the app into a temporary directory and prove that changed identity, missing executable/notices, injected test surface, harnesses, and game content are rejected (`check-product-boundary.py:461-562`). Use these as the product-only gate and keep the app labeled Experimental NES.

The canonical script already sequences the product-only build, relocated consumer, notice/content checks, boundary review, bounded product launch and native tests before installer staging and local replacement (`check-macos-player.sh:639-751`). The terminal ordering is:

```bash
ctest --test-dir "$NES_HOST_BUILD" --no-tests=error --output-on-failure
verify_experimental_installer_staging "$product_only_app"
...
run_experimental_local_install
```

Refresh the script’s package and source identities, success marker, guide checks and evidence result to v0.1.20. A skipped, failed or interrupted required pre-install check must remain a hard stop before the Applications replacement.

### Installer active-process gate and rollback controls

**Partial analogs:** `tests/installed-macos-host/test-native-app-bundle-preflight.sh`, `tests/installed-macos-host/test-native-smoke-cleanup.sh`.

The preflight control script builds invalid app bundles under a unique `mktemp` root, installs cleanup and signal traps, and checks that each malformed or incomplete bundle is refused (`test-native-app-bundle-preflight.sh:9-27, 29-62`). The smoke-cleanup test uses explicit fake supervisor states to distinguish running, terminated, unknown and malformed state records (`test-native-smoke-cleanup.sh:18-46`). These are useful test-isolation and state-classification patterns only.

There is no tracked app installer implementation or tracked rollback/fault-injection test that models moving the existing `~/Applications/LibFuturo.app` aside. The existing local installer is not tracked (`git ls-files -- scripts/install-macos-player-local.sh` returned no path), so it is not a valid analog under the tracked-source gate. Add deterministic controls against a task-owned temporary destination: exercise an app active at the initial check and one becoming active at the final pre-replacement check; prove the active app is deferred and never terminated; inject replacement failure after move-aside; assert the previous bundle is restored byte-for-byte and temporary state is cleaned. Do not use the user’s Applications directory for injected failures.

## Shared Patterns

- **Exact inputs:** Pin source, archive and paired receipt identities as one v0.1.20 record. Rehash the private package copy before extraction, reject unexpected archive members, and never fall back to another asset.
- **Public consumer proof:** Build against the installed prefix after relocation; assert config and imported archive paths stay under that prefix, then exercise the public API with generated content.
- **Product boundary:** Keep test-only compile definitions and harnesses out of the product bundle. Verify signature after notices/resources are final, compare notices byte-for-byte, and reject ROM/game-content resources.
- **Process safety:** Recheck the exact destination app immediately before replacement. Treat a running app as a defer result and only clean processes/resources owned by the check.
- **Claims and privacy:** Keep “Experimental NES”; record exact package/receipt/source/app identities and check outcomes, not ROM bytes or personal paths. The receipt does not establish broad title compatibility or persistence.

## No Analog Found

| Concern | Why no direct analog exists |
|---|---|
| Schema-v3 provider receipt verification and package/source binding | Tracked package code handles archive SHA and GitHub artifact attestations; it has no parser for the v0.1.20 `provider-release-asset` receipt. Extend the existing package/evidence route or add a narrow validator based on the locked receipt schema. |
| Local app install transaction with final active-process recheck and rollback after move-aside | The installer target is untracked, and current tracked controls test bundle preflight or a fake native-process supervisor rather than the install transaction. Keep rollback proof isolated in a disposable destination. |

## Metadata

**Analog search scope:** tracked `cmake/`, `scripts/`, `src/macos-host/`, `tests/installed-consumer/`, `tests/installed-macos-host/`, and `docs/`.  
**Tracked-source check:** all named analog files are tracked. The local installer path is a target only, not a claimed analog.  
**Research:** none; skipped per maintainer direction.  
**Worktree note:** the shared worktree has unrelated staged and unstaged changes, including several source files named here. This map changes no source files.
