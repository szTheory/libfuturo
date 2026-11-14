# Stack Research: GabbaBoy v1.3 MBC5 Battery Route

**Project:** libfuturo / GabbaBoy workstream  
**Researched:** 2026-11-13  
**Confidence:** HIGH for the committed LibFuturo build and pin; MEDIUM for upstream MBC5 behavior (the pinned local docs and implementation agree; no separate live source fetch was available).

## Recommendation

Keep the current native stack: C17, CMake 3.25+, and the existing optional GabbaBoy v0.3.0 static core at commit `a3f3390451f9a893aa47475f15a722ada86daaa6`. The committed `cmake/GabbaBoyProbe.cmake` fetches that exact revision into the build tree, checks version/origin/revision/cleanliness, and rejects source overrides. GabbaBoy remains opt-in and default-off. No dependency, version bump, public API revision, or CI topology change is indicated.

The pinned source documents MBC5 type `$1B` with 32 KiB ROM (`$00` ROM size code) and 8 KiB battery RAM (`$02` RAM size code). Its caller-buffered `gbb_battery_size`, `gbb_copy_battery`, and `gbb_import_battery` APIs transfer exactly the cartridge RAM bytes; they perform no file I/O or save-format work. This fits LibFuturo's existing public `lf_copy_media` / `lf_import_media` boundary. The required LibFuturo change is localized to the adapter's accepted cartridge topology/identity and the existing generated-fixture source plus relocated-installed consumer evidence. Keep the existing MBC1 and ROM-only routes as regression coverage.

## Committed State vs. Working-Tree Experiments

At HEAD (`4fb377ddf6b097d9d493ba820f1402ed85f9e405`), the adapter accepts ROM-only type `$00` and MBC1 battery type `$03`; its battery identity is MBC1-specific. It does not accept MBC5. The currently dirty LibFuturo diffs extend CGB profile handling and its consumer checks; they are uncommitted and do not add MBC5 support. The fetched dependency checkout under `build/check/_deps/gabbaboy-src` is read-only for this research, clean, and at the committed v0.3.0 SHA above; its contents are evidence about that pin, not committed LibFuturo support.

## Stack and Version Decisions

| Area | Recommendation | Reason |
|---|---|---|
| Language/build | Keep C17 and CMake 3.25+ | Both are the current LibFuturo minimums and the pinned core's build requirements. |
| Core dependency | Keep GabbaBoy 0.3.0 at the exact committed SHA | The selected MBC5 type and battery API already exist in this version. |
| Media API | Reuse `lf_copy_media` and `lf_import_media` | The MBC5 RAM extent remains 8,192 bytes, matching the existing public caller-owned media contract. |
| Consumer path | Extend the existing source and relocated-installed GabbaBoy consumers | Preserves the current artifact boundary and avoids another package/test dependency. |
| Added dependencies | None | Fixture generation/oracle and consumer checks can use the existing C/CMake/CTest stack. |

## Not Yet Verified

- LibFuturo's adapter and independent fixture/oracle have not yet qualified MBC5 `$1B`; upstream core capability alone is not LibFuturo support.
- The MBC5 source and relocated-installed journeys must demonstrate the exact image extent/identity and import-before-first-advance behavior. No tests were run for this research task.
- This recommendation is limited to the selected generated 32 KiB DMG image and 8 KiB battery RAM; it makes no broader MBC5 or game-compatibility claim.

## Sources

- Committed LibFuturo pin and build: [`cmake/GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake), [`CMakeLists.txt`](../../../../../CMakeLists.txt), and [`include/libfuturo/libfuturo.h`](../../../../../include/libfuturo/libfuturo.h).
- Exact local dependency source: `build/gabbaboy/_deps/gabbaboy-src` at `a3f3390451f9a893aa47475f15a722ada86daaa6` (clean working tree). Primary docs: [cartridge and battery-save contract](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/cartridge-and-saves.md), [native integration guide](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/docs/native-integration.md), and [public header](https://github.com/szTheory/gabbaboy/blob/a3f3390451f9a893aa47475f15a722ada86daaa6/include/gabbaboy/gabbaboy.h).
- Accepted scope and prior evidence: [v1.2 context](../../milestones/v1.2-MILESTONE-CONTEXT.md), [requirements](../../milestones/v1.2-REQUIREMENTS.md), and [audit](../../milestones/v1.2-MILESTONE-AUDIT.md).
