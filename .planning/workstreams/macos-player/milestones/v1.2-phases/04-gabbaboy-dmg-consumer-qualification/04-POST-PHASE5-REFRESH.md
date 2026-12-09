# Phase 4 Current-Source Refresh

**Result: PASS** for the selected generated DMG MBC1 battery route on macOS arm64. This refresh was run after the Phase 5 player changes so the Phase 4 gate reflects the same effective LibFuturo source tree used by the current player build. The original [qualification](04-QUALIFICATION.md) remains the historical Phase 4 record; this addendum records the newer source identity and results.

## Identity

- LibFuturo commit: `cef893e39ad5e4c5aa9b09bf37059b12bf1f2883`
- Effective source fingerprint: `sha256:b68cc1e2a1a869bde0bde3f96a55d848d616940571f69c45215b6b508c786378`
- Platform/toolchain: Darwin arm64, macOS 26.6.2, Apple clang 21.0.0, SDK 26.5
- GabbaBoy: `https://github.com/szTheory/gabbaboy.git`, revision `a3f3390451f9a893aa47475f15a722ada86daaa6`, version 0.3.0, clean checkout
- Profile/configuration: `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`; Muhtari API 7; Debug arm64
- Source consumer build ID: `sha256:dd3e3a24a425d0201a82444a92ee9edf9dddeeee98ef6db2aaca157c0f84c809`
- Source consumer executable: `df87703a9dd71a55c4dfc18426831aa422b8725117d785961503d17839cc4a0e`, arm64

The full configure, installed archive/configuration identities, and source executable hash are retained in [`source-build-identity.txt`](../../../../../build/macos-player-qualification/libfuturo-macos-player-v1.2-refresh.qLibcN/source-build-identity.txt). Recomputing the source fingerprint after the routes returned the same commit and fingerprint.

## Fixture and consumer evidence

The generated battery fixture is 32,768 bytes with DMG flag `$00`, cartridge/ROM/RAM tuple `$03/$00/$02`, 8 KiB battery RAM, no RTC, and SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`. An independent byte check passed.

| Boundary | Result | Evidence |
|---|---:|---|
| Focused source consumer | 3/3 passed, 0.39 s | `gabbaboy_source_session`, `gabbaboy_source_battery_media`, `gabbaboy_source_input_stop`; source log/JUnit/inventory hashes: `176354a967ca9cb2d50783ede223fe91847eb82a7e4abd5c81b694a876fff19e`, `db68ae9db5483e5551f40f3af471a653e2a68dbc9cb1a38d494c479dd714d01d`, `ac677808386d887b9dfdc3051e11373c70844653e9803287e1e402a0430432c1` |
| Oracle, package, and result controls | 4/4 passed, 43.73 s | `gabbaboy_source_oracle_controls`, `gabbaboy_source_battery_oracle_controls`, `gabbaboy_package_controls`, `gabbaboy_result_controls`; the evidence mutation matrix took 35.97 s. Logs/JUnit/inventory hashes: `a10c2a3c68ced4e01b3132363476669bdf1a07c2cb72f32c665e9449457e4e53`, `b861c624f9ef4958bfa451f58990e69fe2a668d62d542e539e6a412830abc1bd`, `0835d105a1701cf72d01dbaeeab14d87ec6b812edae6e828741338a7f2203827` |
| Relocated installed consumer | 41/41 passed, 31.52 s | Exact current-source report accepted by `cmake/ValidateGabbaBoyResults.cmake`; checkout, source build, and original stage reads were denied in the downstream child. Report SHA-256: `cd87c9ca72d67f81cc2834a9c40e10d16dab19e0300f6db75d5ae18956aaffb8` |

The source checks observe literal 160×144 video and signed stereo PCM, DMG inputs and STOP behavior, and MBC1 battery RAM checkpoints, restore, and continuation. The relocation report binds the same source commit/fingerprint, profile, configuration, build ID, fixture, and package. Its installed consumer is independently built for arm64 and has a different executable hash from the source consumer.

## Retained raw evidence

All paths below are repo-relative and under ignored `build/` output:

- Run root: `build/macos-player-qualification/libfuturo-macos-player-v1.2-refresh.qLibcN/`
- Source route: `source.log`, `source.junit.xml`, `source.inventory.json`
- Controls: `controls.log`, `controls.junit.xml`, `controls.inventory.json`
- Relocated route: `installed-route.report`, `installed-route-report-identity.txt`, `installed-consumer.log`, `installed-consumer.junit.xml`, `installed-consumer.inventory.json`, `installed-consumer.process-facts.txt`, and `package-resolution.txt`
- The current-source installed-route validator is `validate-installed.cmake`; it passed against the retained report and copied artifact set.

The moved package's `liblibfuturo.a` SHA-256 is `0ea3fc5e47c329caf07395ac65ac5202b22f0a1037f29ea6f3b8c64148b10a9d`, GabbaBoy archive is `e96b67d51ba93b1ede2ce51bbc29b4b0bfc3ef8c124ebe75b4d8432bb337fe2e`, and the installed package identity is `gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:e96b67d51ba93b1ede2ce51bbc29b4b0bfc3ef8c124ebe75b4d8432bb337fe2e`.

Scope remains the generated selected DMG software profile on macOS arm64. This evidence does not establish CGB support, named-game compatibility, physical hardware behavior, other platforms, or release readiness.
