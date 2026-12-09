# Phase 2 Codebase Patterns

This map records the closest existing implementation seams for the selected
Phase 2 scope. It is planning guidance, not an assertion that the proposed
files have already changed.

## Product and bundle identity

| Candidate file | Role and data flow | Closest existing pattern | Planning guidance |
|---|---|---|---|
| `src/macos-host/CMakeLists.txt` | Builds the macOS app and writes its product name, bundle identifier, executable, and copied resources into the app bundle. | Current API 7 app target and its existing `LF_HOST_PAL_PROFILE`-conditioned configuration. | Keep one host implementation and pass a profile-specific product configuration into it. Preserve API 7 defaults exactly; add a separate PAL bundle identity and executable. Avoid duplicating the host source list or linking both API revisions into one target. |
| `tests/installed-macos-host/CMakeLists.txt` | Builds installed-package host tests and the app smoke targets. | `EXPECTED_INSTALL_PREFIX`, package identity assertions, profile-specific PAL test targets, and app bundle registration. | Extend the existing profile option so PAL identity and API revision are explicit. Assert resolved libraries, headers, and package configs are under the expected prefix. |
| `tests/installed-macos-host/check-product-boundary.py` | Inspects the built app bundle, Info.plist, resources, and payload inventory. | Existing API 7 identity, notice, and no-content negatives. | Parameterize the expected identity or add a PAL-specific contract while retaining API 7 checks unchanged. Include explicit negative controls for missing notice, wrong bundle ID, and game content if they can reuse the existing checker cheaply. |

## Installed consumer and lifecycle proof

| Candidate file | Role and data flow | Closest existing pattern | Planning guidance |
|---|---|---|---|
| `scripts/check-macos-player-pal.sh` | Validates the pinned API 8 cache/prefix, emits a generated fixture, configures the host, and runs focused PAL CTests. | `--configure`, `--tests`, `--build`, `--docs`, and `--emit-fixture` modes. | Keep fetch disabled and the pin explicit. Add a narrowly named moved-prefix mode or helper that stages only the existing installed package, blocks original-prefix fallback, configures once, and records where every imported library resolved. Label this as product-host relocation evidence, not canonical source identity. |
| `tests/installed-macos-host/CMakeLists.txt` | Discovers the installed package and registers the installed-host CTests. | Prefix-confined `find_package`, ambient redirect refusal, API revision checks, and expected test result strings. | Reuse this contract against a newly staged prefix. Do not add another independent package discovery abstraction. Keep PAL and API 7 registrations isolated. |
| `tests/installed-consumer/muhtari_pal.c` and `tests/installed-consumer/muhtari_pal_oracle.h` | Produce the generated PAL diagnostic and compare public API output to literal expectations. | Existing API 8 consumer checks for profile metadata, output frames, input, refusals, and failure preservation. | Reuse the independent oracle and generated fixture; do not reproduce core-level assertions in a new app test. Product-host tests should prove the app/package boundary and rendered output. |
| `tests/installed-macos-host/run-native-smoke.sh` and `native-smoke-supervisor` | Launches an app bundle with test arguments, observes the test result, and confirms exact-instance termination. | PAL production-view smoke and API 7 lifecycle cases. | Reuse the bounded supervisor protocol. Add only product-identity or relocation evidence the existing result format does not carry. Keep launch/teardown app tests out of concurrent runs. |
| `tests/installed-macos-host/LFHostTests.m`, `LFDisplayTests.m`, `LFHostAudioTests.m`, `LFInputTests.m`, `LFHostTimingTests.m` | Exercise session, raster, audio, controls, and cadence at host seams. | Phase 1 PAL targets `host_pal_session`, `host_pal_timing`, `host_audio_pal`, `host_display`, and `host_pal_controls`. | Reuse current tests when behavior is unchanged. Add product-boundary tests only for claims not covered by existing host behavior tests. |

## Notices and user-facing contract

| Candidate file | Role and data flow | Closest existing pattern | Planning guidance |
|---|---|---|---|
| `src/macos-host/MUHTARI-PALETTE-NOTICES.md` | Notice source copied into an app bundle. | Existing palette provenance and approximation notice. | Include the notice in both relevant package contracts as needed; do not copy a second edited version. |
| `docs/native-macos-host.md` | Documents API 7 and PAL controls, limitations, and evidence. | Existing PAL section and API 7 product guide. | Keep the API 7 guide intact, update only claims that the final app bundle or new qualification actually establishes, and retain explicit palette/hardware/game limits. |
| `scripts/check-macos-player-pal.sh --docs` and `scripts/check-macos-player.sh --docs` | Fast prose contract checks. | Grep-based documentation checks with no new dependency. | Add missing notice/identity/content assertions to a better bundle checker rather than making the prose checker a fragile substitute for bundle inspection. |

## Native workflow integration

| Candidate file | Role and data flow | Closest existing pattern | Planning guidance |
|---|---|---|---|
| `.github/workflows/native.yml` | Runs the macOS native build and existing API 7 regression route. | One `macos-15` job with `contents: read`, bounded timeout, canonical project checks, and API 7 player checks. | Add the PAL route to this native job only after provisioning its API 8 dependency on macOS. Build/install the dependency once; run only the PAL-specific host group, not a second full API 8 core suite. Keep API 7 checks intact and preserve read-only permissions. |
| `.github/workflows/muhtari-api8-linux.yml` | Runs canonical API 8 core qualification on Ubuntu. | Separate Linux source/relocation job. | Keep it as the canonical core route. Its Linux artifacts are not macOS arm64 host inputs; do not add cross-platform artifact transfer unless platform and package identity are explicitly verified. |
| `scripts/check-macos-player.sh` | Existing API 7 product build/check entry point. | `--build`, `--tests`, and `--docs` modes. | Preserve its user-facing behavior and test route as the API 7 regression control. Avoid silently changing its default package or installing the PAL product from this command. |

## Cross-cutting constraints

- Prefer the existing CMake and shell entry points over adding a dependency or a new generic packaging framework.
- Use a clean temporary moved prefix and package-path assertions; a successful run against the original cache alone does not prove relocation.
- Make the quick syntax/documentation/configuration checks run before native app/audio tests. Keep test commands explicit and use the same local entry points from CI where possible.
- Local timing records show the focused PAL host unit/integration targets complete quickly, while the visible app smoke is the main local PAL test cost. There are no hosted timing records; do not introduce caches, sharding, or concurrency based on speculation.
- Keep canonical source identity, hosted ref/workflow mapping, and release readiness as separate gates. No Git operation is permitted in this session.

---

*Pattern map synthesized from the bounded GSD pattern-mapper checkpoint and Phase 2 codebase research; the delegated mapper did not produce a saved artifact within its bounded handoff.*
