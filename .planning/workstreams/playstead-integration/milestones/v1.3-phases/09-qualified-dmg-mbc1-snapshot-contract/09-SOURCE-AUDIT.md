# Phase 9 source coverage audit

Planning record only. These rows describe planned coverage; they do not claim implementation or passing runtime checks.

The approved `09-CONTEXT.md` uses unnumbered decision bullets. The following aliases identify those existing decisions without changing them:

| Alias | Locked decision |
|-------|-----------------|
| D-01 | Exact DMG profile/default configuration and DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no-RTC topology. |
| D-02 | Optional/default-off support; other loaded content and unsupported operations return `LF_UNSUPPORTED` without mutation. |
| D-03 | Restore requires exact LibFuturo build, pinned GabbaBoy source/build, profile/configuration, native format, content identity and bounds. |
| D-04 | Existing public API, caller-owned opaque storage and exact extent. |
| D-05 | Size/capture do not advance execution; short capacity preserves the full destination and machine. |
| D-06 | Malformed/incompatible/over-limit restores refuse before changing outputs, native state, continuation, media or generation. |
| D-07 | Preserve DMG battery saves, CGB behavior, other qualified routes and unsupported declarations. |
| D-08 | SDK capability only; no Playstead cutover or repository edits. |
| D-09 | No mGBA interoperability or broad Game Boy compatibility claims. |
| D-10 | Trusted in-process core remains; no crash isolation or sandboxing. |
| D-11 | No additional frontend/cartridge/CGB/core/platform qualification, portable cross-build format, crash durability, hosted CI, release, tag, publication or hardware. |

## Multi-source coverage

| Source | ID | Outcome or constraint | Plan | Status |
|--------|----|-----------------------|------|--------|
| GOAL | Phase 9 | Host uses the selected public snapshot route with exact identity and predictable success/refusal effects. | 09-01, 09-02, 09-03 | COVERED |
| REQ | PROFILE-01 | Profile-level route discovery and exact instance topology admission. | 09-01, 09-02 | COVERED |
| REQ | SNAP-01 | Exact caller-owned extent, no guest advance, whole-span short-buffer preservation. | 09-01 | COVERED |
| REQ | SNAP-02 | Exact matching identity and successful native plus adapter restoration. | 09-01, 09-02 | COVERED |
| REQ | SNAP-04 | Attributable refusal classes and independent mutation/continuation oracles. | 09-02 | COVERED |
| REQ | COMPAT-01 | Default-off, DMG battery, CGB, MBC5, unsupported and other qualified source routes. | 09-01, 09-02, 09-03 | COVERED |
| RESEARCH | Dispatch | Reuse public API with guarded private adapter dispatch. | 09-01 | COVERED |
| RESEARCH | Eligibility | Capability is profile-level; each operation checks exact loaded MBC1 topology, including equal-size MBC5 negative control. | 09-01, 09-02 | COVERED |
| RESEARCH | Wrapper | Explicit endian encoding, checked arithmetic, bounded extent, full loaded-content SHA-256 and verified core/build identity. | 09-01, 09-02 | COVERED |
| RESEARCH | Capture | Native size/capacity preflight before writes; header publication after native save. | 09-01 | COVERED |
| RESEARCH | Continuation | Serialize all adapter execution/input/frame/stop state; publish only after native acceptance. | 09-01, 09-02 | COVERED |
| RESEARCH | Errors | Snapshot-local malformed/identity status mapping preserves generic core mapping. | 09-01, 09-02 | COVERED |
| RESEARCH | Media | Native state contains RAM; receiver-local generation remains distinct from host durable revisions. | 09-01, 09-02 | COVERED |
| RESEARCH | Oracles | Independent literal frame/AV/time/media checks, checksum-repaired semantic vectors and ordinary-failure controls. | 09-01, 09-02 | COVERED |
| RESEARCH | Qualification | Local macOS arm64 source consumer, cheap exact-object preflight and retained canonical regressions. | 09-01, 09-03 | COVERED |
| CONTEXT | D-01 | Exact selected route. | 09-01, 09-02 | COVERED |
| CONTEXT | D-02 | Optional/default-off and unsupported effects. | 09-01, 09-02, 09-03 | COVERED |
| CONTEXT | D-03 | Exact compatibility identity. | 09-01, 09-02 | COVERED |
| CONTEXT | D-04 | Existing API and caller ownership. | 09-01 | COVERED |
| CONTEXT | D-05 | No advance and short-buffer no-write. | 09-01 | COVERED |
| CONTEXT | D-06 | Complete mutation-free refusal. | 09-02 | COVERED |
| CONTEXT | D-07 | Preserve existing route behavior. | 09-01, 09-02, 09-03 | COVERED |
| CONTEXT | D-08 | No Playstead work. | All plans' scope | COVERED |
| CONTEXT | D-09 | No interoperability/broad claims. | 09-02, 09-03 | COVERED |
| CONTEXT | D-10 | In-process trust model. | 09-01, 09-03 | COVERED |
| CONTEXT | D-11 | Selected platform and operational limits. | All plans' scope | COVERED |

Deferred exclusions are not missing coverage: fresh-process R2/R3 and explicit host save commitment belong to Phase 10; relocated installed snapshot proof and public adopter guidance belong to Phase 11. Existing source save/restart tests may run as regressions without claiming the new snapshot/save journey.

## Dependencies and ownership

| Plan | Needs | Creates | Wave |
|------|-------|---------|------|
| 09-01 | Existing public API, pinned codec and generated battery fixture | Working public snapshot tracer and capture/continuation checks | 1 |
| 09-02 | 09-01 wrapper and consumer modes | Complete refusal matrix and independent failure controls | 2 |
| 09-03 | Both prior plans' source tests | Source-only canonical regression command, qualification record and final review | 3 |

Shared adapter, consumer and root CMake ownership requires sequential waves. There is no same-wave file overlap. No external setup or new dependency is required. Estimate calibration returned factor 1 and low confidence with zero samples; each plan's estimate uses that result.
