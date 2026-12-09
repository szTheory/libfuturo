# Machine-state context for LibFuturo's next milestone

Prepared 2026-11-05 for the existing machine-state milestone discussion. This is technical decision context and a recommendation, not an accepted requirement or qualification. Recheck the project-owned state before relying on these dated sibling facts.

## Recommendation

For the machine-state workstream, consider v1.5 a same-build snapshot round trip through two fresh consumer processes, using the exact v1.4 Nesturbator pin, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, and generated battery-free NROM. Process A captures a snapshot and stores it as a host-managed file; process B creates a new instance, loads the same content and restores it. Verify independent literal frame, tick, video and audio expectations, and prove that corrupt or mismatched snapshots are refused without changing the receiving machine.

This is a real host need: closing and reopening a player should be able to resume a machine checkpoint. The proof is still limited to the exact core build, profile, configuration, content and local macOS arm64 route. It does not establish compatibility with a newer build, crash or power-loss recovery, other platforms, or a Playstead route.

There is one contract issue to resolve first. v1.4 explicitly permits restore only in the same process, live instance and successful-load session. Its per-instance successful-load epoch does not by itself identify a process or the content. v1.5 must define what identity allows a fresh instance to restore safely. Treat this as a contract extension, not just file I/O.

Keep the first restart proof battery-free. Nesturbator machine states include cartridge RAM, so restoring an older state can replace newer battery-backed game data. The current LibFuturo snapshot profile refuses battery-backed content. Preserve that refusal until the core/media effect and host recovery policy are explicitly decided and tested. Do not describe v1.5 as safe exact Continue for battery-backed Playstead games.

## Relevant core and host facts

| Route | What the state API does and its limits |
|---|---|
| Nesturbator / NES | Native size, save and load calls use a versioned little-endian state. Current source separates state-format version from behavior revision and ABI; it validates cartridge, board, region, format, length and checksum before applying. The state includes machine RAM, including battery RAM, while host save-generation bookkeeping is outside the bytes. Current source is at behavior revision 17 / state format 6 and has selected PAL continuation evidence. LibFuturo v1.4 uses an older exact pin at behavior revision 9 / state format 3. Do not transfer current-source or PAL claims onto that pinned route, and do not infer cross-build compatibility.
| Muhtari / Atari 7800 | Released v0.11.1 / API 8 provides state-size, save and load with state format 1. Its little-endian state uses SHA-256 effective machine identity and CRC-32 corruption detection; unsupported format/behavior and identity mismatch are refused without mutation. State includes emulated battery/device state, while host battery generation is not restored and changes when committed bytes change. The core does no file I/O. LibFuturo's current Muhtari profile remains API 7 and does not advertise snapshot support. The released API is available, but is not a LibFuturo or Playstead qualification.
| GabbaBoy / Game Boy family | Released v0.3.0 provides native state capture/restore. Its format binds release, behavior, profile, execution mode and full ROM digest; the body includes cartridge RAM, RTC and queued timestamped input. It is a useful future challenge for RTC and sub-frame input semantics. Its public C API remains experimental and has no stable ABI promise; no LibFuturo or Playstead route is qualified.
| Playstead's managed mGBA route | Playstead currently records narrow local manual-state support for a pinned managed mGBA GB/MBC1/plain 8 KiB SRAM configuration without RTC. It binds the runtime/state identity, preserves Game-save bytes before loading a state, and retains local recovery history. This demonstrates a real Continue use case, but it is not LibFuturo integration and does not generalize to NES, Atari 7800, other cartridge layouts or platforms.
| Planned Atari 7800 route | Playstead's existing planning treats external RetroArch/Muhtari launch, input, orderly exit and battery continuity as an initial route; exact machine-state continuation is later work. Muhtari API 8 now provides a released core API, but no actual Playstead round trip has been established. Preserve Muhtari's separate actual-host stop and spent hosted allowance. |

Core-side API availability, shared authorship or planned/unmerged work does not qualify a LibFuturo integration; qualification requires the exact released pin/profile and consumer-route evidence.

v1.4 itself proves same-process, same-instance deterministic continuation for one exact Nesturbator pin/profile/configuration, battery-free fixture and local macOS arm64 consumer route. The envelope binds profile, configuration, core build, state format, content extent and successful-load epoch. It records content extent, not a cryptographic content digest; the pinned core checks ROM CRC-32 and board identity. These checks do not authenticate the snapshot. The envelope does not establish durable files, fresh-process restore, portability or crash safety. The separate v1.3 NES package/profile/scenario release gate remains blocked; v1.5 does not satisfy it or claim Playstead adoption.

## Rolling roadmap order

- **Immediate, machine-state workstream:** choose whether to make v1.5 the fresh-process, same-build, battery-free proof. Define the new instance/session identity boundary first.
- **Immediate, product roadmap:** keep the v1.3 NES-through-LibFuturo outcome and its existing Nesturbator release gate visible. It remains a separate product route.
- **Near:** define what happens when a restored snapshot changes battery RAM, EEPROM or RTC, and how newer host-managed saves remain recoverable. Keep battery-backed snapshots unsupported until this policy is verified.
- **Mid:** requalify Muhtari API 8 through a named LibFuturo profile if Atari 7800 snapshot use becomes a real adopter need. For Playstead, qualify a real installed consumer journey with its own identity, input, lifecycle, offline, save-custody and recovery evidence.
- **Long:** consider more core/profile matrices, cross-build or cross-version compatibility, stable format/ABI promises, browser and other platforms only when a named adopter and evidence justify them.

These are recommendations for the rolling view, not accepted roadmap changes.

## Feedback for future core milestones

Consider gradual semantic alignment across owned cores if real LibFuturo adapter work shows repeated cost. Start by sharing the questions, not by forcing identical C signatures: what capability is supported, how size/caller-owned buffers work, which identity/version fields bind state, what restore includes (battery media, RTC and queued input), whether time advances, and how refusal preserves the active machine. Keep ABI, behavior revision and state-format version distinct. Do not impose a shared ABI or snapshot wire format now.

## Cheapest decisive evidence

For v1.5, use a generated battery-free fixture and two isolated consumer processes from the exact same installed build. The first writes the snapshot; the second creates a fresh instance, loads the same content, restores it and checks independent literal output. Include wrong same-size content, wrong profile/build, corrupt/truncated bytes and refusal-preservation controls. Explicitly exercise the identity field that changes from process A to process B.

Before enabling battery-backed state, use a generated battery-backed fixture to capture state A, advance to media B, record the newer host save, restore A, and observe media bytes and dirty-generation behavior. Decide whether the host retains or recovers the newer durable revision. Keep this as a separate scope if adding it would broaden v1.5.

No sibling edit, build, test, CI, hardware action, release or publication is authorized by this context. The hosted allowance remains spent. Keep machine snapshots separate from persistent game-save media and host-managed durable revisions.

Project references: .planning/workstreams/machine-state/STATE.md; .planning/workstreams/machine-state/milestones/v1.4-MILESTONE-AUDIT.md; .planning/workstreams/machine-state/milestones/v1.4-REQUIREMENTS.md; .planning/PRODUCT-ROADMAP.md; docs/contract.md; docs/nesturbator-profile.md. Public core references include the Muhtari v0.11.1 release and API header, the Nesturbator public header/state implementation, and GabbaBoy v0.3.0 plus its state-format document.
