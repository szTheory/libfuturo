# GabbaBoy Phase 03 Local Qualification

## Qualification boundary

These results are from the final relevant local source on **Darwin/arm64**. The route reports bind to source commit `465118e97a81fd7ba829a390a22afb9050036b7a` plus GabbaBoy build-input fingerprint `sha256:a31b389acb235a7f8764daadeaaa40eb01892bc9c6af38abb227631168038c67`. The selected core is GabbaBoy v0.3.0, source revision `a3f3390451f9a893aa47475f15a722ada86daaa6`.

The DMG content is a 32,768-byte generated cartridge with SHA-256 `50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`. The separate generated battery fixture is 32,768 bytes with SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`; the exposed battery span is the exact 8,192-byte `mbc1-battery-ram-v1` medium. The source and installed reports also bind the ROM-only compatibility fixture (32,768 bytes, SHA-256 `50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db`) and CGB compatibility fixture (32,768 bytes, SHA-256 `ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac`). The CGB route remains ROM-only.

## Final canonical results

| Command | Result | Retained evidence |
|---|---|---|
| `bash scripts/check.sh` | Exit 0; 60/60 CTests passed; required-result validation reported 73/73 passed. CTest elapsed 217.00 s. | `/tmp/libfuturo-gabbaboy-03-04-check-final4.log`; `build/check/ctest-output.log`, `ctest-results.junit.xml`, `ctest-inventory.json`, `ctest-process-facts.txt`, `required-results.tsv`, and `verification-identity.txt` |
| `bash scripts/check-muhtari-api8.sh` (run after the first command completed) | Exit 0; 17/17 CTests passed; source and installed required rows passed. CTest elapsed 85.46 s; script recorded configure 1 s, build 1 s, install 0 s, CTest 86 s. | `/tmp/libfuturo-gabbaboy-03-04-api8.log`; `build/muhtari-api8/evidence/api8-20261113T232238Z-36616/` |

The full local route retains optional/default-off package checks, GabbaBoy DMG and CGB paths, API 7, Muhtari, Nesturbator, installed-package relocation, native macOS host checks, negative controls, and process cleanup checks. The hosted current profile appears as `unsupported` in the required-result inventory; it was not run or qualified. No CI topology, cache, dependency, hosted workflow, or release setting was changed.

### GabbaBoy source and installed pair

The final source report is `build/check/source-route.report` (SHA-256 `e2a7027e420fe9d995ab4445803c674f01fdc6c8502ad9e64e0c8ebf801f0ff8`). The installed report is `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RxDZlbLi/installed-route.report` (SHA-256 `f793a80b521e49ead715199df24c1cf86f3b9f3453813eaf0e389b03c8bd44e5`). The pair agrees on source commit, source fingerprint, pinned core, profile/configuration, fixture identities, media identity/extent, target, and build ID. It records 15 unique source consumer tests and 14 installed consumer tests.

- Source CTest facts: exit 0, signal `none`, timeout `no`; consumer executable SHA-256 `7c0ac1619a6514e4686533f991e7483672392479c5d8a0802d765cc82d9891ec`.
- Installed CTest facts: exit 0, signal `none`, timeout `no`; installed consumer executable SHA-256 `efbe26657b855ce5600b25bdcf0204f5f2f7e5ecf4250895c32deb1e27444b28`.
- Required-results inventory: `build/check/required-results.tsv`, SHA-256 `a86b14c5d22b0d897765f5b028464ad3a4d6ad442338d501f851e65378b814f2`; both `source_gabbaboy_dmg` and `installed_gabbaboy_dmg` are required and passed.
- Report-owned source CTest log/JUnit/inventory hashes and installed CTest log/JUnit/inventory/process hashes are recorded in the corresponding route reports. Overall verification identity records the final battery source/installed fresh-process report references and their hashes.

The route proves exact 0→1 guest progress, fresh-process import of byte 1 before positive work, continuation to byte 2, exact media copy, malformed/foreign envelope rejection, and preservation of the prior selected save and acknowledgment for the injected pre-rename failure. These are generated-fixture and orderly process-restart results only.

### Independent Muhtari API 8 compatibility pair

The API 8 evidence directory is `build/muhtari-api8/evidence/api8-20261113T232238Z-36616/`. The source and installed reports have SHA-256 `2e42346804fbf43123099bba4c5abbc7b0725135a20da9e35ef5105c1402ccdf` and `8e1e89f4002b0d4bfeebdbe21e7033a1c57d38400786f253753ddc14a6bf4a1a`; its required-results TSV has SHA-256 `2e7de901265eb2d7ac40341d6dd3119bbb1a2dc257abb50aeee5aacd1c2eea68`. Both routes bind to source commit and fingerprint above, Muhtari API 8 / ABI 1 / behavior revision 6, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, and generated 16,512-byte fixture SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`. Both CTest process records show exit 0, signal `none`, and timeout `no`.

## Focused checks and review

Before the long routes, the 8-test battery/refusal/restart/envelope/oracle and evidence-control CTest selection passed (4.22 s). The final evidence preflight passed 5/5, including installed consumer, package modes, result controls, verification identity fields, and required-result controls (17.32 s). After the bounded scratch-input correction, `gabbaboy_package_modes` passed 1/1; the result-control CTest passed 1/1 after the final build-ID attribution correction. The exact long-route outputs remain in the artifact owners listed above.

The review disposition and resolved findings are in [03-REVIEW.md](./03-REVIEW.md). The only test-harness correction needed to finish the route was adding the missing fixture helper to the package-mode scratch inputs. No generated ROM or save bytes were added to version control. This work produces no user-facing application bundle.

## Limits and unresolved fallback records

This qualification applies only to pinned GabbaBoy v0.3.0, the named generated fixtures, source and relocated installed consumers, and local macOS arm64. It does not establish hosted/CI, other-platform, hardware, retail-game, broad compatibility, RTC, CGB persistence, snapshot, or crash/power-loss behavior. The host envelope is test-only, and the selected injected failure is before rename.

The plan's fallback flags remain open: 18 unresolved spec-less assumption rows (plans 03-01: six, 03-02: six, 03-03: five, 03-04: one), three descriptor-less scope/ownership/qualification prohibitions, and the `DOC-03` unclassified fallback projection. They are not treated as passing checks or silently reclassified.
