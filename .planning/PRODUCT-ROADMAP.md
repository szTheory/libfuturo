# libfuturo product direction

Updated 2026-11-05 following the v1.2 close, Phase 9 public gate audit, and v1.4 archive. [PROJECT.md](PROJECT.md) owns accepted product direction; the [v1.0 archive](milestones/v1.0-ROADMAP.md), [v1.1 archive](milestones/v1.1-ROADMAP.md), and [v1.2 archive](milestones/v1.2-ROADMAP.md) record milestone commitments, while each milestone audit records its evidence. All seven v1.1 requirements passed for the selected local macOS arm64 profile; the canonical Muhtari route passed 29/29 CTests and 33/33 required results. CORE-03 remains verified only for the accepted finite Nesturbator exact-pin parser partition and load-preservation scope, not exhaustive parser safety. v1.2 delivered a separate macOS host through the relocated package and only `muhtari-ntsc-v1`; Phase 7's silent route and Phase 8's audio-enabled route both passed fresh verification. The canonical local run passed 30/30 CTests and 35/35 required results. Its audit found no blocking gaps and records a non-blocking audio metadata guard, a nested test timeout warning, and advisory UI follow-ups. The production-view smoke checks literal generated-diagnostic RGBA, nearest-pixel replication, and observed 2× backing-scale 320:242 fit and letterboxing; no separate title was loaded or required. v1.4's in-process snapshot proof is implemented and phase-verified for the accepted local macOS arm64 same-instance route; its milestone audit passed 5/5 requirements, 4/4 integration paths, and 3/3 end-to-end flows. The milestone is archived in the [workstream roadmap](workstreams/machine-state/milestones/v1.4-ROADMAP.md) and [audit](workstreams/machine-state/milestones/v1.4-MILESTONE-AUDIT.md). Its scope does not change the v1.3 release gate. Hosted CI after Phase 1, hardware, and other-target qualification remain unclaimed; the hosted allowance is spent. OpenGSD milestones are planning metadata; software release `0.1.0` remains unpublished. This rolling view is not a second task tracker or a support claim.

## Delivered — initial native headless integration (OpenGSD v1.0)

**Outcome:** a developer uses public installed artifacts to run one real core through a native headless consumer, exchange logical input and described A/V, handle defined failures, preserve game-written saves across process restart and close correctly. The selected local macOS arm64 profile now has a passing relocated-consumer route; this does not qualify other profiles.

**Sequence:** Phases 1–4 delivered the synthetic route, a thin adapter for the pinned Nesturbator core, a generated-fixture save journey with two fresh restorers and controlled pre-rename failure recovery, and a relocated installed consumer with the complete canonical acceptance route. Selected trusted core libraries are linked into the host process. All four phases, 20 unique plans and 39 tasks are complete. All four phase verifiers pass for the accepted local profile; Phase 02’s five gap plans executed. OpenGSD milestone `v1.0` passed audit and is archived. The planned first software release is `0.1.0` and remains unpublished.

**Prerequisites:** Phase 3 supplied a generated MMC1 save fixture, explicit save identity/ownership rules, and a host commit failure control. The exact public nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3` passed the generated session and save/restart route on macOS 26.6.2 arm64. Phase 4 then verified that journey against relocated installed artifacts on the same profile. The previously approved hosted run exercised Phase 1; its allowance is spent.

**Remaining verification:** None within the approved v1 scope. Phase 02’s source map and current finite execution evidence resolve every concrete parser partition in the accepted exact-pin profile; the 307-case matrix and 21 allocation layouts do not establish exhaustive parser safety. All four phase reports and the milestone audit are current. The hosted profile remains unsupported and unrun; no new hosted allowance, hardware run, or other-target qualification is authorized here. The `0.1.0` software version is selected as the first release target, but no release artifacts or product tag have been created.

**Promotion/defer trigger:** v1.1 is selected for the second-core proof below. The software release remains separate: create product tag `v0.1.0` only with the actual software release. Preserve the spent hosted allowance and upstream safety stops. Broader compatibility, hardware accuracy, and other profiles require separately authorized evidence.

## Delivered — second-core installed session proof (OpenGSD v1.1, Phase 5)

**Outcome:** a relocated public consumer runs the exact-pinned `muhtari-ntsc-v1` profile through the experimental SDK. The route checks logical input, partial startup and steady frame progress, raw INDEX8 output, PCM, refused-load continuation, selected boundaries, and the documented default-off dependency surface. A public C example consumes the project-authored diagnostic through the same profile metadata and ownership rules.

**Evidence:** the Phase 5 fixture is 16,512 bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`; its generator is project-authored and Apache-2.0. The Muhtari source pin is `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`. Current package, executable and toolchain identities are recorded by `build/check/verification-identity.txt` and the relocation report linked from it. This evidence is local macOS arm64 and is not broad parser-safety, platform, hardware or hosted qualification.

**Remaining verification:** Phase 6 completed the battery-progress recovery proof below. Muhtari exposes no native tick getter, so Phase 5 establishes completed profile intervals rather than native ticks. The seven approved v1.1 requirements are verified for the selected local macOS arm64 profile; other platforms, hosted CI, hardware, browser, and release qualification are not established.

**Authority/evidence limits:** the selected cores remain trusted in-process libraries. This phase does not authorize sibling repository operations, upstream CI/campaigns, hosted CI, hardware, browser execution, publication, or release. The hosted allowance remains spent, software release `0.1.0` remains unpublished, and local macOS arm64 is the only qualified profile.

## Delivered — durable Muhtari progress and verification (OpenGSD v1.1 Phase 6)

**Outcome:** the relocated installed consumer identifies, copies, commits and restores Muhtari battery progress across fresh processes. It rejects incompatible identity/extent before import, preserves the last committed save after a controlled partial pre-rename failure, and continues from 1/1 to 2/2 against an independent full-span oracle.

**Evidence:** the selected diagnostic uses Muhtari source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` and fixture commit `4642ded6d026f456acf798a43efb081b76987018` with manifest SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`. The canonical route passed 29/29 CTests and 33/33 required results, including four distinct save/recovery processes and a normal-first deliberate mismatch control. Run identities and relative report paths are in the Phase 6 summary and `build/check/` evidence.

**Remaining verification:** none within the accepted v1.1 profile. Evidence is local macOS arm64 and serialized ordinary process relaunch; it does not establish power-loss durability, post-rename failure recovery, multi-writer safety, generalized retries, other platforms, hosted CI, hardware, browser execution, or release qualification.

**Authority/evidence limits:** the selected cores remain trusted in-process libraries. No sibling repository operation, upstream CI/campaign, hosted run, hardware run, publication, or release was authorized. The hosted allowance remains spent and software release `0.1.0` remains unpublished.

## Delivered — native interactive host (OpenGSD v1.2 Phase 7)

The v1.1 audit passed and its phase and milestone records are archived. Phase 7 selected one thin macOS host using the installed libfuturo package and the existing `muhtari-ntsc-v1` profile. Its seven plans established the relocated host, caller-content retry, native keyboard path, checked cadence with asynchronous shutdown, test-layer pixel evidence, fail-closed identity-bound host evidence, and production `LFHostView` capture. The verifier passed 27/27 plan truths and all six assigned requirements. The canonical run passed 30/30 CTests and 35/35 required results locally on macOS arm64. The production-view smoke seeded port-0 fire before the first advance and captured literal diagnostic RGBA after the first completed presentation; at the observed backing scale 2, its 1312×960 capture showed a centered 960×726 video frame at backing offset (176,117), nearest filtering, letterbox bars, and the 320:242 raster. RGB, geometry, report-field, and CTest-log marker corruption controls were rejected. The 07-06 screenshot remains a historical screenshot without visible loaded content; it does not establish a title was loaded. A separate local title try remains optional and is not a compatibility claim or completion gate. See [07-06's dated evidence correction](phases/07-silent-interactive-host/07-06-SUMMARY.md), [Plan 07-07's actual evidence](phases/07-silent-interactive-host/07-07-SUMMARY.md), and the [Phase 07 verification report](phases/07-silent-interactive-host/07-VERIFICATION.md). The Phase 7 UAT and preserved relocated report prove that phase's silent behavior before Phase 8. Phase 8 subsequently enabled audio in the ordinary interactive route; the current default launch is not silent and has no audio toggle. Apple system frameworks keep third-party dependencies out of this Mac-only host. This does not qualify Playstead, broad player UX, another profile/core, snapshots, fine-time input, browser, hardware, other platforms, hosted current-profile CI, or release. The hosted allowance remains spent and software release `0.1.0` remains unpublished.

## Delivered — native audio output (OpenGSD v1.2 Phase 8)

Phase 8 delivered the selected profile's PCM to the macOS audio path, kept libfuturo calls out of the audio callback, and preserved safe active-audio shutdown. Both plans and all 9/9 verifier must-haves pass. The final relocated run reports playback completion, a nonzero output format, and stopped player/engine states. This does not establish physical speaker audibility or qualify other profiles, devices, or platforms. The milestone audit records two non-blocking implementation warnings and advisory UI follow-ups.

## Immediate — v1.3 NES Through LibFuturo

The selected next outcome is one released Nesturbator NTSC gameplay route through a relocated installed LibFuturo consumer and LibFuturo-owned host, using one licensed scenario and an independent gameplay oracle. This is an OpenGSD milestone, not a software release or a broad NES compatibility claim.

**Hard entry gate:** Do not pin or qualify the reported v9 candidate until Nesturbator publishes the exact package/source identity, version-bound NTSC profile and build identity, licensed scenario identity and use/notice terms, and the exact-candidate plus resulting-main hosted CI results. A read-only lookup found successful CI runs for v0.1.12 and its resulting `main`, but v0.1.12 is expressly not an eligible substitute and no complete candidate receipt was found in the reviewed release materials. Upstream PR #64 is open to qualify a package, but its latest exact-head required CI is failing and its description says the published receipt remains a later release gate. Nesturbator owns its package/profile/scenario preparation; LibFuturo consumes the published receipt. Before the gate passes, LibFuturo work is limited to candidate-independent preparation and must not claim NES qualification. See the [Phase 9 external gate audit](phases/09-released-package-gate-and-installed-consumer/09-EXTERNAL-GATE-AUDIT.md) and [v1.3 research](research/v1.3-nes-through-libfuturo/SUMMARY.md).

**LibFuturo-owned proof:** The relocated consumer cannot reach into the checkout, build tree or staging directory; the host uses the public `lf_*` API; an independent oracle checks a defined input sequence and expected gameplay result; evidence binds the receipt, fixture/license, install, binaries and reports and rejects wrong identity, fixture, oracle result, output metadata/capacity, missing proof or failed cleanup. Use only cadence and format stated in the release. If cadence is undeclared, use manually stepped gameplay or leave real-time pacing open. macOS arm64 remains the evidence-backed target candidate, subject to the receipt and final phase acceptance criteria.

This does not renew hosted CI for LibFuturo, hardware, sibling-repository operations, publication, or software-release authority. It does not qualify broad NES/game compatibility, other platforms, browser behavior, Playstead adoption, snapshots, crash isolation, API/ABI stability, or physical audibility.

## Delivered — in-process machine-state contract proof (OpenGSD v1.4, Phase 11)

**Outcome:** A public consumer discovers the accepted Nesturbator snapshot capability, captures bounded caller-owned state, restores it into the same live instance, and verifies independent literal continuation. Invalid restores preserve the active machine. The source and relocated installed consumers exercise the public API.

**Evidence:** The canonical local macOS arm64 route passed all 33 CTests and all 39 required results. The source and relocated consumer reports bind the result to Nesturbator pin `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, and generated battery-free NROM fixture. Literal continuation checks frame 3, 2,144,304 ticks, and A/V output; wrong-oracle and refusal-preservation controls pass. Phase 11 verification scored 5/5, with clean code review, no open security threats, and compliant validation.

**Evidence limits:** This qualifies only the selected local macOS arm64 route, same-process/same-live-instance restore, and exact pinned core. It makes no durable-file, process-restart, battery-backed restore, cross-build, cross-core, cross-platform, browser, hardware, hosted-CI, API/ABI stability, or release claim. The report records `source_worktree=dirty` because pre-existing untracked user files were preserved; the checked source commit and installed artifact hashes are exact.

**Next action:** `$gsd-new-milestone --ws machine-state` — define the next milestone for this workstream if desired. The separate v1.3 release gate remains unchanged.

## Near — actual play and pre-stability contract challenges

Playstead adoption is a separate later outcome. Promote it only when a specific Playstead consumer boundary and its own installed-artifact proof are selected; a LibFuturo-owned host does not establish Playstead integration.

| Candidate outcome | Prerequisite / decisive unknown | Promotion trigger |
|---|---|---|
| Finer-time input or broader cross-profile machine-state challenge | A named tool/adopter need or an approaching compatibility promise; exact public source and fixture | Resolve the relevant semantics before promising them; keep broader portability separate from v1.4's same-instance proof |
| Nesturbator version requalification | A newer reproducible public source/package with a material behavior or API change | Test migration against the same NES profile; count it as version evidence, not cross-core generalization |
| Actual browser binding and lifecycle proof | A selected core/toolchain and a concrete browser consumer | Browser need or a shared stability promise; exercise loading, scheduling, A/V, storage, and recovery in a real browser |
| Independent consumer or independently authored core | Public reproducible SDK/conformance instructions | Owned-core conventions are no longer enough evidence for broader adoption claims |

These remain distinct outcomes. Promote one when the Muhtari result or adopter need makes that layer the next limit. A Wasm build alone does not qualify browser behavior.

## Mid — proposed repeatable adoption and compatibility

**Outcomes:** independently usable conformance and installed packages; separately qualified native/browser profiles; compatibility/deprecation policy grounded in actual integration costs; precise save/snapshot distinctions and migration where justified; evidence from an independent consumer or independently authored core.

**Prerequisites/unknowns:** contrasting implementations and consumers, real deployment/update requirements, maintainer capacity and exact distributed component rights/notices. Stable API, binary ABI, machine behavior and state formats are distinct commitments. Do not infer independent adoption from two maintainer-owned cores.

**Promotion trigger:** named adopters need predictable upgrades or independent distribution and the project can maintain the required executed profiles. Plugin loading, crash containment and optional libretro compatibility become separate scoped work only when that need exists.

## Long — ambitious, proposed and evidence-led

**Outcomes:** later console generations, additional timing/media/peripheral profiles, hardware graphics, constrained-device qualification, bounded developer observations, replay/speculative play and useful optional tools. Excellent turnkey native/browser experiences remain the destination, with Playstead one possible independent consumer.

**Prerequisites/unknowns:** each capability needs a named consumer, real core/profile, explicit ownership/time/effect semantics, meaningful tests and a maintenance owner. NES plus Atari 7800 does not qualify optical media, variable output, GPU synchronization or arbitrary later systems.

**Promotion trigger:** repeated integration evidence identifies a valuable gap and its prerequisites can be tested. Defer broad abstractions, unsupported capability claims and speculative services without reducing the destination to the first proof.

## Upkeep

Refresh this view at milestone selection/opening, audit/close, meaningful phase transitions and material new evidence. Move delivered outcomes out of immediate work only after verification; retain partial results and unrun profiles honestly. Record changed ordering and promotion/defer reasons in the relevant decision/state, without duplicating active phase tasks or assigning work to other repositories.
