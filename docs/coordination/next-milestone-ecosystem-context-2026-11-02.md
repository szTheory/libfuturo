# Ecosystem context for libfuturo's next milestone

Prepared 2026-11-02 for the currently open `$gsd-new-milestone` discussion. This is decision context, not accepted scope, a roadmap update, or qualification evidence. The prior `next-milestone-ecosystem-context.md` predates v1.1 and should be treated as historical.

## Current libfuturo baseline

OpenGSD v1.0 and v1.1 are complete. v1.1 proved a second real core through a relocated installed consumer: the exact-pinned `muhtari-ntsc-v1` profile, logical input, frame progress, INDEX8 video, PCM, refused-load continuation, and a host-owned battery save/recovery journey. The audit passed 7/7 requirements, 2/2 phases, 5/5 integration seams, and 3/3 end-to-end flows on the selected local macOS arm64 profile. The canonical route recorded 29/29 CTests and 33/33 required result rows. This does not qualify another OS, architecture, browser, hardware, or hosted CI. The one hosted allowance is spent. The software release target `0.1.0` remains unpublished. See the [v1.1 audit](../../.planning/milestones/v1.1-MILESTONE-AUDIT.md), [requirements](../../.planning/milestones/v1.1-REQUIREMENTS.md), and [project state](../../.planning/STATE.md).

The SDK now has three profiles: `synthetic-v1`, `nesturbator-ntsc-v1`, and `muhtari-ntsc-v1`. It is an experimental C API with synchronous, serialized calls and trusted in-process static core dependencies. The host owns device discovery/mapping, scheduling, presentation, audio-device use, durable files, and save acknowledgments. Current real profiles use frame-granular work and advance-start logical button input. Nesturbator returns RGB24 and source-reported ticks; Muhtari returns raw INDEX8 color numbers and exact rational cadence. The host must provide a palette for INDEX8 and must not invent undeclared cadence.

Persistent battery media and machine snapshots are different contracts. The public `LF_CAP_SNAPSHOT` query exists, but current profiles report it unsupported; the public API has no snapshot-size/save/load calls. A successful battery save/restart proof does not establish machine-state restore. Neither the contract nor the selected profiles promise crash isolation, callback reentry, concurrent calls, cross-core state portability, or cross-version state compatibility. See the [shared contract](../contract.md), [Nesturbator profile](../nesturbator-profile.md), and [Muhtari profile](../muhtari-profile.md).

## New cross-project signal

| Project or surface | Current evidence | What it means for a libfuturo decision |
|---|---|---|
| **Muhtari / Atari 7800** | libfuturo v1.1 pins Muhtari commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` (API 7). The newer public Muhtari `v0.11.1` release, commit `d58f125297c4d63a7a8108112a5eafff6f53a76a`, exposes API 8, state format 1, and `muhtari_state_size`, `muhtari_save_state`, and `muhtari_load_state`. The release notes identify a WASI state-test fix. | Machine-state work is now possible with a public core API, but libfuturo does not use it yet. Moving to the new pin is a dependency/profile requalification, not simply turning on a capability. This could be useful if the selected question is state semantics or an Atari consumer route. It does not imply that Muhtari state bytes work across other cores or versions, or that a host has durable state-file recovery. |
| **Nesturbator / NES** | libfuturo's current exact pin `2338608ab184f040620a30d17756f5e06a42d4e3` exposes native state-size/save/load calls and state format 3; the libfuturo profile deliberately reports snapshot support unavailable. The public `v0.1.12` source reports behavior revision 9 and state format 3, matching the profile's recorded behavior/state revisions. | A snapshot contract proof can reuse the already pinned core and avoid a dependency refresh. This would test libfuturo's state identity, refusal, restore, and compatibility rules, not broader emulator or platform support. A newer-pin milestone only gains value when a new public version has a material behavior or API change to requalify. |
| **GabbaBoy / Game Boy and Color** | Its public header at commit `9d3dbb3a02e9fc17b5870b45276a4d4833d18d02` exposes half-dot work, timestamped input events, machine-state save/load, and distinct RGB555 color output. The header explicitly makes no stable ABI promise. | This is the clearest source-level stress case for fine guest-time and event-input semantics. It requires a substantially different adapter from the current frame/button profiles. Fine-time control, snapshot support, and a new core are separate questions; combining them would obscure what the milestone proves. |
| **Playstead / downstream host** | Playstead is an intended downstream product. The inspected public Playstead tree at commit `234bd45b2196d3d7e07dc2364816b3317ae0a491` does not evidence a libfuturo consumer route. | A libfuturo reference host does not prove a Playstead route. Playstead remains responsible for physical-device mapping, focus, user-facing save/state flows, library custody, and host lifecycle. If the chosen outcome is actual Playstead adoption, name its exact consumer and route instead of treating a standalone host as equivalent. |

The previous context note's description of Muhtari state support and sibling status is stale. The public Muhtari release now has a state API, while the currently pinned Muhtari version used by v1.1 does not. Public source facts above are linked below; no sibling build, test, CI, campaign, hardware action, or project edit was run for this review.

## The candidate outcomes prove different things

| Outcome | Strongest evidence gained | Boundary to keep explicit |
|---|---|---|
| **Thin native playable reference host** | One named installed profile runs in an interactive host with event handling, logical input mapping, video/audio presentation, frame pacing, and clean pause/close behavior. This moves beyond a headless consumer toward actual play. | Select one profile and define the session. Nesturbator provides RGB24 and source ticks but no declared frame cadence; Muhtari declares cadence but emits INDEX8 and needs palette mapping. A generated diagnostic can prove host plumbing, not game compatibility. A standalone host is not Playstead integration or hardware accuracy. SDL3 can be an optional host-only dependency; it must not become part of the core contract. |
| **Machine-state contract challenge** | A named profile can report state capability and size, save a machine point, restore it, reject incompatible/corrupt state without damaging the active session, and continue with matching guest progress and output. | Choose one core/pin. Keep state identity tied to content, profile/configuration, core/state format, and relevant behavior. Keep state files separate from battery media and host durability. Do not claim cross-core/build portability or crash safety without separate proof. |
| **Finer-time/event-input contract challenge** | A consumer can request bounded sub-frame work and apply timestamped input at defined guest-time points. | This changes time and input semantics; it is not just a faster version of `LF_TIME_FRAME`. GabbaBoy is a possible stress core, but it has a richer input model, distinct video, and a larger adapter surface. Snapshot behavior should not be silently bundled. |
| **Newer Nesturbator-pin qualification** | The same NES adapter is checked against a changed public version/source and its exact profile/output/state implications. | The inspected public `v0.1.12` source has the same recorded behavior revision and state format as the current profile. Re-running the same pin adds little new evidence; wait for a public source change with a concrete migration reason. |
| **Actual browser consumer** | A real browser loads the module, schedules work without blocking its event loop, handles browser input and audio restrictions, presents output, and exercises storage/lifecycle behavior. | A Wasm or WASI build is not browser qualification. Emscripten documents the cooperative browser event loop; long synchronous loops can freeze a page. Browser storage, startup, tab visibility, user-gesture audio, and reload recovery need a real browser acceptance route. |
| **Independent consumer/adoption** | A separately maintained consumer uses installed packages and conformance guidance without source/build-tree reach-through. | This is stronger adoption evidence than another maintainer-owned example. It may require a separately coordinated consumer scope. Do not count two owned adapters as independent adoption or imply API stability from successful installation. |

SDL3 is a plausible optional host dependency, not a decision. Its documentation lists macOS, Windows, Linux, SteamOS, and Emscripten among platforms known to work, while noting that the maintainers do not test every listed platform. SDL3's Emscripten support still does not replace browser-specific scheduling, storage, and interaction acceptance. Sources: [SDL3 platforms](https://wiki.libsdl.org/SDL3/README-platforms), [SDL3 Emscripten notes](https://wiki.libsdl.org/SDL3/README-emscripten), and [Emscripten runtime behavior](https://emscripten.org/docs/porting/emscripten-runtime-environment.html).

## Decision guidance

The v1.1 second-core proof is complete; do not reframe it as an open requirement. The next milestone should choose one acceptance boundary:

1. If the next user outcome is visible interactive play, a one-profile native reference host is the most self-contained next proof. Keep it host-only and avoid promising Playstead support, hardware accuracy, or multiple operating systems.
2. If machine-state continuation is the limiting product requirement, the project can challenge that contract now: either reuse the already pinned Nesturbator state API or requalify Muhtari `v0.11.1` for a named Atari profile. Pick one. Define state identity and rejection/restore behavior before implementation; do not add a native host automatically.
3. If Playstead adoption is the goal, scope the actual installed consumer route with its owning project. A reference host can help, but does not substitute for that consumer.
4. Select finer-time input or a browser consumer only when that specific consumer need is the next acceptance outcome. They test different layers from native play and snapshots.

My recommendation for the open discussion is to ask whether the immediate acceptance goal is **an interactive play session** or **machine-state continuation**. Both have usable core-side seams, but they require different libfuturo work and different evidence. If the answer is Playstead adoption, make that the named consumer boundary and coordinate its exact route separately. Keep the GSD milestone number separate from software version `0.1.0`; if selected, the next phase number is 7.

## Evidence and authority limits

- The v1.1 audit is a measured project result for its selected local macOS arm64 profile; it is not a hosted, hardware, browser, or other-platform result.
- The public source links below establish API declarations and public release identity, not that libfuturo adapters pass against those newer sources.
- No sibling implementation was changed or tested for this review. No hosted CI, hardware, release, or publication authority is added. Preserve all existing stops and the spent hosted allowance.
- Keep fixtures project-authored or otherwise permitted. Do not add commercial ROM/BIOS bytes, private saves, or personal/device details to tracked files.

## Public source references

- [Muhtari v0.11.1 release](https://github.com/szTheory/muhtari/releases/tag/v0.11.1)
- [Muhtari API header at v0.11.1 commit `d58f125`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h)
- [Nesturbator header at libfuturo's pinned commit](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h)
- [Nesturbator public v0.1.12 source header](https://github.com/szTheory/nesturbator/blob/b25146c6efaac41c58f60555f59f0fe79a90ca68/include/nesturbator.h)
- [GabbaBoy public header at inspected main commit](https://github.com/szTheory/gabbaboy/blob/9d3dbb3a02e9fc17b5870b45276a4d4833d18d02/include/gabbaboy/gabbaboy.h)
- [Playstead public tree at inspected main commit](https://github.com/szTheory/playstead/tree/234bd45b2196d3d7e07dc2364816b3317ae0a491)
