---
phase: quick-261104-cop
verified: 2026-11-04T14:42:01Z
status: passed
score: 5/5 task truths verified
covered_files:
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-PLAN.md
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/pre-run.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/process-baseline.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/cleanup.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/SHA256SUMS.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/required-results.tsv
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/verification-identity.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/relocation-reports/relocate-libfuturo-relocate.gg2LWQ.txt
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/relocation-reports/host-artifacts/libfuturo-relocate.gg2LWQ/ctest-junit.xml
  - .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/evidence/build/check/relocation-reports/host-artifacts/libfuturo-relocate.gg2LWQ/ctest-process-facts.txt
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md
  - .planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-VERIFICATION.md
  - .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-SUMMARY.md
  - .planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/261104-bj7-VERIFICATION.md
  - .planning/STATE.md
behavior_unverified: 0
overrides_applied: 0
gaps: []
---

# Quick 261104-cop Verification

**Task goal:** Run exactly one complete canonical check outside the workspace sandbox and reconcile earlier installed-host records only where fresh evidence supports it.
**Verified:** 2026-11-04T14:42:01Z
**Status:** passed
**Re-verification:** This report records the first verification of this quick task.

## Run Boundary and Identity

The sole runtime command was invoked through `exec_command` with `sandbox_permissions=require_escalated`, shell `/bin/bash`, `login=false`, and working directory `$HOME/projects/libfuturo`:

```sh
./scripts/check.sh > .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.log 2>&1
canonical_status=$?
printf '%s\n' "$canonical_status" > .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/canonical-check.exit
exit "$canonical_status"
```

The log was created at `2026-11-04T14:20:31Z` and the exit file was written at `2026-11-04T14:23:14Z` (163 seconds). The same exec session, ID `96057`, completed with exit `0`. There was no timeout wrapper, retry, or second canonical invocation.

The checkout HEAD and report `source_commit` are both `23299cc4bc285fc74fef59cf8d2c6144847d2c06`. The pre-run snapshot shows no tracked or staged changes. The report's `source_worktree=dirty` reflects pre-existing untracked paths and this task's evidence directory, not a source diff.

The root required-result row points to `relocate-libfuturo-relocate.gg2LWQ.txt`; that report records `run_id=libfuturo-relocate.gg2LWQ` and points to the copied `host-artifacts/libfuturo-relocate.gg2LWQ/` files. The separate root `verification-identity.txt` records `Vx8RPW`, matching the copied save/restart report `relocate-libfuturo-relocate.Vx8RPW.txt`. These are distinct consumer stages in this invocation, not mismatched copies.

## Installed Host Route

The root CTest JUnit reports 30 tests, zero failures, and the root process facts record exit `0`, no signal, no timeout, and no sanitizer diagnostics. The required-result validator reports `required=35 passed=35`; the required `installed_macos_host` result is passed.

Nested host process facts record CTest PID `73921`, exit `0`, no signal, and no timeout. The nested JUnit reports 12 tests, zero failures, and zero skips. All required installed-host behaviors passed:

| Nested test | Result |
|---|---|
| `host_tracer`, `host_content`, `host_input`, `host_input_session` | Passed |
| `host_timing`, `host_display`, `host_audio` | Passed |
| `native_window_smoke`, `native_smoke_cleanup_controls`, `native_smoke_protocol_controls` | Passed |
| `native_open_retry`, `native_lifecycle` | Passed |

The installed route's audio marker records S16-native mono 48 kHz input, 48 kHz/two-channel output, `dataPlayedBack=1`, and both player and engine stopped. It establishes system-path completion and orderly shutdown at the test's measured scope; it does not establish physical audibility.

The root and nested reports, required manifests, CTest inventory/JUnit/log/process facts, both relocation reports, and all run-referenced nested host artifacts are copied under `evidence/build/check/`. `evidence/SHA256SUMS.txt` lists 32 SHA-256 identities. The run-specific nested artifact copy compared byte-for-byte with its source directory.

## Cleanup

Outside-sandbox inspection at `2026-11-04T14:26:57Z` found root CTest PID `70537`, nested CTest PID `73921`, all named host test processes, `installed_macos_host`, and `native_smoke_supervisor` absent. No process needed termination. The native smoke report records `close=pass`, `cleanup=confirmed`, and `scratch=removed`. The run-specific `/private/tmp` scratch directory, relocation staging path, and control staging path are absent.

The relocation report's normal and interruption controls both report `blocked-and-restored`. The checkout, `build/check`, and the relocation wrapper remained accessible, and the checkout/build directory modes were `755`. The four pre-existing unrelated untracked paths remain untouched.

## Record Reconciliation

- AJD now records the full route and established output checks as passed; it remains `gaps_found` at 4/6 because invalid-result injection through `advanceOne` and metadata error/cleanup transitions remain untested.
- BJ7 now records the full route as passed; it remains `gaps_found` at 3/4 because the live `run_bounded` signal-cancellation path remains untested.
- The earlier exit-1 AVFAudio runs and their failure reports remain historical evidence. The passing run closes only the current-source local full-route gap.
- Phase 9's blocked external receipt/notice gate, position, and authority limits are unchanged. No hosted CI, hardware, release, source, or sibling-repository work was performed.

## Residual Coverage Limits

The two behavior-specific gaps above remain for a future scoped task. This canonical run exited without a signal and did not inject invalid audio metadata; no evidence here closes either branch. Hosted current-profile execution remains unsupported and was not triggered.

## Static Record Checks

The copied evidence manifest and report identities were inspected, the reconciliation was limited to assigned task records, and no source file changed. No tests were run while editing documentation.

---
*Verified: 2026-11-04T14:42:01Z*
*Verifier: the executor*
