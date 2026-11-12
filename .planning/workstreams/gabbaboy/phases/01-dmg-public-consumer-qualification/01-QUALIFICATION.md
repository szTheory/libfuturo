# Plan 06 Qualification Record

**Outcome:** The selected GabbaBoy DMG profile passes the canonical local source and relocated installed-consumer checks, with the existing Muhtari API 7/default-off and API 8 NTSC/PAL routes passing on macOS arm64.

## Scope and identity

- LibFuturo source commit: `e3b06da215411579f9b290350d86dda9dce5de71`; the worktree was dirty, with build-input fingerprint `sha256:88cf5874a460b2f2b6652a210a844bfa4bdfe78b072bcd91cd5c29af4538dcbd` bound into the GabbaBoy source and installed reports.
- GabbaBoy: v0.3.0, source `a3f3390451f9a893aa47475f15a722ada86daaa6`, profile `gabbaboy-dmg-v1`, configuration `gabbaboy-dmg-default`.
- Generated project-owned ROM: 32,768 bytes, SHA-256 `50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`.
- Target/toolchain: macOS 26.6.2, Darwin arm64, Apple Clang 21.0.0, macOS SDK 26.5, CMake 4.4.3, CTest 4.4.3.
- The existing API 8 regression used Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, with `muhtari-ntsc-v2` and `muhtari-pal-v1`. API 7 retained v0.10.0 at `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`.

## Executed checks

| Command | Result | Evidence |
|---|---|---|
| `bash scripts/check.sh` | Pass: 51/51 CTests, 64/64 required results. The source route ran seven GabbaBoy checks; the moved installed package ran six consumer checks. Existing core, default-off, negative-control, snapshot/save, macOS host, and cleanup checks remained green. | [canonical evidence](evidence/plan06-canonical/); run `libfuturo-relocate.OxkVfQ` |
| `bash scripts/check-muhtari-api8.sh` | Pass: 17/17 CTests; source and relocated installed NTSC/PAL routes both qualified. | [API 8 evidence](evidence/plan06-api8/); run `api8-20261112T184623Z-48925` |
| `ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_native_route_contract$' --output-on-failure --no-tests=error` | Pass: the current API 8 source tuple is accepted by the generic relocation helper and the obsolete tuple is absent. | Included in the full 17/17 API 8 run. |
| `sh -n tests/installed-consumer/relocate-consumer.sh` and `git diff --check` | Pass. | Final scoped checks. |

The canonical check used the existing local workflow and job topology; no hosted CI run was made. The API 8 run reported configure 1 s, build 1 s, install 0 s, and CTest 90.48 s. The canonical CTest stage took 257 s; configure and required build took 2 s and 4 s. The other canonical relocated save/snapshot routes took 36 s, 25 s, and 24 s. These timings do not identify a hosted CI bottleneck or justify changing its topology, caching, or sharding.

## Bound evidence hashes

Canonical evidence files are preserved in `evidence/plan06-canonical/`:

- Source report: `5bd1e90cfe2b2bae42dbfd1067647dd64e7e0462954146d11e17c8adfc9fc252`.
- Installed GabbaBoy report: `073e2a8fb449db1bed04c8e8cd2c224bab2172b9fbcfb32bc4a52ca1900ab0bb`.
- Required-results manifest: `407619a0d1eb3546a069ed5270d7394f9035c44e37bde589e7d5004e1a73c972`.
- Canonical verification identity: `d65003a73bc463fc80a87fa23a6bd3515aebe7bcc5e0545a274e36fda039844b`.
- CTest log, JUnit, and inventory: `a32266e653a4bd3e6a40de21acb9fdbfa5caa585c55a0058615fbf96ed762119`, `8b7ff4d73b0961042f299f8660d703119a7a912a38bcc2b78209976bc6bfb6ce`, and `babb5e27c0e70e80ace6b0d776aa564cacc297486d9a5c53655f43f442e36104`.

API 8 evidence files are preserved in `evidence/plan06-api8/`:

- Source and installed reports: `93bf3473b8189e52699a83029f753e187a861deb9376c1b1944882a54b63a9f0` and `745218e4cbd897f7707230791921de92469bc97f5fe5e268aa866eb7d04ea0dd`.
- Required-results manifest: `2654035dd4efe244b93480aacc976d0e373bd2bc5ef7372fb8a6ddb057c6e375`.
- Source and installed JUnit: `a07a7c47be8e25fc4c84c38d813fe5dad6cfc0b9fd3ffe91d57967ac349ff895` and `07c1283c4a60d06ef449f2dfc8ea5f2fb46be697b1a8c6b2659896d4240fc4db`.
- Both reports bind source fingerprint `sha256:88cf5874a460b2f2b6652a210a844bfa4bdfe78b072bcd91cd5c29af4538dcbd` and build fingerprint `sha256:cac1d36e6135f89f512533ebe764fc12ecdb2b292ce5e57e7af90d86bd0b64f6`.

## Review, limits, and release disposition

The combined Plan 05/06 code review is clean. Its one warning about a stale API 8 tuple in the generic relocation script was corrected to v0.12.0 / `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, covered by the API 8 route contract, and re-reviewed as resolved.

Qualification is limited to the generated ROM and local macOS arm64 source/installed routes. It does not establish broad retail-game or hardware accuracy, CGB, persistence, snapshots for GabbaBoy, Linux/Windows/browser support, or hosted CI. The package is an SDK/static-core package and contains no user-facing macOS app bundle. There is no Applications install or launch smoke to perform, and no software release, tag, or publication is selected by this qualification.

No maintainer UAT is assigned; the deliverables have automated public-consumer, package-isolation, independent-oracle, refusal, and negative-control evidence.
