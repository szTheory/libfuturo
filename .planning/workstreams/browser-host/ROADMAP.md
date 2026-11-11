# Roadmap: libfuturo

## Milestones

- ✅ **v1.9 Browser Host Real-Core Proof** — Phases 1–3 (completed 2026-11-10; qualification candidate, not released). See the [roadmap archive](milestones/v1.9-ROADMAP.md) and [milestone audit](milestones/v1.9-MILESTONE-AUDIT.md).
- ✅ **v2.0 Browser Battery Save Persistence** — Phases 4–5 (completed 2026-11-11; local pinned-browser qualification passed; current-source hosted execution and branch-protection enforcement remain unverified; [audit](milestones/v2.0-MILESTONE-AUDIT.md)).

## Phases

<details>
<summary>✅ v1.9 Browser Host Real-Core Proof (Phases 1–3) — completed 2026-11-10</summary>

- [x] Phase 1: Muhtari Emscripten Package and Consumer (2/2 plans)
- [x] Phase 2: Real Browser Host (3/3 plans)
- [x] Phase 3: Browser Qualification and Linux CI (5/5 plans)

</details>

### v2.0 — Browser Battery Save Persistence

- [x] **Phase 4: Browser Battery Save Lifecycle** - Implement the matching save/restore lifecycle, safe failure behavior, and selected-save deletion. (implementation and goal verification complete 2026-11-11; real IndexedDB browser acceptance is Phase 5)
- [x] **Phase 5: Browser Save Qualification and Guidance** - The current-source pinned Chrome route and consumer guidance establish the exact persistence contract and its limits; hosted v2.0 execution is unverified.

## Accepted Boundaries

- Existing input/audio scenarios keep the v1.9 project-generated A78 fixture. The `host-saves` scenario uses Muhtari's pinned MIT `tests/diag/battery.a78` diagnostic, verified against the exact manifest row, 16,512-byte extent, and SHA-256; both run through Muhtari v0.11.1, API 8, profile `muhtari-ntsc-v2`, and configuration `muhtari-ntsc-battery-diagnostic` in the existing relocated browser consumer.
- Qualify only Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64. Reuse the existing browser check and required Linux job; add no runtime dependency, browser row, or new CI job.
- Keep content bytes and private filename/path out of IndexedDB, requests, URLs, logs, reports and telemetry; only the selected content digest may be stored in local IndexedDB identity metadata.
- Promise only an orderly reload at the same origin and browser profile. IndexedDB remains best-effort and user-clearable. Do not claim crash or power-loss recovery, eviction resistance, backup, sync, cross-browser support, snapshots, or a software release.
- This browser-host milestone is independent of the blocked Nesturbator v1.3 gate and performs no sibling-repository operations.

## Phase Details

### Phase 4: Browser Battery Save Lifecycle
**Goal**: A user can continue the exact Muhtari API 8 browser session across an orderly same-origin reload using a matching host-owned battery save, with truthful save status and safe refusal/failure behavior.
**Depends on**: v1.9 Phase 3 (qualified installed browser consumer and pinned Chrome route)
**Requirements**: BROWSER-01, BROWSER-05, BROWSER-06, BROWSER-07
**Success Criteria** (what must be TRUE):
  1. After each successful guest advance, the browser host checks media through `lf_copy_media` into a reusable bounded buffer, measures that copy path in the pinned browser, and queues/coalesces IndexedDB writes only when the returned `guest_generation` changes; guest advancement never waits for storage. It reports a save only after transaction completion and exact fresh readback.
  2. After an orderly reload, selecting the same local content restores a valid matching save before the first positive guest advance; its identity matches the content digest, core/build/API/behavior, profile/configuration, media identity and exact extent. A missing save starts fresh, while invalid or incompatible data is refused without changing the live instance or stored record.
  3. Open, quota, write, abort, and stale-tab failures before commit leave the previous committed save and saved status intact; a revision check inside the IndexedDB write transaction rejects a stale writer. A post-commit readback mismatch withholds acknowledgment and reports an uncertain result without claiming rollback.
  4. The user can delete the save for the currently selected exact identity while saves for other identities remain.
**Plans**: 3/3 plans complete
- [x] 04-01-PLAN.md
- [x] 04-02-PLAN.md
- [x] 04-03-PLAN.md

**Verification boundary**: All four implementation truths passed goal verification. Phase 5 then exercised real IndexedDB commit/readback/reload/restore on the final pinned-browser source snapshot; BROWSER-01/05/06/07 are complete. Hosted v2.0 CI and branch-protection enforcement remain unverified.

### Phase 5: Browser Save Qualification and Guidance
**Goal**: The maintainer can reproduce and assess the exact save-and-reload journey through the relocated public consumer and required pinned Chrome Linux route, with strict result aggregation and accurate user guidance.
**Depends on**: Phase 4
**Requirements**: VERIFY-03, DOC-02
**Success Criteria** (what must be TRUE):
  1. The canonical browser route exercises actual IndexedDB commit, exact readback, orderly reload and restore in the pinned Chrome consumer using the exact Muhtari API 8 profile/configuration and pinned MIT battery diagnostic; existing input/audio scenarios retain the project-generated A78 fixture. Deterministic controls cover transaction abort, identity/refusal, privacy, stale writers, and selected-save deletion while preserving another identity's row.
  2. The existing required Linux browser job runs that canonical route and rejects missing, failed, skipped, cancelled or mismatched required results without retrying scenarios; no new browser job, dependency or broader qualification matrix is needed.
  3. Consumer documentation explains local content reselection, exact storage identity, refusal and scoped deletion, and clearly describes best-effort browser storage without claiming crash/power-loss recovery, eviction resistance, backup, sync, cross-browser support or snapshots.
**Plans:** 3/3 plans executed; phase verification passed; milestone audit records the hosted-CI evidence limit
Plans:
- [x] 05-01-PLAN.md — Add the real pinned-browser save/reload/restore tracer and focused route entry.
- [x] 05-02-PLAN.md — Qualify IndexedDB failures, identity/refusal, privacy, scoped deletion, and strict aggregation.
- [x] 05-03-PLAN.md — Update consumer guidance and review full current-source CI timing.

## Coverage

All 6 v2.0 requirements are assigned exactly once: the user-facing battery-save lifecycle is Phase 4, and its recurring qualification route and guidance are Phase 5. See [REQUIREMENTS.md](REQUIREMENTS.md#traceability) for per-requirement status.

| Requirement | Phase |
|-------------|-------|
| BROWSER-01 | Phase 4 |
| BROWSER-05 | Phase 4 |
| BROWSER-06 | Phase 4 |
| BROWSER-07 | Phase 4 |
| VERIFY-03 | Phase 5 |
| DOC-02 | Phase 5 |

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 4. Browser Battery Save Lifecycle | 3/3 | Complete | 2026-11-11 |
| 5. Browser Save Qualification and Guidance | 3/3 | Complete | 2026-11-11 |

---
*Created: 2026-11-10 for v2.0 in the browser-host workstream; standard granularity and sequential phase convention continue from v1.9 Phase 3.*
