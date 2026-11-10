---
phase: 02-real-browser-host
plan: 02
subsystem: browser-host
tags: [chromium, cdp, emscripten, muhtari, keyboard, scheduler, web-audio]

# Dependency graph
requires:
  - phase: 01-muhtari-emscripten-package-and-consumer
    provides: Relocated Muhtari API 8 package, public consumer, pinned SDK and browser route
  - phase: 02-real-browser-host
    provides: Initial browser consumer, Canvas tracer, trusted Start action and scenario runner from Plan 02-01
provides:
  - Focused five-button input mapping and serialized rational-cadence guest scheduler
  - Trusted-start 48 kHz mono PCM queue with frozen sample-count/oracle checks and interruption cleanup
  - Pinned-browser input and audio scenarios with deterministic cadence and changed-sample negative controls
affects: [02-03, 03-browser-qualification-and-linux-ci]

# Actuals (#2632)
actuals:
  tokens: 11741
  tasks: 2
  commits: 8
commits: 8
plan_head_before: 8a4ff5779a613431211af0ef8517baeaa7823fbc
plan_head_after: f6c0f8447d3bd7cd3157f5968d2b1098fe3ec1a5

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Integer-scaled rational deadlines with phase carry, one advance per due animation callback, and no overdue catch-up queue
    - Frozen Muhtari sample-count and PCM oracle copied into the relocated consumer test package
    - Web Audio context activation and resume owned by trusted UI actions; bounded source retirement on interruption

key-files:
  created: []
  modified:
    - scripts/check-browser-host-worktree.sh
    - scripts/check-browser-package.sh
    - tests/browser/cdp.mjs
    - tests/web-consumer/consumer-host.js
    - tests/web-consumer/consumer.c

key-decisions:
  - "Keep browser scheduling and audio in the plain JavaScript test host; continue routing guest calls through the installed public C consumer."
  - "Carry the exact rational phase across rAF callbacks and drop overdue work instead of issuing catch-up advances."
  - "Keep audio activation tied to trusted Start/Resume actions and use frozen sample/PCM expectations with an explicit changed-count negative control."
  - "Do not add a browser or audio dependency; use Node built-ins, CDP, and browser-native Web Audio."
  - "Plan 02-03 remains responsible for visible Stop teardown, exactly-once destruction and stale-callback checks; this summary does not claim those lifecycle outcomes."

patterns-established:
  - "Map focused Arrow/Space transitions to profile logical bits, ignore repeat transitions, and clear held state on focus and page interruption."
  - "Serialize public advances and enforce a maximum of one frame per due rational deadline."
  - "Copy validated PCM before the next guest advance and cap queued audio to four frames/3,204 samples."

requirements-completed: [HOST-02, HOST-04]
coverage:
  - id: D1
    description: "Focused Arrow/Space input maps to the five supported logical bits; repeats, releases, focus/visibility interruption, exact rational cadence, delayed callbacks and reentrancy are checked at the installed-consumer browser boundary."
    requirement: HOST-02
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-input; build/browser-host-worktree/host-input-20261110T051220Z-18743/browser-report.json"
        status: pass
    human_judgment: false
  - id: D2
    description: "Trusted Start/Resume gates the Muhtari PCM graph; exact sample/PCM expectations, bounded mono buffers, non-silent graph activity and suspension cleanup pass, while altered sample counts are rejected."
    requirement: HOST-04
    verification:
      - kind: e2e
        ref: "scripts/check-browser-host-worktree.sh host-input-audio; build/browser-host-worktree/host-input-audio-20261110T050950Z-76333/browser-report.json"
        status: pass
    human_judgment: false

# Metrics
duration: 39min
completed: 2026-11-10
status: complete
---

# Phase 02 Plan 02: Browser Input, Rational Cadence and PCM Summary

**The pinned browser host now maps focused controls to exact Muhtari inputs, advances one frame per rational deadline, and queues validated PCM only after trusted audio activation.**

## Performance

- **Duration:** 39 minutes from the first task commit through verification and closeout.
- **Started:** 2026-11-09T23:41:12-05:00 (first task commit).
- **Completed:** 2026-11-10T00:20:00-05:00 (closeout, approximate).
- **Tasks:** 2.
- **Files modified:** 5.
- **Measured change size:** 46,963 diff bytes / 4 = 11,740.75 estimate-scale tokens (11,741 in `actuals`).

## Accomplishments

- Added focused Arrow/Space logical-button mapping, repeat suppression, keyup handling, focus/blur/hidden/pagehide clearing, and serialized public advances.
- Implemented integer-scaled rational cadence with phase carry, at most one advance per due callback, no overlap, and no catch-up work after delays. Added a deterministic 60 Hz probe to ensure one second produces exactly 60 frames.
- Added trusted-action Web Audio creation/resume, 48 kHz mono buffers, frozen exact PCM/sample checks, a four-frame/3,204-sample queue bound, and source cleanup on context suspension.
- Extended the relocated consumer package to include the shared independent Muhtari oracle header. Added negative controls proving altered sample counts are rejected.
- Kept the harness dependency-free and pinned to Chrome for Testing 157.0.8103.50 and the existing Emscripten 7.0.0 `linux/amd64` image.

## Task Commits

1. **Task 1 RED: assert browser input cadence and mapping** — `1bd4aab` (test).
2. **Task 1 harness and scheduler checks** — `7d93c39` (test).
3. **Task 1 GREEN: add rational browser input loop** — `478535e` (feat).
4. **Task 2 RED: verify PCM queue and interruption** — `7143a99` (test).
5. **Task 1 regression: guard rational cadence at display rate** — `47d1e31` (test).
6. **Task 2 GREEN: queue validated PCM and preserve cadence** — `13ca499` (feat).
7. **Task 2 negative control: reject altered PCM expectations** — `2fe455a` (test).
8. **Task 2 fix: reject changed Muhtari sample counts** — `f6c0f84` (fix).

The final planning metadata commit is recorded after the summary self-check.

## Browser Evidence

- `scripts/check-browser-host-worktree.sh host-input` passed against a fresh worktree snapshot. The report confirms all five logical bits, combined input, ignored repeats, keyup and focus-loss clearing, real minimized/hidden clearing, visible restoration remaining paused, no hidden catch-up, scheduler no-overlap/reentrancy rejection, and exactly 60 due advances in the deterministic one-second 60 Hz probe. The browser scenario took 4.3 seconds; the full wrapper took about 87 seconds, including package build and browser setup.
- `scripts/check-browser-host-worktree.sh host-input-audio` passed against a fresh worktree snapshot. It confirms no context before trusted Start, a single context through explicit Resume, 48 kHz mono buffers, frozen exact startup/steady sample counts and PCM oracle, rejection of changed sample counts, active graph signal, queue bounded below four frames (peak 3 frames/2,402 samples), and suspension pausing, clearing input, retiring sources and not auto-resuming. The browser scenario took 3.8 seconds; the full wrapper took about 111 seconds.
- Both routes used generated `generated-muhtari-a78-api8-v1` test media (16,512 bytes; its digest and profile/configuration identity are in the reports), Muhtari `muhtari-ntsc-v2`, API 8, the pinned SDK image and Chrome 157.0.8103.50. Docker ran the amd64 image under the local arm64 daemon's emulation. No hosted CI run or physical-speaker result is claimed.
- `node --check` passed for `tests/browser/cdp.mjs` and `tests/web-consumer/consumer-host.js`; `bash -n` passed for both browser scripts; `git diff --check` passed.
- The results are local pinned-browser evidence. The repeated package build and runtime installation costs are recorded, but these runs do not establish a hosted CI bottleneck or justify extra caching/concurrency work.

The ignored reports are preserved under `build/browser-host-worktree/host-input-20261110T051220Z-18743/` and `build/browser-host-worktree/host-input-audio-20261110T050950Z-76333/`.

## Decisions Made

- Use rational phase carry at 60 Hz and drop delayed deadlines. A live check caught that advancing the next deadline from the current rAF timestamp could skip a due frame; the implementation now retains exact phase and resets only after a missed deadline.
- Keep shared test oracle data explicit in the generated relocated package rather than reaching outside its install root.
- Keep actual Muhtari audio tests separate from the earlier constant-signal activation probe; frozen sample and PCM assertions are required for HOST-04 evidence.
- Defer Stop UI and exactly-once destroy/stale-callback guarantees to Plan 02-03. HOST-02 input/cadence evidence is complete for this plan; the phase-level Stop lifecycle remains unclaimed until its assigned plan runs.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Package the shared oracle header with the relocated browser consumer.**
- **Found during:** Task 1 RED route.
- **Issue:** The scratch relocated consumer could not resolve the test source's relative include into `tests/installed-consumer/`.
- **Fix:** Copy the existing shared oracle header into the generated consumer source and include it by its local name.
- **Files modified:** `scripts/check-browser-package.sh`, `tests/web-consumer/consumer.c`.
- **Verification:** Both final scenarios compiled and passed through the relocated consumer.
- **Committed in:** `7d93c39`.

**2. [Rule 1 - Bug] Preserve frame phase at 60 Hz while dropping missed callbacks.**
- **Found during:** Task 1 scheduler regression check.
- **Issue:** The first live callback-based cadence advanced only four frames across about 120 ms because advancing each deadline from the callback timestamp lost phase at the pinned display rate.
- **Fix:** Keep integer-scaled rational deadline phase, carry it forward after due callbacks, and reset the phase only when callbacks arrive after a missed deadline.
- **Files modified:** `tests/web-consumer/consumer-host.js`, `tests/browser/cdp.mjs`.
- **Verification:** Deterministic 60 Hz test advances exactly 60 frames over 61 callbacks; final pinned browser input scenario passes.
- **Committed in:** `47d1e31`, `13ca499`.

**Total deviations:** 2 auto-fixed issues (one packaging blocker, one cadence bug). Both were within the plan and required for the stated installed-consumer evidence.

## Issues Encountered

- The first audio route correctly failed before the queue implementation existed. The implementation then passed the exact browser scenario; a negative control now checks that changed sample-count expectations cannot silently pass.
- The browser container is amd64 under an arm64 Docker daemon, so builds include emulation and runtime package setup. The commands remain reproducible and pass; local timings do not imply a hosted CI optimization target.

## User Setup Required

None. No external service or manual audio action is required; browser activation and audio checks are automated by the scenario.

## Next Phase Readiness

Plan 02-02 is complete and Plan 02-03 may now validate lifecycle teardown and accessible host UI when the phase orchestrator authorizes it. Stop UI, exactly-once destruction, and stale-callback behavior remain unverified here. Phase 3 still owns the canonical Linux CI route and consumer documentation.

## Self-Check: PASSED

- Summary, changed source files and both browser reports exist.
- All eight task commits are ancestors of the current checkout HEAD.
- Both reports say `browser-pass`; the input report contains the exact 60 Hz scheduler result, and the audio report contains the changed-sample negative control.
- Final JavaScript syntax checks, shell syntax checks and `git diff --check` passed.

---
*Phase: 02-real-browser-host*
*Completed: 2026-11-10*
