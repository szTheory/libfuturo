# Phase 13: Deterministic NES Replay — Research

**Researched:** 2026-12-07  
**Domain:** C public consumer, CMake/CTest, Objective-C/AppKit installed-player replay  
**Confidence:** HIGH for current repository behavior; MEDIUM for the recommended shared report boundary until its schema is planned

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Replay harness
- Reuse the existing project-generated Nesturbator NROM fixture and native macOS NES playback/interaction smoke paths; do not add another emulator, player process protocol, or remote-control surface.
- Keep the relocated public consumer and installed-player checks independent. The consumer proves the exact public package/profile result; the player check proves scripted input reaches the installed app and playback ends cleanly.
- Use generated content only. Do not test or claim behavior for the reported retail title as part of this phase.

### Evidence contract
- Define one local, versioned structured evidence bundle that later profiles can reuse. Include the exact player/core/package/profile identity, generated fixture identity, input script, expected checkpoints, consumer/app run identities, and pass/fail outcome.
- Keep the evidence format internal to the test and diagnostic workflows; this phase does not introduce or freeze a public SDK API or ABI.
- Treat fixture expectations as the correctness oracle. Images and app presentation evidence in later phases help locate a mismatch but do not replace the oracle.

### Verification boundaries
- Pin Nesturbator v0.1.20 and `nesturbator-ntsc-v1`; fail on identity, fixture, expected-output, or evidence mismatch and on any dependency on the checkout/build tree from the relocated consumer.
- Run the installed app only through the task-owned smoke harness and its bounded scratch area. Preserve user-launched applications and wait for test-owned app processes to exit before another native run.
- Do not require app installation into the maintainer's Applications folder for replay verification; use the exact test-built app bundle.

### Decided autonomously
- [Replay harness] Q: "Should Phase 13 add a separate runner or reuse existing fixtures and host smoke paths?" → Selected: "Reuse the generated NROM fixture, relocated consumer, and native smoke paths" — undoing this local harness choice is cheap and avoids duplicating established coverage.
- [Evidence contract] Q: "How should the reusable result be represented?" → Selected: "A compact versioned structured bundle containing run identities, script, expected checkpoints, and outcome" — it is a test artifact, not a public SDK contract, and can evolve under its version field.
- [Verification boundary] Q: "Which content and player boundary should the first replay exercise?" → Selected: "The generated NROM fixture through the relocated public consumer and installed macOS player" — this is the exact accepted scope and can be repeated without rights or compatibility assumptions about retail content.

### the agent's Discretion
- Choose the specific report filename, fixture/script descriptor layout, test names, and internal helper boundaries while keeping the evidence versioned and the consumer/app results attributable.
- Select deterministic output checkpoints and failure controls from the existing fixture's observable behavior; retain strict independent expectations.

### Deferred Ideas (OUT OF SCOPE)
- Phase 14 adds monotonic timing events, selected core/app-render frame artifacts, and CI failure evidence retention.
- Phase 15 adds user-triggered local diagnostics, report inspection/redaction, and recovery of already-written events after an abnormal exit.
- System-level window capture, encoded video, another core, and live player control remain outside this phase.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| RPLY-01 | A maintainer can run a bounded deterministic input script through the installed macOS player using the exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` profile and a generated NROM fixture; an independent fixture oracle checks expected core output through the public installed-consumer boundary. | Existing public-consumer fixture/oracle, exact package identity, relocated-prefix verifier, and installed-app smoke harness exist. The app smoke still needs fixed guest-advance checkpoints for input-driven output. |
| RPLY-02 | The replay workflow accepts profile-specific fixture, input-script, and expected-result definitions while emitting one versioned evidence format, so a later core can reuse the harness without adding a core in this milestone. | Existing consumer report has a version field and package/fixture/output facts. A replay-level contract still needs to carry the script and separately attributable consumer and app outcomes. |
</phase_requirements>

## Summary

Build on the current generated-NROM consumer and installed-app smoke paths. The public C consumer already creates the project fixture, checks the exact profile and media contract, sends neutral and A-button input, and observes separate expected RGB output. The app smoke already launches the test-built application through the native supervisor, exercises fixture selection and interaction, waits for clean termination, and bounds cleanup. These are useful distinct proof boundaries.

The main behavior gap is deterministic app replay. The C consumer advances one work unit at a time but polls for a target color for up to 120 frames; the app `nes-playback` path checks a neutral frame, while `nes-interaction` injects a test key event and checks input release around fixture replacement. Neither existing app mode ties a defined sequence of controller states to exact guest advances and expected per-step outputs. Add that scenario to the existing test harness while keeping the relocated consumer and app results independently asserted. [VERIFIED: `tests/installed-consumer/nesturbator-package/session.c:179-239`; `tests/installed-macos-host/run-native-smoke.sh:219-231,332-350`; `src/macos-host/LFHostApplication.m:3742-3763`]

Use one replay report that contains the fixture definition/digest, bounded input steps and expected checkpoints, exact player/core/package/profile identities, independent consumer and app run identities, and outcome. `scripts/check-nesturbator-package.sh --verify` currently writes consumer-only JSON with `schema_version: 1`; do not silently treat its package-only status as the complete replay result. Either preserve it as nested consumer evidence or explicitly define how the new replay bundle relates to that existing format. The accepted contract is local test/diagnostic data, not a public SDK/API change. [VERIFIED: `scripts/check-nesturbator-package.sh:4-14,817-874,1074-1083`; `.planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-CONTEXT.md:21-24`]

**Primary recommendation:** Extend the canonical macOS player check around the existing relocated-consumer verifier and `native_nes_playback` smoke path. Make each input transition occur at an explicit guest-advance boundary and compare output to fixture-owned expectations. Keep the two boundary verdicts independent in the report; only the parent replay report should combine them into one scenario result.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| Fixture and expected-result oracle | Test fixture / public consumer | Nesturbator profile | The relocated consumer must independently check core output through the installed public package. |
| Input sequence and guest-step coordination | Installed macOS host test harness | `LFHostSession` | The app path must prove input reaches the active installed session at known advances. |
| App-run lifecycle and cleanup | Native smoke supervisor | macOS player test app | The harness owns bounded launch, exact app termination, and scratch cleanup. |
| Versioned replay evidence | Local test workflow | Consumer and app harnesses | A single run-level record correlates identity, scenario, checkpoints, and separate boundary outcomes. |

```text
Generated NROM + input steps + expected checkpoints
          |                              |
          v                              v
Relocated public consumer         Installed player test app
  LibFuturo C API                    AppKit input/session
  independent oracle                 guest advances/render
          |                              |
          +--------- separate results ---+
                         |
                         v
             Versioned local replay report
```

## Standard Stack

### Core

| Library/tool | Version | Purpose | Why standard |
|--------------|---------|---------|--------------|
| C / LibFuturo public API | In-repository ABI | Fixture construction and public consumer oracle | Existing exact-package consumer is C and proves the installed public boundary. |
| Objective-C / AppKit | Current macOS SDK | Installed-player smoke and test-only input interaction | Existing player and smoke harness use the actual macOS host. |
| CMake + CTest | CMake 4.4.3 observed locally | Build installed consumer/player and select host tests | Existing canonical checks and test inventory use these tools. |

### Supporting

| Tool | Version | Purpose | When to use |
|------|---------|---------|-------------|
| Python 3 | 3.15.2 observed locally | Existing evidence JSON writing and source-side contract helpers | Reuse the repository's Python-based evidence pattern where it fits. |
| Apple `sandbox-exec` | macOS system tool, available locally | Deny relocated consumer access to checkout/build paths | Required by the existing relocated-consumer isolation route. |
| Apple `xcrun` / clang / macOS SDK | Apple clang 21.0.0; SDK 26.5 observed locally | Native arm64 build | Required by the experimental NES player build script. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Existing generated NROM and smoke harness | Another emulator, remote-control protocol, or parallel runner | Adds a second implementation/test boundary and conflicts with the locked reuse decision. |
| Versioned JSON evidence using existing script patterns | New logging or codec dependency | No demonstrated need for a new dependency; encoded video and broader timing belong to later phases. |

No new external package is needed for Phase 13. The existing Nesturbator pin remains `0.1.20` and profile remains `nesturbator-ntsc-v1`; this work does not select another release. [VERIFIED: `tests/installed-consumer/nesturbator-package/CMakeLists.txt:4-29`]

## Package Legitimacy Audit

No new external package is proposed, so no package-install legitimacy audit is required. Phase 13 consumes the already-pinned Nesturbator package through the repository's existing release verifier.

## Architecture Patterns

### Existing fixture and consumer oracle

The consumer builds an iNES image in memory. Its source quotes the exact fixture shape: `k_header_bytes = 16`, `k_prg_bytes = 16 * 1024`, `k_chr_bytes = 8 * 1024`, and `k_fixture_bytes = k_header_bytes + k_prg_bytes + k_chr_bytes`. It writes `NES\x1A`, PRG/CHR page counts, and a reset vector before loading the fixture. [VERIFIED: `tests/installed-consumer/nesturbator-package/session.c:14-27,63-83`]

The selected identity and expected sample colors are explicit constants: `static const char k_profile_id[] = "nesturbator-ntsc-v1";`, `static const char k_core_build_id[] = "nesturbator-939bfbed1c72586fa101959794b60039f31754e8";`, `static const uint8_t k_neutral_rgb[3] = {0xBAU, 0x31U, 0x00U};`, and `static const uint8_t k_pressed_rgb[3] = {0x69U, 0x0AU, 0x00U};`. The plan can reuse these fixture-owned expectations and should keep them independent of the app's result marker. [VERIFIED: `tests/installed-consumer/nesturbator-package/session.c:29-33`]

The consumer's current input loop sets the supplied button mask, advances one work unit at a time, validates `result.sampled_buttons`, `result.cumulative_units`, video dimensions/stride, audio shape and silence, then returns when every video pixel matches the requested color. Its bound is `k_max_frames = 120`; the loop is therefore bounded but its color checkpoint is found by polling rather than a fixed script-to-advance map. [VERIFIED: `tests/installed-consumer/nesturbator-package/session.c:25-26,138-176,179-239`]

### Installed-player input seam

`LFHostSession` samples masked input immediately before the public `lf_set_input` call, then calls `lf_advance` with `work_units = 1U`; on success it checks `result.sampled_buttons` against the submitted input and increments the output frame sequence. This is the right existing seam for tying a test script step to one guest advance. [VERIFIED: `src/macos-host/LFHostSession.m:797-848,931-946,999-1014`]

The `LFHostSessionTesting.h` observer and event enum are compiled only for host tests; current events include `LFHostSessionEventInputSampled`, `LFHostSessionEventCoreAdvanceStarted`, `LFHostSessionEventAdvanceFinished`, and `LFHostSessionEventFrameInvalidationScheduled`. The test-only NES input CTest currently checks keyboard mapping and sampled values but not the fixture's output color for each scripted input step. Keep this test-only observer outside production headers and defer timestamp correlation to Phase 14. [VERIFIED: `tests/installed-macos-host/LFHostSessionTesting.h:5-7,28-50`; `tests/installed-macos-host/LFHostInputTests.m:1312-1376,1378-1447`]

### Existing two-boundary flow

`scripts/check-nesturbator-package.sh --verify [--evidence PATH]` installs a relocated prefix and checks a consumer with checkout/build/original-stage access denied. The package CMake file fails unless the exact package mode, version, source revision, profile, receipt identity and installed targets match. Keep this public-consumer evidence separate from native-player proof. [VERIFIED: `scripts/check-nesturbator-package.sh:4-14`; `tests/installed-consumer/nesturbator-package/CMakeLists.txt:4-29`; `tests/installed-consumer/relocate-bounded-stage.sh:157-189`]

`run-native-smoke.sh` supports `nes-playback` and `nes-interaction`, emits the project NROM into task scratch, launches `--test-nes-playback` / `--test-nes-interaction` through its supervisor, rejects private-path leakage, checks result/progress markers, confirms the exact app terminates, then removes successful scratch. On failure it preserves diagnostic scratch and only cleans the task-owned process. The existing app playback proof is a neutral frame; interaction currently tests key hold/release during content replacement. [VERIFIED: `tests/installed-macos-host/run-native-smoke.sh:27-31,50-56,145-169,187-203,219-231,297-315,332-368,378-390`; `src/macos-host/LFHostApplication.m:3742-3763,4555-4563`]

### Existing evidence format and integration seam

The package verifier's JSON already uses `"schema_version": 1`, reports `"status": "exact-package-moved-consumer-pass"`, and records release/profile and consumer fixture/result details. The evidence is atomically written and restricted to owner read/write. It does not describe an input script or installed-app run, so the planner should preserve its meaning and define the replay-level consumer/app aggregate deliberately. [VERIFIED: `scripts/check-nesturbator-package.sh:1074-1083,1104-1109,1143-1158,1223-1232`]

`./scripts/check-macos-player.sh --build` is the canonical app build route; the experimental mode uses `build/macos-player-nes`, and `--tests REGEX` selects CTest entries from that build when `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1`. The current build function runs a direct consumer against its local prefix and then CTest; the separate `check-nesturbator-package.sh` is what relocates the prefix and applies the strict checkout/build isolation. Under the locked context, plan how the canonical route will invoke or clearly compose both existing checks without creating a competing replay command. [VERIFIED: `scripts/check-macos-player.sh:7-15,603-656,726-741,823-828,838-861`]

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---------|------------|-------------|-----|
| NES implementation and fixture execution | A second emulator or retail ROM | Existing Nesturbator v0.1.20 package and project-authored NROM fixture | Preserves the accepted source/profile and avoids unsupported compatibility claims. |
| Player process supervision | A new IPC/remote-control protocol or broad process killer | Existing native smoke supervisor and test-only launch arguments | Existing harness owns the exact app instance and bounded cleanup. |
| Core-output correctness | Screenshot comparison as the only oracle | Generated fixture expectations through the public consumer | Visual output helps diagnose; the fixture oracle defines pass/fail. |
| Report serialization | New logging/codec framework | Versioned JSON via existing local script conventions | No additional package has a demonstrated benefit for this phase. |

## Common Pitfalls

### Polling output instead of asserting a fixed replay

**What goes wrong:** Two runs may eventually find the same output while the input-to-advance sequence differs.  
**Why:** `advance_until_color` loops up to the frame limit and exits only when the color matches.  
**How to avoid:** Define a bounded ordered input sequence; assert submitted/sampled buttons, guest advance number, and the expected output after each prescribed advance. Preserve the consumer's independent fixture oracle.  
**Warning signs:** The app path waits for a color or presentation count without asserting the same script step and guest sequence.

### Treating separate checks as one proof

**What goes wrong:** A passing public C consumer gets reported as proof that scripted input reached the installed app.  
**Why:** The relocated package script and AppKit smoke currently produce different evidence.  
**How to avoid:** Report consumer and app verdicts as distinct fields, then calculate overall replay pass only when both pass and their fixture/script identities agree.

### Leaking local content or treating a build-tree app as the installed consumer

**What goes wrong:** The app test may include an absolute temporary path or accidentally resolve a dependency from the checkout/build tree.  
**How to avoid:** Preserve the current private-path sentinel checks, use task-owned scratch, and retain the relocated consumer's `sandbox-exec` denial of checkout/build/original staging paths. Do not change shared path permissions.

### Overstating presentation or compatibility

**What goes wrong:** App-layer output or a generated fixture becomes a broad NES/title-compatibility claim.  
**How to avoid:** Use only generated NROM content, name the exact package/profile, and describe the app capture as app-render evidence. System capture, broad title compatibility and input-to-photon claims are outside this phase.

## Code Examples

Verified consumer pattern:

```c
lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
if (lf_set_input(instance, &input) != LF_OK) return 0;
```

The source then constructs `lf_run_request` with `.work_units = 1U` and validates `result.sampled_buttons` before checking the frame. This is the small existing pattern to use for each fixed replay step, while adding an explicit step/advance assertion at the app test seam. [VERIFIED: `tests/installed-consumer/nesturbator-package/session.c:179-205,138-163`]

## State of the Art

No new platform API or test dependency is required for the accepted Phase 13 outcome. Existing CMake/CTest, the public C consumer, AppKit test surface, and local JSON writer cover the current needs. Phase 14 owns timestamped event correlation and saved frame artifacts; do not pull those into this phase. [VERIFIED: `.planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-CONTEXT.md:6-10,71-76`]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | None. Repository behavior cited below was read from its current source; no new external library or compatibility claim is recommended. | — | — |

## Open Questions

1. **How should the new replay-level report relate to the existing consumer-only JSON report?**
   - What we know: The consumer report uses `schema_version: 1` and has no app run or input-script fields.
   - What's unclear: Whether it should be nested unchanged or replaced with a new replay-level schema.
   - Recommendation: Keep the consumer result independently attributable and define one explicit versioned replay-level format; only bump/change the consumer schema if its own contract is intentionally altered.

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS arm64 | Installed player and package qualification | ✓ | Darwin 25.6.0 / arm64 | None for native AppKit proof |
| CMake / CTest | Configure/build/run targeted host checks | ✓ | 4.4.3 | None in current canonical route |
| Apple clang / macOS SDK | Native Objective-C/C build | ✓ | Apple clang 21.0.0 / SDK 26.5 | None for this native route |
| Python 3 | Existing evidence helpers | ✓ | 3.15.2 | Avoid new Python dependencies |
| `sandbox-exec` | Relocated consumer path-isolation gate | ✓ | `/usr/bin/sandbox-exec` | None for the existing proof |
| `curl`, `git`, `shasum`, `codesign` | Exact package acquisition/identity/signature checks | ✓ | System tools present | Existing local package input path can avoid download when both pinned package and receipt are supplied |

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CMake + CTest; Objective-C host tests and C public consumer |
| Config file | `tests/installed-macos-host/CMakeLists.txt`; `tests/installed-consumer/nesturbator-package/CMakeLists.txt` |
| Quick run command | `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'host_nes_session|host_nes_input'` after the test build exists |
| Full phase-boundary commands | `./scripts/check-nesturbator-package.sh --verify --evidence <new-evidence-path>` plus `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'native_nes_playback|native_nes_interaction'` |

The canonical build command is `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build`. The skip flag keeps this replay qualification on the test-built app and avoids the optional local development-app replacement. This command and environment are declared in `scripts/check-macos-player.sh:21-28,603-656,345-399`.

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|--------------|
| RPLY-01 | Exact pinned consumer verifies neutral/pressed expected output from generated NROM; relocated prefix cannot use checkout/build; installed app replays the same bounded input steps and ends cleanly. | Consumer integration + native app smoke | `./scripts/check-nesturbator-package.sh --verify --evidence <new-path>` and `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests 'native_nes_playback'` | Consumer and smoke exist; fixed app replay/output checks are Wave 0 work. |
| RPLY-02 | Profile-specific fixture/script/expected checkpoint contract is validated and emits one versioned run report containing both independent boundary results. | Schema/contract + integration | Add a targeted contract CTest; run it with the focused host test command, then run both boundary commands above. | Current consumer JSON writer exists; reusable scenario schema and combined report contract are Wave 0 work. |

### Sampling Rate

- **Per task commit:** run the changed file's syntax/contract check or focused CTest; use the quick test command above after the native test build exists.
- **Per wave:** run both independent consumer and app-path checks after their shared report integration changes.
- **Phase gate:** run the canonical experimental macOS player build/test route and relocated public-consumer verifier after the final change. Do not mark unsupported or skipped checks as pass.

### Wave 0 Gaps

- [ ] Define a small bounded input-script and expected-checkpoint representation shared by the profile-specific consumer and app smoke.
- [ ] Add fixed guest-advance assertions to the installed-app replay path; current `nes-playback` checks a neutral frame and `nes-interaction` checks UI/input-release behavior without the full deterministic output sequence.
- [ ] Define and validate a replay-level versioned report linking exact package/profile/build identity, generated fixture identity, script, expected checkpoints, separate consumer/app outcomes, and overall result.
- [ ] Add negative controls for malformed/oversized scenario definitions and mismatched identity/output; assert refusal occurs before a success report is written.
- [ ] Integrate the existing relocated consumer verifier and native replay smoke into the canonical local check path without adding a parallel acceptance runner.

## Security Domain

Security enforcement is enabled in `.planning/config.json`. There is no authentication or network listener in this phase. Relevant controls are bounded descriptor validation, safe task-owned output creation, no symlink-following for evidence destinations, and exclusion of ROM/save bytes and raw local paths. Existing app smoke rejects a private-path sentinel in result/progress output, and the project requires generated/licensed fixtures and prohibits raw saves or commercial ROM bytes in tracked files/logs/fixtures. [VERIFIED: `.planning/config.json:50`; `tests/installed-macos-host/run-native-smoke.sh:297-303`; `AGENTS.md:40-44`]

| ASVS area | Applies | Planning control |
|-----------|---------|------------------|
| V2/V3 Authentication and session management | No | No user account or authenticated session is introduced. |
| V4 Access control | Limited | Keep local evidence workflow explicit and task-owned; do not add remote control, listener, or upload. |
| V5 Input validation | Yes | Validate scenario fields, supported button masks, bounded advance count, and fixture/profile identity; reject malformed definitions. |
| V8 Data protection | Yes | Store generated fixture ID/digest and results, not fixture bytes, save data, or raw local paths. |
| V10 Malicious code | Limited | Continue to consume the already-pinned trusted static package; do not introduce a plugin or executable-content path. |

## Sources

### Primary (HIGH confidence)

- `tests/installed-consumer/nesturbator-package/session.c` — generated fixture, public API calls, expected output/audio and current advance bound.
- `tests/installed-consumer/nesturbator-package/CMakeLists.txt` — exact package/profile identity and installed targets.
- `scripts/check-nesturbator-package.sh` — relocated-consumer isolation, refusal controls and versioned JSON evidence.
- `scripts/check-macos-player.sh` — canonical player build/test route and exact package/app integration.
- `tests/installed-macos-host/run-native-smoke.sh`, `tests/installed-macos-host/CMakeLists.txt` — native smoke orchestration, timeouts, app lifecycle and CTest names.
- `src/macos-host/LFHostSession.m`, `tests/installed-macos-host/LFHostSessionTesting.h`, `tests/installed-macos-host/LFHostInputTests.m` — input sampling and test-only observation seams.
- `.planning/workstreams/macos-player/phases/13-deterministic-nes-replay/13-CONTEXT.md`, `.planning/workstreams/macos-player/REQUIREMENTS.md` — accepted boundary and exact phase requirements.
- `AGENTS.md`, `.planning/WORKFLOW.md` — generated-content, consumer-boundary, privacy, process-cleanup and verification constraints.

### Secondary (MEDIUM confidence)

- `.planning/workstreams/macos-player/research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md` — previously accepted capture/evidence recommendation; reused without repeating platform research.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — commands, source files and native test setup are present in the checkout.
- Architecture: HIGH — consumer, session, app smoke and reporting seams were read directly.
- Pitfalls: HIGH — gaps are grounded in present test behavior; report-level design is discretionary and remains to be planned.

**Research date:** 2026-12-07  
**Valid until:** 2027-01-06 for repository architecture; toolchain versions are host observations and should be re-read before native execution.
