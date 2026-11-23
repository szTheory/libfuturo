# Phase 10 final canonical route

**Result:** `canonical-api7-api8-browser-route-pass` — local evidence for one isolated worktree snapshot.

## Source and runner identity

- Command: `scripts/check-browser-host-worktree.sh all`
- Checkout HEAD: `aec85b889c6a8cc6952cd3f72fbc1f6969505a31`
- Synthetic snapshot commit/tree: `fd1cca14e730ffd1def248ab08e9ce4a1c3c14c6` / `f61775ce9283bad0412864520d55e3812fbbf1bf`
- Snapshot kind: `worktree-snapshot`; the synthetic commit is not a hosted source commit.
- Outer runner: local macOS arm64. Docker daemon: Linux/aarch64. Build/browser container: Ubuntu 24.04.5 x86_64, requested and resolved as Linux/amd64 through emulation.
- SDK: `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`.

## API 7 package and consumer

- Muhtari `0.10.0`, source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, API 7 / ABI 1 / behavior 6.
- Profile/configuration: `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default`.
- Generated fixture: `generated-muhtari-a78-api7-v1`, 16,512 bytes, SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`.
- The consumer compiled using installed public headers and linked both archives from the relocated prefix. It passed all 16 input cases and the guest-visible Reset/Select output oracles. API 8 and PAL identities/configurations were refused; media copy and snapshots were reported unsupported; the active session continued after refusal.
- Isolation was verified in a separate SDK container. Only the relocated package and copied consumer source were read-only mounts; consumer build/output were writable mounts. The checkout path had no mount and no contents, and package build/staging paths were absent. Compile and link commands resolved headers and archives from the relocated package.
- API 7 build ID: `sha256:b5375a43dbdf8ce2496d74de8bb2c4b5b2d30a4f783a480e9001bda7a3d88584`. Config SHA-256: `e65a753b26ad7e801349ba3eed501e7d0e78f6cc84a8f7421cf258cc8810031e`; Web archive SHA-256: `d4c2e5b16decacfa2f289865cd9980e801ed3eab5a9fee96b19ca3082e125ca9`; core archive SHA-256: `24077869d44d223f744ac06204ccd7029199bbc3a1ef79dd1eefca6eb523f2f4`.
- API 7 report SHA-256: `b6fa01d9f4ee893fd125d20cbde2ff24b849486d6d9a0df7d8d7101db94fe7e1`.

## API 8 browser regression

- Muhtari `0.12.0`, source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8 / ABI 1 / behavior 6.
- Profiles/configurations: NTSC `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic` and PAL `muhtari-pal-v1` / `muhtari-pal-joystick-default`.
- Chrome for Testing `157.0.8103.50`, Linux/amd64 archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`. The SDK image and browser archive were verified cache hits. Apt runtime package versions were recorded as installed and unpinned; they are not claimed as pinned.
- All eight scenarios passed on attempt one: `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, `host-saves`, and `host-ui`.
- Finalized qualification timing records 74.181 seconds of serial scenario execution and 213.491 seconds total under the nested timing model. Nested build/setup/scenario durations must not be added to the total.
- API 8 consumer report SHA-256: `81b61adfd709b04542422d12cf83949719d4c1a61e16b3436f9774f7c95b91b1`; qualification report SHA-256: `c3aeb87205ce0e0d2cf20b6c3e7f45595aece59defdd807bb37314fd04524c83`; canonical route report SHA-256: `f95df2994a2176a03e332f6ba1b65b8482c5d5f6ad280a1d8ddfc5b7e74bcbb1`.

## Contracts, boundaries, and retained evidence

- API 7 package/profile contracts passed 10/10. Browser contracts passed 359/359 and browser workflow checks passed 7/7. Shell syntax and `git diff --check` passed for the changed browser scripts and contracts.
- The full combined workflow contract invocation still reports the pre-existing unrelated native script digest mismatch: current dirty `scripts/check.sh` SHA-256 `a30982ecd679285c46b8a3afdaab817cfd255271b00b6d905a73e92a7436f740` versus expected `7a737aef3027a1246a0caec1e3ae309aec0b6194bb940b4c25e2490c711a86ce`. It was not changed or masked; browser-specific assertions pass.
- Hosted CI qualification remains **pending**. The validator implementation and its authorized-ref policy are covered separately in [hosted ref policy evidence](10-hosted-ref-policy.md); no hosted run was dispatched because the synthetic local snapshot is not an authorized remote ref binding.
- Firefox remains stopped at its single v2.2 attempt (`v2_2_attempts: 1`, `retries: 0`). No retry or API 8 one-button substitution occurred. Native Linux, hardware, and release qualification were not run.
- Full generated reports and logs are preserved under [the final local evidence directory](../../../../../../../build/browser-host-worktree/all-20261121T055005Z-16519/). The API 7 report is `api7-package/consumer-report.json`; API 8 aggregate and nested scenario evidence are under `api8-browser/`.
- No Git commit was created because repository metadata is read-only in this session. The phase files and local evidence remain in the shared worktree; unrelated dirty changes were preserved.
