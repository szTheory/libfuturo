# Project Research Summary

**Project:** libfuturo  
**Domain:** console emulator core/host integration contract  
**Researched:** 2026-10-31  
**Confidence:** high in inspected API/source facts; medium in proposed architecture; runtime feasibility untested.

## Executive Summary

The maintainer requested extensive upstream research, then selected a native headless integration outcome. The accepted direction is a specification, small C-compatible SDK, executable conformance and a real installed consumer. A synthetic conformance core enables deterministic development/fault coverage; nesturbator is the preferred first real integration through a thin adapter around its existing C API. Real game-written progress across process restart remains mandatory.

Research is already complete enough to scope the first milestone. This directory is a compact GSD-facing synthesis of the [retained research dossier](../../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md), including fresh-context research, adversarial review, public-source audits and authorized read-only owned-core reviews. It adds no new ecosystem survey or runtime evidence. Requirements/roadmap approval still govern detailed commitments.

## Key Findings

- **Stack:** small C boundary/glue, selected trusted in-process core, conventional installed native package/consumer; preserve upstream builds and pin public inputs. See [STACK.md](STACK.md).
- **Features:** explicit lifecycle/time/input/output/error semantics; synthetic faults; real nesturbator integration; host-owned save/reopen path; installed consumer and automated evidence. See [FEATURES.md](FEATURES.md).
- **Architecture:** one public host boundary serving synthetic and real backends, one canonical machine implementation, separate host storage and optional later platform bindings. See [ARCHITECTURE.md](ARCHITECTURE.md).
- **Pitfalls:** synthetic-only completion, invented timing/restore guarantees, save-vs-snapshot confusion, hidden source dependencies, unqualified support and vacuous test gates. See [PITFALLS.md](PITFALLS.md).

## Implications for Roadmap

Build a minimal executable consumer path early, rather than completing all technical layers before integration. Let synthetic output/faults make the contract observable; start real adapter mapping before semantics harden; prove actual save restart and failed-write preservation through installed artifacts before milestone completion. The selected phase structure mode and approved requirements should determine grouping; this summary does not prescribe a fixed phase count.

Muhtari is the leading next core comparison; actual native play, browser qualification, plugins, crash isolation and broad stability remain future scoped outcomes. Existing upstream safety stops remain intact. No initial acceptance depends on restarting another project's CI or requiring an upstream native libfuturo export.

## Confidence Assessment

| Area | Confidence | Remaining evidence |
|---|---|---|
| Product/first outcome | High | Explicit maintainer direction; requirements and roadmap approved, implementation pending |
| Public owned-core API fit | High for inspected source | Pin and execute the actual package/adapter |
| Architecture and sequence | Medium | First installed synthetic/real consumers must challenge it |
| Persistence and failure rules | Medium | Real save fixture, host write fault and fresh-process reopen |
| Toolchain/platform support | Unqualified | Actual build/runtime rows and exact dependencies remain unrun |

Phase planning should investigate public core/artifact pins, frame/output/save API mappings, lawful generated fixtures, installed packaging and the smallest reliable host write/restart path. Optional snapshots need their own proof if promoted. General analogies add little until those experiments run.

## Sources

- [Current project context](../PROJECT.md) and [standing workflow defaults](../WORKFLOW.md).
- [Nesturbator source/API/package review](../../docs/research/upstream-2026-10-31/09-nesturbator-integration.md).
- [Muhtari source/API/persistence review](../../docs/research/upstream-2026-10-31/10-muhtari-integration.md).
- [Updated owned-core sequence](../../docs/research/upstream-2026-10-31/11-owned-core-sequence.md).
- [Full synthesis, primary references and evidence limits](../../docs/research/upstream-2026-10-31/RECOMMENDATIONS.md).

*Initialization is complete; approved requirements and roadmap govern phase work. No libfuturo implementation, conformance, core run or target support is claimed.*
