# Maintainer workflow defaults

Accepted and updated 2026-10-31 from Phase 1 closeout feedback. These are standing project instructions for GSD discussion, planning, execution, verification and CI/CD/release work. They apply without the maintainer repeating boilerplate. Current user decisions, selected scope, existing stops and actual execution permissions still govern. Product requirements live in PROJECT.md/REQUIREMENTS.md/ROADMAP.md; this file owns how the engineering work is conducted.

## Execution continuity and handoffs

1. Continue authorized work through implementation, appropriate verification and review. Do not stop after a subtask or routine check. Stop at a real phase/milestone boundary or when an actual decision or authority gate needs the maintainer; do not start the next phase without authorization.
2. At the end of each major GSD workflow, give a short, direct closeout: what completed, what checks passed or remain, any real limitation, and who acts next.
3. Name one exact next OpenGSD command and say what it will do. Use the project state and inspect known workflow gates before recommending a route; a generic “ready to plan” or “run progress” is not enough when a specific phase command is known.
4. Explicitly say whether it is safe to clear context. Say yes only when decisions, evidence, and current position are durable in `.planning` or another named artifact and committed or preserved. If not, keep working or state what remains unrecorded.
5. Keep the handoff readable in a few lines. Avoid unexplained GSD jargon, boilerplate, and raw workflow metadata. Link artifacts for details instead of repeating them.

## Discussion and consequential decisions

1. Read current project context, accepted decisions and existing evidence before asking the maintainer to restate them. Enumerate the material decisions and their dependencies. Separate preferences/authority from factual questions the agent can investigate.
2. Front-load due diligence for unresolved material choices. The maintainer authorizes project-scoped subagent research by default: use fresh-context agents for independent questions or relevant stakeholder perspectives, with bounded responsibilities and distinct outputs. Use the configured role/model/effort resolver; prefer Luna at extra-high effort for lightweight work and appropriate stronger synthesis for consequential tradeoffs. Routine reversible edits do not require fan-out.
3. Select lenses that can change this decision: product/adopter, architecture/FFI, security, performance, rendering/audio/input, storage/recovery, browser, accessibility/UX, build/release and maintenance as relevant. Investigate viable alternatives, concrete examples, pros/cons, patterns, antipatterns, footguns and lessons. A boilerplate language/framework list is not a requirement to research unrelated technologies.
4. Use current reputable primary documentation, specifications and source when external facts matter. Distinguish facts, inference, recommendation and unmeasured hypotheses. Respect source/license/clean-room boundaries. Use a prototype for a runtime uncertainty that more reading cannot resolve.
5. Challenge consequential assumptions and the combined recommendation with an adversarial pass. Stop additional fan-out when it adds no material alternative, changes no recommendation, resolves no relevant evidence gap, or requires a product choice/experiment to progress. Further research needs a concrete unanswered question; agreement alone is not evidence.
6. Present one coherent recommended package before the interview, with important alternatives, practical consequences, uncertainty and the cheapest decisive evidence. Let the maintainer give feedback on material scope, cost, risk, compatibility, authority or product choices. Follow settled recommendations for routine implementation details without new acknowledgment loops.
7. Record accepted decisions and concise rationale in current project/phase context. Keep detailed findings linked. Preserve genuinely open decisions; evidence-backed recommendations are not automatically user acceptance of a new risk, budget, external action or milestone.
8. Batch related questions and required inputs into one prompt or form wherever possible. Do not drip-feed story fields or ask for approval of each routine step. When the maintainer says to keep going or follow recommendations, use approved scope and evidence to select the recommended option and carry out reversible, task-scoped work without another micro-approval. Keep real scope, authority, one-way-door and preserved-stop gates explicit; this preference does not renew budgets, authorize external operations, or cross a phase boundary.
9. When a verification gap reflects an ambiguous acceptance boundary, prefer a focused discussion before gap planning. Reuse accepted requirements, completed work and existing evidence; clarify the missing coverage and its limits without reopening settled phase decisions. This records the maintainer's 2026-11-01 preference for discussion in the CORE-03 closure, rather than treating missing CONTEXT.md as a reason to default past that ambiguity.

## Plan verification early

For each material acceptance behavior, identify the observable result, consumer boundary, executable command, relevant failure case and oracle while planning. Cover the seam where regressions escape cheaper checks: source contract, actual adapter, installed consumer, process restart or actual native/browser host as appropriate. Build missing necessary harness/fixture support into the scoped plan before claiming verification.

Default to **zero user-run verification/UAT tasks**. The agent runs commands, reads failures, investigates code/docs, inspects available images/UI and makes ordinary engineering judgments itself. Browser/visual work is not automatically human-only. Persistent integration/e2e/smoke checks belong in CI when they catch recurring failures; a useful one-off investigation may instead have a concise command/result record. Every standing gate should catch a distinct fault class. Retain unique regression coverage while consolidating overlapping checks.

Use the same canonical commands locally and in CI, deterministic lawful fixtures and fresh relevant state/artifacts. Calibrate consequential gates with small deliberate failures or boundary controls. Distinguish required failure, unexpected skip/cancel/missing evidence, advisory results and unsupported profiles. Preserve artifact/source identity when testing packaged consumers and releases.

## Execution summaries and verification

For completed GSD plans, record real delivered outcomes in the existing SUMMARY frontmatter using `requirements-completed` and a structured `coverage` list. Each coverage entry carries the installed GSD fields: `id`, `description`, `requirement`, `verification` entries (`kind`, `ref`, `status`), and Boolean `human_judgment`. Use explicit block-style YAML and real verification references/statuses. Set `human_judgment: false` for agent-verifiable engineering behavior; use true only for an actual user-dependent judgment and include its rationale. Never use empty coverage to hide delivered but unverified work.

Before verification/UAT:

1. Inspect the current acceptance criteria and evidence after the final relevant change. Run the checks the agent can perform within scope; repair missing harnesses or broken checks where authorized. A failed check is an agent-owned failure to resolve, not a task to delegate to the maintainer as UAT.
2. Feed truthful structured coverage into GSD's supported `uat.classify-coverage` path. Automatically covered items should be recorded as automated evidence and should not become user test instructions. If a required test is missing/not passing, investigate and fix it before asking the user to re-run the same behavior. Preserve blocked or unrun status if the environment or authority really prevents execution.
3. For residual user work, say exactly what cannot be established, why the agent cannot establish it, the consequence, and the smallest action/judgment needed. Appropriate cases include subjective preference/feel, identity-bound authorization and specifically required unavailable user hardware/access. A preference to hear user feedback remains welcome; feedback is different from making the user reproduce automated test results.
4. Record the resolution, executable coverage and remaining limitation in existing SUMMARY/verification/UAT/state records. Reuse it in later phases. Reopen a settled verification choice only for changed behavior, environment, evidence or scope, with the reason.

The installed `workflow.human_verify_mode: end-of-phase` avoids ordinary mid-flight verification halts; it does not remove decision/action gates, explicit blocking-human requirements or the verify-work workflow's final confirmation when everything is auto-covered. Preserve those required gates and report precisely what still needs input. Do not claim unattended behavior that instructions/configuration have not established, invent an unsupported zero-UAT config value, enable automatic phase advance, or fake passing coverage to suppress a prompt.

## Completed-phase verification refreshes

When refreshing a stale verifier record, distinguish historical exact-source acceptance from current-source qualification. Preserve a completed, approved hosted checkpoint at its recorded commit and label later source hosted-unqualified when the accepted scope does so. Do not turn a stale fingerprint into a renewed publication/run requirement or budget; cite an explicit current requirement before adding that gate. Re-run current local checks and recompute the report fingerprint through the supported owner. Keep source-identity limits visible.

A refresh does not execute the completed plans again. Reconcile generated state after `phase.complete`: retain the actual completed-plan total and milestone gaps, and route to the next stale phase instead of starting a new milestone because all plan summaries exist.

## CI/CD and release efficiency

Whenever authoring, monitoring, reviewing or responding to a CI/release run, use available timings, logs and relevant history to look for clear avoidable toil: duplicate builds/setup, repeated dependency installs, unnecessary serialization, irrelevant jobs, stale cache misses, excessive retries or redundant polling. Consider queue/setup time separately from execution and inspect the critical path. This is a short part of the current work, not a mandatory extra audit on every run.

Apply low-risk, evidence-supported improvements within the authorized scope, with appropriate checks after changes. Keep required behavior, consumer/seam proof, artifact identity, negative controls, least privilege and failure/skip reporting intact. Cache keys must reflect inputs that change outputs; release optimization must still publish the exact validated bytes. Avoid blanket check removal, indiscriminate sharding/caching, or a faster green result obtained by testing a stale/different artifact. With no useful timing evidence, mark the opportunity unmeasured rather than inventing a bottleneck.

Capture larger or uncertain improvements as a concise existing backlog/seed entry with the observed cost and proposed decisive measurement. Avoid repeated consensus rounds, reruns or watchers without new evidence. Preserve exhausted/stopped CI campaigns and live budgets; optimization is not permission to restart them, publish or alter another project.

## Discovery and maintenance

AGENTS.md points here for the main agent. The project-local `libfuturo-workflow` skill is mapped through supported `agent_skills` settings to the relevant research, planning, execution and verification roles so the defaults reach subagents too. Keep that skill as a short pointer and this file as the single detailed policy source. Preserve these instructions when GSD refreshes generated guidance. Review the policy when real usage reveals a gap; do not grow it from speculative edge cases.
