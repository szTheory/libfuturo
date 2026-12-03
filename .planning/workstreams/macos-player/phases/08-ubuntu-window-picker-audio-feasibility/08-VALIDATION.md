---
phase: "08"
slug: "ubuntu-window-picker-audio-feasibility"
status: blocked
nyquist_compliant: false
wave_0_complete: true
created: "2026-12-02"
---

# Phase 08 — Validation Strategy

> Validation contract for Phase 8 Plans 08-01 through 08-03. The fixed runner and local negative controls pass. Attempts 1 and 2 stopped at guest preflight; attempt 3 was sent once but SSM returned terminal `Failed`/`-1` without guest output. SDL remains unselected and native behavior is unqualified.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, CTest, plus a fixed tag-scoped SSM runner for the existing Ubuntu VM |
| **Config file** | `CMakeLists.txt`; test-only SDL probe configuration will be added by the phase plan |
| **Quick run command** | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` |
| **Full suite command** | `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence` (the one-send allowance is consumed; validation is read-only) |
| **Estimated runtime** | Local preflight under 60 seconds; VM SDL build and native checks bounded by the plan's explicit timeout |

---

## Sampling Rate

- **After every task commit:** Run the exact local preflight or focused native probe command listed for that task.
- **After every plan wave:** Run the full locally supported suite; run the real VM suite only on the accepted Ubuntu desktop target.
- **Before `$gsd-verify-work`:** All required VM behavior and exact-source local preflights must pass.
- **Max feedback latency:** 60 seconds for local checks; the VM operation has an explicit bounded timeout.

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 08-02-01 | 02 | 1 | HOST-13, QUAL-05 | T-08-SC | Fixed target, pinned source, sanitized output, exact document scope, and fixed package allowlist constraints | preflight | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight`; `python3 scripts/check-ubuntu-desktop-feasibility.py --check-sdl-archive /private/tmp/libfuturo-phase8-local/SDL3-3.4.20.tar.gz`; `python3 scripts/check-ubuntu-desktop-feasibility.py --emit-document /private/tmp/libfuturo-phase8-document.json` | ✅ | ✅ pass 2026-12-02 |
| 08-02-02 | 02 | 1 | HOST-13, QUAL-05 | T-08-01/T-08-02/T-08-SC | Deployed document bytes and policy bind to the original VM, with exact package/index scope and no extra operation | private offline + readback | `bash ../aws-personal/scripts/check-libfuturo-aws-local.sh` | ✅ private checkout | ✅ The v2 content update, effective-policy/stack identity readback, temporary object/bucket cleanup, and private offline checks completed; see [Plan 08-02 summary](08-02-SUMMARY.md). |
| 08-02-03 | 02 | 1 | HOST-13, QUAL-05 | T-08-02/T-08-03/T-08-04/T-08-05/T-08-SC | Attempt 2 records the guest preflight blocker and cleanup; native acceptance remains gated | native desktop | `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-replacement-evidence` | ✅ | ✅ blocked outcome validated; no package installation or native probe; see [attempt-2 evidence](evidence/desktop-feasibility-replacement-attempt-2.json) |
| 08-03-01 | 03 | 2 | HOST-13, QUAL-05 | T-08-07/T-08-08/T-08-SC | Session lifecycle and fixed payload reject unsafe, ambiguous or incomplete state before guest mutation | offline preflight | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` | ✅ | ✅ pass after the final evidence-validator changes; `aws_called=false`, `network_used=false`, `gui_launched=false` |
| 08-03-02 | 03 | 2 | HOST-13, QUAL-05 | T-08-09/T-08-10 | The parameter-free v3 document and one-shot helper preserve the existing target/policy, two-prior audit, reservation, and bounded result | private offline + readback | `bash ../aws-personal/scripts/check-libfuturo-aws-local.sh`; `python3 ../aws-personal/scripts/check-libfuturo-template-transport.py` | ✅ private checkout | ✅ passed before the approved v2-to-v3 content update and one attempt-3 send; exact cleanup and unchanged policy/stack identity were read back |
| 08-03-03 | 03 | 2 | HOST-13, QUAL-05 | T-08-09/T-08-10 | Attempt 3 stores an attributable terminal result and refuses candidate selection without guest/native success | evidence validator | `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence` | ✅ | ⚠️ valid blocked result: one send, terminal `Failed`/`-1`, no guest result; Phases 9–10 stay gated |

---

## Wave 0 Requirements

- [x] Test-only SDL 3.4.20 desktop probe and deterministic local preflight, with the official source archive SHA-256 pinned and the newly approved fixed package allowlist checked.
- [x] Exact parameter-free VM runner and result validator, restricted to the existing Phase 8 VM and fixed test document.
- [x] Automated portal cancellation/quit control that operates inside the Ubuntu session and leaves no dialog or task process behind.

---

## Manual-Only Verifications

All Phase 8 behaviors must have automated verification on the existing Ubuntu desktop. Physical audibility is explicitly outside the acceptance claim.

---

## Validation Sign-Off

- [x] All tasks have an automated verify command or Wave 0 dependency.
- [x] Sampling continuity: no 3 consecutive tasks without automated verification.
- [x] Wave 0 covers all missing checks before native execution.
- [x] No watch-mode flags.
- [x] Local feedback latency is under 60 seconds; remote checks have explicit deadlines.
- [ ] `nyquist_compliant: true` set after the exact plan commands and checks are verified.

**Validation status (2026-12-02, prior to original-command recovery):** Task 08-02-01 passed after the package and timeout amendments. The preflight rejected unsafe variants, the portable ownership/cancel/error/duplicate/late-quit cases passed, and it reported `aws_called=false`, `network_used=false`, and `gui_launched=false`. At that point, the guest result of the feasibility invocation was unknown because its exact command had not yet been recovered.

**Administrator identity gate (2026-12-02, resolved for the audit):** The original-audit helper initially stopped at local `sso.token` resolution because it used a no-refresh path and had no fresh token. One bounded noninteractive refresh reached SSO but the restricted workspace could not write the refreshed token to the local cache. After a narrow local cache-write elevation, cache readback verified a fresh token. No credentials were written to LibFuturo; this was not a stack or guest operation.

**Task 2 deployed readback (2026-12-02):** After the owner refreshed the configured administrator session, the one reserved CloudFormation update reached the exact proposed template. Its first post-update check exposed a helper mismatch: AWS `GetDocument` returns the document fields at the top level, while the helper expected a `Document` wrapper. The helper and offline fixture were corrected and independently reviewed. Read-only recovery then returned `status=ready changed=no recovered=yes document=verified policy=exact-target version=1`; a separate live check confirmed `HashType=Sha256`, the fixed step name, and the service document hash. The deployed template matched the exact proposal, and the full effective policy readback matched the original-VM target. No second CloudFormation update was submitted. The [AWS GetDocument API](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetDocument.html) documents this top-level response shape.

**Task 3 initial invocation outcome (historical, 2026-12-02):** `--run-native` reserved the first invocation and its local result was initially rejected because the private runner and workspace used different envelope schemas. The preserved first evidence remains inconclusive, with `send_count=1` and `candidate_selected=false`. The earlier bounded lookup did not find the command; the later exact audit below recovered it. No second invocation was sent.

**Current read-only original-command recovery (2026-12-02):** The bounded audit completed all required history pages and recovered the exact original terminal invocation with zero new sends. The SSM status is `Failed`, the guest/response exit is `22`, and the fixed guest record reports `unique_unlocked_desktop_session_missing` at preflight. Cleanup passed; package setup is `not_run`; SDL was not built and the native window, picker, and audio probes did not run. The current desktop result therefore supersedes the earlier “guest result unknown” state without changing the byte-pinned first evidence. The prior VM readiness record was a snapshot and did not guarantee that a unique unlocked session still existed when the invocation ran.

The new offline `--record-native-original-audit PATH` route stores this exact sanitized recovery separately, including SSM terminal status and response code. `--preflight` passes with the recovery and zero-send controls; `--validate-native-replacement-evidence` returns `status=blocked`, `candidate_selected=false`, as required. The first evidence file still has SHA-256 `2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a`.

**Historical execution stop (superseded by later approval):** The earlier amendment made exact original-command recovery readback-only and prohibited another command. The maintainer later approved one narrow same-VM replacement with the reviewed unlock/restore and package scope; the newer approval and Plan 08-02 now govern. `HOST-13` and `QUAL-05` remain deferred until the real desktop evidence passes.

**Evidence-adapter review follow-up (2026-12-02):** The standard code review's two findings are resolved. A recovered result without a send hash saved from the original reservation keeps `document.send_sha256` null; both the evidence writer and validator refuse candidate selection without a non-null send hash matching the deployed service hash. The updated private helper now emits that field from the exact reservation used to construct `SendCommand`, and the private offline checker has assertions for both recovered and newly sent routes. This is a code-only change; no cloud or guest operation followed.

**Earlier local checks (2026-12-03, before the content update):** The portable preflight, runner negative controls, Python compilation and shell syntax checks passed; the pinned SDL archive digest passed. The original-recovery validator returns `status=blocked`, `candidate_selected=false`, as required. The exact-profile read-only audit recovered the original Failed/22 command and confirmed zero replacement sends. The deployed fixed-document binding is stale, so a content-only update is required; its 54,659-byte template exceeds CloudFormation's 51,200-byte inline cap. The maintainer authorized temporary private S3 `TemplateURL` transport for this update. Its focused no-body/auth failure controls, full private offline checker, independent helper review, and amended plan review pass, including ambiguous upload/readback, checksum drift, one-submit/update-token, cleanup-retention, and exact-profile refresh bounds. The first staging attempt created and then removed one empty task bucket; readback confirmed it absent and the local journal was removed. It stopped before object upload or content-update reservation; no CloudFormation update or replacement send occurred. The next step is the one authorized content-only update with a fresh exact audit.

**Earlier resumed authorization and authentication state (2026-12-03 UTC):** The maintainer approved one same-VM replacement under the fixed document, exact 14-package allowlist, unique existing-session unlock/restore, and all reviewed identity, history, policy, timeout and no-retry gates. Historical recovery remains at `evidence/desktop-feasibility-replacement.json`; replacement output is isolated at `evidence/desktop-feasibility-replacement-attempt-2.json`. The maintainer completed the exact-profile admin login. The read-only AWS audit recovered the original command as terminal `Failed`/22 with zero replacement sends. The guarded content-only reconciliation then stopped locally at `template-validation/template-size-limit`: 54,659 bytes exceeds the 51,200-byte direct limit. It failed before update reservation or CloudFormation submission; no stack update, S3 write, or replacement send occurred. The original byte-pinned evidence remains unchanged. The active admin session can complete this recovery; do not request another login. Routine SSM guest work uses the scoped machine role. The remaining scope decision is one temporary private S3 template transport plus the minimal private-helper support needed to submit the same existing-stack, content-only update, with public access blocked and verified cleanup. Phase 8 remains unqualified and SDL unselected.

**TemplateURL update continuation (2026-12-03 UTC):** The maintainer authorized the one-time private S3 transport and minimal private helper/checker changes. The focused failure-injection suite, full private offline checker, independent helper reviews, and amended plan review pass. The next operation is the one authorized content-only update; after it, record exact stack/template, policy, document, and resource readback plus temporary object/bucket cleanup. No guest replacement has yet occurred in this continuation. The existing exact-profile session is the admin path; routine guest work continues to use the scoped machine role.

**Transport/auth failure follow-up before successful update (2026-12-03 UTC):** The first staging attempt stopped on a successful no-body S3 response. Exact bucket-absence readback and local journal cleanup confirmed no upload, update reservation, or CloudFormation submission. The helper now handles known no-body S3 responses, and the focused plus full private offline suites pass. The stale access token was refreshed through one ordinary read-only STS CLI call; the exact audit then recovered the original Failed/22 result. The helper now performs that refresh-on-use only for the exact pre-request credential-unavailable condition, validates the exact principal, and keeps login/device flows out of automation. No update or replacement was submitted; the same authorized content update remains the next action.


**Plan 08-02 result (2026-12-03 UTC):** The authorized one-time private S3 `TemplateURL` content update completed. Exact document v2 readback matched the proposed content; stack identity and effective IAM policy remained unchanged, and temporary transport cleanup passed. The helper fixes for empty S3 responses, the plain-path PutObject body, separated preflight/guest deadlines, and exact-profile silent STS refresh-on-use passed focused and full offline checks. The refresh path is bounded, verifies the exact principal, runs only after pre-request cached-credential failure, and does not start a browser/login flow.

The sole authorized replacement was sent once and read back as terminal `Failed`, guest response/process exit `22`, blocker `desktop_session_missing`. Guest cleanup passed; package setup was `not_run`, zero packages were installed, SDL was not built, and the native probe result is null. The sanitized record is isolated at [attempt-2 evidence](evidence/desktop-feasibility-replacement-attempt-2.json). The original evidence SHA-256 remains `2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a`.

Local checks after recording the result: `python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-replacement-evidence` returned `status=blocked`, `candidate_selected=false`; `--validate-native-original-recovery-evidence` returned the expected blocked result; `--preflight` passed with `aws_called=false`, `network_used=false`, `gui_launched=false`. The private full offline helper checker passed after its final changes. No new SSM call was made after the single replacement.

**Plan 08-02 scope stop:** Its fixed guest operation only unlocks/restores a unique existing Ubuntu graphical session. The attempt-2 run had no active graphical session, and that plan's one-send allowance was consumed. No package installation or native behavior was claimed. Plan 08-03 was later separately reviewed and authorized; its outcome is recorded below.

**Plan 08-03 result (2026-12-03 UTC):** The authorized content-only v2-to-v3 update completed once; exact document content/version readback passed, stack and effective policy stayed unchanged, and the temporary S3 object/bucket cleanup passed. The fixed attempt-3 command was sent once after the complete history audit. The initial local adapter could not parse the private envelope and conservatively wrote `invalid_envelope`; readback through the existing reservation recovered the exact sanitized result without another send. Evidence reconciliation corrected two contract distinctions: attempt 2's own private reservation hash is separate from its public `prior_attempt` pointer, and AWS SSM's `Hash` for v3 is different from the local canonical proposal digest. Both values are now pinned independently and covered by negative controls.

The final result validates as `status=blocked`, `candidate_selected=false`, `send_count=1`, terminal `Failed`, response code `-1`, and no guest result. AWS defines response code `-1` as a command that has not started on the managed node or was not received; see [GetCommandInvocation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html). No guest package setup or native probe ran. This one-send plan is consumed; any further SSM/guest operation requires a new reviewed scope and explicit authorization. `HOST-13` and `QUAL-05` remain deferred, and Phases 9 and 10 remain gated.

Final local checks passed: `--validate-native-attempt-3-evidence` returned the expected blocked result; `--preflight` passed with `aws_called=false`, `network_used=false`, and `gui_launched=false`. No browser or GUI was launched and no second SSM send occurred.
