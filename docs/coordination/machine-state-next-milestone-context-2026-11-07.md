# Machine-state next-milestone context

**Prepared:** 2026-11-07  
**Purpose:** Dated technical context for the active `$gsd-new-milestone --ws machine-state` discussion. This is not a selected milestone, requirement, or execution authorization. Verify material claims against current project records before using them.

## Active discussion

The active GSD session reports it is at Step 2, gathering the next milestone goal. Its open question is: “What should the next machine-state milestone deliver, and what adopter need or compatibility question is driving it? Describe it in your own words; include how you’d recognize it’s done, if you know.” No candidate list was shown, no milestone has been selected, and the session reports that it created or changed no planning artifacts. Treat this note as context for answering that existing question; do not restart the workflow or treat the candidates below as an approved option list.

The checkout is on branch `gsd/phase-01-executable-synthetic-session` at `0ff90a4`; tracked files were clean, and the existing untracked planning/coordination evidence is preserved. The session also reported a workstream resolver mismatch: it identified machine-state v1.6 as current but returned v1.2 as `latest_completed_milestone`. The shared project and NES workstream are at v1.3 while machine-state has its own archived v1.6 history. Preserve the separate workstream state. When the workflow reaches version numbering, use the machine-state `STATE.md` and `MILESTONES.md`; do not repair a global resolver by overwriting another workstream's records.

## What v1.6 established

Project records say v1.6, Battery-Free Fresh-Process Snapshot Restore, shipped on 2026-11-07. The exact qualified route used Nesturbator `v0.1.12` / source `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated battery-free content, and local macOS arm64. Process A captured and closed a host-managed checkpoint, then exited orderly; Process B reopened it, loaded the exact matching build/profile/content, and restored into a fresh instance. Both the source consumer and relocated installed consumer exercised identity checks, malformed/corrupt/truncated refusal, same-length wrong-content refusal, refusal preservation, and independent literal frame/tick/video/audio continuation. The project reports 39/39 CTests and 48/48 required results, 7/7 requirements, 1/1 integration path, and 5/5 end-to-end flows. These are recorded project results, not a new run for this handoff.

This qualifies orderly checkpoint close, process exit, reopen and restore for that route. It does not establish abrupt-termination, crash, `fsync`, or power-loss durability; authentication; other builds, cores, profiles, targets or platforms; browser or hardware behavior; or Playstead adoption. Battery-backed fresh-process restore remains outside the result; v1.5's battery-backed proof remains same-process/same-instance/same-successful-load-session.

Source records: `.planning/workstreams/machine-state/STATE.md`, `MILESTONES.md`, `milestones/v1.6-REQUIREMENTS.md` (“Scope Boundary,” “Future Requirements,” “Out of Scope”), `milestones/v1.6-MILESTONE-AUDIT.md`, and `milestones/v1.6-ROADMAP.md`.

## Decision framing and candidate boundaries

The current machine-state roadmap says a future outcome should be promoted by a named adopter need or concrete compatibility question. If one exists, a single exact contrast route is the strongest near-term technical challenge because v1.6 qualified one profile/build/host path. If no such need can be named, the current evidence does not justify broadening the compatibility promise only because v1.6 completed. This recommendation does not answer the maintainer's open question.

| Candidate boundary | Value and prerequisites | What it would prove / leave open | Smallest useful evidence |
|---|---|---|---|
| One contrasting profile or compatibility challenge (Near) | Directly answers a named adopter/tool need or an approaching compatibility promise. Name the exact contrast, released source, profile/configuration and fixture first. | One selected route through source and relocated installed consumers; not general cross-build/core/platform portability. | Generated fixture, identity match/refusal controls, refusal-preserves-receiver, and independent continuation for that exact contrast. Keep finer-time input separate unless a concrete question connects them. |
| Nesturbator version requalification (Near) | Useful only if a newer immutable release changes behavior/API relevant to LibFuturo. The current latest release record remains v0.1.12. | Same NES profile on one new exact release; not cross-core generalization. Keep it distinct from the v1.3 package/profile/scenario release gate. | First identify a material released change; then compare the exact profile/API/state behavior and run only the affected consumer proof. |
| Playstead adoption (Near) | Could establish a real downstream host need, but requires a specific Playstead consumer boundary. Existing mGBA state evidence is not a LibFuturo route; shared authorship is not independent adoption. | Only the named installed LibFuturo route and its own Playstead acceptance. | Name the adopter journey first. Any Playstead repo edits or runs require separate authority. |
| Muhtari API 8 profile (Mid) | Released Muhtari `v0.11.1` exposes API 8/state format 1; current LibFuturo profile targets API 7. Promote for a named adopter or concrete contrasting-core question. | One exact released API 8 profile/consumer route, not a universal state format or common ABI. | Confirm the pinned API/source/profile, then prove one generated fixture through source and relocated installed consumers with independent continuation and refusal controls. |
| Abrupt-exit or power-loss durability | A real durability promise needs an explicit host-storage failure model; killing a process does not prove power-loss safety. | Only the defined storage/host boundary and failure modes selected. | Define host write, flush, close, recovery and corruption semantics before choosing a test. This is not currently promoted as the next machine-state candidate. |

Shared signatures, ABI, state-file format and broad portability remain deferred until a real adapter demonstrates repeated cost or a semantic mismatch. API availability and related-project authorship alone do not prove LibFuturo qualification.

## Separate product priority and current gate evidence

The v1.3 NES-through-LibFuturo package/profile/scenario gate remains a separate blocked Immediate product item. It requires an eligible release-bound Nesturbator package/source identity, profile/build identity, licensed scenario and notice terms, passing exact-candidate and resulting-main CI, plus the relocated installed LibFuturo gameplay consumer. Machine-state v1.6's v0.1.12 route does not satisfy that gate. The one hosted LibFuturo allowance remains spent; this context authorizes no new hosted run, upstream action, sibling change/run, hardware, release or publication.

Read-only GitHub API checks on 2026-11-07 confirm Nesturbator PR #64 remains open at head `36aab4c`. Its description says exact-head CI is running, but CI run `41931113009` for that same head completed with failure. Nightly run `41931113053` for that head completed successfully; it is a separate workflow and does not clear the required CI failure. The latest published release remains `v0.1.12`. The PR description and the older local Phase 9 run number are stale, while the release gate remains blocked.

- [Nesturbator PR #64](https://github.com/szTheory/nesturbator/pull/64)
- [Exact-head CI run 41931113009 — failed](https://github.com/szTheory/nesturbator/actions/runs/41931113009)
- [Nightly run 41931113053 — passed](https://github.com/szTheory/nesturbator/actions/runs/41931113053)
- [Latest release v0.1.12](https://github.com/szTheory/nesturbator/releases/tag/v0.1.12)

## Project-record drift to reconcile

Several current summaries disagree with more recent workstream records:

- `.planning/PRODUCT-ROADMAP.md` (“Immediate,” “Independent LibFuturo follow-ups”) still lists the HOST-05 metadata guard and timeout review as pending. `.planning/workstreams/nes-through-libfuturo/STATE.md` and its Quick task records report the unsupported audio profile/result guard (`261104-dyr`), 180-second relocated-host timeout (`261104-bj7`), later live timeout/TERM cleanup (`261104-g20`), accessible mute/status follow-up (`261104-s0l`), and a full canonical run (`261104-cop`). Keep the narrower unresolved extra injected-result/cleanup cases in `261104-ajd` distinct; do not describe the entire feature as absent or rerun completed routes by default.
- The v1.6 audit's final “Closure route” paragraph says the workstream remains unarchived, but the 2026-11-07 machine-state `STATE.md`, `MILESTONES.md`, and product roadmap say v1.6 shipped and archived. Use the current state and milestone index; do not let that stale audit sentence reopen completed work.
- `.planning/PROJECT.md` is dated 2026-11-03 and retains earlier v1.2 follow-up wording. Treat that wording as historical context; consult newer workstream state and Quick evidence before using it as a current blocker.

These are record-reconciliation issues, not new milestone scope. The existing worktree contains untracked GSD state/configuration, research cache, coordination notes, and `macos-host-evidence-controls/`; preserve them. No build, test, hosted run, hardware action, or sibling repository action was performed for this review.

## Sources checked

- Machine-state: `.planning/workstreams/machine-state/STATE.md`, `MILESTONES.md`, archived v1.6 requirements/roadmap/audit.
- Product and NES gate: `.planning/PRODUCT-ROADMAP.md`, `.planning/PROJECT.md`, `.planning/workstreams/nes-through-libfuturo/STATE.md`, `.planning/workstreams/nes-through-libfuturo/phases/09-released-package-gate-and-installed-consumer/09-EXTERNAL-GATE-AUDIT.md`.
- Follow-up status: `.planning/quick/261104-dyr-exercise-unsupported-audio-profile-and-r/`, `261104-bj7-increase-the-outer-relocated-macos-host-/`, `261104-g20-exercise-the-live-run-bounded-signal-can/`, `261104-cop-run-one-full-canonical-check-outside-the/`, `261104-s0l-add-an-accessible-in-window-mute-toggle-/`, and `261104-ajd-validate-and-reject-unsupported-or-misma/`.
- Public upstream status: the linked PR, Actions runs and v0.1.12 release, checked read-only on 2026-11-07.

## Maintainer decision

No candidate is selected in this note. Before choosing a scope, name the adopter or compatibility promise and state what concrete outcome it needs. If that driver is absent, keep the question open rather than convert a broad technical possibility into a requirement. The existing GSD session owns the answer and the normal requirements/roadmap approvals.
