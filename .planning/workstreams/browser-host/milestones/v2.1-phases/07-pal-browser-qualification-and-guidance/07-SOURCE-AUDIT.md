# Phase 7 source coverage audit

Prepared 2026-11-12. All rows below are planned coverage, not implementation or test results. CONTEXT.md contains semantic locked decisions without D-NN identifiers; its decision text is covered explicitly here and in plan actions.

| Source | Item | Plan | Status |
|--------|------|------|--------|
| GOAL | Reproducible exact NTSC/PAL browser journeys, save compatibility and accurate current-source guidance | 01–03 | COVERED |
| REQ | HOST-09: valid old save refusal, preservation, explicit no-save/delete and new-build reload | 02, 03 | COVERED |
| REQ | VERIFY-04: strict exact relocated profile/source/artifact/browser/scenario qualification | 01–03 | COVERED |
| REQ | DOC-03: exact profile/output/save choices and browser evidence limits | 03 | COVERED |
| RESEARCH | Runtime-selected profile observation distinct from package declaration, including ordered tracer transitions | 01 | COVERED |
| RESEARCH | Existing store validates historical row; current build-only mismatch causes refusal | 02 | COVERED |
| RESEARCH | Real no-save startup, unchanged selected row, no import/replacement and explicit selected deletion | 02 | COVERED |
| RESEARCH | Current-build post-delete save and pre-advance restore after orderly reload | 02 | COVERED |
| RESEARCH | Mandatory new fields, safe projection and one-fault mutation controls | 01, 02 | COVERED |
| RESEARCH | Eight serial scenarios, no retries, existing run/source/artifact/privacy failure controls | 01–03 | COVERED |
| RESEARCH | Existing pins, Node/CDP stack, one Linux job, no packages or speculative CI changes | 01–03 | COVERED |
| RESEARCH | Fast contracts/focused diagnostics then final clean committed-source canonical route | 01–03 | COVERED |
| RESEARCH | Hosted source/ref gate and current timing evidence do not justify a waiting loop or new infrastructure | 03 | COVERED |
| CONTEXT | Historical exact core and LibFuturo build IDs, valid same-content envelope/payload/extent/digest | 02 Task 1 | COVERED |
| CONTEXT | Trusted Start without saving, unchanged private row and zero restore/import/replacement during play | 02 Task 1 | COVERED |
| CONTEXT | Explicit confirmed deletion preserves independent row and permits current save/reload before advance | 02 Task 2 | COVERED |
| CONTEXT | Generated/licensed content and privacy-safe in-page comparisons only | 02, 03 | COVERED |
| CONTEXT | Eight-scenario one-attempt inventory, existing host-saves extension | 01, 02 | COVERED |
| CONTEXT | Separate declared package set and runtime profile selection, ordered NTSC/PAL/NTSC tracer | 01 | COVERED |
| CONTEXT | Explicit required compatibility/profile fields and negative controls, no unsafe evidence | 01, 02 | COVERED |
| CONTEXT | Exact source/build/fixture/browser/artifact/run identity and no skipped/failed/cancelled/retried acceptance | 01–03 | COVERED |
| CONTEXT | Focused checks then one final unfiltered no-argument canonical route after relevant source/docs commit | 01–03 | COVERED |
| CONTEXT | Existing pinned row/single Linux job, no dependency/product test API/cache/shard/retry | 01–03 | COVERED |
| CONTEXT | Hosted execution pending without exact tested-source/ref/workflow mapping | 03 | COVERED |
| CONTEXT | Guidance names old-row choices, current reload behavior, exact target limits and no broadened claims | 03 Task 1 | COVERED |
| CONTEXT | No maintainer-run UAT | 01–03 | COVERED |

No deferred idea is promoted. Other browsers, hardware, crash/power-loss recovery, eviction/private-mode guarantees, migration, extra cores/profiles, sibling operations and publication remain outside this phase.

The plans are sequential because 01 and 02 share CDP/report/schema files, and final acceptance depends on both. Estimates apply the repository calibration factor 0.5 with five samples and `med` confidence.
