# Stack research

Researched 2026-10-31; condensed from the completed [upstream research](../../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md), not a new survey. Confidence: high in inspected public/API facts; runtime feasibility remains untested.

## Recommended starting stack

- Small C-compatible SDK and straightforward C adapter/host glue around the selected owned C core. Exact language/compiler baseline belongs in phase planning.
- Selected trusted core linked in-process, initially static; no independent plugin ABI or sandbox claim.
- Conventional CMake install/export and a separate clean installed consumer are the leading SDK/package route. Preserve the upstream core's supported build rather than rewriting it.
- Nesturbator is the preferred first real core; use an exact publicly reproducible source/artifact pin and an owned generated battery-backed cartridge. Its frame unit, native palette representation, save spans and errors need explicit mappings.
- A tiny synthetic conformance core supplies prescribed outputs and bounded faults. It remains test/example code and cannot replace the real integration gate.
- Local macOS arm64 is the first practical native candidate. Other CI/OS/device rows require their own actual execution; no exact matrix/toolchain version has been qualified.

## Deferred choices

SDL3 is a candidate host-only dependency for later visible native play; actual browser bindings require their own toolchain/runtime proof. Muhtari is the leading next core comparison and lacks machine snapshots in the reviewed API. SameBoy is a researched fallback with build/pacing/state-decoder caveats. No additional core, UI framework, database, cloud service or package manager is an initial dependency.

## Sources and limits

[Owned-core sequence](../../docs/research/upstream-2026-10-31/11-owned-core-sequence.md), [nesturbator API/package evidence](../../docs/research/upstream-2026-10-31/09-nesturbator-integration.md), [muhtari API evidence](../../docs/research/upstream-2026-10-31/10-muhtari-integration.md), [CMake installed-package guidance](https://cmake.org/cmake/help/latest/guide/importing-exporting/index.html). Source inspection does not establish a working package or qualify a target. Pin actual inputs and component notices during implementation.
