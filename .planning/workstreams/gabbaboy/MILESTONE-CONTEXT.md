# v1.1 — GabbaBoy CGB-CPU-E Profile Through the Public Consumer

**Selected:** 2026-11-13 under the maintainer's rolling-progress authorization.
**Workstream:** `gabbaboy`
**Status:** Roadmap defined; Phase 2 discussion and planning are next.

## Goal

Add one optional/default-off LibFuturo profile backed by the already pinned GabbaBoy v0.3.0 CGB-CPU-E software model. A host can select it through the public API, load a generated lawful fixture, advance with frame-level logical input, and receive bounded RGB24 video and stereo PCM through source and relocated installed consumers on local macOS arm64.

## Why this is next

Several independent routes have gates that have not changed: the NES route still needs its release-bound provider receipt, the machine-state Linux route lacks an exact hosted source/ref binding, Firefox's one permitted feasibility attempt stopped, and the A78 app release still needs exact hosted source binding and notarization credentials. Those gates remain local to their routes. The CGB capability is an independent, code-backed gap in a released, already pinned core and can be advanced without waiting on them.

The pinned core creates `GBB_PROFILE_CGB_CPU_E` and returns native-endian RGB555 frames. LibFuturo already exposes `LF_VIDEO_RGB24`, and the Nesturbator adapter already exercises that format; conversion expands each 5-bit channel with `(c << 3) | (c >> 2)`. This adds no dependency or public struct/ABI change.

## Selected boundary

- Expose the CGB-CPU-E software model as `gabbaboy-cgb-v1` / `gabbaboy-cgb-default`, separately from the existing `gabbaboy-dmg-v1` profile. Keep GabbaBoy optional and default-off.
- Preserve header-selected native CGB and DMG-compatibility execution as defined by the pinned CGB profile; reject unsupported execution modes using the core's probe/load results. Do not add a host mode toggle.
- Convert the pinned core's 160x144 RGB555 completed frame to byte-ordered 160x144 `LF_VIDEO_RGB24` in caller-owned storage. Keep the public format enum and all public struct layouts unchanged.
- Use project-owned generated fixtures with recorded source, rights and digest. The consumer oracle must independently assert color-channel expansion, frame/progress behavior, selected logical input and bounded stereo output; include negative controls for wrong color, mode, counts, identity and buffer bounds.
- Prove both a source consumer and an installed consumer after relocating the package outside the checkout/build tree. Run the existing DMG, Muhtari API 7/default-off, and API 8 NTSC/PAL regressions.
- Record the selected CGB-CPU-E model, pinned source, fixture, build and installed artifacts. Keep the qualification to local macOS arm64 unless a future exact source/ref and platform route is selected.

## Explicit limits

- This is qualification against generated fixtures and the exact software profile, not game-level compatibility, a playable commercial CGB catalog, or equivalence to physical CGB hardware. The pinned support ledger explicitly says there is no CGB game-level evidence.
- Do not add battery-save persistence, RTC wall-time catch-up, machine snapshots, sub-frame input, new emulation features, or another public API/ABI version.
- Do not claim perceptual color/audio fidelity, physical hardware accuracy, browser, Linux, Windows or hosted qualification. Hosted runs remain conditional on an exact tested-source/ref/workflow match.
- Keep the current native CI job and dependency topology. Extend the existing canonical route only where recurring value is clear; no cache, sharding, new job or dependency is justified by current timing evidence.
- This static SDK profile produces no user-facing `.app`; no Applications install or software release is expected from the milestone. Reassess release suitability at close.

## Alternatives considered

| Direction | Benefit | Current cost or blocker | Decision |
|---|---|---|---|
| GabbaBoy CGB profile | Adds color output and a second model/profile through an existing public format, independent of current external gates. | Requires careful RGB555 conversion and fixture-level oracle; no CGB game claim follows. | **Select v1.1.** |
| A78 macOS app release and dogfooding | Directly serves keyboard play and local use. | The app route is implemented locally, but exact hosted source mapping and notarization credentials still block a signed, installable release. Keep the stop and resume when those inputs change. | Preserve Phase 2; do not hold unrelated SDK work. |
| GabbaBoy battery persistence or RTC | Could improve use of save-capable titles. | Needs a separate host-owned save/revision and clock policy; it does not belong in a bounded RGB profile proof. | Defer as separate scope. |
| Broader CGB game or hardware support | Would substantiate real-title use. | Requires lawful game fixtures and a defensible independent gameplay/hardware oracle; none is in the current evidence. | Defer; no broad claim. |

## Primary evidence

- Exact local pinned source used by this checkout: GabbaBoy v0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6`.
- [GabbaBoy v0.3.0 release](https://github.com/szTheory/gabbaboy/releases/tag/v0.3.0), [public header](https://github.com/szTheory/gabbaboy/blob/v0.3.0/include/gabbaboy/gabbaboy.h), [native integration guide](https://github.com/szTheory/gabbaboy/blob/v0.3.0/docs/native-integration.md), [CGB profile limits](https://github.com/szTheory/gabbaboy/blob/v0.3.0/docs/support/v0.3.0.md), and [license](https://github.com/szTheory/gabbaboy/blob/v0.3.0/LICENSE).
- Local LibFuturo seams: [GabbaBoy adapter](../../../src/gabbaboy_adapter.c), [public API](../../../include/libfuturo/libfuturo.h), [Nesturbator RGB24 adapter](../../../src/nesturbator_adapter.c), and [contract](../../../docs/contract.md).

## Review record

Research and review stopped at diminishing returns: prior product/technical review and a fresh adversarial check agreed that CGB is executable without an API or dependency change, while the A78 release gate is unchanged. The remaining uncertainty is fixture and adapter behavior, which the source/installed phase checks can settle more cheaply than additional consensus. No new user choice is required under the maintainer's standing rolling-milestone authorization.
