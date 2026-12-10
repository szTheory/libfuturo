# Imported Lessons — Owner-Supplied Cross-Project Advice (2026-12-09)

**Provenance:** Owner-supplied cross-project advice dated 2026-12-09, from a read-only review of ~20 sibling emulator projects and their planning records. It is input, not authority. Nothing here changes an existing stop, rights limit, budget, or owner-decision gate.

**Method:** Five read-only review lenses ran against this repository on 2026-12-09: diagnostics/evidence, process cost, visible result, contract fit, and hygiene/pins. Each claim was checked against current source, tests, git history, or planning records. No live runs, network calls, builds, or sibling-repository writes were performed. Claims marked "not verified" remain hypotheses.

**Status:** Adopted items are incorporated into v1.6 or recorded as v1.7 candidates. This page is the lessons ledger; it does not duplicate the roadmap or phase artifacts.

## Verdicts

| Lesson | Verdict here | Evidence | Action |
|---|---|---|---|
| Real program in a real host early; visible result every milestone | **Partly satisfied** | Native macOS, Linux, and browser players exist; generated fixtures are the only qualified content; retail NES was dogfooded. v1.6's first share action was Phase 18 of 4. | **Adopt:** move `SHR-01` (copy redacted summary) from Phase 18 into Phase 17 so a usable share result lands at phase 2 of 4. |
| Tests prove what their author imagined; use external oracles at seams | **Mostly satisfied, with a named gap** | Cause-specific negative controls and calibration mutations exist in the installed-host checkers. Python verifiers duplicate, not import, implementation constants. | **Adapt:** keep the independence; add one cross-check that the verifier's numeric bounds match the writer's compiled constants. No new framework. |
| Give diagnosis its own owner-local lane | **Satisfied for live sessions, missing for failed opens** | `Game > Start Diagnostics` works on an active session and writes outside the repo. A failed open produces nothing. | **Adopt (in v1.6):** the Phase 16 failure record is the sanctioned owner-local failure lane; it is digest-only and never publishes content. |
| Process runaway | **Confirmed by measurement** | Last 200 commits: 65.5% touch only `.planning/` or `docs/`; `.planning/` is 92% of tracked files (33.4 MB); `STATE.md` is 192 lines; one phase carried 20 plans; test/check code is 3.1–4.3× source. | **Adopt brakes:** see "Process brakes" below. |
| Decide time/bus granularity and persisted formats before devices | **Satisfied / deliberately frozen** | Frame-granular contract, per-profile `api_revision`/`behavior_revision`, opaque same-instance snapshots, no stable ABI (documented). | **Keep.** Reopen only for a concrete core need and an owner decision. |
| Diagnostics that diagnose: first-fault stage, last N events | **Not satisfied** | The v1.5 writer keeps the **first** 2,048 events and has no stage/error field (`LFHostDiagnostics.m:775-779`; events carry six lifecycle keys only). | **Adopt (in v1.6):** failure records carry stage + error codes and a last-N ring; evaluate last-N for session captures separately. |
| Performance is a correctness bar for a human | **Unmeasured** | The host targets nominal 60/1 Hz; no real-time regression gate or measured input-to-present result exists. | **Adapt:** the Phase 17 timing summary makes the number visible; a real-time gate is a separate outcome, not v1.6 scope. |
| Hygiene: push, merge, prune | **Fails on the first item** | The repository has **no git remotes**, so ~1,355 commits ahead of `main` have nowhere to go. Three prunable worktrees; one `build/` at 6.9 GB; the branch name is stale. | **Owner decision:** where to push. Local prune is safe; build-directory deletion is left to the owner. |
| libfuturo compatibility: most cores lack adapters | **Confirmed** | Profiles are compiled in via hard-coded dispatch and CMake lists; `tests/conformance.c` names only `synthetic-v1` and `nesturbator-ntsc-v1`; no runtime registration. | **Adopt (v1.7 candidate):** core-author conformance kit, profile descriptor table, explicit contract-gap list. |
| Claim rungs / evidence tiers / frozen oracles | **Mostly satisfied** | Pinned vectors with digests, relocated installed consumers, generated fixtures, fail-closed aggregation, and calibration mutations are established. | **Adapt:** state a compact claim ladder in the v1.7 core-integration proposal. |

## Confirmed contract gaps for a new core

Checked against `include/libfuturo/libfuturo.h`:

- **Media:** one borrowed content span only; no BIOS+ROM pairing or disc/stream access.
- **Time:** closed `lf_time_unit` enum (synthetic step, frame, NES half-master tick); no generic master clock; `cumulative_core_ticks` is 32-bit.
- **Video:** `INDEX8` has no palette side channel; palette cores must use RGB24 or a new contract.
- **Input:** one 32-bit mask sampled at advance start; no device/port abstraction, analog, or mid-frame sampling. A 6-button handshake cannot be a static mask.
- **Snapshots:** adequate as a capability; no shared format is promised.

These are extension-request material, not defects. They belong in the v1.7 review, not in v1.6.

## Process brakes (adopted)

1. **Verification fingerprints cover behavior-bearing files, not planning prose.** Do not list `*-PLAN.md`, `*-SUMMARY.md`, `*-CONTEXT.md`, or `*-DISCUSSION-LOG.md` in `covered_files`. Keep generated evidence artifacts (JSON, logs) that are the actual proof. Repo-wide docs such as `PROJECT.md` and `STATE.md` are already excluded from the digest.
2. **Batch milestone planning commits.** One commit per milestone artifact set where practical, rather than per small doc edit.
3. **Cap a phase at three plans.** If it needs more, split the phase instead of adding prerequisite plans.
4. **Extend existing checks before adding infrastructure.** No new test framework or dependency for a single phase.
5. **Measure, do not guess.** Record the measured number beside a timeout or performance claim.
6. **Keep `STATE.md` bounded.** Move completed-milestone narrative to the archive; the live state stays a short current-state page.

## Adversarial pass on adopted items

- **Last-N ring:** could drop early-session context. Mitigated by recording failure stage/error explicitly and keeping identity in the manifest. Apply to failure records first; change session capture only if replay evidence tolerates it.
- **Copy action moved earlier:** risks shipping a share surface before the report shape is stable. Mitigated because the action copies the Phase 17 human summary; a focused copy test belongs to Phase 17, and `VER-01` still consolidates the canonical route in Phase 18.
- **Fingerprint narrowing:** risks excluding real evidence. Mitigated by excluding only planning prose, never generated evidence.
- **Plan cap:** risks under-planning a complex phase. Mitigated by splitting the phase.

## Rejected or deferred

- **Stable ABI / compiled-in version macro:** the experimental API is an accepted project decision; changing it needs an owner contract decision. Deferred.
- **Hard test-code ratio cap:** our tests carry fixtures and oracles, so a ratio would be arbitrary. Measure and report instead.
- **Per-phase PR plus release:** conflicts with the accepted gated-release model. Rejected.
- **New remote/push:** owner decision; no remote exists today.
- **Crash handler/dump, upload, telemetry:** remain out of scope.

## Owner decisions needed

1. **Remote and push policy:** no git remote exists. Which host/account, and should the branch be pushed? Nothing is pushed by this work.
2. **v1.7 direction:** confirm the next core-integration candidate (Genewhip first, Cogmaster second) after v1.6, or redirect.
3. **Build-directory cleanup:** delete the 6.9 GB `build/` tree, or keep it for fast iteration?

## Not verified

- Sibling-project claims about their own test counts, gameplay outcomes, and defect histories.
- Any external performance number.
- The sibling pin drift is local-checkout state as of 2026-12-09, not an upstream release claim.
