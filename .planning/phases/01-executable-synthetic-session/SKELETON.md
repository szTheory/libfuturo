# Walking Skeleton — libfuturo

**Phase:** 1  
**Generated:** 2026-10-31  
**Evidence status:** Planned architecture; no implementation, build, test or CI run has occurred.

## Capability to prove end-to-end

A host author compiles a C program using public SDK declarations and observes a prescribed synthetic input/progress/A/V/in-memory-media session.

## Architectural decisions

| Decision | Choice | Rationale and evidence limit |
|---|---|---|
| Language and build | C17, CMake 3.25+, CTest, plain C checks | Matches the selected public boundary and source-reviewed upstream requirement; execution pending. |
| Public path | Public C SDK -> owned synthetic instance -> C host-owned buffers | Explicit serialized ownership and profile semantics; experimental source contract. |
| Oracle | Independent literal session table | Avoids shared implementation mistakes; one wrong-value control calibrates it. |
| Local run | `./scripts/check.sh` | Planned full-stack equivalent for a native library; script does not exist yet. |
| Native profile | macOS arm64 | Required row only; report actual Clang/CMake/SDK/image versions. |
| Real-core probe | Full-SHA nesturbator embedded static target | Separate build/link/create/destroy feasibility proof; no cartridge/frame run. |
| Data layer | In-memory synthetic guest media only | No database or host durability in this phase. |
| Auth, UI, device APIs | None | Native SDK and headless consumer have no service/UI layer. |
| Hosted checks | GitHub Actions standard `macos-15` arm64 | Plan 04 prepares locally; Plan 05 gates actual owner/account cost and concrete publication approval, then requires a successful hosted run before Phase 1 acceptance. |
| Layout | `include/libfuturo/`, `src/`, `examples/synthetic/`, `tests/`, `cmake/`, `scripts/` | Small public/private/test boundaries with no private consumer include path. |

## Stack touched in Phase 1

- [ ] C17 public declaration, static library, C consumer and CTest scaffold.
- [ ] Logical input -> guest work -> described A/V and copied in-memory media.
- [ ] Literal consumer oracle, invalid/boundary cases, partial-init cleanup and wrong-value control.
- [ ] Canonical local command and matching gated CI configuration.
- [ ] Separately reported public-pin build/link/create/destroy probe.

No database, authentication, website routing, player UI or deployment service applies. The diagram's ASCII form is `C host -> public SDK -> synthetic core -> host-owned A/V + media copy`, with `literal oracle -> public consumer assertions` and a separate `public nesturbator pin -> static library -> bounded probe` path.

## Out of scope

Real cartridge/frame execution is Phase 2; host durability/fresh-process recovery is Phase 3; installation/relocation acceptance is Phase 4. Browser/player/device work, native plugins, isolation, wider support rows and a second real core remain deferred. No repository publication, account activation or renewed upstream campaign authority follows from this record.

## Subsequent slices

Phase 2 tests the same public boundary against an actual frame-oriented core. Phase 3 adds host-owned durable progress and failure recovery. Phase 4 proves relocated installed adoption and complete aggregation. These phases inherit accepted decisions and recorded evidence, not unrun claims; revise experimental shapes when actual integration evidence warrants it.
