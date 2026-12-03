---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "03"
subsystem: linux-desktop-feasibility
tags: [ubuntu-24.04, sdl3, ssm, dcv, evidence]
requires:
  - phase: 08-ubuntu-window-picker-audio-feasibility
    provides: Original VM, fixed runner and attempt-1/2 history
  - phase: 07-exact-a78-and-dmg-consumer-qualification
    provides: Exact A78 and DMG source/relocated-consumer evidence
provides:
  - One-time v2-to-v3 content update and exact readback on the existing fixed document
  - Sanitized terminal evidence for the sole attempt-3 SSM send
  - Offline evidence bindings for separate proposal, AWS service and private reservation hashes
affects: [HOST-13, QUAL-05, macos-player-v1.3]
actuals:
  tokens: not-measured
  tasks: 3
  commits: 1
tech-stack:
  added: []
  patterns:
    - Keep the local canonical document digest separate from AWS SSM's immutable version hash.
    - Recover an ambiguous local result only through the existing one-shot reservation and readback path.
key-files:
  created:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-03-SUMMARY.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-3.json
  modified:
    - scripts/check-ubuntu-desktop-feasibility.py
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-VALIDATION.md
key-decisions:
  - "The one content update and one attempt-3 send are consumed; do not send again under Plan 08-03."
  - "SSM response code -1 with no guest result leaves SDL unselected and the native criteria unqualified."
  - "HOST-13, QUAL-05, Phase 9 and Phase 10 stay gated until a separately reviewed scope resolves the SSM delivery/session blocker and native acceptance passes."
requirements-completed: []
requirements-deferred: [HOST-13, QUAL-05]
coverage:
  - id: D1
    description: "The attempt-3 evidence binds the existing VM operation to the exact v3 proposal, AWS service document hash, prior attempt reservations and terminal readback."
    requirement: QUAL-05
    verification:
      - kind: integration
        ref: "python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence"
        status: pass
    human_judgment: false
  - id: D2
    description: "A terminal SSM failure with response -1 and no guest result cannot select SDL or satisfy native Ubuntu acceptance."
    requirement: HOST-13
    verification:
      - kind: integration
        ref: "evidence/desktop-feasibility-replacement-attempt-3.json"
        status: pass
    human_judgment: false
duration: not-measured
completed: 2026-12-03
status: blocked
---

# Phase 8 Plan 03: Ubuntu session recovery and SDL feasibility summary

The approved v3 document update completed, but the one SSM command ended `Failed` with response code `-1` before producing a guest result. The local evidence validator accepts the exact terminal record as blocked; SDL 3.4.20 remains unselected, and Phases 9 and 10 cannot start.

## Results

1. **Local lifecycle and evidence guards — pass.** The offline preflight passed after the evidence-adapter changes. It exercised the bounded DCV/logind lifecycle and failure controls without AWS, network, or GUI use.
2. **Private document update and target safeguards — pass.** The authorized content-only v2-to-v3 update was applied once. Exact content/version readback passed; stack identity and effective IAM policy stayed unchanged, and temporary S3 object/bucket cleanup passed. The private full offline checker and focused transport controls passed before the live operation.
3. **Attempt 3 — blocked.** The fixed send was dispatched once after the complete two-prior history audit. Its initial local adapter rejected the private envelope and conservatively wrote an `invalid_envelope` record. Readback through the existing reservation recovered the exact sanitized result without a second send. The public validator was corrected to pin attempt 2's own private reservation separately from the public pointer to attempt 1, and to distinguish the canonical proposal digest from AWS SSM's `Hash` for immutable document version 3. The current evidence validates as `status=blocked`, `candidate_selected=false`, `send_count=1`, terminal `Failed`, response `-1`, and no guest result.

AWS documents response code `-1` as a command that has not started on the managed node or was not received; see [GetCommandInvocation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html). No guest result means no package installation, SDL build, window/fullscreen, picker, event-loop or audio probe is evidenced. This invocation consumed Plan 08-03's one-send allowance.

## Verification

- `PYTHONDONTWRITEBYTECODE=1 python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` — passed. Output recorded `aws_called=false`, `network_used=false`, and `gui_launched=false`.
- `PYTHONDONTWRITEBYTECODE=1 python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence` — passed as a validator; the expected evidence decision is `status=blocked`, `candidate_selected=false`.
- `git diff --check -- scripts/check-ubuntu-desktop-feasibility.py` — passed.
- The private helper's offline suite, focused transport suite, independent reviews and v3 document/policy/cleanup readbacks passed before the one send; see [Phase 8 validation](08-VALIDATION.md).

## Remaining blocker and handoff

`HOST-13` and `QUAL-05` remain deferred. The required Ubuntu native desktop evidence does not exist, so SDL cannot be selected and Phases 9–10 remain gated. Any further guest operation is a new operational scope; Plan 08-03 authorizes no retry. The next useful route is `$gsd-discuss-phase 8 --ws macos-player` to review the delivery failure and prepare a bounded, fixed recovery proposal for the same VM. No owner sign-in, browser, Chrome window, or manual desktop interaction is needed for that planning step. A new live SSM/guest operation must be explicitly authorized after its scope and safeguards are reviewable.

## Issues encountered

The initial wrapper envelope exposed two gaps in the public adapter: attempt 2's actual private reservation was not represented by the public `prior_attempt` field, and AWS's SSM document hash is not the local canonical proposal digest. Both distinctions are now explicitly pinned and covered by offline negative controls. Reconciliation remained readback-only throughout; no second send occurred.

## Self-Check: PASSED

- All three planned tasks have recorded outcomes; the failed/unavailable native path is classified as blocked rather than complete.
- Attempt-1 and attempt-2 evidence remain unchanged and independently pinned.
- Attempt-3 evidence is mode 0600 and contains only the sanitized allowlisted result.
- Phase 8 is not marked complete; HOST-13, QUAL-05, Phases 9 and 10 remain gated.
