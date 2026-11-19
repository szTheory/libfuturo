# Roadmap: libfuturo macos-player

## v1.0 — Native macOS A78 Dogfood App

**Workstream:** `macos-player`  
**Selected:** 2026-11-12  
**Status:** In progress

Deliver one product-owned macOS arm64 app using the existing `muhtari-ntsc-v1` host behavior. The maintainer selected A78 after comparison with GabbaBoy DMG; host generalization for DMG is deferred. Local implementation and verification can proceed while exact-source hosted qualification and Apple distribution credentials remain unavailable. GSD milestone v1.0 is separate from the conditional first software release target `0.1.0`.

**Maintainer update (2026-11-16):** A successful local `./scripts/check-macos-player.sh --build` now updates `~/Applications/LibFuturo.app` for immediate dogfooding. CI skips the install, and updates defer while the app is running. The home directory is resolved at runtime; account-specific paths and names are not stored in the repository. This ad-hoc development install does not satisfy the separate signed/notarized release gate.

## Phases

- [x] **Phase 1: Product A78 Playback App** - Run caller-supplied A78 content through production-owned host code with the existing controls, presentation, audio and recovery behavior. (completed 2026-11-12)
- [ ] **Phase 2: Verified macOS Release and Dogfood Install** - Qualify the production bundle and exact release artifact, then publish and install only after source and Apple distribution gates pass.

## Phase Details

### Phase 1: Product A78 Playback App

**Goal**: A macOS arm64 user can run a locally built product app, open their own A78 content, play through the selected Muhtari NTSC host and recover from errors without exposing the test harness's controls.
**Depends on**: Nothing (first phase; reuses the existing installed Muhtari host)
**Requirements**: APP-02, HOST-01, HOST-02, INPUT-01, VIDEO-01, AUDIO-01, LIFECYCLE-01, DOC-01
**Success Criteria** (what must be TRUE):
1. The production app opens caller-selected A78 files through its picker and `muhtari-ntsc-v1`; canceling the initial picker leaves it idle, while canceling a replacement picker preserves the active session. Empty, unreadable, non-regular, truncated, over-limit and rejected inputs yield accessible bounded feedback and allow retry, without copying content into app-managed storage or logging private paths/content.
2. Port 0 responds to Arrow keys and Space, and port 1 to W/A/S/D and F with the existing layout behavior. Held input clears on view, window and app focus loss; input is sampled immediately before serialized guest advancement and unmapped keys do not reach text handling.
3. The production view presents the 320x242 raster using aspect-preserving nearest-neighbor scaling and letterboxing. Profile-valid PCM reaches the native audio path; the accessible mute control changes output gain while guest work continues.
4. Replacing content, closing, quitting and recovering from a failed load stop new guest work, drain admitted work and release owned resources exactly once. Errors remain recoverable within the documented lifecycle; no bounded shutdown or containment is promised for a hung trusted in-process core.
5. The production executable has no test-only fault injection, evidence/progress output or forced-shutdown CLI controls. User guidance describes opening private A78 files, both control ports, mute, the approximate palette, macOS arm64 scope, and absence of saves/snapshots, without named-game or broad compatibility claims. Any retained user-facing content CLI uses the picker's validation path.
**Plans**: 3/3 plans complete
- [x] 01-01-PLAN.md
- [x] 01-02-PLAN.md
- [x] 01-03-PLAN.md
**UI hint**: yes

**Planning guidance:** Resolve the smallest product/test split before implementation. Promote shared host implementation into a product-owned source/target; retain test drivers separately so tests exercise production code without shipping their controls. Do not duplicate the host or introduce a new framework, public API/ABI, mandatory runtime dependency, additional core or profile. A local development bundle remains distinct from a public release; per the later maintainer request, successful local builds auto-update the personal dogfood copy in `~/Applications` without satisfying release gates.

**Required local evidence:** Preserve the canonical `./scripts/check.sh` SDK/profile and relocated-consumer route. Adapt focused content, input, timing, display, audio and lifecycle checks to the shared production implementation as it moves. Exercise the production view with independent generated-diagnostic pixel/geometry oracles, failure/retry and ownership negative controls. Establish behavior during this phase rather than postponing all testing to release work. Background app execution is the default; use a foreground interval only when a specific check requires it and explain/bound it first.

### Phase 2: Verified macOS Release and Dogfood Install

**Goal**: A user receives a source-bound, signed and notarized macOS arm64 LibFuturo app with required notices and no game content, and the maintainer can launch the exact gated release from `~/Applications`.
**Depends on**: Phase 1; external source/ref/workflow binding and Apple distribution identity are required only for the gated release and final install
**Requirements**: APP-01, REL-01, REL-02, VERIFY-01
**Success Criteria** (what must be TRUE):
1. A separately installed/staged product bundle launches on the verified macOS arm64 target, identifies LibFuturo by bundle identity/version, and works without checkout/build/staging dependencies. The release archive includes the app and required project, core and palette notices, with no game content or test-harness executable.
2. Canonical automated evidence covers production source and installed-bundle content failure/retry, keyboard/focus, actual production-view output, audio/mute and lifecycle behavior. Package checks reject test-hook presence, missing notices, wrong identity, missing required linked artifacts and invalid/missing behavioral evidence; no user test task duplicates these checks.
3. Release evidence identifies the exact tested LibFuturo source, selected released Muhtari/core profile, app bundle and archive bytes. The authorized remote ref contains that source and selected workflow, and required hosted checks qualify that exact source before publication; an unrelated ref/run cannot satisfy the gate.
4. The final distributed app has a valid Developer ID signature, hardened runtime and a verified notarization ticket, with its final artifact checks preserved after signing/stapling. An unavailable identity or failed gate leaves release and installation explicitly pending; ad-hoc local signing never counts as public distribution qualification.
5. Only after every release gate passes, the exact validated archive bytes are published and the matching app is copied to `~/Applications`. A bounded agent-run launch records version, digest and result for the installed app, with no intervening rebuild or substitution and no title compatibility claim.
**Plans**: 1/2 plans complete; second plan halted at external gates
- [x] 02-01-PLAN.md — Package and stage one local app ZIP with archive boundary controls
- [ ] 02-02-PLAN.md — Bind exact source/artifact evidence and run the gated release/install sequence (local tooling ready; source/notarization gates pending)
**UI hint**: yes

**Planning guidance:** Begin with locally executable package construction, staged installation and production-app verification; staging must use an isolated test prefix, not `~/Applications`. Reuse `./scripts/check.sh` and the existing native workflow route where suitable, adding only checks needed for the product/artifact boundary. Do not add speculative CI optimization. Bind reports to concrete source/artifact identities, preserve required negative controls and distinguish local, hosted, signed-artifact and final-installed results. Validate the final signed/stapled bundle and archive rather than treating pre-signing evidence as proof of final bytes. Determine the archive form from the narrow distribution need; a DMG or installer framework is not an accepted prerequisite.

**External gates:** The milestone context records no Git remote/source mapping. Do not rediscover an unchanged mapping repeatedly, dispatch hosted CI without an exact authorized source/ref/workflow match, publish an unbound candidate, create a release tag prematurely, or treat the local development install as a released artifact. Check the actual available Developer ID/notarization identity before claiming distribution readiness. Record each unresolved gate and its next actor once; continue independent local packaging, checks and documentation without weakening it. Phase 2 and the milestone remain incomplete while required release/install evidence is pending. Existing NES, Linux and browser gates are independent and do not block this app's local work.

## Requirement Coverage

Each requirement is assigned to exactly one delivery phase. Phase 1's checks are prerequisites to the complete source/installed/release evidence owned by VERIFY-01 in Phase 2; the requirement itself is not duplicated.

| Requirement | Phase | Status |
|-------------|-------|--------|
| APP-01 | Phase 2 | Pending |
| APP-02 | Phase 1 | Passed |
| HOST-01 | Phase 1 | Passed |
| HOST-02 | Phase 1 | Passed |
| INPUT-01 | Phase 1 | Passed |
| VIDEO-01 | Phase 1 | Complete |
| AUDIO-01 | Phase 1 | Complete |
| LIFECYCLE-01 | Phase 1 | Passed |
| REL-01 | Phase 2 | Pending |
| REL-02 | Phase 2 | Pending |
| VERIFY-01 | Phase 2 | Pending |
| DOC-01 | Phase 1 | Complete |

**Coverage:** 12/12 individual v1 requirements are mapped exactly once in both this roadmap and REQUIREMENTS.md; no orphans. Phase 1 has passing implementation evidence; Phase 2 release evidence remains pending.

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Product A78 Playback App | 3/3 | Complete    | 2026-11-12 |
| 2. Verified macOS Release and Dogfood Install | 1/2 | Halted at external release gates | - |

## Grounding and Boundaries

- Accepted scope: [milestone context](MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md), [workflow policy](../../WORKFLOW.md), [project](../../PROJECT.md), and [rolling product roadmap](../../PRODUCT-ROADMAP.md).
- Existing behavior and limits: [native macOS host guide](../../../docs/native-macos-host.md).
- Existing implementation: `src/macos-host/` owns the shared product host sources; `tests/installed-macos-host/` retains the test harness and test-only controls. `scripts/check-macos-player.sh --build` builds the local product against an installed public package, while `./scripts/check.sh` remains the canonical project qualification command.
- Reuse relevant evidence paths: `LFContentTests.m`, `LFHostInputTests.m`, `LFHostTimingTests.m`, `LFDisplayTests.m`, `LFHostAudioTests.m`, `run-native-smoke.sh`, `run-native-open-retry.sh`, `run-native-lifecycle.sh`, `native-app-bundle-preflight.sh`, `cmake/CheckMacOSHostEvidence.cmake`, `scripts/check.sh` and `.github/workflows/native.yml`.
- Generated fixtures are automated app-path evidence only. No bundled private/commercial content, named-title qualification, saves/HSC/SaveKey, snapshots, other profiles/cores/targets, hardware, library UI or crash isolation enters this milestone. Upstream repositories stay read-only.

**Next workflow:** `$gsd-execute-phase 2 --ws macos-player` — build and validate the isolated local ZIP package, then proceed to source/artifact evidence and the gated release preflight.
