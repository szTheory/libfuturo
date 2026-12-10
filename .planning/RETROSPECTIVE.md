# Project Retrospective

*A living document updated after each milestone. Lessons feed forward into future planning.*

## Milestone: v1.0 — Initial experimental native headless integration

**Completed:** 2026-11-01
**Phases:** 4 | **Plans:** 20 | **Tasks:** 39 | **Sessions:** not tracked consistently

### What Was Built
- Experimental C API, synthetic conformance core, normative contract and public consumer checks.
- Thin adapter for the exact pinned Nesturbator build, with finite parser/load and allocation coverage.
- Host-managed save envelopes and recovery through two fresh processes, including a controlled pre-rename write failure.
- Relocatable installed packages and a separate consumer that completes the real-core A/V and save/restart journey.
- A canonical required-verification route with fail-closed result aggregation and exact artifact identity.

### What Worked
- Pinned public source, generated fixtures and separate literal oracles made the core and consumer path reproducible.
- Verification ran at the public and installed-consumer boundaries, with deliberate negative controls for important failure cases.
- Scope and qualification limits remained explicit: the local macOS profile passed, while other profiles and broader claims stayed unqualified.

### What Was Inefficient
- Verifier snapshots needed refresh after shared source and documentation changes. For the next milestone, finish shared changes before refreshing phase fingerprints to avoid repeat runs that only become stale again.
- The initial audit's 24/25 result required a focused scope discussion, bounded evidence work and a new audit; the closeout report now preserves both that historical result and the passing final audit.

### Patterns Established
- Keep each selected core at an exact public revision and keep fixture construction separate from expected results.
- Keep test-only sanitizers and instrumentation out of installed artifacts.
- Let the host own save identity, serialization, commit acknowledgment and failure recovery.
- Test installed packages after relocation and fail closed when required evidence is missing, skipped or cancelled.

### Key Lessons
1. State the selected profile and finite evidence boundary alongside every result; a passing core path does not establish broad compatibility or exhaustive input safety.
2. Separate game-written media, host durable commits and machine snapshots in the contract and tests.
3. Finish cross-phase documentation and code changes before refreshing phase verifiers and the milestone audit.

### Cost Observations
- Model mix: not captured consistently in milestone artifacts.
- Sessions: not counted.
- Plan execution time: 302 minutes total in STATE.md; this excludes research and closeout overhead.
- Notable: 20 plans completed over roughly 26 hours of calendar time from the first to last committed phase task; the repository's closeout worktree included further uncommitted changes.

## Milestone: v1.1 — Muhtari Second-Core Contract Proof

**Completed:** 2026-11-02
**Phases:** 2 | **Plans:** 7 | **Tasks:** 17 | **Sessions:** not tracked consistently

### What Was Built
- A truthful, exact-pinned Muhtari session through relocated installed artifacts, with independent joystick, indexed-video, audio, and cadence expectations.
- Host-owned Muhtari battery discovery, identity and extent rejection, fresh-process restore, and controlled pre-rename failure recovery.
- A default-off public package integration and example, with canonical verification requiring the session, save/restart proof, calibrated negative controls, and contract documentation validation.

### What Worked
- The installed consumer stayed the evidence boundary for both session and persistence behavior; separate literal expectations and deliberate mismatches tested the same oracles used by normal runs.
- Explicit local-profile limits and existing upstream safety stops remained intact while the second core was added.
- The final canonical route and fresh phase verifications provided consistent evidence for the milestone audit.

### What Was Inefficient
- Code review found that the Muhtari documentation validator existed but was not part of the canonical check. Wiring it into the required route and rerunning the complete route added a correction cycle; keep required validators connected to the canonical command and assert their result in traceability evidence.
- A phase verification fingerprint became stale after the review fix and required a refresh. As in v1.0, finish shared source and documentation changes before refreshing verifiers.

### Patterns Established
- Add second-core profile queries without changing existing defaults by passing NULL at configuration-aware discovery call sites.
- Bind save results to the diagnostic source pin, relocated artifacts, fresh-process status, and independent byte/progress expectations.
- Treat contract-documentation validation as a required canonical result alongside compiled tests and consumer evidence.

### Key Lessons
1. Verify the whole canonical route after wiring a previously separate validator; a present script does not establish it runs in the shipped check.
2. Keep phase-verification fingerprints as the final evidence refresh after shared code, docs, and review fixes settle.
3. Preserve the selected profile and failure boundary in audit conclusions; ordinary fresh-process recovery does not establish power-loss or cross-platform guarantees.

### Cost Observations
- Model mix and session count: not captured consistently.
- Plan execution time: 151 minutes in STATE.md (104 minutes for Phase 5 and 47 for Phase 6); research, review, verification refresh, and closeout overhead are excluded.
- No reliable billing or model-cost totals were captured.

## Milestone: v1.2 — Native Interactive Host

**Completed:** 2026-11-03

**Phases:** 2 | **Plans:** 9 | **Tasks:** 18 | **Sessions:** not tracked consistently

### What Was Built
- A separate relocated macOS consumer with a bounded caller-content reader, AppKit window, keyboard controls, rational guest cadence, controlled retry, and ordered shutdown.
- Production `LFHostView` pixel and geometry evidence for the generated diagnostic, with identity-bound report/log markers and RGB, geometry and missing-evidence controls.
- A bounded preallocated AVAudioPlayerNode path for Muhtari PCM, with callback isolation, live system-output evidence and audio-active shutdown checks.
- A canonical local route requiring relocated artifact identities, process facts and all host results.

### What Worked
- The installed consumer remained the evidence boundary for content, pixels, input, cadence, lifecycle and audio output.
- Independent literal oracles and deliberate corruption/missing-marker controls showed that the production path fails closed when its evidence is wrong or absent.
- The UAT gap was closed with a real-view capture rather than a manually confirmed screenshot; the final phase verifiers and canonical route were refreshed after the fix.
- Existing limits remained explicit: local macOS arm64 only, no physical audibility claim, no hosted dispatch, and no software release.

### What Was Inefficient
- AppKit and AVFAudio launch checks failed inside the workspace sandbox; retaining the exact bundle and running the bounded canonical route in the supported local environment resolved the issue without broad cleanup.
- The relocated consumer's 90-second outer timeout was shorter than the nested native smoke's 120-second timeout. Quick `261104-bj7` later raised the outer timeout to 180 seconds; see its [summary](quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md).
- The diagnose-only record for G-07-1 remained active after Plan 07-07 and UAT had resolved the gap. Reconcile persistent debug state with later verification before the milestone audit.

### Patterns Established
- Capture output from the actual production view and bind it to the relocated app, installed artifacts, child exit facts, and a required report/log marker.
- Keep deterministic smoke-only input and capture modes private to the consumer; do not widen the public SDK to accommodate host tests.
- Use fixed preallocated audio slots, keep core calls out of callbacks, and verify callback quiescence and separate player/engine stop states before destruction.
- Treat UI review recommendations and system playback evidence according to their real limits; do not infer visual judgment or physical audibility from automated checks.

### Key Lessons
1. A synthetic layer can validate a display adapter but cannot replace an assertion on the production view; plan the actual consumer capture seam as an acceptance requirement.
2. Bound nested checks so the outer supervisor allows the full inner timeout plus process cleanup.
3. Run platform-framework checks in the supported GUI/audio environment and preserve exact failure evidence before attempting another route.
4. When later work resolves a diagnosed gap, close the durable diagnosis record before the milestone audit so stale state does not obscure the current evidence.

### Cost Observations
- Model mix: not captured consistently.
- Sessions: not counted.
- Plan execution time: 390 minutes from the nine plan summaries; verification, review and closeout overhead are excluded.
- Milestone commit range: two calendar days, 2026-11-02 to 2026-11-03.

---

## Milestone: v1.4 — In-Process Machine-State Contract Proof

**Completed:** 2026-11-05
**Phases:** 1 | **Plans:** 4 | **Tasks:** 5 | **Sessions:** not tracked consistently

### What Was Built
- A public snapshot capability, bounded size query, capture, and restore path for the exact pinned Nesturbator NTSC profile.
- An identity-bound snapshot envelope for the same loaded instance, with refusal before mutation for malformed, mismatched, or invalid state.
- Independent literal continuation checks for frame, tick, video, and audio through source and relocated installed consumers.
- A canonical local route that requires source and installed snapshot evidence and validates the exact core, profile, fixture, and moved artifact identities.

### What Worked
- The phase stayed within one pinned core, one profile/configuration, one generated battery-free fixture, and a same-process/same-instance acceptance boundary.
- Literal expectations, continuation checks after refusals, and a deliberately wrong-oracle control tested observable behavior rather than snapshot byte equality alone.
- Reusing the established save/restart relocation route kept the installed proof in one staging and reporting pipeline.

### What Was Inefficient
- The first canonical route run exposed stale macOS host marker expectations in the report validator. Updating those expectations and rerunning the canonical route ensured the report covered both host and snapshot evidence.
- Plan summaries did not include the optional one-line field used by milestone indexing, so closeout accomplishments had to be synthesized manually from the verified summaries.

### Patterns Established
- Bind machine state to the selected profile/configuration, exact core build and state format, content extent, and a successful-load session identifier.
- Keep restore preflight and private test-only counters behind the public ABI, and publish adapter continuation only after native restore succeeds.
- Tie installed-consumer proof to moved package and executable hashes and require it in the canonical local route.

### Key Lessons
1. Same-process snapshots still need explicit instance and load-session identity; “same instance” alone does not define which loaded machine the bytes belong to.
2. Prove restore with an independent literal continuation oracle and deliberate wrong-result controls; equality between two runs is not sufficient evidence.
3. Keep battery-backed restore, durable files, process-restart recovery, and cross-build portability out of the claim until each has its own accepted effects and evidence.

### Cost Observations
- Model mix: not captured consistently.
- Sessions: not counted.
- Plan execution time: 106 minutes from the four plan summaries; research, review, verification, audit, and closeout overhead are excluded.
- Milestone commit range: 9d787a6 to f1fa01e, 2026-11-04 to 2026-11-05 (about 13 hours 19 minutes).

## Milestone: v1.5 — Battery-Backed Snapshot and Save Recovery

**Completed:** 2026-11-05
**Phases:** 1 | **Plans:** 4 | **Tasks:** 9 | **Sessions:** not tracked consistently

### What Was Built
- Battery-backed snapshot restore and literal continuation for the exact generated Nesturbator MMC1 fixture through source and relocated installed consumers.
- Public media-generation behavior that distinguishes changed bytes from identical restores and keeps guest state separate from host durable-save acknowledgment.
- Save recovery that preserves the previously acknowledged revision through a partial staging-write failure, then commits and reopens a distinct restored revision.
- Refusal and negative-oracle controls, plus identity-bound evidence required by the canonical source and installed-consumer routes.

### What Worked
- The phase kept the qualification boundary to one released core, profile, configuration, generated fixture, and local target.
- Full-media literals and continuation checks proved visible behavior through both consumer boundaries; negative controls exercised the same assertions as successful runs.
- Reusing the existing relocation pipeline tied installed results to moved package artifacts without adding a new dependency.
- The milestone audit reused the recorded canonical evidence and found no requirements, integration, flow, or Nyquist gaps.

### What Was Inefficient
- The first canonical run could not see the host AudioToolbox registry inside the workspace sandbox. A targeted component probe established the environment cause, and the unchanged canonical run then passed outside the sandbox.
- The verification fingerprint covered the tracked diff rather than the full tree. The audit confirmed preserved untracked files were outside implementation and test directories, but the identity limitation remains part of the qualification record.

### Patterns Established
- Treat guest battery bytes and media-generation counters separately from host-owned durable revisions and acknowledgments.
- Qualify battery-backed restore only for the complete generated fixture and exact pinned core identity; refuse other layouts before mutation.
- Preserve old acknowledged saves through failed replacement writes, then reopen and verify a distinct selected revision before acknowledgment.
- Bind source and relocated installed results to exact identities, artifacts, literal expectations, and required-result controls.

### Key Lessons
1. For native framework checks, verify component availability in the execution environment before diagnosing product code or changing a required test.
2. Keep persistent media changes and host durable-save commits as separate observable events in both contract and tests.
3. A full-tree identity claim needs a full-tree fingerprint; when evidence binds only tracked changes, preserve that limit in the audit and product summary.

### Cost Observations
- Model mix: not captured consistently.
- Sessions: not counted.
- Plan execution time: 116 minutes from the four plan summaries; research, review, verification, audit, and closeout overhead are excluded.
- Final canonical route: 35/35 CTests and 42/42 required results; no tests were rerun during closeout.

---

## Milestone: v2.0 — Browser Battery Save Persistence

**Completed:** 2026-11-11 (OpenGSD milestone; no software release)
**Phases:** 2 | **Plans:** 6 | **Tasks:** 12 | **Sessions:** not tracked consistently

### What Was Built
- Host-owned IndexedDB saves for the exact Muhtari API 8 browser route, with content/core/profile/configuration/media identity and restore before guest advancement after same-origin reload.
- Failure handling for transaction abort, stale writers, refusal, uncertain post-commit readback, privacy, and selected-save deletion.
- A strict current-source pinned-Chrome route and consumer guidance that keeps storage limits explicit.

### What Worked
- The relocated public consumer, actual IndexedDB, and pinned Chrome provided one end-to-end acceptance boundary without adding a dependency.
- Generated/licensed fixtures, literal continuation expectations, mutation controls, and fail-closed aggregation made the browser result independently checkable.
- The final route ran after the last source fix: 274/274 preflight checks and all eight scenarios passed on attempt one.

### What Was Inefficient
- A host-content test raced asynchronous battery-restore preparation because it treated `last_selection` as settled before `file_read_pending` cleared. The harness now waits for restore settlement before checking and clicking Start.
- Phase summary traceability and a stale next-step sentence caused extra verifier fingerprint refreshes. Finish summary/roadmap cleanup before the final verifier pass.
- No configured Git remote was available, so current-source hosted v2.0 CI could not be produced; branch-protection enforcement also remains unverified.

### Patterns Established
- Wait for explicit asynchronous settlement, not an earlier UI selection marker, before interacting with dependent controls.
- For browser saves, distinguish transaction completion from exact fresh readback and keep post-commit uncertainty honest.
- Use current-source route evidence for closeout, and keep hosted, local-container, and release claims separate.

### Key Lessons
1. Test harnesses must wait for all required async work to settle before asserting the next UI state; selection is not completion.
2. Keep requirement IDs in each plan summary's structured coverage and reconcile inherited next-step text before fingerprinting.
3. A single measured local route does not establish a hosted bottleneck or justify cache/sharding changes.

### Cost Observations
- Model mix and session count: not tracked consistently.
- Plan execution time: 5h 22m + 20m + 1h 18m across Phase 4 plans; Phase 5 plan timing is recorded in its archived summaries. Research, review, verification, and closeout are excluded.
- Final route: 186.450 seconds total, 184.637 seconds inside Docker, and 83.336 seconds across nested scenario execution; these intervals overlap and must not be summed.
- No dependency was added. No software tag or release was created.

---

## Milestone: v2.1 — PAL Playback in the Browser Host

**Completed:** 2026-11-12 (OpenGSD planning milestone; no software release)
**Phases:** 2 | **Plans:** 6 | **Tasks:** 10 | **Sessions:** not tracked

### What Was Built
- One relocated Muhtari v0.12.0/API 8 browser package fingerprints the ordered NTSC/PAL profile set and validates both through the public C consumer.
- A native selector drives profile-specific raster, cadence, input, audio and save availability; profile switches retire stale work and clear session state.
- The pinned-Chrome route proves PAL pixels/timing/audio, unsupported PAL persistence, historical NTSC save refusal and preservation, explicit no-save/deletion choices, and current-build save restore after reload.
- Strict evidence binds source, package, selected profile, fixtures, browser, served assets and results; the browser guide reflects the measured scope.

### What Worked
- The relocated consumer and pinned browser supplied end-to-end evidence for the actual C/Wasm boundary rather than relying on controlled host mocks.
- The asynchronous content-read race was isolated with a focused scenario before the single final eight-scenario route.
- Integration and security reviews reused the exact validated source and preserved reports without repeating the expensive route.
- Local and hosted evidence remained clearly distinct; no unsupported release or cross-platform claim was introduced.

### What Was Inefficient
- Phase 6's report fingerprint became stale after Phase 7 changed shared host files and needed a supported verifier refresh; freeze shared changes before final phase verification where possible.
- The initial content scenario treated `last_selection == "loaded"` as settled before the restore lookup and read-finally cleanup completed. Waiting for `file_read_pending == false` removed the harness race and proved the saved/no-save control was ready before interaction.
- The milestone close initially inherited an outdated one-line Phase 6 summary in its generated accomplishment list. The archive entry was corrected to describe the final route; future closeouts should compare generated one-liners to the latest phase state.

### Patterns Established
- Bind package capability sets separately from the profile exercised by each runtime scenario.
- Wait on explicit async settlement before interacting with stateful browser controls.
- Keep verifier, integration and security records source-bound, and retain full local route reports under ignored build output.
- Record hosted source/ref and branch-protection gaps without letting them block independent local development.

### Key Lessons
1. A UI status can announce a successful substep before its asynchronous operation settles; expose and assert a separate settlement signal in browser automation.
2. Reverify shared consumers against the final cross-phase source, not only the phase where they were first implemented.
3. Treat OpenGSD completion as planning archival, not as a software release; report local Chrome evidence without implying hosted qualification.
4. At a milestone boundary, continue with the next unblocked project-owned outcome and keep independent external gates visible in their own workstreams.

### Cost Observations
- Model mix and session count: not tracked consistently.
- Plan execution: 6 plans, 10 tasks. The final local canonical browser route took about 152 seconds; the 361-test browser contract group took 13.85 seconds.
- No hosted run was available to establish a recurring CI bottleneck. The single local route did not justify a new dependency, cache, shard, retry, timeout or workflow job.

## Milestone: v1.3 — GabbaBoy DMG MBC5 Battery-Backed Save Persistence

**Completed:** 2026-11-14 (OpenGSD planning milestone; no software release)
**Phases:** 1 | **Plans:** 4 | **Tasks:** 5 | **Sessions:** not tracked

### What Was Built
- One generated DMG MBC5 `$1B` cartridge with 32 KiB ROM and 8 KiB RAM can copy and restore host-owned battery progress through the existing public media API.
- Source and relocated installed consumers prove fresh-process save restoration, malformed-record refusal, orderly pre-rename recovery, and continued progress from independent fixture oracles.
- The exact-source canonical route retains existing DMG, API 7, and sequential Muhtari API 8 regressions without changing CI topology.

### What Worked
- Exact-source identity, fixture provenance, separate literal oracles, and relocated path denial made the qualification boundary clear.
- Short media/save preflights preceded the multi-minute canonical and API 8 routes.
- The milestone audit reconciled requirement checkboxes, phase verification, plan-summary frontmatter, and a separate integration review before archival.

### What Was Inefficient
- An older relocated-consumer run stopped at compile because the script did not stage the two new MBC5 fixture headers. Commits `2fa82cf` and `590ade0` staged them and added an early consistency check. Reading the retained failure log first identified the cause without another long suite.
- The pair validator does not enumerate the MBC5 profile/admission rows individually even though the canonical route requires the tests and markers. The audit records this as non-blocking traceability debt.

### Patterns Established
- Check staged consumer inputs before configuring or building downstream consumers.
- Keep shared dirty experiments separate from exact committed-source qualification.
- Preserve local timing evidence, but change CI only when repeated timings show a real bottleneck.

### Key Lessons
1. Retained scratch directories should be inspected before repeating a failed preflight; the downstream log can distinguish an old staging defect from a current product issue.
2. Keep the canonical required-test gate and the pair-validator inventory aligned so evidence remains directly attributable per CTest.
3. Exact-source qualification does not turn dirty shared-worktree experiments into committed behavior.

### Cost Observations
- Model mix and session count: not tracked consistently.
- The final local `scripts/check.sh` route passed 64/64 CTests and 77/77 required rows (373.18 seconds CTest); the sequential API 8 route passed 17/17 (107.66 seconds CTest).
- These local measurements did not establish a hosted CI bottleneck; no CI job or topology change was made.

## Milestone: v1.4 — GabbaBoy CGB Profile Current-Baseline Requalification

**Completed:** 2026-11-15 (OpenGSD planning milestone; no software release)
**Phases:** 1 | **Plans:** 6 | **Tasks:** 13 | **Sessions:** not tracked

### What Was Built
- The optional/default-off CGB-CPU-E profile was made durable in current LibFuturo source and qualified with generated native-CGB and DMG-compatibility fixtures.
- Source and relocated installed consumers proved profile selection, output, refusal boundaries, compatibility, path isolation, and identity-bound evidence on local macOS arm64.
- The support record now links to the latest passing route; v1.4's audit and all phase evidence are archived.

### What Worked
- Exact source/core identities, generated fixtures, independent pixel expectations, and the relocated consumer kept the qualification boundary clear.
- A short host preflight caught the stale MBC5 staging issue before another full route; the current one-time requalification passed.
- Cross-phase integration review found and fixed the stale support link, and the exact-file contract check caught regressions cheaply without repeating the native route.

### What Was Inefficient
- An earlier relocation script failed to stage the MBC5 fixture headers, and a prior report omitted a required target identity. Both defects were diagnosed from retained evidence; cheap staging and report-contract checks now guard those seams.
- The generated milestone accomplishments retained historical failed attempts beside later passing evidence. Closeout summaries now include the final audit result to make that chronology explicit.

### Patterns Established
- Validate fixture staging, source-report shape, and support-link destinations before a multi-minute native route.
- Use per-process path isolation and scratch fixtures; do not change live checkout or build permissions.
- Keep later documentation-only fingerprints distinct from the exact source/installed qualification identity.

### Key Lessons
1. Inspect the failing stage and retained scratch before repeating a long consumer route; compilation and staging defects should be caught before dependency-heavy qualification.
2. Keep report producer contracts and exact support-link targets under focused checks so evidence-only corrections do not require native reruns.
3. Treat OpenGSD archival as planning history, not a software release or expanded compatibility claim.

### Cost Observations
- Model mix and sessions: not tracked.
- The final current-source route passed 67/67 CTests and 80/80 required rows; the installed GabbaBoy consumer passed 19/19 cases. The full route was run once under the separate requalification authorization.
- Measured timings did not justify a CI topology change; no CI change or dependency was added.

## Milestone: v1.3 — Playstead GB/MBC1 Snapshot Readiness

**Completed:** 2026-11-17 (OpenGSD planning milestone; no software release)
**Phases:** 3 | **Plans:** 8 | **Tasks:** 13 | **Sessions:** not tracked

### What Was Built
- The optional GabbaBoy DMG MBC1 snapshot route now proves identity-bound capture/restore, orderly fresh-process R2/R3 save independence, and relocated installed consumption for one generated cartridge on Darwin/arm64.
- Public contract/profile/support guidance names caller ownership, exact compatibility identity, save-revision separation, reproduction evidence, and limits without claiming Playstead cutover, mGBA interchange, portability, or crash durability.

### What Worked
- Independent literal oracles, mutation controls, exact report hashes, and a separate relocated package consumer kept the source and installed claims distinct.
- The final source/canonical route was not repeated after authorization; later docs history was recorded separately from the tested source commit and input fingerprint.
- A goal-backward phase verification and cross-phase integration check closed the requirement matrix across all three phases.

### What Was Inefficient
- The revision-3 report from the first installed pass was historical and could not support the final revision-1/4 claim. The source-report generator correction and one-time final route resolved this; the qualification now distinguishes both records.
- A later docs/CheckContract commit changed HEAD after the route. The closeout records the exact route identity as commit 48006ffc plus fingerprint cd824… and does not call the later commit the executed source.

### Patterns Established
- Bind support language to separate source and installed reports, including exact package, fixture, executable, JUnit, inventory, and isolation evidence.
- Treat versioned OpenGSD milestones as planning records rather than software releases; archive only after requirements and cross-phase flows pass.

### Key Lessons
1. Correct stale evidence generators before the final authorized route, then preserve the tested source commit and build-input fingerprint separately from documentation history.
2. A relocated installed consumer must prove its own full result inventory and path denial; a source route cannot substitute for it.
3. SDK readiness does not imply an adopter cutover. Keep process/state identity and sibling-repository changes behind a separate architecture decision.

### Cost Observations
- Model mix and sessions: not tracked.
- The final source gate passed source 50/50, default-off 1/1, API 8 9/9, and fresh-process 10/10. The canonical route passed 82/82 CTests and 95/95 required results; the installed suite passed 33/33 cases, including all six snapshot cases and three-path denial.
- No dependency, hosted run, release, tag, publication, hardware, or sibling-repository operation was added.

## Milestone: v1.4 — Playstead Runtime Integration Architecture Decision

**Completed:** 2026-11-17 (OpenGSD planning milestone; no software release)
**Phases:** 1 | **Plans:** 2 | **Tasks:** 2 | **Sessions:** not tracked

### What Was Built
- A reviewed ADR comparing mGBA-only, an explicit LibFuturo runtime for selected new sessions, and future replacement or migration.
- Clear runtime, save, snapshot, process-trust, migration, and implementation-handoff boundaries that preserve existing mGBA records.

### What Worked
- The ADR separated verified SDK evidence from inference and Playstead-specific unknowns without inspecting the sibling checkout.
- Independent claim-to-source review found no substantive findings; all nine requirements and five success criteria passed.
- The inherited pre-close item was closed with later installed-consumer evidence and a targeted Markdown fix, then the audit scan returned clean without acknowledging debt.

### What Was Inefficient
- The closeout initially treated a required archive/commit step as a handoff boundary. The maintainer clarified that authorized work includes the full archive, roadmap/state updates, commits, and next-milestone evaluation; pause only at a real authority or scope gate.
- The milestone aggregator counted one task even though each of the two plan summaries records one task. The milestone log was corrected to the evidence-backed total of two.

### Patterns Established
- For decision-only milestones, verify the claim-to-evidence mapping and decision boundaries; runtime tests do not apply when no product behavior is delivered.
- Resolve inherited deferred items using later exact evidence and explicit status markers; do not treat the acknowledgement path as a substitute for resolution.
- Keep required sibling-repository review authority explicit and separate from SDK or planning approvals.

### Key Lessons
1. A milestone closeout continues through archival, safety commits, state and rolling-roadmap updates, and selection of the next action; a commit is not a workflow boundary.
2. Keep architecture recommendations bounded by verified evidence and record unknown implementation details as unknown.
3. Stop before a sibling-repository review when the project requires separate authorization, and identify that exact authority action as the next handoff.

### Cost Observations
- Model mix and sessions: not tracked.
- No product tests or runtime checks applied; the phase was documentation-only. The archived verifier passed all nine requirements; the separate v1.3 closeout scan returned zero open items after resolving its inherited deferred entry.
- No dependency, hosted run, release, tag, publication, or Playstead-repository operation was added.

## Milestone: v1.1 (macos-player) — A78 Console Select Support

**Completed:** 2026-11-19 (OpenGSD milestone; no software release or product tag)  
**Phases:** 1 | **Plans:** 4 | **Tasks:** 9 | **Sessions:** not tracked

### What Was Built
- The selected Muhtari API 7 NTSC route now exposes console Select through the existing input layout and adapter, with source and relocated installed-consumer proof using a generated A78 guest.
- The native Game menu invokes a synchronized one-advance Select pulse; API 8, PAL, diagnostic, and default-off paths retain their refusal behavior.
- The SDK and player guides describe the supported profile and generated-fixture evidence limits.

### What Worked
- The exact pinned-core generated-guest gate ran before any public Select capability was exposed, and independent wrong-assertion and missing-release controls showed that the oracle fails when expected.
- Source and relocated installed consumers checked the same released/asserted/released guest signal; separate native AppKit and session checks covered menu dispatch and pulse lifecycle.
- The final canonical local route passed 90/90 CTests and 103/103 required results. Review, security, validation, and goal-backward verification were recorded before the milestone audit.

### What Was Inefficient
- One phase-close summary heuristic interpreted a `cmake -P` command argument as a missing file; this was a reporting warning, not a product or test failure.
- The workstream had no explicit tag setting, so the closeout resolver defaulted to creating a tag even though the project-level setting disables tags. An explicit workstream `git.create_tag: false` was added and the resolved closeout hook was checked before archiving.
- The worktree contained unrelated edits, so source changes could not be committed as a clean feature-only change; planning artifacts were committed individually and the shared source edits remain preserved in the worktree.

### Patterns Established
- Require exact-source generated-fixture evidence before exposing a core capability, then verify the same contract through source and relocated installed consumers.
- Connect the actual native menu route to its session lifecycle tests, and state clearly when a UI observation is advisory rather than a blocker.
- Explicitly set workstream-level release/tag policy when a workstream config would otherwise inherit a fail-open default.

### Key Lessons
1. Preserve oracle calibration controls with the fixture proof so a passing sequence is meaningful.
2. Keep the AppKit action, session pulse, and guest-visible signal connected in evidence, even when platform UI and independent pixel checks run in separate tests.
3. Resolve workstream-specific archive and tag behavior from dry-run output before mutation; project-level config may not govern a workstream-scoped config file.

### Cost Observations
- Model mix and sessions: not tracked.
- The milestone audit passed all eight requirements, one phase, seven integration connection groups, and six end-to-end flows. UI review scored 22/24 with three advisory evidence improvements; none blocked requirements or flows.
- No new production dependency, hosted CI run, hardware run, software release, product tag, or sibling-repository operation was added.

## Milestone: v2.3 (browser-host) — Mac Browser Player

**Completed:** 2026-11-22 (OpenGSD milestone; no software release or tag)
**Phases:** 4 | **Plans:** 10 | **Tasks:** 17 | **Sessions:** not tracked

### What Was Built
- Added the pinned Muhtari v0.10.0/API 7 Web package and proved relocated public-API consumption with checkout/build/staging paths unavailable.
- Delivered a local NTSC reference player through the installed API 7 package, with native file selection, refusal/retry behavior, and no upload or persistence.
- Qualified the visible pinned Chrome route on native macOS arm64 (10/10 scenarios) and retained the separate Linux/amd64 API 8 regression route (8/8 scenarios on a different source tree).
- Improved control grouping and profile guidance, then closed the localized picker clipping issue at 320 CSS pixels and actual 200% zoom.

### What Worked
- The API 7 package and relocated consumer gate ran before player implementation, reducing the risk of building UI on an unusable package boundary.
- Local evidence bound source, package, browser, fixture, served assets, and per-scenario outcomes; separate API 7 and API 8 routes prevented cross-profile claims.
- Phase verifiers, Nyquist records, and the integration audit all completed before closeout; the audit found no requirement or local-flow gaps.

### What Was Inefficient
- Early Linux/headless readiness and sandboxed native-launch diagnostics did not establish the final macOS user journey. The later host-authorized native run supplied that evidence; superseded attempts remain labeled historical.
- Phase 12.1 required a follow-up after the main Phase 12 verification to close a locale-specific picker issue. Its separate phase kept the accessibility correction and evidence explicit.
- The full project suite still has a previously recorded failure at the unrelated installed macOS product-bundle notice check; it was not rerun for this milestone.

### Patterns Established
- Prove the exact package identity and relocated consumer before investing in a platform player.
- Keep API/profile/platform evidence rows separate and bind each result to its own source tree and artifacts.
- Keep local browser content in memory and state no-upload/no-persistence boundaries in both tests and user guidance.

### Key Lessons
1. A package-level feasibility proof is an effective gate before browser UI work.
2. Headless Linux startup does not establish a native macOS browser journey; qualify the actual target host and report environment-specific limits.
3. Treat exact-source hosted status as pending until the tested source, authorized ref, workflow, and artifacts bind to the same run.
4. Archive and carry unresolved cleanup debt forward explicitly; milestone closeout does not resolve it.

### Cost Observations
- Model mix and sessions: not tracked.
- Local qualification: API 7 Mac Chrome 10/10; separate API 8 Linux/amd64 Chrome 8/8; focused picker checks 45/45. All four phase verifiers passed and all four Nyquist records are compliant.
- The prior full scripts/check.sh result was 89/90 CTests because of the unrelated macOS product-bundle notice boundary; no full-suite rerun was performed here.
- No dependency, hosted run, software release, tag, publication, hardware run, or sibling-repository operation was added.
- File and LOC totals are not isolated because the shared checkout contains mixed workstream changes.

## Milestone: v2.4 (browser-host) — Browser Host Reliability Closeout

**Completed:** 2026-11-23 (OpenGSD milestone; no software release or tag)
**Phases:** 1 | **Plans:** 2 | **Tasks:** 4 | **Sessions:** not tracked

### What Was Built
- Worktree and Mac player wrappers now attempt all run-owned cleanup operations and preserve the original route result.
- The API 7 supervisor distinguishes Docker CLI exit from stdio closure and fails closed for incomplete lifecycle evidence.
- Started-worker failures can no longer retain a prelaunch `not-run` outcome; prelaunch skips remain distinct.

### What Worked
- Focused failure injection covered evidence-preservation failure, independent temporary-path cleanup, child lifecycle edges, and exact container retirement.
- A reviewer caught an outcome-classification gap after a started worker failed; the regression was fixed and independently re-reviewed before closeout.
- The one bounded Docker integration observed both CLI exits and exact container absence without repeating the route after its later browser-readiness failure.

### What Was Inefficient
- The first local browser-readiness report could not proceed because the preserved bundle lacked a player factory export. The lifecycle evidence remained useful, but it did not qualify player readiness.
- The shared worktree contains unrelated changes, so milestone statistics are limited to the committed Phase 13 range; the unrelated full-suite failure at the app-bundle notice boundary was not rerun.

### Patterns Established
- Use one idempotent finalizer for normal and EXIT cleanup paths, and verify actual absence rather than signal or unlink intent.
- Keep child process exit, stdio closure, timeout, and container retirement as separate observable facts.
- A `not-run` result describes work that did not start; failures after launch must remain failures.

### Key Lessons
1. Model prelaunch skip and started-but-failed outcomes separately so cleanup failures cannot be hidden by earlier worker reporting.
2. A bounded termination request is not proof that the operating system retired the child; preserve an explicit fail-closed result and carry the remaining limitation honestly.
3. A local container lifecycle pass does not qualify a browser bundle when its player factory export is absent.

### Cost Observations
- Model mix and sessions: not tracked.
- Plan execution time: 82 minutes; research, review, verification, and closeout overhead are excluded.
- Focused checks passed 48 browser-host Node tests plus shell and Node syntax checks. No dependency, hosted run, software release, tag, publication, hardware run, or sibling-repository operation was added.

## Milestone: v1.3 — Linux Profile-Aware Reference Host (macos-player)

**Completed:** 2026-12-06 (OpenGSD milestone; no software release or tag)
**Phases:** 4 | **Plans:** 20 | **Tasks/operation steps:** 40 | **Sessions:** not tracked

### What Was Built
- Exact-source and relocated installed-consumer qualification for the pinned API 7 A78 and DMG profiles.
- Native Ubuntu 24.04 x86_64 SDL 3.4.20 window, picker, audio, and cleanup qualification.
- An installed-package Linux reference player for both profiles, with DMG save recovery and native desktop acceptance.
- A separate hosted qualification result bound to its approved source, workflow, and artifacts.

### What Worked
- Source, relocated-consumer, native-desktop, and hosted evidence retained separate identities and limits.
- The original Ubuntu target remained the native evidence route through the final player run; temporary grants were removed and verified afterward.
- The milestone audit reused the recorded results and passed all 11 requirements, phase verifications, integration handoffs, and end-to-end flows.

### What Was Inefficient
- The GSD summary-only archive scan pulled historical blocked checkpoints into the generated accomplishment list and reported only five task markers. The approved archive was corrected from current milestone evidence and the structured plan tasks.
- The shared worktree contained broad uncommitted changes, so a complete v1.3 file/LOC diff could not be separated from other workstreams.
- Moving phase directories invalidated relative links in the audit, requirements, and roadmap archives; those links needed an explicit post-move repair.

### Patterns Established
- Treat native desktop, headless, relocated installed-consumer, and hosted results as separate qualification routes.
- Preserve the immutable history of consumed operations while recording the later accepted route as the final phase outcome.
- Repair archived relative links after moving phase directories, and record acknowledged closeout overrides in the workstream state and milestone index.

### Key Lessons
1. Reconcile historical blocked summaries with the final accepted result before archive generation; summary extraction alone is not a reliable milestone narrative.
2. Use the goal-backward audit and readiness projection for completion, while preserving retired plans as historical evidence.
3. An OpenGSD milestone close does not create a public software release; keep release and tag gates separate.

### Cost Observations
- Model mix and sessions: not tracked consistently.
- Plan task/operation-step count: 40 from accepted phase plans; the runtime summary scan counted five summary markers.
- File/LOC and commit-range statistics: not measured because unrelated tracked and untracked work remained in the shared checkout.

## Milestone: v1.5 — Player Repro and Diagnostics (macos-player)

**Completed:** 2026-12-09 (OpenGSD milestone; no software release or tag)
**Phases:** 3 | **Plans:** 8 | **Tasks:** 17 | **Sessions:** not tracked

### What Was Built
- A deterministic generated-NROM replay route through the installed NES player and the relocated public consumer, with one versioned evidence format.
- Bounded correlated replay evidence (monotonic timestamps, selected core-output and app-rendered frames) and CI failure-bundle retention.
- An opt-in, off-by-default local diagnostics capture in the installed player: Game-menu toggle, footer indicator, exact alerts/announcements, private bounded bundle, incremental sidecar with INCOMPLETE recovery, and Finder reveal.
- A stdlib-only verifier for the three diagnostics bundle shapes and an extended product-boundary checker proving the shipped binary exposes the controls, rejects the test route, and links no capture/network surface.

### What Worked
- A prior dirty-tree reconciliation restored a clean baseline before Phase 15, so later phases built on known-good state.
- Per-phase code review found two real defects (verifier false-rejecting valid SHA-256 digests; window-close skipping finalize) that were fixed before verification.
- The integration audit caught four cross-phase contract drifts (render callback identity, hard-coded NES profile identity, duplicate frame-output, non-monotonic ordering) that per-phase tests missed; fixing them tightened the verifier additively.
- Human verification was driven to zero: footer no-clip, reveal-failure alert (including queued-after-another-alert), and the real Finder call are now automated or statically proven.
- Verification automation, CI-efficiency, and Docker ownership defaults were recorded in `.planning/WORKFLOW.md` so future phases apply them without restating boilerplate.

### What Was Inefficient
- A provider HTTP 429 rate limit interrupted the first 15-02 executor; work was preserved in a WIP commit and resumed successfully on retry.
- The diagnostics native journeys opened real Finder windows on temp bundles, which annoyed the maintainer; reveal is now suppressed under the test macro and stray windows were cleaned up.
- Phase 13 and 14 verifications went stale when Phase 15 touched shared host files, requiring two re-verification passes before the milestone could close without an override.

### Patterns Established
- Suppress real OS side effects (Finder reveal) in the test binary while asserting the intent through an injectable recorder, and prove the shipped path statically over the product binary.
- Enforce cross-phase evidence contracts in the downstream verifier, not only in the producer, so drift fails closed.
- Re-verify stale phases after shared-source changes instead of accepting a closeout override when the change is behavior-neutral and cheap to confirm.

### Key Lessons
1. A passing per-phase verifier does not prove cross-phase contract fidelity; run the integration check before closing a milestone.
2. Automate every judgeable human-verification item at the cheapest seam; leave only subjective appearance, hardware, identity-bound access, or an OS side effect that automation would make worse.
3. Shared-file changes after verification invalidate fingerprints; refresh upstream verifications before milestone close rather than overriding readiness.

### Cost Observations
- Model mix and sessions: not tracked.
- Phase 15 alone involved one code-review fix pass, one automation pass, one integration-fix pass, and three verifier runs; the milestone still closed with 3/3 phases verified and 8/8 requirements satisfied.
- No dependency, hosted run, software release, tag, publication, or hardware action was added.

## Milestone: v1.6 — Shareable Player Support Reports (macos-player)

**Completed:** 2026-12-10 (OpenGSD milestone; no software release or tag yet)
**Phases:** 4 | **Plans:** 10 | **Tasks:** 29 | **Sessions:** not tracked

### What Was Built
- Session-independent failure records for content-read, profile-rejection, and session-create failures, written before the alert with a bounded last-32 event ring and fail-closed redaction.
- Abnormal-exit recovery that labels an incomplete bundle as in-app evidence and offers it once, without claiming the crash was captured.
- A versioned `report.json`/`report.txt` pair with a deterministic timing summary and an independent stdlib verifier that recomputes every fact.
- Clipboard copy, save-panel export of the pair, 10-bundle retention with inspected-bundle protection, and a two-step delete-all.
- A shipped-binary boundary proof of the four support controls, crash-handler and launch-idle rejection, and a fully documented and pinned local-only contract.

### What Worked
- Per-phase code review caught real defects before verification in every phase: a privacy-scan false-reject, a writer/verifier control-character mismatch, a `verify-save` KeyError and truncated-tail timing bypass, prune-before-init data loss, an enumeration cap, quarantine rollback, and a crash-handler check that missed imported symbols.
- The plan checker stopped two false-green gates: a phase gate that built the default host instead of the experimental route, and scoped CTest gates that could pass with zero tests.
- The UI review found two genuine user-facing defects (stale VoiceOver label on the armed delete item; "Deleted 0 bundles" on an all-failed delete) that were fixed and re-verified.
- Stale verifications were refreshed on the final tree rather than closing with an override; the integration check confirmed 6/6 seams and 6/6 flows.

### What Was Inefficient
- A provider 429 interrupted the first phase-17 wave and later one plan-revision agent; both were recovered (the revision was applied inline).
- Later phases repeatedly staled earlier verifier fingerprints; four refreshes were needed before the audit.
- The shared desktop session made `native_full_screen_nes` fail once on window focus; it passed on re-run.

### Patterns Established
- Prove negative properties (no partial report, no crash handler, no launch-time capture) with injection plus calibration mutations that each reject a deliberate recontamination.
- Single-source bounds: the independent verifier parses the compiled writer constants rather than hand-copying them.
- Section-scoped docs pins so a whole-file match cannot hide a weakened paragraph.

### Key Lessons
1. A boundary check that scans only strings can miss imported symbols; scan `nm -u` as well.
2. Prune only after the replacement bundle is known to exist, or a failed start loses evidence with no replacement.
3. Keep scoped CTest gates honest with `--no-tests=error` and an explicit journey-count assertion.

### Cost Observations
- Model mix and sessions: not tracked.
- The milestone closed with 12/12 requirements, 4/4 phases verified, and tech debt recorded (no blockers).
- No new dependency, upload/network surface, or hardware action was added.

## Cross-Milestone Trends

### Process Evolution

| Milestone | Sessions | Phases | Key Change |
|-----------|----------|--------|------------|
| v1.0 | Not tracked | 4 | Moved from greenfield scope to a verified native headless consumer path with a real core and installed package. |
| v1.1 | Not tracked | 2 | Proved a second pinned core through an installed consumer and added its host-owned battery recovery to the canonical route. |
| v1.2 | Not tracked | 2 | Added a relocated interactive macOS host with production-view evidence and a bounded live audio path. |
| v1.3 (gabbaboy) | Not tracked | 1 | Added an exact MBC5 battery-save consumer route and recorded one narrow evidence-inventory warning without changing CI topology. |
| v1.4 (machine-state) | Not tracked | 1 | Added an identity-bound, same-instance snapshot proof with source and relocated installed-consumer results required in the canonical local route. |
| v1.4 (gabbaboy) | Not tracked | 1 | Qualified the current CGB profile through generated source and relocated installed consumers; battery persistence remains a separate outcome. |
| v1.3 (playstead-integration) | Not tracked | 3 | Added exact DMG MBC1 snapshots, fresh-process save-revision separation, and relocated installed qualification; Playstead cutover remains a separate decision. |
| v1.5 | Not tracked | 1 | Extended the exact-profile snapshot proof to battery restore, guest media generation, and recoverable host save revisions. |
| v1.9 (browser-host) | Not tracked | 3 | Added a relocated Muhtari API 8 browser consumer with pinned Chromium and a real host route; software release remains separate. |
| v2.0 (browser-host) | Not tracked | 2 | Added same-origin IndexedDB battery persistence and exact reload/restore qualification through the installed browser consumer. |
| v1.4 (playstead-integration) | Not tracked | 1 | Recorded a reviewed runtime/state-identity decision while preserving mGBA records and the separate authorization needed for implementation discovery. |
| v1.1 (macos-player) | Not tracked | 1 | Added API 7 NTSC console Select through generated source/installed consumer proof and the native AppKit player; no release or tag was produced. |
| v2.3 (browser-host) | Not tracked | 4 | Added the local API 7 Mac player and its relocated package proof; retained the separate API 8 regression and localized responsive-picker qualification. |
| v2.4 (browser-host) | Not tracked | 1 | Closed run-owned cleanup paths and tightened Docker process-exit evidence while carrying the fail-closed OS-retirement limit. |
| v1.3 (macos-player) | Not tracked | 4 | Added the qualified Ubuntu profile-aware player, native desktop route, DMG save recovery, and separately bound hosted acceptance. |
| v1.5 (macos-player) | Not tracked | 3 | Added deterministic installed NES replay, correlated replay/CI evidence, and opt-in local diagnostics with a private bounded bundle; drove human UAT to zero and closed four cross-phase contract drifts. |

### Cumulative Quality

| Milestone | Required CTests | Requirement outcomes | Dependency additions |
|-----------|-----------------|-----------------------|----------------------|
| v1.0 | 20 passed | 25/25 complete for the accepted profile | Exact pinned Nesturbator source dependency; no dependency-count comparison captured. |
| v1.1 | 29 passed | 7/7 complete for the accepted local profile | Optional, default-off pinned Muhtari source dependency; no dependency-count comparison captured. |
| v1.2 | 30 passed | 7/7 complete for the selected local profile | No package dependency; macOS host uses Apple AppKit, QuartzCore and AVFAudio. |
| v1.4 (machine-state) | 33 passed | 5/5 complete for the accepted local profile | No new dependency; reused the existing exact-pinned Nesturbator source. |
| v1.4 (gabbaboy) | 67 passed | 8/8 complete for generated fixtures and the pinned CGB-CPU-E software model | No dependency or CI topology change. |
| v1.3 (playstead-integration) | 82 passed | 12/12 complete for the exact generated DMG MBC1 SDK route | No new dependency; reused the existing GabbaBoy pin and installed-consumer pipeline. |
| v1.5 | 35 passed | 7/7 complete for the exact generated MMC1 fixture route | No new dependency; reused the existing Nesturbator pin and relocation pipeline. |
| v2.0 (browser-host) | 8 browser scenarios | 6/6 complete for the pinned Muhtari/API 8 route | No new dependency; reused the installed consumer and pinned browser. |
| v1.4 (playstead-integration) | Not applicable — decision-only phase | 9/9 complete | No product or runtime dependency added. |
| v1.1 (macos-player) | 90 passed | 8/8 complete for the pinned API 7 NTSC generated-fixture route | No new production dependency; existing Muhtari pin and installed-consumer pipeline reused. |
| v2.3 (browser-host) | 10 API 7 Mac Chrome + 8 separate API 8 Linux Chrome scenarios; 45 focused picker checks | 9/9 complete for the scoped API 7 package/player requirements and separate API 8 regression | No new dependency; reused pinned Emscripten, installed-consumer, and Chrome routes. |
| v2.4 (browser-host) | 48 focused browser-host Node tests | 3/3 requirements; phase verifier 4/4 truths; integration 4/4 flows | No new dependency; reused shell and Node facilities. |
| v1.3 (macos-player) | Separate source/relocated, native Ubuntu, and hosted receipts; not combined into one test count | 11/11 for the exact generated-fixture Ubuntu 24.04 x86_64 scope | SDL 3.4.20 selected for the Linux host; no other package dependency added. |

### Top Lessons (Verified Across Milestones)

- Keep selected profiles, independent oracles, installed-consumer boundaries, and evidence limits explicit across real-core integrations.
- Finish shared source and documentation changes before refreshing phase verification fingerprints and the milestone audit.
- Ensure every required validator is wired into the canonical route and appears in its structured result evidence.
- Bind machine snapshots to a defined instance and load session, and prove their effects with literal continuation and refusal controls.
- Keep restored guest media generation distinct from the host's durable-save revision and acknowledgment; test failed and successful replacement commits through the public consumer.
- Continue authorized milestone work through its archive and next-candidate evaluation; treat source-review authority as a real boundary, not the commit count.
- Gate platform-player work on a relocated package consumer, and keep qualification evidence separated by API, source tree, browser, and operating system.
- Distinguish prelaunch `not-run` from failure after a child starts; a bounded kill attempt does not prove process retirement.
