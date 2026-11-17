# Stack and Dependency Implications

**Project:** Playstead integration v1.4 — Runtime Integration Architecture Decision
**Researched:** 2026-11-17
**Scope:** Architecture decision in the LibFuturo repository. This research does not authorize a runtime cutover or changes to the Playstead repository.

## Recommendation

Keep the current LibFuturo stack for the architecture decision: C17, CMake, the installed static `libfuturo` target, and its existing pinned optional core integrations. Add no runtime dependency, plugin loader, IPC library, database, GUI framework, or libretro bridge in this milestone. The known question is about runtime ownership and state identity; none of the three candidate directions requires a new dependency merely to decide it.

Preserve mGBA as the existing Playstead runtime and state identity while evaluating an additive LibFuturo route for new sessions. If that option is selected later, consume the existing public C API and installed package for the exact GabbaBoy profile. Treat its save and snapshot data as a separate identity. Do not attempt to open, overwrite, or convert mGBA states through the current GabbaBoy snapshot API.

## Current stack evidence

| Area | Existing LibFuturo choice | Evidence and consequence |
|---|---|---|
| Language and build | C17; CMake minimum 3.25 | Root `CMakeLists.txt` sets `CMAKE_C_STANDARD 17`, requires it, disables extensions, and declares `cmake_minimum_required(VERSION 3.25)`. |
| SDK artifact | Static `libfuturo` archive with an exported `libfuturo::libfuturo` target and installed CMake package config | `CMakeLists.txt` creates `add_library(libfuturo STATIC ...)`, installs its target/export, and installs package config/version files. The consumer boundary already exists. |
| Core dependencies | Exact-revision CMake `FetchContent` builds; Muhtari and GabbaBoy are opt-in | `LIBFUTURO_ENABLE_MUHTARI` and `LIBFUTURO_ENABLE_GABBABOY` default off. The v1.3 route pinned GabbaBoy `a3f3390451f9a893aa47475f15a722ada86daaa6` and proved its installed consumer. No mGBA source dependency is part of this build. |
| Core/host trust model | Selected native cores are trusted libraries linked into the host process | The accepted project architecture explicitly defers independently installed native plugins and crash isolation. An in-process route is not a process boundary. |
| User interface and storage | Outside the core SDK | LibFuturo provides a C host contract. It does not require a UI, library database, account service, or save catalogue. A host owns durable revisions and their policy. |

CMake's dependency guidance supports this existing setup: `FetchContent` can populate a CMake-aware dependency during configuration and add its targets to the consumer build. It does not supply runtime isolation or a cross-emulator state format. A CMake package target can make the SDK straightforward to consume without introducing another build system.

## Architecture options and their stack impact

| Option | Stack impact | Recommendation |
|---|---|---|
| Keep the current mGBA runtime and state identity | No LibFuturo or mGBA dependency change. Preserve existing state handling and defer adoption. | Keep this as the compatibility baseline. |
| Add LibFuturo for new sessions while retaining mGBA sessions/states | A Playstead consumer could link the existing installed `libfuturo` package built with the optional GabbaBoy profile. No new SDK-side dependency is evident. Playstead-owned packaging and host integration would still need its own decision and proof. | Preferred follow-on if a concrete adopter need supports it. Assign a distinct runtime/content/state identity to the new route. |
| Replace mGBA or migrate existing mGBA saves/states | Not a dependency-selection problem. It requires a separately qualified migration contract, exact source/version evidence, rollback behavior, and explicit handling for data that cannot be converted. | Do not fold into this architecture-decision milestone or infer compatibility from matching save extents. |
| Run the LibFuturo core in a separate process | Requires a host/supervisor boundary and a defined IPC/lifecycle/error contract; it does not follow from linking the current C API. No specific IPC library is selected or required by the evidence so far. | Evaluate the operational need first. Keep this distinct from the default trusted in-process model. |

The official Libretro core guide describes a libretro core as a single library loaded by a frontend, whether built static or dynamically. It also says the API is single-instance by design, callback based, and has no general thread-safety guarantee. That API is a compatibility interface, not process isolation. Therefore adding libretro to LibFuturo would not by itself preserve a process boundary or provide an mGBA-to-GabbaBoy state migration path.

The Libretro docs also describe serialization as optional, define it as core state used for save states/rewind, and warn that save states are not generally portable across emulators. This supports keeping runtime/state identities separate. It does not establish the precise compatibility behavior of a particular mGBA release; this research does not inspect or claim that format.

## Alternatives considered

| Candidate | Why not add it now |
|---|---|
| mGBA as a new LibFuturo dependency | The architecture decision does not require LibFuturo to build or embed mGBA. Adding it would couple the SDK to Playstead's current runtime and confuse two host routes. |
| Libretro API or loader | No accepted LibFuturo requirement asks for this bridge. It is an alternate integration API and would need its own capability and evidence contract. It is not a process sandbox. |
| IPC/RPC framework | No process-isolation requirement or selected target has established the required transport, supervision, or failure semantics. Select OS primitives or a maintained dependency only after a concrete process model is chosen. |
| Save-state conversion library/format | There is no demonstrated common format between mGBA and GabbaBoy. Do not create a new serializer or claim conversion based on battery-save size. |
| New storage/database layer | Persistent library and durable save revision policy belong to Playstead. The LibFuturo snapshot API supplies a host-owned opaque buffer, not a storage service. |

## Unresolved inputs for later implementation planning

- The exact Playstead frontend/runtime process ownership and package deployment were not verified from a Playstead checkout in this task. Do not assume its launch model from product-level descriptions.
- The precise mGBA version, state format, content-routing rules, and existing save migration behavior remain uninspected. Any migration proposal needs versioned primary-source evidence and generated-fixture tests before making a compatibility promise.
- The target platforms, shipping/distribution policy, and whether a separate-process trust boundary is required must be settled before choosing any new build or IPC dependency.

## Sources

### Repository evidence

- `CMakeLists.txt` — C17/CMake version, static SDK target, optional core flags, exact-pinned CMake FetchContent probes, and installed CMake package exports.
- `.planning/PROJECT.md` — selected trusted in-process core model; plugins and crash isolation deferred; host-owned durable save policy.
- `.planning/workstreams/playstead-integration/milestones/v1.3-MILESTONE-AUDIT.md` — exact local GabbaBoy snapshot route and explicit non-claims about Playstead cutover, mGBA interchange, and crash isolation.

### Primary external sources

- [Libretro core development overview](https://docs.libretro.com/development/cores/developing-cores/) — core library loading, API/lifecycle, serialization, and threading guidance. Current documentation, read 2026-11-17.
- [Libretro installation guide and glossary](https://docs.libretro.com/guides/install-windows/) — distinguishes frontends, cores, save files, and save states; warns save states are not generally portable to a different emulator. Current documentation, read 2026-11-17.
- [CMake FetchContent documentation](https://cmake.org/cmake/help/latest/module/FetchContent.html) — configure-time dependency population and pinned source details.
- [CMake Using Dependencies guide](https://cmake.org/cmake/help/latest/guide/using-dependencies/) — package-config and FetchContent consumer patterns.

**Confidence:** High for the current LibFuturo stack and what its existing package can expose; medium for the relative costs of Playstead host options because the Playstead source tree and exact mGBA version were not inspected. The recommendation is intentionally limited to making the architecture decision without changing the runtime stack.
