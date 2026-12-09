# Phase 5 Integration Evidence

**Result: PASS.** The final macOS arm64 build completed, updated the per-user development app, and its serial installed-host suite passed 24/24. The ordinary picker, A78 and selected DMG routes, full-screen journeys, error/retry behavior, and ordered lifecycle checks passed. Phase 4's current-source qualification is recorded in [its post-Phase-6 refresh](../04-gabbaboy-dmg-consumer-qualification/04-POST-PHASE6-REFRESH.md), with the pinned source, fixture, and relocated-consumer evidence bound by the current manifest.

## Exact source and toolchain

- Git base: `cef893e39ad5e4c5aa9b09bf37059b12bf1f2883`; the shared worktree remains uncommitted.
- Effective build-input fingerprint: `sha256:9d31e1f49b6f6ff6b2eb843425e4d0d71169e25ba37e059936707e1a6efe45e4` (includes current changes under `CMakeLists.txt`, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/`).
- Platform: macOS 26.6.2, Darwin arm64; Apple clang 21.0.0; macOS SDK 26.5.
- Configured SDK: `build/macos-player-prefix`; Muhtari API 7 (`0.10.0`, source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`); GabbaBoy `0.3.0`, source `a3f3390451f9a893aa47475f15a722ada86daaa6`.

## Installed SDK identities

SHA-256 values bind the actual installed archive and config files consumed by the host build.

| Package | Archive SHA-256 | Config SHA-256 |
|---|---|---|
| LibFuturo | `30a79bba9b373540682b1b6f7bd9648f4c01beee8159b3377ef806a406419ab4` | `6bfd59e2888cb9c02725f7a233478713f4b637e817f0a7eea9f99d8a9047711c` |
| Nesturbator | `6ffad3a5df4fa3ab0014010ea815413c2260603c0b330adfaea5d14e94871f20` | `dd79da551aa2b0df7ad37913a978f2e8cfdbe0fe8dc892df4fbf1eac3fed25ed` |
| Muhtari | `5f186fe13c3435046203f4315e6f57da1b4e24c4cf2e65784384728a3eabf9b9` | `3b2e3a2c9970871e71f2bc7d34ce70e0a82ec922c7a5bad923c9b706447db31e` |
| GabbaBoy | `4014957f52d7d5744906cca59ed95be566a4666abddec75978f6aa31958dcc15` | `98dd8abca594cee35ed006a6ff8cee31a5dcd5a397a355ef3930fca39d419322` |

## Product, harness, fixtures, and signatures

| Artifact | SHA-256 / identity |
|---|---|
| Product-only app executable, `build/macos-player-product-only/libfuturo_player.app/Contents/MacOS/libfuturo_player` | `89007413a76aa3c5551c3c2889a5d2ef3bfedd55079e72c7d8f4a3231ca73955`; arm64, bundle `org.libfuturo.player`, ad-hoc CDHash `456414af2c0a9b1232ab500274e6849552137872` |
| Installed `~/Applications/LibFuturo.app` executable | Same SHA-256 and CDHash as the product-only bundle; `codesign --verify --deep --strict` passed |
| Product target used by installed-host tests, `build/macos-player/libfuturo_player.app` | Executable SHA-256 `82317e98055bb8339a2af830969c00c9deeb9aecc33edfb786e5dc13b2e32e8c`; ad-hoc CDHash `b8b4ced1f916392c0fc284b19cf4c3113c8486c6` |
| Installed-host harness bundle | Executable SHA-256 `449a43c6100058af95b5427c35af8eebad795d3f710c518a1d3ac7580c61ab16`; bundle `org.libfuturo.installed-host`, ad-hoc CDHash `cc9fc1463922e95db609784e605bc41ae20b81c6` |
| Native smoke supervisor | `ecd99ba73902c636876d6cd0caf117f5b24fd0113598974d5850e5d80e414281` |
| Product app supervisor | `34d9c6e6f215a73ccef4d9819094a28d6492e1c47631ac834512d92416e6d9c3` |

Generated build-only fixture SHA-256 values: A78 diagnostic `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`; DMG battery `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`; CGB-only negative `52a68e72555e85147cd28576c118f7c6593037addb769a1d9ceb2fd146ec6b04`; DMG STOP/wake `da21677b92fb9166ed34d0e40b302137d48f22e25cfab409d5e9a27917c0a375`; DMG audio/presentation `50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`. The product bundle contains none of these fixtures.

## Final verification

- `./scripts/check-macos-player.sh --docs`: passed.
- `git diff --check` on the Phase 5 implementation and review files: passed.
- `./scripts/check-macos-player.sh --build`: passed; the exact product-only app was installed at `~/Applications/LibFuturo.app` and its signature verified.
- Final ordered CTest inventory: 24 unique tests. One serial run passed 24/24 in 28.57 seconds; JUnit reports 24 tests, zero failures, zero skipped. The native supervisors verified their app processes terminated before each journey returned.
- Scoped Phase 4 source/oracle/package/result regression set: 7/7 passed against the SDK freshly built for this run in 44.44 seconds; JUnit SHA-256 `c4a63bacccc23515282fedeffa2bf4910407fd5b9ed0ef597a5ecf72836dc5bb`. The relocated Phase 4 consumer proof is reused from the passing current-source refresh because the final changes were confined to the macOS host/test harness; the refresh and its exact 41-case evidence remain linked above.
- Code review: clean; WR-03 through WR-06 and earlier findings are resolved. Final focused `native_open_retry` passed 1/1 in 13.32 seconds after its timeout was raised to 90 seconds; `native_lifecycle` has a 130-second bound for five sequential watchdogs.
- No GitHub Actions run was needed for this local native macOS gate. CI efficiency guidance remains discoverable in [the maintainer workflow](../../WORKFLOW.md).

Evidence artifacts and hashes:

| File | SHA-256 |
|---|---|
| `build/macos-player/phase-05-final-inventory.json` | `6875d2e451797de657ccb6ffa86a976c4143f1b6667fcae6e6f4d4249616ddf2` |
| `build/macos-player/phase-05-final-full.junit.xml` | `c999fb0db87ee27c184910dcd57c8b950f18f6f590db80fe0fed2b82520c9a65` |
| `build/macos-player/phase-05-final-full.log` | `b0ff068f7ae7effafdb7f37bf120da53e55639b0d3672ef16bc1855fbc75452b` |
| `build/macos-player-sdk/phase-05-regression.junit.xml` | `c4a63bacccc23515282fedeffa2bf4910407fd5b9ed0ef597a5ecf72836dc5bb` |

## Limits

This qualifies the generated A78 and selected GabbaBoy DMG software paths on macOS arm64. It does not establish named-game compatibility, CGB support, physical hardware behavior, another platform, battery saves in the player, or release readiness. Phase 6 owns player-managed battery-save persistence. No user action is needed to validate Phase 5.
