# Phase 7 Discussion Log

**Date:** 2026-11-12  
**Scope:** PAL browser qualification, v0.11.1 save compatibility and guidance.

## Fan-out findings

| Lens | Evidence-backed finding | Recommendation adopted |
|---|---|---|
| Save/storage correctness | The current real-browser refusal helper mutates a profile identity and payload. It does not represent an authentic v0.11.1 build mismatch or test “Start without saving.” The host already blocks persistence after refusal and provides an explicit no-save and selected-delete path. | Seed a structurally valid historical row, validate it under the old identity, prove current-build refusal and byte/field preservation through no-save play, then confirm selected deletion and current-build save/reload. Keep all row comparisons in browser memory. |
| Historical identity / security | The exact v0.11.1 source, core build ID and LibFuturo package build ID are available in prior qualification evidence. The row must keep all other identity and envelope fields valid so refusal proves the upgrade boundary, not generic corruption. | Use the recorded historical identity and deterministic fixture; assert no import/write during refusal and no-save play, no raw row/content data in reports, and preservation of an unrelated row. |
| Test/report architecture | `host-saves`, report aggregation, mutation fixtures and docs checks already cover the needed seams. The package profile set is reported, but per-scenario runtime-selected profile evidence is not yet required for every scenario. | Extend the existing eight-scenario `host-saves` route and strict report fields; add selected-profile evidence and a failing mutation for each new required claim. Do not add a new scenario or test API. |
| Build/release operations | The current workstream fixes one pinned Chrome row, one canonical local route and one Linux workflow. Existing route timings do not show a current hosted critical-path bottleneck; exact hosted source/ref/workflow binding is absent. | Keep one final no-argument local route after final committed changes. Preserve hosted CI as pending; make no job/cache/shard/retry/dependency change without fresh measured benefit. |
| Product/docs | Existing guidance already explains exact identity and general refusal, but Phase 7 must name the v0.11.1→v0.12.0 incompatibility and the choices the user has. | Update the save guidance and contract tests from actual route evidence; state only the pinned Chrome/fixture scope and existing orderly-reload guarantee. |

## Synthesis and adversarial check

The coherent minimum is one existing installed-consumer journey: a valid same-content v0.11.1 row is refused by v0.12.0, remains unchanged during the actual non-persistent session, is removed only after explicit confirmation, and is followed by a new current-build save/reload. The strict aggregate must prove those states and each scenario's selected profile independently from the package's declared profile set.

Adversarial checks considered: a corrupted seed could falsely pass as old-build refusal; no-save play could accidentally persist; deletion could target an unrelated row; a missing report field could silently skip a journey; report diagnostics could leak content/save data; package defaults could be mistaken for scenario execution; a local Docker pass could be mislabeled hosted CI; and unmeasured caches/jobs could lengthen maintenance without benefit. The recommendations above directly cover each fault class using existing seams.

## Decisions / open items

- All implementation choices remain inside accepted v2.1 requirements and Phase 7's ROADMAP boundary; no new product decision is needed.
- The exact old core build ID was resolved from the preserved v2.0 `host-input` browser report: `muhtari-d58f125297c4d63a7a8108112a5eafff6f53a76a`.
- Hosted execution remains an external pending gate. No sibling-repository operation, hardware run, new workflow/job, publication, or user UAT is in scope.
- Independent reviewers found no need for new dependencies or another scenario. Continue with one bounded plan and agent-run verification.

## Research artifacts

- [Phase 7 research](07-RESEARCH.md)
- [Phase 7 pattern map](07-PATTERNS.md)
- [v2.1 milestone context](../../milestones/v2.1-MILESTONE-CONTEXT.md)
- [Phase 6 verification](../06-multi-profile-browser-consumer/06-VERIFICATION.md)
