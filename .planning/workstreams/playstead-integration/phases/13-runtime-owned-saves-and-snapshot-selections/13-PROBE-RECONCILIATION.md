# Phase 13 Spec-less Probe Reconciliation

- **Recorded:** 2026-11-18
- **Input:** Phase 13 requirements RUNTIME-02, RUNTIME-03, RECORD-01, RECORD-02, RECORD-03, RECORD-04
- **SPEC status:** No `13-SPEC.md`; the default-on spec-less edge probe and prohibition recall were used.

## Edge probe output

The deterministic edge probe returned 17 applicable items: 0 resolved, 17 unresolved, 3 unclassified. The list below preserves the source order and exact requirement/category/probe values. `E01`–`E17` are local row labels added because the probe output supplies no item ID. Every entry remains flagged and unresolved unless later target evidence resolves it; no item was auto-dismissed.

| Row | Requirement | Category | Status | Verification | Exact probe | Disposition |
|-----|-------------|----------|--------|--------------|-------------|-------------|
| E01 | RUNTIME-02 | unclassified | unresolved | — | unclassified — review manually | Keep as a flagged assumption; review the existing-session resolver and preserve its current mGBA runtime and records. |
| E02 | RUNTIME-03 | boundary | unresolved | — | What happens exactly at each min/max/threshold — and one step either side? | Keep as a flagged assumption; establish accepted and rejected identity boundaries from the target contract. |
| E03 | RUNTIME-03 | adjacency | unresolved | — | When two things are exactly equal or just touch, do they merge, collide, or separate? | Keep as a flagged assumption; specify exact same-owner and different-owner identity behavior. |
| E04 | RUNTIME-03 | empty | unresolved | — | What is the result for empty, single-element, or null input? | Keep as a flagged assumption; establish empty/null identity and record-creation behavior. |
| E05 | RUNTIME-03 | ordering | unresolved | — | When elements compare equal, is output order specified and stable? | Keep as a flagged assumption; establish whether revision ordering affects selection. |
| E06 | RUNTIME-03 | precision | unresolved | — | Where can precision loss, overflow, or rounding/tie-breaking occur — and what is the exact contract (e.g. half-up vs half-to-even, ceil/floor/truncate)? | Keep as a flagged assumption; establish that identity digests are compared in full without truncation or lossy coercion. |
| E07 | RUNTIME-03 | idempotency | unresolved | — | What happens if this runs twice on the same input? | Keep as a flagged assumption; establish target retry and duplicate-record/acknowledgment behavior. |
| E08 | RUNTIME-03 | concurrency | unresolved | — | If interrupted or run in parallel, what is guaranteed? | Keep as a flagged assumption; establish only the target's verified transaction/serialization guarantees. |
| E09 | RECORD-01 | adjacency | unresolved | — | When two things are exactly equal or just touch, do they merge, collide, or separate? | Keep as a flagged assumption; prove different runtime owners resolve to distinct battery lines while identical owner/content keys resolve consistently. |
| E10 | RECORD-01 | empty | unresolved | — | What is the result for empty, single-element, or null input? | Keep as a flagged assumption; establish first-line creation and missing-owner behavior without rewriting mGBA records. |
| E11 | RECORD-01 | ordering | unresolved | — | When elements compare equal, is output order specified and stable? | Keep as a flagged assumption; establish target revision ordering and tie behavior. |
| E12 | RECORD-01 | idempotency | unresolved | — | What happens if this runs twice on the same input? | Keep as a flagged assumption; establish whether retries create duplicate revisions or acknowledgments. |
| E13 | RECORD-01 | concurrency | unresolved | — | If interrupted or run in parallel, what is guaranteed? | Keep as a flagged assumption; establish that concurrent owner-scoped operations cannot redirect another owner's line or selection. |
| E14 | RECORD-02 | unclassified | unresolved | — | unclassified — review manually | Keep as a flagged assumption; verify local/server state history and manual head/slot selection stay owner-scoped. |
| E15 | RECORD-03 | unclassified | unresolved | — | unclassified — review manually | Keep as a flagged assumption; verify independent battery-save and whole-machine snapshot capture, selection, and recovery. |
| E16 | RECORD-04 | idempotency | unresolved | — | What happens if this runs twice on the same input? | Keep as a flagged assumption; repeated refusals must not mutate records or acknowledgments, while valid retries follow established target semantics. |
| E17 | RECORD-04 | concurrency | unresolved | — | If interrupted or run in parallel, what is guaranteed? | Keep as a flagged assumption; refusal-before-mutation must hold under only the target's verified concurrency guarantees. |

**No-silent-drop check:** 17 probe items in, 17 rows accounted for, 0 resolved, 17 unresolved, 3 unclassified. These are discovery prompts, not proof that all listed behaviors are already specified.

## Prohibition recall → precision

The recall question was applied to each of the six phase requirements: “What could this feature silently become that the author would not want, but the requirements do not forbid?” The precision pass retained bespoke project values/safety constraints and routed routine correctness to requirement tests and canon security controls to the security review.

| Candidate | Recall candidate | Disposition | Reason / destination |
|-----------|-----------------|-------------|---------------------|
| P01 | Existing mGBA sessions or records are silently converted, aliased, reclassified, or rewritten as LibFuturo-owned. | Keep, descriptor-less, flagged-unverified | Violates the explicit legacy-preservation decision; `must_haves.prohibitions` in the plans retains it. |
| P02 | Commercial ROM/BIOS bytes or raw save/snapshot payloads are placed in tracked fixtures or logs. | Keep, descriptor-less, flagged-unverified | Project-specific content-rights and sensitive-payload constraint; generated/licensed fixtures are required. |
| P03 | A console label, byte extent, or revision provenance alone is treated as proof of runtime compatibility. | Drop as separate prohibition; retain requirement | The exact compatibility and refusal behavior is routine record-integrity behavior owned by RUNTIME-03 / RECORD-04 tests. |
| P04 | Same-content mGBA and LibFuturo saves share one mutable battery line. | Drop as separate prohibition; retain requirement | Routine persistence correctness owned by RECORD-01 and its owner-partition tests. |
| P05 | A machine snapshot is acknowledged or selected as a battery-save revision. | Drop as separate prohibition; retain requirement | Routine lane separation owned by RECORD-03 and restore/save tests. |
| P06 | A rejected mismatched request changes bytes, IDs, selected heads, or acknowledgments. | Drop as separate prohibition; retain requirement | Routine refusal correctness owned by RECORD-04 negative controls. |
| P07 | A valid retry creates duplicate selected revisions or acknowledgments. | Drop as separate prohibition; retain unresolved edge | Idempotency semantics are target-specific and remain flagged under E07/E12/E16. |
| P08 | Concurrent operations mutate another runtime owner's selection. | Drop as separate prohibition; retain unresolved edge | Concurrency guarantees are target-specific and remain flagged under E08/E13/E17. |
| P09 | A worker/sandbox or additional platform/profile is silently added. | Do not mint | Already explicitly deferred by CONTEXT.md; scope fence remains binding in each plan. |
| P10 | Credentials, PII, or general access-control failures enter logs or bypass authorization. | Canon referral | Covered by project security requirements and `$gsd-secure-phase`; do not duplicate a generic security prohibition here. |

**No-silent-drop check:** 10 recalled candidates in, 2 bespoke prohibitions retained, 7 routine/scope candidates routed to the listed requirement or locked scope fence, and 1 canon-security candidate referred to security review. No candidate was silently discarded. The two retained prohibitions remain descriptor-less and flagged-unverified until a later phase review has evidence to close them.

## Use in the plans

- The maintainer reassigned RUNTIME-03 to Phase 14 after Wave 0 found no Playstead LibFuturo consumer. Preserve the original 17-row probe and status ledger: Phase 13 carries E01 and E09–E17; Phase 14 must carry E02–E08. No row is resolved or dropped by this phase-boundary change.
- Phase 13 plans must reference this reconciliation and preserve E01 and E09–E17 statuses in their assumptions and goal-backward checks. Phase 14 planning must transfer E02–E08 with their original source text, status, and disposition.
- Plans must retain P01 and P02 as descriptor-less `must_haves.prohibitions` entries; no `check_*` descriptors are wired here.
- Target-specific discoveries may resolve an edge only with cited evidence and an explicit status update. Until then, keep it unresolved.
