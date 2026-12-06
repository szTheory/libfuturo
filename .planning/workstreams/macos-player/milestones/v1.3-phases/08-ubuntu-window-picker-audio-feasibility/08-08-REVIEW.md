---
phase: 08-ubuntu-window-picker-audio-feasibility
reviewed: 2026-12-04T14:09:58Z
depth: standard
files_reviewed: 4
files_reviewed_list:
  - scripts/check-ubuntu-desktop-feasibility.py
  - tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py
  - ../aws-personal/scripts/libfuturo-rolesanywhere.py
  - ../aws-personal/tests/test_phase8_delivery_readonly.py
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
resolved_findings: 1
status: clean
---

# Phase 08-08: Code Review Report

**Reviewed:** 2026-12-04T14:09:58Z
**Depth:** standard (narrow follow-up)
**Files Reviewed:** 4
**Status:** clean for the reviewed local scope

## Summary

The prior CR-01 is resolved for symlinked ancestors present during validation. `_validate_authorized_delivery_diagnostic_08_08_directory_chain` checks each evidence-directory ancestor up to `ROOT`, rejects symlinks and unsafe existing path components, and is called by both the fixed base validator and follow-up sequence validator (`scripts/check-ubuntu-desktop-feasibility.py:3727-3776`). The regression test replaces the in-checkout `phases` directory with a symlink to an outside copy and verifies that both validators refuse it (`tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py:440-460`).

The private helper and injected tests were then reviewed independently. The reviewer raised one medium retry-bound concern: AWS CLI could retry inside an observation despite the helper's explicit one-retry limit. The diagnostic now passes `max_attempts=1` to each of its four `aws_call` operations, and the fixed-reader test asserts this for all four calls. The focused final review confirmed the concern is resolved and found no other blocker or high-severity issue. The cap is applied only at this diagnostic call site; other helper operations are unchanged.

The targeted regression passed: `test_base_and_followup_validators_reject_symlinked_ancestor` (1 test). No remaining issue was found in this narrow LibFuturo validator/test scope. The private helper remains unchanged and unreviewed, so the full Plan 08-08 review gate remains blocked. The helper review, broader offline suite, and preflight were not part of this follow-up.

## Narrative Findings (AI reviewer)

No outstanding findings. Prior local finding CR-01 and the private helper retry-bound finding are resolved as described above.

---

_Reviewed: 2026-12-04T14:09:58Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard, local and private route review_

## Review addendum: fixed diagnostic source (2026-12-04)

The review above correctly recorded that the private helper was outside its reviewed scope at that time. A separate reviewer then checked the exact current delivery-diagnostic route, its wrapper, offline tests, and the public evidence recorder. This addendum supersedes the earlier unreviewed status **only for this read-only diagnostic path**; other commands in the private CLI were not reviewed by this addendum.

**Verdict: PASS.** No blocker or warning was found. The diagnostic is pinned to the saved attempt-3 reservation, uses the four fixed read observations, limits each AWS CLI attempt and each retry, and emits only validated allowlisted fields. It has no SSM send or EC2 mutation path. The public recorder independently validates the sanitized schema and records zero sends.

The reviewed reader and wrapper fingerprints are tracked in the private `aws-personal` checkout at commits `369a8f8` and `e818dd0`:

| File | SHA-256 |
|------|---------|
| `../aws-personal/scripts/libfuturo-aws` | `e49221acd6f900793fdf4287766972cca6eeec1fe10e3af661d5c9420a348f68` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `f120de3f6729a9ec82d162fd66bf4d4b6eadb24e068732201d7c708910b67f52` |
| `../aws-personal/tests/test_phase8_delivery_readonly.py` | `32288f10605f88c3bd935a06cfabb49da7cc2fddd12e2c769f4937942706239d` |
| `../aws-personal/scripts/libfuturo-session-manager-plugin.sh` | `08aa5fe223a044c67c2b6a28edbfe627ef19ac12e93d124fdf718a6e3ad201bf` |
| `../aws-personal/scripts/libfuturo-bootstrap-wait.sh` | `6e9da8f78d2fdda9fbb6295584617132844332c83c6e75583217accb7d71173d` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `47463a046ee08590ef12b1bf90b12ebd4cbfb0713a387ca4aed460a76b7bbee1` |

The dependency review found no direct cloud or guest side effect in either sourced wrapper helper. It flagged that appending `~/.local/bin` could change which `aws` executable is selected if no earlier executable exists. A local, non-cloud check confirmed that the current AWS CLI resolves before that appended directory, that resolution is unchanged, and that the CLI identifies as AWS CLI v2. The route remains host-specific; recheck if its environment changes.

The independent reviewers made no cloud calls, credential checks, tests, or file changes. The orchestrator separately reran both offline route suites (13 tests each) and the local Phase 8 preflight and immutable-evidence validators; all passed, while the saved latest outcome remained blocked. No fresh AWS read is represented by this review.
