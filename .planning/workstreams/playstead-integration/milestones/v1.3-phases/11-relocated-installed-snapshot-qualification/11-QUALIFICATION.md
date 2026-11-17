# Phase 11 Installed Qualification Record

**Final current-source qualification: passed.** The executed source and
canonical reports bind LibFuturo commit
`48006ffc7f894d433a8b6ef4d735463456deaaf7` plus build-input fingerprint
`sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`.
After those routes completed, docs/contract commit
`4505aed9d3e21395c9cb843e9a9325ff665d167e` was created; it contains only
documentation and contract-check content already present in the fingerprinted
tree and is not the executed source commit. Only metadata, digests, and
relative evidence references are recorded here; generated snapshot and save
payloads remain outside tracked artifacts.

## Exact source identity and selected tuple

| Identity | Qualified value |
|---|---|
| LibFuturo source commit | `48006ffc7f894d433a8b6ef4d735463456deaaf7` |
| Source worktree fingerprint | `sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa` |
| LibFuturo build ID | `sha256:9c23eb73b73c17e196f1f37a7c244bf48bea4ffdc2ea5449aec863dce8299598` |
| GabbaBoy | v0.3.0, `a3f3390451f9a893aa47475f15a722ada86daaa6` |
| GabbaBoy installed archive | `sha256:7ffbd027caf284feb03b2aa75a62992150ab7ca1e21d82249508b2e2196ad6fb` |
| Target | Darwin / arm64 |
| DMG fixture | 32,768 bytes, `sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a` |
| API / DMG behavior | 1 / 4 |
| Native state format / behavior | 1 / 1 |
| Snapshot adapter API / behavior | 1 / 5 |
| Toolchain | Apple clang 21.0.1; Darwin / arm64 |

## Source and canonical route results

- `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` — passed. The gate reported source 50/50, default-off 1/1, API 8 regression 9/9, and fresh-process 10/10. The Gabbaboy source report contains 35 route-specific passing result rows.
- `./scripts/check.sh` — passed configure/build, CTest 82/82, and required-results 95/95. It retained both Gabbaboy source and relocated installed reports, and all three relocated consumers passed.
- The source report is `build/check/source-route.report`, SHA-256 `f692a8a4f14d225adf89f94f1f5e273e3da542dc5ebbd3e62af557e3f9891f6a`. It binds the exact commit/fingerprint above, API/behavior 1/4, build ID, generated fixture, target, and source archive identities. Its identity record is `build/check/source-route-report-identity.txt`.

## Relocated installed result

Installed report:
`build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-route.report`

The report SHA-256 is
`1b720c0761ba8377d64ab0f076c000cec548509186adf78c6e38825d95c272ef`.
It binds the same LibFuturo commit/fingerprint, GabbaBoy v0.3.0 source, fixture,
Darwin/arm64 build, and API/behavior revision 1/4. The relocated package
resolution record identifies the imported GabbaBoy archive as
`sha256:7ffbd027caf284feb03b2aa75a62992150ab7ca1e21d82249508b2e2196ad6fb`.
The report also binds the LibFuturo archive
`sha256:1bada39c25f1921cf275ec3681982d8f2b45274f9b064fc8c86f0decf5f31087`,
LibFuturo package config
`sha256:6bfd59e2888cb9c02725f7a233478713f4b637e817f0a7eea9f99d8a9047711c`,
GabbaBoy config
`sha256:98dd8abca594cee35ed006a6ff8cee31a5dcd5a397a355ef3930fca39d419322`,
and installed consumer executable
`sha256:c3415998ad6b354801c144f48059e0b8c236b723a1d229406c6cf2b7685a8b22`.

The report records `route_status=passed`, a 20-second downstream stage,
33/33 installed cases, and successful outside reads plus denied child reads
for checkout, build, and original staging. JUnit and inventory each contain
33 tests; JUnit reports zero skips and zero failures. The six snapshot cases
all passed: replay, capture, refusals, oracle controls, save restart, and save
oracle controls.

Relative evidence references are retained beside the report:

| Evidence | Relative path | Report-bound SHA-256 |
|---|---|---|
| Installed CTest log | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-consumer.log` | `78a03a52475627bf6a60bcd80f60e0ceba9b5513fe693cdcda72df501a64448c` |
| JUnit | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-consumer.junit.xml` | `40182eb3288c10d137b49e510554dc51ef82d03a9d0ae2765a9823e9c4fe4e9` |
| Test inventory | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-consumer.inventory.json` | `fed7ba3f868bcafe366ac159157a5ccedde8ad8dfb3efbac39d813add9a1f559` |
| Process facts | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-consumer.process-facts.txt` | `7b26a8a93e63e87ea4de0b69509e2976f39f0c1ef7ee03351032e97b54a3418f` |
| Package resolution | `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/package-resolution.txt` | `302392fd1eb07ad4c43db9e7f905dfba0f9e5fae7b5e0a7101224a14a57b2888` |

Canonical summaries are retained in `build/check/ctest-output.log` and
`build/check/required-results.tsv`. The report and identity record bind the
installed executables and package configs; no raw snapshot or save payload is
stored in these durable evidence files.

## Current evidence

- `ctest --test-dir build/gabbaboy-snapshot-phase9 --output-on-failure --no-tests=error -R '^(gabbaboy_result_controls|contract_traceability)$'` — passed 2/2 after the revision-4 generator and documentation corrections.
- The source gate `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` — passed on source commit `48006ffc7f894d433a8b6ef4d735463456deaaf7` plus fingerprint `sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`.
- The canonical gate `./scripts/check.sh` — passed on the same source identity, including the relocated installed suite.
- The revision-1/4 installed report, package/config/executable digests, JUnit, inventory, and process facts are retained at the relative paths and hashes above. The later docs-only commit `4505aed9d3e21395c9cb843e9a9325ff665d167e` is not described as the executed source commit.

## Qualification boundary

The qualified support scope is the generated `gabbaboy-dmg-v1` /
`gabbaboy-dmg-default` DMG MBC1 route on Darwin/arm64, pinned GabbaBoy v0.3.0
revision `a3f3390451f9a893aa47475f15a722ada86daaa6`, with API/behavior 1/4,
native state 1/1, and snapshot adapter 1/5. This evidence does not qualify
Playstead cutover, mGBA interchange, other cartridges/cores/targets, portable
state, crash/power-loss recovery, hardware, or release publication.
