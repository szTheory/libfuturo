# Phase 9 Research: Qualified DMG MBC1 Snapshot Contract

**Date:** 2026-11-16  
**Scope:** Implementation research for PROFILE-01, SNAP-01, SNAP-02, SNAP-04, and COMPAT-01. Playstead product boundaries and runtime adoption are already decided; no sibling repository work is included.

## Findings from the current checkout

- `lf_get_snapshot_size`, `lf_capture_snapshot`, and `lf_restore_snapshot` already define the public host boundary in `include/libfuturo/libfuturo.h`; the contract requires caller-owned opaque bytes, no writes on short capacity, and no machine/continuation/media mutation on a rejected restore. Do not add a second public API.
- `src/synthetic.c` currently dispatches snapshot operations to Nesturbator and Muhtari only. GabbaBoy’s capability path in `lf_get_capability` returns `LF_UNSUPPORTED` for `LF_CAP_SNAPSHOT`; public snapshot calls fall through to `LF_UNSUPPORTED`.
- `src/gabbaboy_adapter.c` already distinguishes the selected DMG battery cartridge as MBC1 type `$03`, 32 KiB ROM, exactly 8 KiB RAM, battery flag set, no RTC/rumble, and identity `gabbaboy-dmg-mbc1-battery-v1`. It also accepts DMG ROM-only and MBC5 routes, so snapshot eligibility must use the exact MBC1 identity rather than the general DMG loaded flag or battery extent alone. CGB and MBC5 snapshot paths must stay unsupported.
- The GabbaBoy adapter already owns continuation beyond native machine bytes: cumulative frame count, instruction debt, last frame generation/completion time, stopped wait, pending/delivered buttons, positive-advance state, frame availability, and stop state. A wrapper that restores only native core bytes can leave the public session internally inconsistent.
- The pinned GabbaBoy source is available at `build/gabbaboy-v13-phase4/_deps/gabbaboy-src`, HEAD `a3f3390451f9a893aa47475f15a722ada86daaa6`. Its `gbb_state_size`, `gbb_save_state`, and `gbb_load_state` APIs use caller-owned buffers; save accepts at least the queried size and writes exactly that count, while load requires the exact native length. The 64-byte `GBBS` state binds release/behavior/format version, profile/mode, and the complete ROM SHA-256. The loader checks exact length, CRC, reserved fields, and the complete state body before applying it; rejected native loads leave the receiving machine unchanged. Its CRC detects accidental corruption, not malicious modification or authentication.
- The native state contains cartridge RAM, while GabbaBoy’s battery generation and rumble-change counters remain local to the receiving instance. A successful state load can change RAM and advance the destination instance’s battery generation once; do not confuse that token with a host save revision or durable acknowledgment.
- `src/nesturbator_adapter.c` is the closest wrapper pattern for a versioned outer header: checked extent arithmetic, explicit little-endian fields, build/profile/config/content bindings, opaque native bytes, and continuation fields committed only after core acceptance. The Muhtari API 8 adapter offers another existing example of public snapshot dispatch and profile capability.
- `tests/installed-consumer/gabbaboy_session.c` already has generated DMG battery fixtures, independent literals, lifecycle/media refusal helpers, and a generic profile-capability assertion that currently expects snapshots unsupported. The DMG fixture generator can produce another valid same-topology image for wrong-content controls. `tests/installed-consumer/CMakeLists.txt` and root `CMakeLists.txt` register the source consumer and required result evidence.
- `src/sha256.c` exposes `lf_sha256_bytes`; the Nesturbator adapter hashes candidate content before successful replacement and publishes the digest only after the native load succeeds. Use that established helper to bind wrapper snapshots to exact loaded bytes without adding dependencies.

## Recommended implementation shape

1. Add private GabbaBoy snapshot entry points to `src/gabbaboy_adapter.c` and `src/libfuturo_internal.h`, then dispatch them from the existing public API in `src/synthetic.c` under the existing GabbaBoy build guard.
2. Advertise `LF_CAP_SNAPSHOT` only for `gabbaboy-dmg-v1` with the default configuration. Capability is profile-level (it cannot see loaded content); the instance operations must return `LF_UNSUPPORTED` for ROM-only, MBC5, CGB, and other unsupported loaded topologies. Keep unloaded operations at the established `LF_INVALID_ARGUMENT` behavior.
3. Query native state size from GabbaBoy, add a bounded LibFuturo envelope, and bind it to LibFuturo build ID, pinned GabbaBoy version/source build, state format, profile/configuration, full loaded-content digest/extent, and exact native/total bounds. Preserve the native state bytes as opaque payload. Use explicit endianness and checked size arithmetic; keep the envelope limit far below unchecked allocation/overflow territory and sized for the one selected route.
4. Capture into caller storage only after profile eligibility, native size, total-size and capacity preflights pass. Write native bytes into the payload first and publish the wrapper header only after native save succeeds, so failure cannot leave a plausible partial snapshot.
5. Restore by validating the entire wrapper envelope and continuation invariants before calling `gbb_load_state`. The pinned native loader validates the complete native payload before mutation. Publish adapter continuation only after it returns success. Keep state-error mapping snapshot-specific: generic `map_core_error` currently treats `GBB_STATE_UNSUPPORTED_VERSION` and `GBB_STATE_IDENTITY_MISMATCH` as `LF_UNSUPPORTED`; malformed or identity-mismatched snapshot bytes should follow the public snapshot refusal contract and must not alter unrelated core error behavior.
6. Preserve current DMG MBC1 battery copy/import behavior and leave host-owned save revisions outside the adapter. A snapshot is a machine checkpoint, not a durable save envelope.

## Verification plan implications

- The source public consumer should prove profile capability, selected-route query/capture/restore, exact reported size, capture without guest progress, and a short-capacity destination filled with sentinels that remains byte-for-byte unchanged.
- For positive restore, compare a restored session with an independently advanced control session and check literal frame/audio/time/media expectations. Include adapter continuation (pending input, counters, first-frame/stop state) so restoring only native bytes cannot pass.
- Negative controls should cover malformed header, truncation, trailing/over-limit length, wrong LibFuturo/core build, profile/configuration, wrong same-topology content digest, and corrupted native payload. For each refusal, compare pre/post observable machine output, media bytes/generation, and continuation; the next valid operation must still match a control.
- Exercise unsupported/unloaded cases separately: DMG ROM-only and MBC5 loaded operations remain unsupported, CGB capability/operations remain unsupported, and unloaded snapshot operations retain their documented invalid-argument status. Existing battery, CGB, MBC5, and other core/profile regression cases remain in the canonical check route.
- Keep the Phase 9 source-built public-consumer gate local to macOS arm64. Docker or a VM would test a different native target and would not strengthen that qualification; use containers only for an independently selected Linux/headless target. No container is needed to solve the current planning or Git-history issue.

## Risks and footguns

- Treating the DMG profile’s snapshot capability as content-specific is impossible in `lf_get_capability`, which has no instance. Advertise route availability at profile level and enforce exact content on every instance operation.
- Reusing the ordinary `map_core_error` path can report a malformed or mismatched snapshot as an unsupported feature. Keep snapshot payload refusal mapping local to restore.
- Updating continuation before native restore succeeds violates all-or-nothing rejection. Updating only native state on success is also incomplete; restore every serialized adapter continuation field together.
- The selected MBC1 route is battery-backed. Eligibility based only on `loaded`, `battery_extent_bytes == 8192`, or profile would accidentally include MBC5 or other profiles.
- A CRC/digest is not authentication. This phase establishes compatibility and accidental-corruption checks, not a security boundary or trusted snapshot provenance.
- Native GabbaBoy state includes guest cartridge RAM. Hosts must keep their selected durable save revision independently; Phase 10 proves this explicitly.
- A fresh-process journey, relocated package proof, broader Game Boy support, Playstead cutover, and other-platform qualification belong to later phases or explicit future scope.

## Source references

- Local LibFuturo contract/API: `include/libfuturo/libfuturo.h`, `docs/contract.md`, `docs/gabbaboy-profile.md`.
- Local implementation/tests: `src/gabbaboy_adapter.c`, `src/synthetic.c`, `src/nesturbator_adapter.c`, `src/sha256.c`, `tests/installed-consumer/gabbaboy_session.c`, `tests/installed-consumer/gabbaboy_fixture.h`, `tests/installed-consumer/CMakeLists.txt`.
- Pinned GabbaBoy public header: [a3f3390451f9a893aa47475f15a722ada86daaa6](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/include/gabbaboy/gabbaboy.h).
- Pinned GabbaBoy state format: [state-format.md](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/state-format.md) and [cartridge-and-saves.md](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/cartridge-and-saves.md).

Research was read-only; no runtime tests were run.
