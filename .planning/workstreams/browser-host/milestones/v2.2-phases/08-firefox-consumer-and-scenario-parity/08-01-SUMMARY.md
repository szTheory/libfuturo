---
phase: 08-firefox-consumer-and-scenario-parity
plan: "01"
status: partial
requirements-completed: []
requirements-unqualified: [HOST-10, VERIFY-05]
completed: 2026-11-12
---

# Phase 8 Plan 01: Firefox feasibility stop

## Outcome

The exact Firefox 160.0 / geckodriver 0.37.1 route built and relocated the selected Muhtari consumer, then stopped at the first trusted-input assertion. The probe recorded one actual browser attempt and zero retries. The phase plan makes that gate terminal for Phase 8, so the remaining plans were not run and Firefox is not qualified.

This is an inconclusive harness failure, not evidence that Firefox lacks trusted input. The first run stopped at a driver-version string comparison before launching Firefox and did not consume the browser attempt. The second run created a session, subscribed to events, evaluated and preloaded scripts, created/navigated/reloaded contexts, and verified same-origin storage. It then failed `trusted-pointer-and-keyboard-actions`. Later checks were not reached; their false report values are not capability findings.

## Diagnosis and local correction

The harness issued pointer and keyboard sources in the same WebDriver BiDi action sequence. Their actions advance in parallel ticks, so the key event could arrive before the pointer had focused the target. The page observed no trusted key event on the intended control. The report does not retain separate pointer, key, and activation observations, so the exact failing sub-observation cannot be recovered from this attempt.

The harness now performs the trusted pointer action first and the keyboard action in a separate BiDi call. Its local regression test checks that ordering and preserves privacy-safe observation fields for a future, separately scoped investigation. This correction was not sent through another browser attempt because the phase's one-attempt gate is exhausted.

## Verification

- The exact browser/driver archives, Firefox signed manifest, runtime package inventory, pinned Linux/amd64 image, relocated consumer, and artifact identities are preserved under `build/browser-host-worktree/firefox-feasibility-20261112T123549Z-56249/` (ignored evidence).
- `node --check tests/browser/firefox-feasibility.mjs` passed.
- `node --test tests/browser/firefox-feasibility.test.mjs` passed after the ordering correction, both on the host and inside the pinned SDK container.
- `bash -n` on the changed shell scripts and `git diff --check` passed.
- No hosted workflow, retry, Chrome route rerun, software release, tag, or publication was performed.

## Requirement coverage

| Requirement | Result | Evidence |
|---|---|---|
| HOST-10 | Unqualified | The full relocated Firefox consumer/scenario behavior did not run. |
| VERIFY-05 | Unqualified | The required capability gate stopped at trusted input; no complete eight-scenario result exists. |

## Next action

Do not repeat the Phase 8 browser gate. Preserve the harness correction and continue with an independent LibFuturo outcome. Phase 9 remains unstarted, and no Firefox support claim is permitted.
