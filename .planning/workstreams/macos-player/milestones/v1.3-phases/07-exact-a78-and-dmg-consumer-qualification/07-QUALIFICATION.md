# Phase 07 — Local A78 and DMG API 7 Qualification

The December 6, 2026 refresh passed the public source and relocated installed-consumer routes for Muhtari A78 and GabbaBoy DMG. Both builds used the current working tree. The base revision and selected build-input fingerprint together identify the tested inputs.

## Bound source and target

- LibFuturo base revision `621411def5e40d03318d14dd1509221a468978ec`
- Selected build-input fingerprint: `cec338fe013184455d1cd5dae18fd8fc29908a92625f7655258d19142d678e51` over `CMakeLists.txt`, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/`; both route fingerprints match and the validator recomputes this digest from the current checkout before passing.
- Target: Ubuntu 24.04 x86_64 in the pinned local `linux/amd64` Docker image under emulation on the `linux/aarch64` Docker Desktop daemon, using the `desktop-linux` local Unix context. Relocated consumers run network-disabled with a read-only root and only the moved package, fixture allowlist, and run-owned output mounts.
- Toolchain: CMake/CTest 3.28.3, GCC 13.3.0, Ninja 1.11.1, Git 2.43.0. Exact local image, package inventory, versions, and source/relocated package metadata are in the linked run evidence and JSON report.

The source build uses the pinned public core sources and records their exact revisions. Hosted CI, native Ubuntu desktop/window/picker/audio, hardware, DMG save-file lifecycle, and snapshot lifecycle were not run.

## Exact profile results

| profile | core source | fixture bytes / SHA-256 | source tests | relocated tests | consumer SHA-256: source / relocated |
|---|---|---|---:|---:|---|
| A78 — `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default` | Muhtari 0.10.0, `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | 16,512 / `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256` | 4/4 passed | 4/4 passed | `7b06e182a5a6f9135c59bb1464656d578e0b0b71937c49a6f06b89354f34ff71` / `7c6d218e0651b85d0d2caa06d334deb2f957c9bdcdb1a8f9f51242711270e529` |
| DMG — `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` | GabbaBoy 0.3.0, `a3f3390451f9a893aa47475f15a722ada86daaa6` | 32,768 / `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a` | 7/7 passed | 7/7 passed | `df6bc8a0f4e0ad018d3985ef7d834dc68de99b282faefab99bc6b6978a9247c3` / `99b6e2376903260c93ff3b6046d56c861b623c87f7d62e07b900507cf3ce08c9` |

The source and relocated routes match fixture bytes and hashes, complete linked archive-name/hash maps, and the installed CMake package-metadata manifests. The report also binds the source commit, selected build-input fingerprint, fixture-builder/oracle source digests, toolchain, both consumer binaries, exact CTest inventories, and each route's JUnit/log evidence.

## Media and capability boundary

- A78 default `lf_copy_media` and `lf_import_media` both return `LF_UNSUPPORTED`; the copy destination and `lf_media_info` remain untouched. The same assertion passes from source and the relocated package.
- DMG media copy/import passes only for the generated 32 KiB cartridge, identity `gabbaboy-dmg-mbc1-battery-v1`, with an 8 KiB media extent. The exact source and relocated tests also reject mismatched identities/extents and other unsupported cases. This proves in-memory cartridge media behavior, not a host save-file lifecycle.
- All eight declared capabilities are queried for both profiles. DMG snapshot capability is reported supported, but snapshot size/capture/restore lifecycle is not part of Phase 7. Muhtari A78 reports snapshot unsupported. Hardware video and concurrent use report unsupported for both profiles; custom allocators and all snapshot operations are out of scope.

See [the 11-row API coverage matrix](07-COVERAGE.md) for the source/relocated test mapping and explicit opt-outs.

## Evidence and safety limits

- [Machine-validated qualification report](07-QUALIFICATION.json) — passed identity validation and rejected ten deliberate identity, preflight target, result, and latest-attempt contradictions.
- [A78 run evidence](evidence/linux-api7-a78-20261206T172720Z-33327/)
- [DMG run evidence](evidence/linux-api7-dmg-20261206T172804Z-72100/)
- [November 22 historical machine report](evidence/07-QUALIFICATION-2026-11-22.json)

This phase did not launch Chrome or touch the macOS Keychain. Browser-host v2.3 remains open at its native Chrome/UI evidence stop while Keychain prompt attribution is unknown. Firefox v2.2 remains at its one-attempt stop with zero retries. NES receipt gating, Playstead pause, exact-source hosted binding, and all other existing safety stops remain unchanged.
