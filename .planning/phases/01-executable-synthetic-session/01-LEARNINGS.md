---
phase: 1
phase_name: "Executable Synthetic Session"
project: "libfuturo"
generated: "2026-10-31"
counts:
  decisions: 4
  lessons: 5
  patterns: 4
  surprises: 3
missing_artifacts:
  - "UAT.md"
---

# Phase 1 Learnings: Executable Synthetic Session

## Decisions

### Keep the first public C contract explicit and experimental
The SDK uses opaque owned instances and serialized synchronous calls. The synthetic profile states its integer work units, Gray8 video, signed-16 mono audio, buffer ownership, and in-memory media behavior.

**Rationale:** A small runnable contract can make ownership, guest progress, output shape, and compatibility limits observable without prematurely promising a stable ABI or real-core behavior.
**Source:** 01-01-PLAN.md; 01-01-SUMMARY.md; 01-VERIFICATION.md

---

### Keep the real-core probe bounded and separate from the synthetic proof
Phase 1 builds the exact public Nesturbator source pin and probes create/destroy only. Real frame behavior, save behavior, and installed consumption remain later acceptance work.

**Rationale:** The early probe answers whether the selected dependency can be built and linked through its public API; it cannot stand in for a real session or durable-save proof.
**Source:** 01-02-PLAN.md; 01-02-SUMMARY.md; 01-VERIFICATION.md

---

### Make the assertion oracle independent and calibrated
Expected session values are fixed literals in the consumer test, and the normal comparison path must reject an intentionally wrong video expectation.

**Rationale:** Passing results alone do not show that consequential assertions can detect a wrong result.
**Source:** 01-01-PLAN.md; 01-03-SUMMARY.md; 01-VERIFICATION.md

---

### Publish and run only the specifically approved source and workflow
The public repository was created from a reviewed 20-file source-only tree, and exactly one manual hosted macOS arm64 run was authorized and completed. That run allowance is spent.

**Rationale:** The approved tree avoided importing project history and internal planning material; binding the run to its exact source commit makes the evidence reviewable. The approval did not authorize retries or future runs.
**Source:** 01-05-PLAN.md; 01-05-SUMMARY.md; STATE.md

---

## Lessons

### Synthetic and lifecycle evidence have narrow limits
A passing synthetic session and a real-core create/destroy probe do not establish real gameplay, persistent-save recovery, installed or relocated consumption, or support on another target.

**Context:** Keep each claim tied to the exact profile, consumer route, source identity, and checks that actually ran; the remaining acceptance work stays visible in the roadmap.
**Source:** 01-02-SUMMARY.md; 01-05-SUMMARY.md; 01-VERIFICATION.md; STATE.md

---

### A negative control checks whether the test can catch a wrong answer
The test suite first passed the ordinary literal session, then had to fail on an intentionally incorrect expected pixel with the expected mismatch diagnostic.

**Context:** This confirmed that the main video assertion path was active, not merely that the test process exited successfully.
**Source:** 01-03-SUMMARY.md; 01-VERIFICATION.md

---

### Do not manufacture a failing test when existing behavior already meets the contract
The boundary suite passed against the existing implementation, so execution recorded that result instead of changing production code to create artificial red evidence. A separate oracle-control test did need a fix because its initial wrong-value mode was ignored.

**Context:** Record what the test actually proved and reserve changes for a real defect or missing coverage.
**Source:** 01-03-SUMMARY.md

---

### Check MVP story format before planning and verification
For phases marked MVP, the phase goal must use the required “As a …, I want to …, so that …” form. Validate it at the start of the phase workflow so a wording-only correction does not become a late verification stop.

**Context:** Phase 1 required a maintainer-approved wording correction during closeout; Phase 2’s current goal also needs this check before planning.
**Source:** ROADMAP.md; 01-VERIFICATION.md; WORKFLOW.md

---

### Review the exact public tree separately from repository history
The project’s earlier local history included workstation paths and internal planning/account context. The public package was therefore assembled and reviewed as a source-only tree rather than pushing that history.

**Context:** The exact recursive public tree was checked for file count and excluded planning paths before publication.
**Source:** 01-05-SUMMARY.md; 01-05-PUBLIC-CANDIDATE.md

---

## Patterns

### One canonical local and hosted verification command
The local script configures, builds, and runs the required named tests, and the hosted workflow invokes that same script while recording its actual runner and toolchain identity.

**When to use:** Keep local and CI behavior aligned when a phase has a supported public verification route.
**Source:** 01-01-PLAN.md; 01-04-SUMMARY.md; 01-05-SUMMARY.md; 01-VERIFICATION.md

---

### Public consumer plus independent literal oracle
Compile a small consumer using only public declarations, compare its observable outputs to separately authored literal values, and retain those values after subsequent calls or destruction where ownership requires it.

**When to use:** Prove a public API boundary and deterministic behavior without deriving expected results from implementation helpers.
**Source:** 01-01-PLAN.md; 01-01-SUMMARY.md; 01-VERIFICATION.md

---

### Pair boundary cases with a calibrated negative control
Exercise invalid records, capacities, overflow, allocation failure, canaries, and state preservation; separately prove a deliberately wrong consequential expectation is rejected.

**When to use:** Establish that failure postconditions and buffer limits are tested, and that the key assertion path is not vacuous.
**Source:** 01-03-PLAN.md; 01-03-SUMMARY.md; 01-VERIFICATION.md

---

### End phase handoffs with a runnable next command
Summarize the outcome and verification, state the remaining boundary, name one exact next OpenGSD command and what it does, and say whether saved context is safe to clear.

**When to use:** At a phase or major GSD workflow boundary, once the decisions, evidence, and current position are durable.
**Source:** WORKFLOW.md; AGENTS.md

---

## Surprises

### Local repository history contained information unsuitable for public upload
The prior 37-commit history included workstation paths and internal project context, so it was excluded from the published source-only repository.

**Impact:** A reviewed 20-file tree and a fresh public history were required before publication.
**Source:** 01-05-SUMMARY.md; 01-05-PUBLIC-CANDIDATE.md

---

### A small ordering defect stopped the lifecycle marker check before CTest
The initial script draft referenced the CTest log variable before assigning it, causing strict shell mode to exit early.

**Impact:** The marker check had to move after CTest output was created; the canonical route then passed.
**Source:** 01-02-SUMMARY.md

---

### A phase marked MVP can reach closeout with an invalid story-shaped goal
The initial roadmap goal was understandable but did not meet the user-story validator’s required form, so the closeout encountered a workflow gate and required a wording correction.

**Impact:** Future MVP phases should validate their goal before planning and use a named next command at handoff; Phase 2 is not yet planned.
**Source:** ROADMAP.md; 01-VERIFICATION.md; WORKFLOW.md
