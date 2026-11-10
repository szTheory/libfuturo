# Phase 1: Muhtari Emscripten Package and Consumer - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in `01-CONTEXT.md` — this log preserves alternatives considered.

**Date:** 2026-11-09  
**Phase:** 1-Muhtari Emscripten Package and Consumer  
**Areas discussed:** Build isolation and package graph, adapter feasibility and identity, browser runtime and automation, consumer acceptance boundary

---

## Build Isolation and Package Graph

| Option | Description | Selected |
|--------|-------------|----------|
| Opt-in shared CMake route with core-specific guards | Reuse the existing project and source while excluding Nesturbator fetch/target/dispatch from the browser target. | ✓ |
| Separate duplicated browser project | Create an independent build graph that risks diverging from native package semantics. | |
| Build both cores for the browser | Keeps the existing graph, but violates the Muhtari-only route and adds unnecessary artifacts. | |

**Selection:** `[auto]` Recommended option selected under the maintainer's standing instruction to follow coherent recommendations.  
**Notes:** Preserve native defaults, default-off API 7 behavior, and required native tests. Create a distinct exported browser package and verify relocation from a separate C consumer.

---

## Adapter Feasibility and Identity

| Option | Description | Selected |
|--------|-------------|----------|
| Run exact-pin feasibility first; make narrow compatible fix if needed | Compile the API 8 adapter and exact released core with the pinned SDK; change only LibFuturo-owned portability code if evidence requires it. | ✓ |
| Preemptively redesign snapshot identity | Changes semantics before the toolchain identifies a concrete incompatibility. | |
| Replace the core or request upstream changes | Expands scope before the exact source has been tried. | |

**Selection:** `[auto]` Recommended option selected under the maintainer's standing instruction to follow coherent recommendations.  
**Notes:** Preserve native identity behavior and the public contract. A need for upstream changes, a different profile, or a new identity/API policy is a real stop for this route.

---

## Browser Runtime and Automation

| Option | Description | Selected |
|--------|-------------|----------|
| Pinned Chrome for Testing plus Node built-in CDP | Use official browser artifacts and Node's existing `fetch`/`WebSocket`; avoid a separate browser automation dependency. | ✓ |
| Pinned Playwright plus its Chromium | Adds a test dependency but provides maintained browser controls. | |
| ChromeDriver/WebDriver | Adds a second versioned browser executable and a stale host driver is already mismatched. | |

**Selection:** `[auto]` Recommended option selected under the maintainer's flat-dependency preference.  
**Notes:** Serve and launch in one container/network namespace, use an isolated temporary browser profile, and reconsider a maintained client only if Phase 2 shows concrete flakiness or maintenance cost. This resolves the conflict between the original research synthesis and the accepted roadmap.

---

## Consumer Acceptance Boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Relocated real-core consumer plus actual browser startup and identity | Prove final JS/Wasm, loopback HTTP load in pinned Chromium, expected identity, and a mismatch refusal before content load. | ✓ |
| Stop after Wasm compilation | Does not prove installed consumer packaging or actual browser startup. | |
| Include full browser host behavior and CI now | Pulls Phase 2 host behavior and Phase 3 full CI route into this phase. | |

**Selection:** `[auto]` Recommended option selected under the maintainer's standing instruction to follow coherent recommendations.  
**Notes:** Preserve native verification in this phase. Full host behavior belongs to Phase 2 and the complete recurring browser CI journey belongs to Phase 3.

---

## the agent's Discretion

- Select exact target/package names, the exact Chrome for Testing version/checksum, compiler and linker settings, CMake helper boundaries, and minimal harness details using project conventions and measured compatibility.
- Use the official pinned SDK image and verify the resolved platform. Keep output-affecting toolchain settings and final artifact hashes in the report.
- Do not add new dependencies absent concrete evidence; retain negative controls that catch distinct failure classes.

## Deferred Ideas

- Full browser player behavior is Phase 2; the complete canonical local and hosted Linux CI browser route is Phase 3.
- Persistent saves/snapshots, additional browsers or devices, GPU/workers/threads, and Nesturbator browser support remain outside this phase.
