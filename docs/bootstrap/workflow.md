# GSD and ongoing engineering workflow

Status: maintainer working preferences for this project, with implementation details to align to the installed GSD version during initialization. These notes do not install, patch or configure GSD.

The maintainer's recurring discussion/research, verification and CI/CD preferences are now implemented as project guidance in [.planning/WORKFLOW.md](../../.planning/WORKFLOW.md), linked from AGENTS.md and injected into relevant GSD roles through the project-local workflow skill. Use that current policy; this bootstrap document remains its upstream rationale.

## Initialize from context, then keep project-owned truth

Run `$gsd-new-project @START-HERE.md` in this workspace. Read the bootstrap pack first and use it as the opening project description. Follow the actual skill's required questions, configuration and approvals. If its structured question tool is unavailable, use its documented text fallback; elapsed time is not an answer. Do not silently fill material scope or authority choices.

Once initialized, use the generated project/requirements/state/roadmap as current execution authority. Keep these bootstrap files as rationale and upstream input, not a second active task tracker. Reconcile a bootstrap recommendation when it becomes materially misleading; retain the decision and concise reason rather than copying every conversation into every file.

Use installed workflow entry points for new milestones, discussion/specification where needed, planning, execution, verification and milestone completion. Check installed command behavior when versions change. This document does not prescribe hidden hooks, config keys or universal command sequences. Avoid starting the next phase merely to keep an agent busy; stay within the selected authority and real workflow boundary.

## Rolling roadmap that actually stays current

During initialization, establish `.planning/PRODUCT-ROADMAP.md` as a concise project-owned view with **immediate, near, mid and long** horizons. This is an explicitly requested project convention; do not assume the installed GSD workflow creates or updates that file automatically. Arrange upkeep through project instructions and the lifecycle steps that actually exist. The candidate outcomes in [roadmap](roadmap.md) are input, not selected phases.

`.planning/ROADMAP.md` contains the selected milestone's executable phase commitments. `PRODUCT-ROADMAP.md` keeps broader intent, future opportunities, dependencies, empirical gaps and reprioritization triggers. Keep one source for detailed tasks. Do not assign tasks to other repositories from this project's roadmap.

Refresh the rolling view:

1. **At milestone selection/opening:** review the previous result, changed evidence and actual bottleneck. Select the next coherent outcome, explain why it wins and keep alternatives visible.
2. **After meaningful phase results or transitions:** update current focus, validated/invalidated hypotheses, integration constraints and blockers when they change what comes next. A phase result is more than a completed checklist.
3. **At milestone audit/close:** reconcile implemented behavior, verification limits, requirements and decisions; move delivered outcomes out of immediate work; revise near/mid/long horizons and the next recommended milestone.
4. **When material evidence arrives:** a target fails qualification, an integrator finds a contract gap, measurements change a cost assumption, or a dependency/release policy changes. Update the affected roadmap and decision, not every document.

Record each candidate's user/integrator outcome, prerequisite, decisive unknown and promotion/defer trigger. Avoid dates or capacity estimates with no evidence. Deferred is not rejected; aspirational is not supported. Make the next useful action obvious.

The operating loop is: **select outcome → resolve material unknown → specify acceptance → implement a small vertical proof → test the shipped boundary → review evidence → update scope/roadmap → select the next outcome.** This is a working method, not a reason to invent additional lifecycle artifacts or approvals.

## Automation and authority

Automate recurring build, contract, package, documentation and release-validation work. Prefer deterministic generated fixtures and machine-readable test results. Use humans for actual product judgments, unresolved scope/authority and genuinely unavailable runtime evidence. If an important manual check recurs, either automate it or explicitly explain the remaining obstacle.

Do not represent a source inspection, mock, grep or compile-only job as observed runtime behavior. Browser, OS/device and hardware claims need the relevant execution environment. Automating verification does not eliminate questions of release authority or subjective user experience.

Preserve a stop until its cause is resolved. Prior approval does not renew a budget/window, authorize external services, or accept a newly discovered risk. Conversely, continue routine authorized fixes and bookkeeping without additional acknowledgment requests. For stuck local tests inspect attributable processes, logs, timeouts and cleanup first; recommend a whole-machine restart only with evidence of necessity and impact.

## Cost-effective agent work

For lightweight authorized delegation in Codex, prefer GPT-6 Luna (`gpt-6-luna`) with extra-high (`xhigh`) reasoning effort. Good candidates include bounded source questions, focused research, mechanical implementation and test execution. Reserve more expensive synthesis/review for consequential semantics, isolation/reentrancy, persistence safety, ambiguous failures and release tradeoffs.

Follow the installed GSD role/model resolver when configuring typed workflow agents; obtain model and effort through supported settings rather than inventing a config schema. A preference does not authorize delegation where the host requires explicit user permission. When delegating, give each worker file/responsibility ownership, source boundaries and an observable completion criterion; tell it others are working and to preserve their changes. Wait for actual terminal results, inspect the artifacts, and validate the integration.

Parallelize independent work while it produces distinct value. Stop repeated consensus rounds when there is no new evidence. Prefer one targeted experiment over several agents agreeing about an unmeasured property. Model cost is not a proxy for evidence quality.

## Keep quality sustainable

- One canonical local verification route should match required PR checks. Add tests for behavior and distinct failure classes rather than multiplying overlapping wrappers.
- Preserve source/artifact identity and compact evidence. Avoid per-step ledgers, repeated CI watchers, copied summaries and acceptance prose that is expensive to maintain but does not catch a fault.
- Measure CI critical path and recurring failure classes before introducing sharding, caches or wider matrices. Keep packaging and real-consumer proof when optimizing.
- Keep issue/PR/release descriptions understandable to a reader who did not see the agent session. Explain problem, resulting behavior, validation and material limitations.
- At a pause or context handoff, state current outcome, blocker/consequence, recommended next action and who acts next. Update project-owned state so a fresh session can continue without reconstructing chat history.

No initial milestone, approval state, CI command, branch policy, release budget or tested target is pre-filled by this pack. Select those through initialization and actual repository evidence.
