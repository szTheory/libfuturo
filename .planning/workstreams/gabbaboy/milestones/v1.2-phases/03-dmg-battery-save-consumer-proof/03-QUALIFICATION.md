# GabbaBoy Phase 03 Local Qualification

## Qualification boundary

The final full canonical results below were run on **Darwin/arm64** at source commit `e8222be5793df7bbdd1fb6ef0d013995d67f715e` and source-worktree fingerprint `sha256:4d17e9cda6d26ecfd9faaa22ce8284408b293a6a9f67c4fe93441d0ab56f9607`, including the post-review `EINTR` retry. The earlier fingerprint `sha256:9a61d68dc398fe596c77e05cb8705ec1529271d08b31c15f111ef5d6693f04bf` was superseded by this rerun. The selected core is GabbaBoy v0.3.0, source revision `a3f3390451f9a893aa47475f15a722ada86daaa6`.

The DMG content is a 32,768-byte generated cartridge with SHA-256 `50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`. The separate generated battery fixture is 32,768 bytes with SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`; the exposed battery span is the exact 8,192-byte `mbc1-battery-ram-v1` medium. The source and installed reports also bind the ROM-only compatibility fixture (32,768 bytes, SHA-256 `50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`) and CGB compatibility fixture (32,768 bytes, SHA-256 `ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac`). The CGB route remains ROM-only.

## Final canonical results

| Command | Result | Retained evidence |
|---|---|---|
| `bash scripts/check.sh` | Exit 0; 60/60 CTests passed; required-result validation reported 73/73 passed. CTest elapsed 410.65 s on the final source fingerprint. Source and installed GabbaBoy refusal controls both passed, including helper-level and replacement-matrix failure injections. | `build/check/ctest-output.log`, `ctest-results.junit.xml`, `ctest-inventory.json`, `ctest-process-facts.txt`, `required-results.tsv`, and `verification-identity.txt` |
| `bash scripts/check-muhtari-api8.sh` (run after the first command completed) | Exit 0; 17/17 CTests passed; source and installed required rows passed. CTest elapsed 100.70 s; script recorded configure 1 s, build 2 s, install 0 s, CTest 101 s. | `build/muhtari-api8/evidence/api8-20261114T031153Z-89020/` |

The final rerun used the approved execution boundary needed for the documented macOS `sandbox-exec` path-deny tests. The earlier restricted attempt could not apply those profiles and failed at three isolation-dependent tests; the rerun passed without changing checkout or build permissions. The full local route retains optional/default-off package checks, GabbaBoy DMG and CGB paths, API 7, Muhtari, Nesturbator, installed-package relocation, native macOS host checks, negative controls, and process cleanup checks. The hosted current profile appears as `unsupported` in the required-result inventory; it was not run or qualified. No CI topology, cache, dependency, hosted workflow, or release setting was changed.

### GabbaBoy source and installed pair

The current source report is `build/check/source-route.report` (SHA-256 `f188eb0e716a2ef7ceafd92b0835eed1aea5c56c392d33f3eb97a305d5b5f4b0`). The installed report is `build/check/relocation-reports/libfuturo-gabbaboy-relocate.3HzdnwPJ/installed-route.report` (SHA-256 `911ff1af79ba70920420320b4bb07472a265a8f743a59701738d23908182fde6`). The pair agrees on source commit, final source fingerprint, pinned core, profile/configuration, fixture identities, media identity/extent, target, and build ID. It records 15 unique source consumer tests and 14 installed consumer tests.

- Source CTest facts: exit 0, signal `none`, timeout `no`; consumer executable SHA-256 `b05411e349d764c7b3f9b4efc8d011afe48e64163793fb92863779dcdd0899f3`.
- Installed CTest facts: exit 0, signal `none`, timeout `no`; installed consumer executable SHA-256 `ec653e392728d6bbf482b0678090abde6d4ecebf7d5caaee7383953d3b29b90f`.
- Required-results inventory: `build/check/required-results.tsv`, SHA-256 `eaba3274c6fdff2db13361332c70f96c19643fb3e31dda38f06122eb1828f274`; both `source_gabbaboy_dmg` and `installed_gabbaboy_dmg` are required and passed.
- Report-owned source CTest log/JUnit/inventory hashes and installed CTest log/JUnit/inventory/process hashes are recorded in the corresponding route reports. Overall verification identity records the final battery source/installed fresh-process report references and their hashes.

The route proves exact 0→1 guest progress, fresh-process import of byte 1 before positive work, continuation to byte 2, exact media copy, malformed/foreign envelope rejection, and preservation of the prior selected save and acknowledgment for the injected pre-rename failure. These are generated-fixture and orderly process-restart results only.

#### 03-05 refusal failure propagation

The stale post-advance expectation is corrected: after frame 1 the consumer checks refusal preservation against the expected progress byte `0x00`, rather than the erased startup byte `0xFF`. Boolean helper failures return false, and the refusal orchestrator evaluates both the copy/import helper and replacement matrix before deciding whether to emit its marker.

`gabbaboy_source_battery_oracle_controls` and `gabbaboy_installed_battery_oracle_controls` each report `refusal-failures=copy-import,replacement-matrix`. The copy/import injection now enters the helper's own failure branch; the replacement-matrix injection remains a separate orchestration failure. Each CMake control requires the actual refusal CLI to exit 1, include the injection diagnostic, and omit `gabbaboy_source_battery_refusals:`. Both source and installed controls also rejected a simulated regression to `return fail(...)` from the helper.

### Independent Muhtari API 8 compatibility pair

The API 8 evidence directory is `build/muhtari-api8/evidence/api8-20261114T031153Z-89020/`. The source and installed reports have SHA-256 `6a541af8b14a2242519aee97875dcc2e8a2ebcdc99784e80ca4d5a5c07c165dc` and `c99752a299fd96666b2de94ba5c0974fada30a86847a408dc6c25d1fa2a98e31`; its required-results TSV has SHA-256 `07556fe7b06ffb6b287540ccf3a8dc64a31792698b2b0a70fb304a00f02fb973`. Both routes bind to the final source commit and fingerprint above, Muhtari v0.12.0 source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8 / ABI 1 / behavior revision 6, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, and generated 16,512-byte fixture SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`. Both CTest process records show exit 0, signal `none`, and timeout `no`.

## Post-review EINTR fix

Review finding WR-02 identified that the save envelope's trailing-byte EOF probe could reject a valid file if `read` returned `EINTR`. `save_read_file` now retries only that interrupted read, still accepting only EOF and rejecting trailing data or other errors. The source consumer rebuilt successfully and focused source save/refusal/oracle checks passed 4/4; the relocated installed consumer passed 1/1 CTest and exercised all 14 installed cases. The full canonical and API 8 routes were then rerun on the same final source fingerprint and passed as recorded above.

The final installed report is `build/check/relocation-reports/libfuturo-gabbaboy-relocate.3HzdnwPJ/installed-route.report` (SHA-256 `911ff1af79ba70920420320b4bb07472a265a8f743a59701738d23908182fde6`) and binds to fingerprint `sha256:4d17e9cda6d26ecfd9faaa22ce8284408b293a6a9f67c4fe93441d0ab56f9607`. Its CTest log SHA-256 is `0e732407facf62a36279ab5eb11d1a8e1d5b8f2300c04a9d25e9227fc8b42991`.

## Focused checks and review

Before the final long route, the post-WR-02 focused source save/refusal/oracle checks passed 4/4 and the installed consumer CTest passed 1/1; its report records all 14 installed cases. The source and installed negative controls also rejected the simulated old `return fail(...)` helper regression. The final canonical check passed 60/60 CTests and 73/73 required results in 410.65 s; API 8 passed 17/17 CTests in 100.70 s. The code review is clean with WR-01 and WR-02 resolved. Exact logs, JUnit reports, inventories, process facts, and route identities remain in the artifact owners listed above.

The review disposition and resolved findings are in [03-REVIEW.md](./03-REVIEW.md). The package-mode scratch input retains the earlier fixture-helper correction; Plan 03-05 also corrects the live-media expectation and refusal failure propagation. No generated ROM or save bytes were added to version control. This work produces no user-facing application bundle.

## Limits and unresolved fallback records

This qualification applies only to pinned GabbaBoy v0.3.0, the named generated fixtures, source and relocated installed consumers, and local macOS arm64. It does not establish hosted/CI, other-platform, hardware, retail-game, broad compatibility, RTC, CGB persistence, snapshot, or crash/power-loss behavior. The host envelope is test-only, and the selected injected failure is before rename.

The plan's fallback flags remain open: 18 unresolved spec-less assumption rows (plans 03-01: six, 03-02: six, 03-03: five, 03-04: one), three descriptor-less scope/ownership/qualification prohibitions, and the `DOC-03` unclassified fallback projection. They are not treated as passing checks or silently reclassified.
