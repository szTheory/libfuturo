# Phase 02: Real-Core Session and Defined Failures - Discussion Log

> **Audit trail only.** Downstream agents consume `02-CONTEXT.md`, not this log.

**Date:** 2026-11-01
**Phase:** 02-Real-Core Session and Defined Failures
**Areas discussed:** bounded parser-input coverage, session-preservation oracle, verification cost/tooling, adversarial closure review

## User direction and interaction

- The preceding `$gsd-plan-phase 02 --gaps` stopped at the absent-CONTEXT choice. The options were to continue from existing requirements/evidence or run discussion first. No plans were written.
- The maintainer asked for a recommendation and said, “I think discuss is generally better.” The agent recommended a focused discussion of the undefined broad-coverage acceptance boundary. The maintainer then invoked `$gsd-discuss-phase 02`.
- The maintainer explicitly requested all relevant decision areas be considered through subagent fan-out, relevant engineering/security/product/maintenance lenses, primary-source research as useful, and an adversarial pass until diminishing returns. The instruction included synthesizing coherent recommendations and following them, with a preference for small flat dependency trees and understandable owned helpers.
- Selection is therefore delegated recommendation-following within the accepted scope. The agent did not run an invented four-question interview or attribute individual answers/approval phrases to the maintainer. Material new scope, authority, risk or operational budgets are not delegated by this record.
- The three existing completed plans are retained. The intended next workflow is additional gap planning, not replanning those delivered plans from scratch.

## Bounded parser-input coverage

| Option | Description | Selected |
|---|---|---|
| Deterministic partition corpus | Enumerate exact-pin format/header/payload/admission classes with expected statuses and generated boundary/mutation cases | Yes, under delegated recommendation selection |
| Coverage-guided fuzzing as acceptance | Discovery across instrumented paths; clean runs do not establish semantic coverage | No |
| Deterministic gate plus later bounded discovery | Retain the required semantic corpus; consider fuzzing only for a concrete remaining question | Future option, no campaign authorized |

**Rationale:** The original named examples remain insufficient. A finite reviewable matrix broadens evidence without claiming exhaustive parser safety or accepting every format-supported cartridge. See D-01–D-03.

## Session-preservation oracle

| Option | Description | Selected |
|---|---|---|
| Public paired same-history observations | Extend existing helpers with battery-media bytes/generation, bounded multi-frame continuation and span checks | Yes, under delegated recommendation selection |
| Fresh-instance replay | Useful selected calibration, with additional setup cost | Agent discretion if it adds distinct evidence |
| Internal snapshots/new inspection API | Coupled to internals, opaque state remains incomplete, restore is unsupported | No |

**Rationale:** The host-visible boundary owns acceptance. Valid accepts and expected refusals need separate oracles; allocator balance is different from allocator-call equality. Deliberate wrong-status and divergent-state controls calibrate the new comparisons. See D-04–D-07.

## Verification cost and tooling

| Option | Description | Selected |
|---|---|---|
| Existing required canonical route | Finite deterministic corpus, current result aggregation and retained installed regression route | Yes, under delegated recommendation selection |
| Isolated test-only parser instrumentation | Establish compilation scope without affecting installed archives | Preferred mechanism, feasibility verified during planning/execution |
| New mandatory fuzz/framework campaign | Extra instrumentation/harness/corpus work and no semantic substitute | No |

**Rationale:** Use current project tools and measure actual cost. No hosted dispatch or external project operation is added. Lack of parser-internal instrumentation must remain visible rather than being inferred from consumer linkage. See D-08–D-12.

## Adversarial pass and research stop

Three distinct fresh-context advisor researchers returned comparisons. A fourth reviewed the combined recommendation and corrected finite-matrix wording, exact-limit semantics, media-oracle validity, real-state calibration and sanitizer artifact contamination. The combined recommendation was presented in chat before capture. No material new product decision remained within the exact-pin interpretation; further general research would not replace the next executable evidence. Detailed sources/limits are in `02-GAP-DISCUSSION-FINDINGS.md`, which supplements the original `02-RESEARCH.md`.

## the agent's Discretion

Concrete case selection/counts, finite generator bounds, helper layout, interaction sampling, multi-frame count, execution limits and isolated test-only build organization belong in gap planning. No new acceptance result is claimed. The selected defaults remain subordinate to the original contract and authority limits.

## Deferred Ideas

Coverage-guided fuzzing if a concrete unknown later justifies a separately bounded investigation; wider core/platform/browser/plugin/isolation work; affected verification snapshot refreshes after shared changes finish.
