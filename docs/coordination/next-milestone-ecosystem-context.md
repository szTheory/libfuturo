# Local ecosystem context for the next libfuturo milestone

> Prepared 2026-11-02 UTC for the in-progress milestone discussion. This is local coordination context, not an accepted requirement, public-release claim, or compatibility result. Sibling-project statuses can advance independently. Keep this local and uncommitted unless each sibling status is rechecked against public sources. It contains no personal or business information.

## libfuturo v1.0 baseline

OpenGSD v1.0 is complete and archived. It delivered a synthetic profile, a thin adapter for one exact Nesturbator source pin, a generated real-core session/save-restart journey, and a relocated installed consumer. The passing closeout evidence is for the selected local macOS arm64 profile. The first software release target 0.1.0 remains unpublished; hosted execution after Phase 1, other platforms, browser use, hardware accuracy, and broader title compatibility remain unqualified. See the [v1 audit](../../.planning/milestones/v1.0-MILESTONE-AUDIT.md) and [rolling product roadmap](../../.planning/PRODUCT-ROADMAP.md).

The current source API is experimental, static-link oriented, synchronous, and serialized per instance. It exposes complete-frame work and advance-start logical button masks for the selected NES profile. The host owns durable storage and save acknowledgments. The profile reports machine snapshots unsupported, and the in-process core is trusted rather than isolated. Those limits are recorded in the [shared contract](../contract.md), [Nesturbator profile](../nesturbator-profile.md), and [exact-pin seam record](../nesturbator-seams.md). The experimental v1 API and current evidence should not be presented as a stable ABI, plugin system, browser runtime, or universal console contract.

## Current sibling-core context

The following status notes come from read-only inspection of local project-owned state and source. They are context for choosing a libfuturo outcome, not sibling acceptance evidence or instructions to change those projects.

### Nesturbator: same core, newer behavior and regional work

Libfuturo's current real-core profile uses an older exact public source pin, identified by behavior revision 9 and state format 3. The current Nesturbator working source reports behavior revision 16 and state format 6. Its project records say the latest published v0.1.12 package predates the newer v7 work; the current checkout's library version string does not by itself identify that public package. Recheck exact source/package identity before choosing a new pin.

The current local project reports Phase 25 PAL work complete and Phase 26 planning next; implementation of regional state continuation has not started. Phase 27 still owns final presentation/NTSC acceptance. The new region-selection path is therefore not proof of a finished or hardware-qualified PAL profile. A pin refresh would test version migration on the same NES core, not a second-core generalization. If PAL snapshots are included, regional state continuation is a prerequisite. Even on the old pin, the core's state API is not exposed by libfuturo; persistent game-save restart is a different capability from machine snapshots.

### Muhtari: the planned contrasting core

Muhtari remains the closest second-core candidate already listed in libfuturo's roadmap. Its current project records show a Phase 13 plan ready on a separate checkout but not implemented; Phase 12's Playstead/RetroArch host bridge remains halted. That host-specific stop is not evidence that its headless C API fails. It does mean no new Muhtari-hosted run or upstream gate should be inferred from libfuturo work.

The inspected C API provides an installable static library, frame execution, input, audio/video buffers, and host-readable battery-backed memory. It does not provide whole-machine snapshots; the planned Phase 13 state work is not available yet. A narrow digital-joystick profile could test a second real core without claiming support for every Atari device. Broader support raises concrete contract questions: Muhtari has richer device-specific inputs than libfuturo's current digital mask; optional BIOS/HSC bytes are not represented by `lf_load_request`; its output uses indexed colors while the available RGB palette helper is host-private; and regional rates may need clearer profile metadata. Do not widen the shared API until the chosen consumer requires it. Any adapter should use an exact public source/package pin, a supported configuration, an owned or permitted battery-progress fixture, and libfuturo-owned verification; it must not rely on local-only sibling changes or run a stopped upstream campaign.

### GabbaBoy: finer guest time and snapshot stress case

GabbaBoy's current work is focused on CGB game-progress and scene regressions; its project state reports no newly admitted game fixture yet. Its native C API exposes half-dot work budgets, timestamped input events, machine-state save/load, stereo audio, and distinct DMG/CGB video representations. Those capabilities go beyond libfuturo's current frame-granular, advance-start button profile. This makes GabbaBoy a useful later stress case for event timing, snapshot identity, and color-output semantics, but a more demanding adapter than a narrow second-core save/restart route. Its API is experimental and does not promise a stable binary ABI; full libretro support is not in its current milestone scope.

### Other emulator work

Genewhip has a versioned C API and installed-consumer path, but current compatibility delivery still has source/package qualification open. GlueyNeo has package-consumer and continuation evidence, while its interactive route still has separate content/host prerequisites. Schwaystation's accepted baseline is a test-card route rather than a game-compatibility profile; Cogmaster is paused. None is a stronger immediate LibFuturo target unless the next milestone names a need those systems uniquely test.

## These next-milestone outcomes prove different things

| Outcome | Main evidence gained | Main unresolved cost or limit |
|---|---|---|
| Add Muhtari as a second real core | Whether shared lifecycle, frame progress, audio/video, and host-owned game-save semantics work across two systems | Narrow supported devices/configuration; map indexed color and rates; no machine snapshots |
| Refresh the Nesturbator pin | Whether the existing adapter survives a newer version of the same core | Not cross-core evidence; PAL needs separate regional and state qualification |
| Build a native playable host | Physical input mapping, pacing, output presentation, focus/pause, and recovery on a named native target | Moves the acceptance boundary from headless integration to a real user-facing host |
| Prove an actual browser binding | A real module loader, JS/Wasm memory, input, A/V, storage, lifecycle, and recovery path | A successful Wasm build alone is not browser qualification |
| Integrate GabbaBoy | Whether the contract can honestly represent finer time/input and a different state/output profile | Likely needs an explicitly bounded adapter profile or a deliberate contract extension |

These are competing milestone outcomes, not a checklist to combine. If the goal is stronger evidence that the contract serves more than NES, Muhtari is the nearest planned comparison, but its palette/input/rate seams must be acknowledged in acceptance. If the limiting risk is keeping the existing NES adapter current, test a newer Nesturbator pin as version migration and do not label that a second-core proof. Choose GabbaBoy only if finer-time input or snapshots are the intended contract question. Native host and browser outcomes test different layers and should each name a concrete consumer journey.

## Boundaries for the current discussion

- Select one observable outcome and its consumer boundary; do not convert any sibling project's status into a libfuturo requirement automatically.
- For a core route, name the exact source/package, profile/configuration, generated or permitted fixture, supported inputs/media, output mapping, and evidence limits.
- Do not infer state portability from an ABI number, core version, or successful save-byte restart. Persistent game media, machine snapshots, and host durability remain separate.
- Preserve the spent hosted allowance and each sibling's own workflow stops. No sibling edits, CI/campaign runs, release, or hardware activity are authorized by this context.
- Current local sibling status was not independently reproduced through builds or tests. Recheck it if the selected milestone depends on a specific source/package or claim.
