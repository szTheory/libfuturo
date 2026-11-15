# GabbaBoy v1.5 Stack and Core Capability Research

**Workstream:** GabbaBoy v1.5 — CGB MBC5 battery-backed save persistence  
**Researched:** 2026-11-15  
**Confidence:** HIGH for the pinned core API and declared cartridge topology; LibFuturo behavior still requires implementation and consumer qualification.

## Recommendation

Keep the existing C17/CMake integration and the exact GabbaBoy v0.3.0 pin. No library, public LibFuturo API/ABI, packaging mode, or CI dependency change is needed. The candidate topology is an exact generated CGB cartridge with header type `$1B` (MBC5 battery-backed RAM), ROM size code `$00` (32 KiB), RAM size code `$02` (8 KiB), and CGB flag `$80`; exercise it through GabbaBoy's `GBB_PROFILE_CGB_CPU_E` profile. LibFuturo must explicitly admit this shape and assign it a CGB-specific media identity before it can be called supported.

## Existing Stack

| Technology | Version / selection | Role | Finding |
|---|---|---|---|
| C | C17 | LibFuturo and core adapter | Existing implementation language and public C boundary are sufficient. |
| CMake | Existing project configuration | Optional dependency acquisition, static linking, tests, install/export | Keep the established build and source/relocated-installed consumer paths. |
| GabbaBoy | v0.3.0, commit `a3f3390451f9a893aa47475f15a722ada86daaa6` | Selected GB core, statically linked in-process | Its public header and cartridge implementation include the proposed CGB MBC5 battery route and caller-buffer battery APIs. |
| LibFuturo public media API | Existing copy/import boundary | Moves guest battery bytes through caller-owned buffers | Keep host file/envelope/replacement policy outside the core and adapter. |

The committed [`cmake/GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake) pins the public GabbaBoy repository and exact commit, checks the version and clean source checkout, and obtains the source inside the build tree. `LIBFUTURO_ENABLE_GABBABOY` remains optional and default-off. A new dependency or a core update would add maintenance and compatibility cost without enabling this candidate topology; neither is recommended.

## Pinned Core Capability Evidence

The dependency source at `build/gabbaboy/_deps/gabbaboy-src` is checked out at the committed pin and has no local modifications. Its source establishes the proposed topology:

- In `src/core/gabbaboy.c:271-290`, cartridge type `$1B` is an MBC5 row with battery enabled and MBC5 RAM-size handling.
- In `src/core/gabbaboy.c:5201-5246`, header validation accepts MBC5 RAM code `$02` as 8,192 bytes; type `$1B` allows ROM-size code `$00`, which the loader computes as 32,768 bytes at lines 5249-5251.
- In `src/core/gabbaboy.c:5262-5278`, profile-specific admission rejects PGB execution mode on the CGB profile but does not reject a battery cartridge. Header flag `$80` selects native CGB execution for `GBB_PROFILE_CGB_CPU_E` (see `exec_mode_for` at lines 5281-5287).
- In `include/gabbaboy/gabbaboy.h:192-226`, the public battery contract exposes `gbb_battery_size`, `gbb_copy_battery`, `gbb_import_battery`, and `gbb_battery_generation`. Calls use caller-owned buffers, reveal no mutable RAM pointer or filesystem API, require the exact battery image extent on import, and preserve live RAM/output on rejected operations.
- In `docs/cartridge-and-saves.md:19-37,157-176`, the supported matrix lists `$1B` as battery-backed MBC5, and the API contract explicitly covers MBC5 `$1B` and `$1E`. Non-timer battery images are exactly RAM-sized, so this `$1B`/`$02` shape is 8,192 bytes.

These facts establish upstream capability, not LibFuturo qualification. The core's published CGB CPU model evidence is software-profile evidence, not hardware or game-compatibility evidence.

## LibFuturo Baseline and Dirty Worktree

At LibFuturo HEAD `dc23b901e838ba7d878ca050bd79edd29a8ec6ab`, `src/gabbaboy_adapter.c` admits battery-backed `$03` and `$1B` only for the DMG profile. Its CGB branch accepts ROM-only media only. The adapter already has the battery-size/copy/import seam and generation bookkeeping for the DMG cases, so the proposed work is a bounded profile-admission/identity extension plus CGB consumer evidence, not a missing core API or dependency.

The shared worktree is dirty. `CMakeLists.txt` has local test-registration and evidence-contract changes; it is not the committed baseline. `cmake/GabbaBoyProbe.cmake` is clean and retains the pin above, and `src/gabbaboy_adapter.c` is clean at HEAD. Do not use dirty experiments as proof of committed behavior. No build or test was run for this research.

## Stack Decision and Limits

Use the same caller-buffered battery API and existing LibFuturo public media copy/import calls. Preserve optional/default-off static integration and avoid a new package, filesystem dependency, public save format, or API/ABI revision. A LibFuturo save envelope and durable-write/replacement policy remain consumer-owned.

Constrain the first qualification to the exact `$1B`/32 KiB/8 KiB CGB fixture and its distinct CGB media identity. This does not establish support for other MBC5 types or RAM geometries, rumble, RTC, larger-ROM banking, CGB snapshots, retail games, physical hardware, other platforms, or hosted CI. Existing DMG ROM-only, MBC1, and MBC5 routes remain regression obligations.

## Sources

- LibFuturo exact dependency pin: [`cmake/GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake).
- Pinned upstream [GabbaBoy public header](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/include/gabbaboy/gabbaboy.h), [cartridge and battery save contract](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/cartridge-and-saves.md), and [`src/core/gabbaboy.c`](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/src/core/gabbaboy.c).
- LibFuturo committed adapter baseline: [`src/gabbaboy_adapter.c`](../../../../../src/gabbaboy_adapter.c).
- Prior DMG MBC5 save research: [`v1.3 research summary`](../v1.3-mbc5/SUMMARY.md); prior CGB boundaries: [v1.4 requirements](../../milestones/v1.4-REQUIREMENTS.md) and [v1.4 audit](../../milestones/v1.4-MILESTONE-AUDIT.md).
