# Phase 01 unresolved probes and planning assumptions

No SPEC exists. Preserve all twelve supplied edge-probe rows as **unresolved**; the plan's explicit engineering choices below make implementation deterministic but are not fabricated probe resolutions. Verification must review actual evidence and distinguish an assumption from a proved guarantee. Four unclassified rows remain unclassified. No additional user acknowledgment is needed for routine choices already delegated by CONTEXT discretion.

| Requirement | Probe category | Status | Supplied probe | Explicit assumption and planned evidence |
|---|---|---|---|---|
| SPEC-02 | concurrency | unresolved | If interrupted or run in parallel, what is guaranteed? | Experimental compatibility text does not grant concurrency or interruption semantics. Plan 01 documents synchronous serialized calls; Plan 03 tests sequential independence only. |
| SDK-01 | unclassified | unresolved | unclassified — review manually | Public header contains C17 scalars/opaque ownership and no private/device/language objects. Plan 01 builds public-only consumer and agent reviews compile inputs/header. No invented classification. |
| CORE-01 | unclassified | unresolved | unclassified — review manually | Plan 01 asserts exact synthetic identity/capability/limit and known unsupported results. Probe remains unclassified pending manual engineering review of evidence. |
| CORE-02 | idempotency | unresolved | What happens if this runs twice on the same input? | Fresh create owns new state; replacing the same input is idempotent; advancing is deliberately stateful; destroy clears the owning handle and repeat-null destroy is harmless. Plan 03 checks public lifecycle cases. Stale aliases remain invalid caller use. |
| CORE-02 | concurrency | unresolved | If interrupted or run in parallel, what is guaranteed? | One synchronous call per instance; no callbacks reenter, cancellation, overlapping destroy or qualified concurrency. Plan 01 normative contract and Plan 03 sequential interleaving evidence. |
| CORE-04 | unclassified | unresolved | unclassified — review manually | Pending input is sampled at positive advance entry and held across its steps. Plan 01 literal multi-step case and Plan 03 replacement/rejection behavior. No fabricated taxonomy. |
| CORE-05 | concurrency | unresolved | If interrupted or run in parallel, what is guaranteed? | No async interruption/wall-time guarantee. Integer guest bound and zero synthetic quantum overshoot are profile-specific. Plan 01 literal progress and Plan 03 limits/no-progress assertions. |
| CORE-06 | unclassified | unresolved | unclassified — review manually | Gray8 two-row image has explicit width/height/byte stride/touched extent; buffers remain host-owned. Plans 01/03 metadata, canaries and retained-buffer checks; classification remains open. |
| CORE-07 | boundary | unresolved | What happens exactly at each min/max/threshold — and one step either side? | Plan 03 covers zero, one below/exact/one above required audio capacity, max eight samples and zero work, as stated in 01-PROFILE.md. |
| CORE-07 | precision | unresolved | Where can precision loss, overflow, or rounding/tie-breaking occur — and what is the exact contract? | Integer signed-16 samples, rational 8000/1 metadata, count in samples; no floating conversion/tie. Plan 03 bounds and checked size arithmetic; exact literals in Plan 01. |
| CONF-01 | boundary | unresolved | What happens exactly at each min/max/threshold — and one step either side? | Plan 03 matrix covers work, lifetime, mask, record, video/audio/media capacity and stride arithmetic limits with unchanged-state controls. |
| CONF-01 | precision | unresolved | Where can precision loss, overflow, or rounding/tie-breaking occur — and what is the exact contract? | Synthetic units integer, max eight guest steps, bounded accumulator/sample values, checked host extents and literal byte/sample oracle. Plans 01/03 establish exercised results; no generic precision claim. |

Input coverage is unchanged: applicable 12, resolved 0, unresolved 12, unclassified 4, explicit verification resolutions 0, backstop resolutions 0. Planned checks are not executed proof.

## Prohibition recall and precision pass

Performed requirement by requirement. This non-user-facing native utility introduces no persuasion, scoring, personal decision, telemetry or user-data collection surface. Scope/trust/claims are already explicit accepted product constraints. Routine correctness negatives belong to edge tests; security canon belongs to the threat registers and `$gsd-secure-phase`. No product-specific new values/safety/ethics prohibition survives precision filtering; none was silently dismissed as resolved.

| Requirement | Recalled unwanted direction | Precision disposition |
|---|---|---|
| SPEC-02 | Imply stable ABI, broad compatibility, affiliation or unsupported qualification | Existing accepted experimental/evidence constraints, implemented by Plans 01/04; no new bespoke prohibition minted. |
| SDK-01 | Device/UI objects leak into C API; concealed runtime dependency | Routine contract correctness and accepted D-11/D-12 boundary; Plans 01/04. |
| CORE-01 | Report fabricated capabilities or hide unsupported output | Routine truthful capability contract already explicit; Plan 01. |
| CORE-02 | Leak/double-free or imply crash containment | Routine ownership correctness plus accepted trusted-core scope; Plan 03 and threat models. |
| CORE-04 | Sample input unpredictably or imply device access | Routine ordering correctness and explicit host/device boundary; Plans 01/03. |
| CORE-05 | Imply deadline/preemption or fabricate guest precision | Existing D-05 product boundary, implemented by Plans 01/02/03; no new values constraint. |
| CORE-06 | Write outside buffers, expose stale memory | Security canon and routine bounds/lifetime correctness; Plans 01/03 and `$gsd-secure-phase`. |
| CORE-07 | Unbounded samples or private-memory disclosure | Security canon and routine output correctness; Plan 03 and `$gsd-secure-phase`. |
| CONF-01 | Use restricted ROM/private saves, mistake synthetic media for durability, derive oracle from implementation | Existing lawful-fixture/D-08/D-10 constraints, implemented explicitly; no new bespoke values surface. |

Output: `items: []`; coverage applicable/resolved/unresolved all zero, verification test/judgment both zero. A later newly surfaced bespoke prohibition must remain descriptor-less flagged-unverified until actually resolved; this zero is not permission to discard one.

## Other unresolved prerequisites

- Public nesturbator pin build/link/create/destroy is source-supported but unexecuted. Plan 02 runs it early; a failure stays visible and cannot be replaced by synthetic success.
- GitHub actual owner plan, usage, visibility, budget/payment settings and run volume remain unknown. Plan 04 prepares the record/workflow locally; Plan 05 gates publication/activation on verified account facts and concrete approval, then requires an actual successful hosted run. No repository creation/upload or activation is authorized by planning. Pending activation is not CI pass and leaves Phase 1 incomplete.
- Proposed `./scripts/check.sh` and all implementation paths are pending creation by Plan 01; there is no prior proven command. Cold source acquisition/build duration is unmeasured; sixty seconds is a feedback target, not a false bound. Use bounded command timeouts and report actual latency.
- Compiler patch identity is observed per run; `macos-15` pins OS major/architecture, not a provider image patch. No compatibility/performance/other-platform or installed-consumer claim follows.
