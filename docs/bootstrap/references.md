# Public references and evidence status

Prepared: 2026-10-31. These are public primary-source starting points, not dependencies or endorsements. The upstream briefs and architecture tables are maintainer direction or proposed designs; this repository has not run core, host, browser or hardware qualification. No copied emulator source, test ROM, save, BIOS or third-party implementation is included.

## Sources checked for this starter pack

| Source | Relevant use | Limit |
|---|---|---|
| [Libretro core development documentation](https://docs.libretro.com/development/cores/developing-cores/) | Existing core/frontend lifecycle, input, A/V and serialization context | Does not establish behavior of every third-party core or prove libfuturo compatibility |
| [Emscripten runtime environment](https://emscripten.org/docs/porting/emscripten-runtime-environment.html) | Browser main-loop/runtime, memory and embedding constraints | Toolchain choice and a real browser proof are still required |
| [WebAssembly core specification introduction](https://webassembly.github.io/spec/core/intro/introduction.html) | Executable format and embedding distinction | Does not define a player, browser device APIs or the proposed core/host contract |
| [WASI](https://wasi.dev/) | Standardized WebAssembly host-interface context | WASI success does not exercise browser input, A/V scheduling or storage |
| [SDL3 official wiki](https://wiki.libsdl.org/SDL3/FrontPage) | Candidate host-level input, audio, window and graphics integration | Candidate foundation, not selected dependency or proof of target qualification |
| [GitHub Actions secure use](https://docs.github.com/en/actions/reference/security/secure-use) | Least privilege, untrusted-code and action/supply-chain considerations | Apply to actual workflows when authored; no workflows exist in this pack |
| [Semantic Versioning](https://semver.org/) | Public API compatibility vocabulary | Version numbers do not independently define ABI, state-format or behavioral compatibility |
| [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0) | Planned original-code licensing baseline and redistribution obligations | Not a license grant for this pack or permission to relicense dependencies; rights/attribution must be settled when applying it |

These pages were accessed for bounded context on the preparation date; they are mutable. Recheck exact supported versions, platform policy, licensing and dependency behavior when an implementation decision depends on them. Pin chosen toolchain/dependency revisions in implementation records. The project has not adopted a particular Wasm/WASI release, compiler, SDL version or binary interface.

## How to add evidence

Keep each factual claim next to its public source or tested artifact, with revision/date and scope. Distinguish source observation, historical third-party report, current executed result, inference, recommendation and accepted specification. A code path's presence is not an executed result. Multiple adapters sharing an implementation establish consistency when compared, not independent hardware accuracy.

Use public permalinks for implementation-specific citations. Where only a design requirement is intended, state its rationale without inventing a historical success claim. Keep experiments reproducible from public inputs, explicit options, named environments and lawful fixtures. Reports should name unrun and unsupported profiles rather than turning missing evidence into a pass.

## Open qualification work

Public naming/namespace checks are not trademark clearance. The project name is selected, but exact namespaces, final component rights/notices and release artifacts need their own verification. No external registration or publication has occurred through this starter pack.

All implementation outcomes are pending: language/toolchain, API/ABI/loading, reference core/host selection, timing/state semantics, browser execution, device support, performance, migration thresholds and release acceptance. Use [decisions](decisions.md) to target research that can materially change a choice rather than repeating a generic ecosystem survey.
