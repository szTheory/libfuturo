# Phase 8 target acquisition plan

## Current checkpoint — 2026-12-01

The private AWS checkout passed its offline preflight and the fixed `LibFuturo-DesktopUnlock` operation was installed with tag-scoped runtime permission. The owner accepted a browser-only HTTPS exception for the forwarded DCV endpoint. The fixed unlock path reached a visibly unlocked Ubuntu 24.04.5 desktop. The same fixed DCV tunnel was re-established after runtime recovery and its local listener is active. No guest password, SSH, general shell, system trust, or Keychain change was used. The VM remains running with no expiry.

The programmatic filtered console diagnostic stopped at caller verification before making an AWS request. A parameter-free `LibFuturo-DesktopReadiness` document, exact tag-scoped send permission, serial-marker filter, and Roles Anywhere helper are now implemented in the private AWS checkout. Its full offline preflight and synthetic invocation pass. The approved CloudFormation sync stopped locally at the administrator SSO token check before an AWS request, so no cloud change is installed. D-Bus, portal, and audio readiness remain unknown; window/fullscreen, picker/event-loop, and audio behavior remain unrun. See [the readiness operation record](08-READINESS-PROPOSAL.md).

The paragraphs below are chronological diagnostics; this checkpoint supersedes earlier administrator-authentication, SSM-permission, and locked-desktop status.

## Historical checkpoint — 2026-11-30

**Previous authorization diagnostic:** The corrected helper passed its focused regression and full offline preflight. A single shape-only EC2 dry-run returned an encoded authorization message. The helper's temporary `sts:DecodeAuthorizationMessage` grant was exact, read back, provisioned successfully, and used only after acquiring fresh runtime credentials; the decode still returned `AccessDenied`. The helper restored and verified the original policy. No instance was launched and no persistent permission change remains. This isolates the remaining blocker to effective authorization for decoding; existing evidence does not identify whether a boundary or explicit deny is responsible. The encoded message was discarded and cannot be reused. No instance-state read was made during this diagnostic, so current VM status is unverified.

**Earlier next decision (superseded by the attempt below):** A decode retry would require the already-configured setup identity to decode a newly generated dry-run message, without any permission change; that identity's existing decode permission is not established by retained evidence. Do not expand policy or use a broader identity until the maintainer chooses that route. No additional login was indicated before the subsequent no-refresh token preflight.

**Latest authorized no-write diagnostic attempt (2026-11-30):** The split-decoder path was invoked once. It stopped at `stage=sso.token` with `category=credentials-unavailable` and verified credential cleanup; runtime/setup role credentials were not obtained, so no AWS API request, EC2 DryRun, or authorization decode occurred. The path disables SSO refresh and made no policy or workload changes. The active Python runtime lacked Boto3/Botocore; Boto3 was installed only in a task-scoped temporary directory to reach the preflight, then that directory was removed and cleanup verified. The no-refresh path requires a usable cached SSO token, but this result does not prove whether interactive login or refresh is needed. The native Terminal app is unavailable to the assistant in this session. Preserve the existing no-login stop: make no further auth or AWS API calls until the maintainer explicitly chooses to restore identity. If that stop is later lifted, the existing owner-run path is `scripts/libfuturo-aws login --reauth --use-device-code --visible` from the private AWS repo in native Terminal; do not share the device code or URL. Once identity is restored, repeat only the no-policy/no-workload diagnostic with the existing setup identity. Do not use the older policy-mutating decoder path.

The paragraphs immediately below record the earlier November 30 checkpoint and are historical; this update supersedes their auth and VM-status statements.

Phase 8 remains blocked before desktop checks. No VM is active. The reviewed no-expiry launch-template default was deployed and read back; temporary deployment access was removed. Caller verification passed for all three expected roles. The first shape-only EC2 dry-run returned `UnauthorizedOperation` with an encoded-message-shaped candidate. AWS's official CLI example for [`decode-authorization-message`](https://docs.aws.amazon.com/cli/latest/reference/sts/decode-authorization-message.html) uses Base64URL characters, so the private helper's standard-Base64-only extractor had a concrete gap. It now accepts bounded, strictly validated standard/Base64URL tokens and reports only fixed condition categories. The focused checker and full offline preflight pass.

The first approved follow-up diagnostic's final result was lost when its TUI caller discarded a session handle returned after 30 seconds. A read-only policy comparison confirms the temporary decoder grant is absent and the recovery journal is gone. No VM was launched; the exact EC2 denied action and condition category remain unknown.

the maintainer authorized one bounded retry. It stopped at OIDC refresh with structured `invalid_request`, before caller verification, EC2 DryRun, or applying the temporary decoder grant. The request builder matches the reviewed contract. Token-free checks show the selected session and cache entry match, including StartUrl and region; the access token is expired, but registration and refresh/client fields are present. The OIDC error description matched no safe subtype, so the cause and whether a new login is required remain unknown. No further network or AWS operation followed that attempt at the time.

AWS documents `invalid_request` as malformed or out-of-range input and reports invalid grants under a separate `invalid_grant` code ([CreateToken errors](https://docs.aws.amazon.com/singlesignon/latest/OIDCAPIReference/API_CreateToken.html)). Since the response description was discarded after safe classification, the code alone cannot identify the bad input or establish that interactive login is needed.

After that attempt, the private helper tightened its in-memory description classifier to exact bounded phrases for missing/out-of-range fields, invalid/expired registration, unusable refresh token, and region/endpoint mismatch. Focused redaction/status checks, compilation, and full offline preflight passed. This improves the next diagnostic but cannot classify the already-discarded response. No call was made during this classifier-only pass; a fresh login remains unproven as necessary.

With that classifier in place, one bounded helper-mediated `verify-callers` attempt stopped at the runtime caller. The captured summary retained `refresh_status=invalid-request`, but its outer category was `unknown` because the caller layer did not map that fixed status; caller verification did not complete. No permission/configuration mutation or VM action followed. The private helper now maps this fixed refresh status to top-level `validation` and preserves the refresh stage/status while discarding descriptions. Its focused checks and full offline preflight pass.

The helper's forced device-code reauth then requested a challenge but timed out: `challenge_requested=yes`, `login_success=no`, and `browser_opened=unknown`. Its safe-capture mode withheld the challenge details, so caller verification did not run. A subsequent browser-based reauth attempt exited 1 before detecting a challenge (`challenge_requested=no`, `browser_opened=unknown`); local source review confirms it reached AWS CLI login, but the CLI's failure text was suppressed and the exact reason is unknown. No configuration, permission, or resource change occurred. The private helper now supports `login --reauth --use-device-code --visible`, which requires a real TTY and streams AWS CLI output only to that terminal while emitting a fixed summary elsewhere. Focused checks, shell syntax validation, and full offline preflight pass. No login or network/AWS call was made after this local change.

Next: the maintainer runs `scripts/libfuturo-aws login --reauth --use-device-code --visible` from the private AWS repo in native Terminal and completes the requested browser/MFA approval there. Do not send the code or URL. The assistant then verifies callers, uses the reviewed no-launch DryRun/decode path, and retains/polls the returned session handle. Do not launch or change workload permissions until caller verification succeeds and the EC2 denial is concrete and reviewed. Keep one VM through Phase 8 once access is established, then explicitly terminate it and verify cleanup.

The earlier entries below are chronological checkpoints; use this section as the current status.

**Previous checkpoint:** Phase 8 was blocked before desktop checks. A prior VM had reached `FAILED dcv_certificate RC 1`; a one-shot diagnostic reached the guest, but strict TLS validation rejected DCV's self-signed leaf. No trust change occurred. The tunnel helper's refresh-disabled path and console-state capture were corrected and offline-tested. Later tunnel and console-state attempts stopped before establishing a current desktop endpoint. These historical observations do not establish the current VM state.

**Credential-bridge progress (2026-11-27):** The local credential bridge passed its focused checks and the complete offline preflight; its read-only caller check verified all three intended roles. The next inspector stopped before reading configuration because its scratch AWS config path resolved to the existing user config. This is a local safety/path defect, not a cloud denial. No AWS settings or temporary scopes were written and no VM was launched. The private setup session is fixing the scratch path and rerunning local checks before the approved read-only inspection.

**Offline-preflight follow-up (2026-11-27):** The bridge-specific checker and caller verification pass. After the scratch-config adjustment, the combined offline preflight fails its synthetic transaction final-state assertion. No AWS request or write occurred. The private setup session is diagnosing this local assertion before any read-only inspection.

**Inspector cleanup follow-up (2026-11-27):** The read-only inspector later advanced to cleanup but returned cleanup-incomplete. No workload/config update or VM launch occurred. The private setup session is reconciling its local journal/helper status and verifying that temporary access and scratch config are removed before resuming.

**Journal cleanup diagnosis (2026-11-27):** The inspector journal identifies one temporary permission set, its two account assignments, and a scratch config still present. The private setup session is preparing a journal-bound recovery command to clean only those resources and verify absence. No workload/config write or VM launch has occurred.

**Cleanup retry checkpoint (2026-11-27):** The first journal-bound cleanup attempt ended with an unknown permission-set deletion status, so removal is not verified and the exact remaining resources are uncertain. The private setup session is making the recovery idempotent and testing it offline before another cleanup call. No workload change or VM launch occurred.

**Cleanup retry readiness (2026-11-27):** The focused transaction checker and full offline preflight now pass. One journal-bound cleanup retry is underway, and the private setup session will read back the set, assignments, and scratch config to prove removal. No workload change or VM launch has occurred.

**Cleanup readback (2026-11-27):** The temporary inspector set, its assignments, and scratch config are confirmed absent. The earlier inspection did not emit a usable config summary because cleanup failed afterward. One read-only inspector rerun is underway; no deployment or VM launch has occurred.

**Inspector summary capture (2026-11-27):** The latest read-only process ended and cleanup was verified, but its sanitized config summary was not delivered to the status channel. One bounded read-only retry is underway with explicit completion/exit capture. If the summary remains absent, further cloud reads stop until the local capture path is fixed.

**Safe-stage filter correction (2026-11-27):** The missing summary was caused by the fixed-category allowlist omitting the internal SSO stage, which collapsed the failure into a generic AWS-operation label. The allowlist correction, focused checker, and full offline preflight pass. One read-only inspector retry is underway; no deployment or VM launch has occurred.

**Temporary-role credential failure (2026-11-27):** Journal-bound cleanup and local scratch-state removal are verified. The corrected inspector stops before configuration reads at the temporary-role `GetRoleCredentials` request with an unclassified result; the direct runtime/setup/management caller checks had passed. No further AWS read/write or VM launch followed. The private setup session is diagnosing the difference locally before considering one justified retry.

**Inspector completion (2026-11-27):** The corrected read-only inspector completed and cleanup was verified. The target Lambda and expiry settings matched the reviewed baseline, runtime permission-set provisioning was present, and exactly one target account assignment was reported; no old temporary sets or assignments remain. The already-approved expiry-duration and schedule-cleanup deltas are being applied and will be read back before VM launch. No workload change or VM launch occurred.

**Deploy role-credential stop (2026-11-27):** The approved deploy helper stopped at the temporary deployment role's `GetRoleCredentials` request with `AccessDenied`, before workload writes or readbacks. Rollback was not needed; temporary cleanup, journal, and scratch removal are verified. No retry or VM launch occurred. The private setup session is comparing the temporary role assignment/request locally against the reviewed helper and passing caller paths.

**Deploy propagation fix (2026-11-27):** The local comparison found that deploy-scope assignment completion was polled, but its immediate role-credential request lacked the bounded SSO propagation retry already used by the inspector. A focused synthetic AccessDenied-to-success case and full offline preflight pass. One approved deployment retry is underway; no VM launch occurs until exact readbacks and cleanup pass.

**Deploy retry checkpoint (2026-11-27):** The single corrected deploy attempt ended with an unknown stage in the caller-side safe filter. The helper reports rollback and temporary cleanup verified; local journal/scratch state is absent. Whether workload writes were reached and the exact config state remain unconfirmed. No VM launch occurred. Local control-flow/filter diagnosis is next; use read-only inspection before another deploy if needed.

**Deploy stage-filter diagnosis (2026-11-27):** The outer safe-stage parser accepted only letters, dots, and hyphens, so it could drop labels containing underscores. A focused synthetic regression now passes. The exact stage from the failed deploy remains unrecoverable; `rollback=verified` alone does not distinguish a no-op from restoration, though the helper reports no residual workload delta. After full offline preflight, one approved read-only inspection will confirm live state before any further deployment. No AWS call or VM launch occurred during this local diagnosis.

**Post-deploy caller check (2026-11-27):** The corrected full offline preflight passed. The approved read-only inspector then failed at the runtime caller with an unknown result before creating temporary access or reading config. No AWS retry, deploy, or VM launch followed. The private setup session is checking the in-memory bridge's credential freshness/refresh path locally.

**Stale-token diagnosis (2026-11-28):** Local metadata confirms all configured caller profiles match the SSO session, but its access token is stale while the refresh registration is still valid. The account Region and Identity Center Region differ by design in the bridge. The private setup session is wiring the existing OIDC refresh into the caller freshness gate with offline coverage; no interactive sign-in or new cloud call is indicated.

**Bridge refresh verification (2026-11-28):** The bridge already uses the existing OIDC refresh path when its SSO token is stale. Focused offline cases pass for stale-token refresh, fresh-token fast path, and expired-registration fail-closed. The full offline preflight stopped at the synthetic DCV TLS `server_completed_without_error` assertion before any cloud operation.

**Offline readiness (2026-11-28):** The synthetic DCV TLS assertion passed on the focused check and full offline preflight without a mock change. One automatic-refresh caller verification is underway; no workload write or VM launch has occurred.

**Automatic-refresh caller result (2026-11-28):** Local source review found that the helper treated CLI refresh exit 0 as refreshed, but if the cache reread remained stale it reported `refresh-unverified` and skipped the existing OIDC fallback. The helper now routes that case to OIDC and keeps a fixed refresh status in the caller summary. One attempt reached OIDC but failed closed at local cache replacement because the project sandbox could not write `~/.aws`. The same existing helper then succeeded in a write-authorized context, refreshed the local cache, and verified all three intended callers. No interactive sign-in was required. The private setup session is applying only the already-approved configuration changes, with readback and cleanup required before launch.

**Approved deployment attempt (2026-11-28):** Caller verification passed. The approved config deploy stopped at the launch-template version write with an unknown result; the rollback wrapper discarded safe CLI/error details. Rollback and temporary cleanup are verified. No VM launched. The wrapper was corrected and focused synthetic checks passed; full offline preflight after this last fix is pending before one corrected deployment attempt.

**Version inventory after failed deploy (2026-11-28):** The approved read-only inspector found the default template data and user data remain at baseline, there is one non-default version, and none of the versions match the reviewed source. No AWS change occurred during inspection. Because no pre-run count was captured and the existing non-default version does not match the reviewed source, do not delete it as task-owned. The private setup session is checking the write request and safe failure classifier offline before one corrected deployment attempt.

**Launch-template write preflight:** AWS supports `DryRun` for [CreateLaunchTemplateVersion](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_CreateLaunchTemplateVersion.html), returning `DryRunOperation` when authorized and `UnauthorizedOperation` otherwise without creating a version. Use that with the exact reviewed request after local preflight to catch permission/input problems before another version write.

**DryRun classification (2026-11-28):** The first permission DryRun returned CLI exit 254 and an unclassified error, with no allowed code in the safe summary. It did not reach the actual create, so no version/config change occurred; temporary scoped access was cleaned up. The private setup session is checking whether the classifier allowlist needs the two documented result codes, with synthetic tests before one DryRun retry.

**DryRun parser follow-up (2026-11-28):** The corrected parser surfaced `SsmAccessDenied`; the actual create stayed gated, with no workload write or VM launch. Temporary access cleanup was verified. AWS's launch-template guide requires `ssm:GetParameters` when `ImageId` uses a Parameter Store reference. The private setup session is checking the reviewed template locally and will add that action only on the exact parameter to the temporary deploy scope if needed. It must pass offline scope checks and one DryRun before any actual create. See [AWS CLI error formats](https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-error-format.html).

**Temporary parameter-read follow-up (2026-11-28):** The reviewed template's AMI uses an SSM parameter; only that exact public parameter read was added to the short-lived deploy scope, and focused/full offline checks passed. The next transaction stopped at a profile/configuration error and reports rollback verification failed; the bounded inspector stopped at runtime caller verification before configuration reads. Temporary access cleanup is verified, but current live settings are unverified. The private setup session is checking local transaction/rollback behavior; no further AWS calls or launch until the inspector works and state is reconciled.

**Rollback journal safety diagnosis (2026-11-28):** Local source review found cleanup removes the transaction journal and scratch config after temporary-scope cleanup even when workload rollback did not verify; the rollback loop also drops its failing step, and the safe-stage allowlist omitted `profile`. Since a launch-template version can be written before its readback and later config steps, partial state cannot be ruled out. No AWS call occurred during diagnosis. The private setup session is adding journal-retention/stage tests, then will restore caller verification and use the bounded read-only inspector before any deployment continuation.

**Active-session caller check (2026-11-27):** After the maintainer's helper reported an active session, the one approved `verify-callers` run verified the runtime caller, then stopped at the sandbox setup caller with empty stdout, nonempty stderr (124 bytes), and no recognized safe error category. No raw stderr was emitted. Management was not checked; no config inspector or AWS write/launch followed. Local inspection confirmed explicit profile/region/config selection and a matching SSO cache. Later field-level comparison found the access token stale while registration/refresh metadata remained valid. The structured JSON error option did not return a parseable code/type for the provider failure. The login helper is being corrected to refresh the access token before role calls; the maintainer does not need to log in again unless that refresh reports an expired session.

**Refreshable SSO registration diagnosis (2026-11-27):** Local metadata-only comparison found that all configured SSO cache entries have stale access tokens, while the registration expiry is still in the future and refresh-token fields are present. The login helper's “already active” check accepted that refreshable registration without refreshing the access token. A cache-only credential diagnostic then stopped before any AWS API call because its access token freshness gate rejected the stale token. Synthetic fresh/missing/expired-refreshable/mismatched cache cases passed; no token values were read or emitted. The private setup session is correcting the login path to refresh through the standard CLI and verify token validity before role calls. No new owner login, AWS config/IAM change, or VM launch is needed unless refresh returns a clear expired-session error.

**Standard CLI refresh attempt (2026-11-27):** The corrected helper found a stale access token with still-valid registration/refresh metadata, then attempted one standard AWS CLI refresh. The call returned only a safe `sso-transport` category and left the cache stale; no role-credential request, inspector, AWS write, or VM launch followed. This does not prove that the refresh token is expired. The private setup session is testing a dependency-free OIDC refresh fallback through the system network client; it will use synthetic tests before a live refresh and will update the local SSO cache only on a validated success.

**OIDC refresh and caller recheck (2026-11-27):** The private helper’s standard CLI refresh failed with a safe transport result. A dependency-free OIDC refresh then succeeded, verified the cache fresh at mode 0600, and required no additional interactive login. The subsequent AWS CLI `verify-callers` failed at the runtime caller with exit 255 and unclassified output; setup and management were not reached. No inspector, configuration write, or VM launch followed. The setup session is using its synthetic-tested direct SSO role-credential path to determine whether the CLI provider is the failing component.

**Direct role-credential verification (2026-11-27):** After the OIDC refresh, the in-memory SSO `GetRoleCredentials`→STS check passed for runtime, sandbox setup, and management roles. This confirms the SSO assignments can issue credentials; AWS CLI profile-based verification remains the failing path. No config inspector, settings change, or VM launch has occurred. The private setup session is testing an in-memory credential bridge for CLI commands, with offline redaction coverage before the inspector runs.

**Post-attempt SSO check (2026-11-27):** The configured session-key cache entry still has no access-expiry or registration-expiry metadata and was not recently modified; the helper attempt did not establish a usable session. The refresh-token field alone is not enough to assume refresh will work. No tokens were read or emitted, no caller check ran, and no AWS call or change followed. The CUA safety policy blocks this session from operating native Terminal, so the maintainer must complete the already-approved helper login there. After successful sign-in, continue automatically with caller verification and read-only configuration reconciliation; no additional per-step approval is needed.

**In-memory diagnostic checkpoint (2026-11-27):** The private helper added strict allowlisted exception-class reporting at the AWS CLI subprocess boundary. The focused redaction check passed, including secret-like input. The full offline preflight has not run and the helper made no new AWS call. The next operation is one full offline preflight; only a pass permits one read-only caller check using this diagnostic. No sign-in or action from the maintainer is needed.

**Safe-summary schema correction (2026-11-27):** The full offline preflight passed and one read-only caller check ran, but the strict output filter discarded the summary because CLI exit fields were absent. Caller stage and error remain unknown; runtime, setup, and role-list are unverified. No login or AWS mutation followed. The helper is fixing the optional-field handling locally. Next: synthetic cases for the observed schema and hostile input, one offline preflight, and then at most one read-only caller check if those pass.

**Credential-provider classification (2026-11-27):** After the optional-field correction, focused redaction checks and the full offline preflight passed. One read-only caller check was classified as `runtime-caller / credentials-unavailable`. Setup and role-list were not reached, and the exact provider-path cause remains unknown. No login, AWS mutation, temporary scope, or VM launch occurred. Continue local diagnosis; no further AWS check or sign-in until a concrete cause is established.

**Local provider-path review (2026-11-27):** No concrete mismatch was found in the runtime profile, region, shared SSO session, or endpoint configuration. The cached access token is stale while refresh registration remains present, which does not prove the cause. The original CLI error text was discarded and cannot be recovered. No file edit or AWS call was made during this review. The private helper is adding a safe allowlisted provider-error class for future checks; do not sign in or retry AWS until that diagnostic is locally tested.

**Runtime classifier result (2026-11-27):** The updated parser and offline preflight passed. The single read-only runtime check still returned `credentials-unavailable`, CLI exit 255, with no provider class or AWS code. This does not prove expired authentication. No further AWS check or login is planned; continue local diagnosis of the in-memory debug capture before deciding whether another read-only check is useful.

**SSO-provider pattern (2026-11-27):** The outer filter initially dropped the helper's safe error-pattern enum; that filter gap is fixed and covered by the focused check and offline preflight. The next single read-only runtime check returned `pattern=sso-provider`, CLI exit 255, with no provider exception class or AWS code. This identifies the failure boundary but not the cause. No new login, mutation, or VM launch occurred. Continue local diagnosis of CLI refresh invocation, cache selection/expiry, and credential export. Do not run another AWS check until a concrete cause and local fix are established.

**SSO pattern review (2026-11-27):** The generic `sso-provider` label comes from a broad SSO/credentials text matcher; it is not evidence of a particular service response or expired login. The live raw error was discarded, so it cannot be classified retroactively. Static comparison found no profile/session/region/endpoint mismatch and no local defect. No file edit or AWS call was made during this review. No further login or AWS check is justified without a new safe signal.

**Login-helper early exit (2026-11-27):** After the maintainer authorized proceeding, one helper-managed renewal attempt exited before any browser challenge. Its internal stage was not captured. Static review found that the login flow lacks fixed stage markers and a cleanup function can exit under `set -e` before the helper emits its safe summary. No retry, AWS check, configuration change, permission change, temporary scope, or VM launch followed. The private setup session is fixing stage reporting and adding offline tests before another login attempt.

**SSO cache refresh fix (2026-11-27):** The private helper sent the cached Portal API access token directly, so the profile's normal SSO refresh did not run. A synthetic test confirmed that an expired cache token would otherwise be forwarded. The helper now triggers the configured SSO profile's standard CLI credential refresh, rereads the cache, requires at least 60 seconds of token validity, and stops before the Portal request if refresh or validation fails. Focused refresh/redaction cases and the full offline preflight pass. AWS documents that its CLI caches SSO tokens and refreshes access tokens while the refresh-token session remains valid ([AWS CLI SSO configuration](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)). The post-fix combined caller check returned `runtime / unknown`; cache metadata shows the access token is expired while refresh-token field and client registration are present. The login requirement is therefore not proven. No AWS call or login should follow until the local AWS CLI failure classifier can distinguish refresh success, expired session, and other safe error categories.

**Credential-export follow-up (2026-11-26):** Local review confirmed the helper selects the setup profile explicitly and removes ambient credential and endpoint overrides. The first corrected read-only export check still exited 255 with empty credential output; its safe classifier returned `unknown/unclassified`, so the underlying error cannot be recovered from that run. No STS request, inspector, temporary permission scope, workload change, or VM launch followed. The private helper is now doing local-only review of subprocess capture, CLI arguments, and non-secret profile/cache metadata, with synthetic redaction checks. Do not repeat the live export until this review produces a safe diagnostic path. No user action is needed.

**Sanitized diagnostic follow-up (2026-11-26):** The next already-approved read-only export check also exited 255 and remained `unknown/unclassified`; no credential data was returned and no STS request, inspector, temporary scope, configuration change, or VM launch occurred. The private helper confirmed that stderr had been captured only in memory and then discarded. It is designing a short allowlisted summary that redacts identity values before display, with offline adversarial tests. No further cloud call is planned until that local change is reviewed.

**Error-summary review (2026-11-26):** The first in-memory summary from the next authorized export check returned only an ambiguous `aws-error-not` phrase, so it did not establish whether the cause was profile resolution, SSO access, or another CLI/provider error. No credential data was returned; STS, inspection, and infrastructure changes did not run. The private helper is replacing free-word output with a tested semantic category and will not repeat the cloud check until that local change passes review.

**Structured-error local check (2026-11-26):** Initial focused checks exposed a duplicate matcher and stale mock expectations. The helper was corrected to accept only canonical AWS error code/operation lines and anchored allowlisted Botocore classes; the focused checker and full offline preflight pass. A subsequent read-only export still exited 255 with class `unknown`; no credential JSON or STS call. The private helper is statically reviewing a direct read-only STS identity path before another cloud call.

**Direct caller-check result (2026-11-27):** The capture wrapper was corrected to accept exact mixed-case allowlisted categories, and the focused and full offline checks passed. One direct `verify-callers` retry then stopped at its first stage (`runtime caller`) with class `unknown`, exit 2; it did not reach the setup-role check. No login, setting change, temporary scope, or VM launch occurred. The private helper is checking local cache expiry metadata and the runtime error mapping before any further AWS call.

**SSO expiry check (2026-11-27):** Local metadata confirms the configured runtime SSO cache entry is expired; token contents and identifying cache details were neither read nor printed. This likely explains why the latest runtime caller check failed, although the error was discarded and the causal link is not proven. No AWS calls, inspector, permissions, workload changes, or VM launch occurred. the maintainer must refresh SSO through the private AWS helper; after that the assistant can continue the already authorized workflow without another per-step approval.

**Refreshed identity result (2026-11-27):** After the owner's fresh sign-in, the direct runtime identity check passed. The sandbox setup check then returned `unknown`/exit 2, so management identity and read-only config inspection did not run. Local review confirms the setup profile fields and current SSO cache are valid; the helper maps caller mismatch separately, so the exception remains an unclassified provider/service error. No temporary access or workload settings changed and no VM launched. The private helper is adding safe exception-class/AWS-code reporting before any further cloud call.

**Exception-chain diagnostic update (2026-11-27):** The new safe exception-class/error-code classifier passed focused and full offline checks, but the next read-only sandbox setup check still returned `unknown` while runtime identity passed. The direct caller path invokes AWS CLI as a subprocess, so Python exception-chain details do not capture its stderr cause. The helper is adding strict in-memory classification at that subprocess boundary with synthetic redaction tests; no further cloud check until those pass.
**Setup retry update (2026-11-25):** The corrected wrapper passed offline checks, but a setup transaction stopped after its first temporary scope was provisioned. Cleanup verified that temporary scopes, assignments, and the local transaction journal were absent; no workload setting or VM changed. The wrapper initially hid the failure category, so a read-only inspector and allowlisted failure reporting were added. On 2026-11-26, the inspector stopped at setup-role caller verification before creating temporary resources or reading configuration. The private `setup-login` helper passed local checks; the maintainer must run it in native Terminal before the approved inspection can proceed. The Image Builder recipe remains deferred.

**Latest deployment status (2026-11-25):** The dedicated caller check passed and the helper reports no active VM. The approved configuration transaction exited with code 2 before producing an allowlisted failure stage. The private helper has no read-only path to verify the target settings or temporary-scope cleanup; both remain unknown. No VM launched and no further AWS call followed. The private setup session is adding that read-only inspection and safer failure reporting. Do not retry writes or launch until readback classifies current state. The maintainer authorized ongoing routine work within the reviewed scope without per-step approval; keep one VM alive through the full Phase 8 run and use the 24-hour expiry only as an unattended safety backstop.

**Read-only recovery checkpoint (2026-11-25):** The private helper's local inspector covers launch-template data and embedded user-data only. The approved read-only inspection ran through the existing dedicated identity: caller validation passed, but template and user-data were reported as mismatched with the local desired source. This does not distinguish an expected baseline from a partial update. The expiry function, IAM role policy, runtime Identity Center policy/provisioning, and temporary assignments remain unknown. The transaction's safe failure line was suppressed because the local parser expected a different format, so its original failure category is unknown. The static read-only policy draft and resource-scope check passed but the policy is not applied. Since temporary permission-set IDs were discarded, discovery requires reading permission-set metadata in the one Identity Center instance and assignment records in the two involved accounts; this is a new read boundary and needs one-time approval. The host LibreSSL did not support the helper's `x509 -checkip` option; the helper was changed to parse SAN/date data portably, and both its focused synthetic case and the full offline preflight now pass. No AWS writes, IAM changes, VM launch, or temporary read grant occurred. Obtain approval for the bounded read grant, classify the live state and cleanup, then resume without per-step approval.

**Read-scope follow-up (2026-11-26):** The expanded read-only policy draft and its offline scope validator are ready; the validator passes and rejects global wildcards, additional accounts, and write actions. The proposed temporary role reads one expiry function and its execution-role policy, the runtime permission set, metadata for permission sets in the single Identity Center instance, and assignment records in only the two involved accounts. The Lambda API response includes all environment variables; the inspector must keep them in memory, retain only the fields needed for status, and print no raw values or identifiers. The one-hour session setting does not expire the account assignment; the helper must explicitly remove and verify it. At this checkpoint the one-shot create/read/cleanup command was not implemented; see the inspector readiness update below. the maintainer's approval is required because the read access extends beyond the already reviewed deploy scope and can reveal permission-set metadata and account-assignment principals. The existing approved setup preflight can derive the exact target ARNs without asking the maintainer to provide identifiers.

**Inspector and local-transaction readiness update (2026-11-26):** The private AWS setup repository has an `inspect-reviewed-config` command using the approved setup path to derive exact targets. It creates temporary permission sets and assignments, reads bounded configuration, emits only sanitized statuses/counts, then removes and verifies those temporary resources. The local parser's focused synthetic cases and full offline preflight pass, including separate `RegisterClient` and `CreateToken` stages. The first inspector attempt created a temporary read-only scope and assignment, failed its STS caller check, then verified cleanup of both. Later caller checks failed before scope creation. the maintainer refreshed the runtime login, but the corrected one-shot runtime diagnostic still exited with `credentials-unavailable`: `CreateToken` succeeded, while no role-credential request or STS response was observed. No configuration readback, workload change, temporary scope, or VM followed. The private helper is checking its generated profile and credential-provider path locally; no further cloud call until a concrete fix is known. No new read-scope approval is needed. The read scope can expose permission-set metadata and assignment principals; the helper filters in memory. Lambda's API response includes all environment variables, which must not be printed or persisted. A one-hour session duration does not expire the assignment, so successful cleanup verification is required.

**Purpose:** Make the accepted Phase 8 Ubuntu desktop target available without
installing virtualization software on the maintainer's Mac or substituting a
container, browser, emulated CPU, or headless display.

## Account security and launch status

The maintainer explicitly resumed this target on 2026-11-23 and authorized one
temporary VM run through the separate owner-run helper. The helper's dry-run
passed and one instance launched with standard T3 credit mode, no inbound
access, and a guest shutdown timer. The fixed SSM tunnel reached a local
Playstead sign-in page instead of the DCV desktop. No credentials were entered.
The local listener could not be attributed, so the tunnel was closed. The
helper could not confirm the account-side expiry schedule or independently
verify residual volume/network cleanup. The termination helper succeeded and
reports no active VM; launch settings requested deletion of the attached
volume, but its absence was not independently confirmed. The separate setup
session added a validated loopback-only local-port override while keeping the
remote DCV port fixed. Shell syntax, JSON, and static port/binding checks passed;
the change has not been runtime-tested, and no AWS calls were made. The
maintainer has authorized further attempts after diagnosis; keep one VM at a
time and keep a ready VM alive through the complete approved check sequence,
then terminate it explicitly when finished. The latest instruction supersedes
the earlier four-hour per-run cutoff: the automatic expiry must not interrupt
active work, so arrange a sufficiently long safety backstop before the next
launch. Use the existing helper and approved permissions only; do not
broaden access. Never use ambient/default credentials or retain account
identifiers, principals, profile names, contact details, credentials, or other
personal AWS data in this repository, generated artifacts, logs, or Git.

The subsequent owner-interactive login completed in the separate setup
session. On the 2026-11-24 diagnostic run, that session verified the existing four-hour
termination schedule, launched one temporary target, and confirmed instance
health and SSM availability. The local Session Manager plugin was installed
from its official signed Apple Silicon package outside this repository. With
the alternate loopback-only port, the SSM tunnel started; the forwarded DCV
endpoint accepted TCP but ended TLS after a bounded wait. No desktop was
established, and no Phase 8 window, picker, D-Bus, portal, audio, or application
checks ran. The helper verified no run-owned compute, disk, network interface,
public address, or snapshot remains, and removed the expired one-time schedule.
The TLS EOF most strongly suggests that nothing was responding on guest TCP
8443, but the exact cause is unknown because the terminated guest logs were
not retained. Static review found that the fail-fast bootstrap writes logs
only to the guest disk; the fixed helper cannot retrieve guest logs, run a
guest command, or invoke remote commands. The setup session is checking
whether static, non-secret bootstrap markers can be read through an existing
read-only console path. The separate setup repo now has local-only drafts of
the filtered console command, standalone allowlist filter, offline preflight,
bootstrap markers, policy statement, and synchronized launch-template data.
Its preflight passed shell syntax, JSON/tag scope, source/template sync, and
synthetic plain/base64 marker inputs with adversarial lines. The maintainer
approved the exact read permission; the setup session is applying it. The
[console diagnostic research note](08-CONSOLE-DIAGNOSTIC-RESEARCH.md)
finds that EC2 buffers Linux console output and supports resource-level tag
conditions for the read action, but cloud-init documentation does not prove
that this exact Ubuntu image sends user-data output to that channel. Marker
delivery and freshness must be confirmed on the exact image; missing markers
would otherwise be inconclusive. The approved permission is a read-only
console-output action limited to project/environment-tagged instances, but
any holder can bypass the helper and retrieve raw output; the helper's filter
is not an IAM control. The setup session must read markers while the VM is
active, then terminate and verify cleanup. The next prerequisite is a fresh
owner login via `scripts/libfuturo-aws login --use-device-code` from the
private setup repo; do not record or share its device code/URL.

## Previous ready run and latest bootstrap timeout

An earlier 2026-11-25 run reached DCV after the bootstrap reported ready. The
four-hour account-side termination schedule and guest backup timer were
confirmed, and the SSM tunnel reached the DCV page. Chrome rejected the
self-signed leaf. An automated Login Keychain trust operation was denied, so
no trust was installed and no browser warning was bypassed. The helper
terminated that VM. Its available read-only status commands do not verify all
attached disks, network interfaces, snapshots, or expiry schedules; report
those cleanup resources as unverified unless the helper confirms them. No
Phase 8 desktop checks ran.

The latest local helper review found that schedule-creation failure could leave
a newly launched VM running. The setup session added a fail-closed termination
path, and synthetic failure cases passed. However, the expiry Lambda creates
the schedule asynchronously after the launch helper returns. Although
EventBridge Scheduler's [CreateSchedule API](https://docs.aws.amazon.com/scheduler/latest/APIReference/API_CreateSchedule.html)
returns HTTP 200 on success, that response goes to the Lambda, not to the
launch helper, so it does not give the helper per-run evidence. The helper must
read the derived schedule and validate that it is enabled, expires at the
launch-time deadline, and targets termination of that exact instance. AWS
documents `GetSchedule` as a read action that supports a schedule resource
scope ([authorization reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_scheduler.html),
[API](https://docs.aws.amazon.com/scheduler/latest/APIReference/API_GetSchedule.html)).
The owner approved this narrow permission after local checks passed. The
private setup session applied and read it back. The stable user-local Session
Manager plugin path and prelaunch presence/version check work. On a prior
ready run, the 15-minute filtered console gate saw `READY`; the tunnel started,
the SSM-side DCV leaf passed loopback SAN/date checks, and native Chrome
reached the privacy interstitial in a temporary tab with a matching leaf. the maintainer
approved SSL-only trust for that exact certificate only after termination had
started. No trust change occurred, and that approval does not apply to another
run. The CUA native Chrome path works; the separate browser automation host
and Playwright tab-creation route do not.

The next run verified its expiry schedule but produced only the
`base_packages` marker during the entire 15-minute readiness gate. Neither
`READY` nor `FAILED` appeared, so the SSM tunnel did not open. The helper
terminated the VM and reports no active instance. The marker does not identify
whether package-index refresh or package installation stalled. The private
setup session has prepared bounded package markers/timeouts and a versioned
private-AMI recipe; its offline preflight passes. The helper and user-data now
draft a 24-hour backstop, and the schedule-delete policy is scoped to the
fixed expiry-name prefix. the maintainer approved the expiry and permission changes, and
the local preflight now passes. However, the dedicated runtime role cannot
write the launch template, expiry Lambda, or Identity Center permission set,
and its sign-in session is expired. No AWS change or launch occurred; the
private setup session documented the minimum deployer scopes. Do not launch
again with the old bootstrap. Static review also found that early manual
termination can leave the one-time expiry schedule until its future deadline;
the latest helper status confirms no active VM but does not independently
confirm that schedule was deleted. A local helper draft now deletes and verifies
only that run's derived schedule after confirmed termination; its narrow
permission is approved but not deployed.

### Deployment authority needed

The approved 24-hour backstop and schedule cleanup are local drafts only. The
runtime role cannot publish them. Static review found that applying them needs
two short-lived write scopes:

- A sandbox configuration deployer for the single launch template, expiry
  function, and that function's execution-role policy. The exact actions are
  launch-template version creation/default selection, expiry-function
  configuration update, and the matching inline or managed execution-policy
  update, with read-back on those same resources.
- An Identity Center permission-set editor for the single runtime permission
  set and its account assignment. It must preserve existing statements, add
  only the approved schedule-delete permission, change the runtime-duration
  tag condition, provision the permission set, and verify provisioning status.

AWS resource scoping can restrict which template and function are writable,
but it cannot restrict a launch-template update to only the intended fields;
the function-configuration action likewise covers more than one environment
variable. Any deployment therefore needs an exact reviewed update procedure
and read-back. The current runtime role cannot bootstrap these deployers. The
owner approved one-time use of the existing privileged SSO assignment to create
temporary scopes. A read-only check confirmed the expected function and an
inline policy exclusive to its execution role. The first permission-set
creation/read-back failed because the wrapper queried a field the API does not
return; after correcting that mapping, another local validation failure was
found in transaction-state defaults and empty-policy parsing. The sole
unassigned temporary set was deleted and absence verified. A further review
found missed defects in duplicate-name bookkeeping, collision prevention, and
exception cleanup. The updated synthetic offline preflight now covers those
cases and passes. On the resumed setup, the first scope was created and verified
but creation of the second failed with a generic API error. Exception cleanup
verified no temporary scopes or assignments remain; no AWS configuration
settings changed. The control-plane lookup was inconclusive: relevant events
succeeded, and the wrapper suppressed the operation stage and error category.
The private session added sanitized failure classification; its offline preflight passed and no AWS call followed. The maintainer has authorized in-scope AWS setup and routine VM operations without per-step approval; finish the combined offline preflight before any cloud write. Proceed only
within the reviewed temporary scopes and
stop if additional IAM scope is needed. No Image Builder permissions or build
are included in this change. Keep the improved bootstrap and AMI recipe private
to the AWS setup repository.

Once authorized, apply only the approved 24-hour and schedule-cleanup changes,
read back all live settings, then launch one VM through the owner-run helper.
The 24-hour expiry is an unattended safety backstop; keep a ready VM through
all Phase 8 checks and explicitly terminate it afterward. Do not build an AMI
for this run: the package phase has succeeded once already, the improved
markers can identify a stall on the next run, and image-building would add a
new role setup and retained-snapshot cost before the desktop target itself is
qualified. Revisit the private versioned AMI after Phase 8 if more Linux
desktop runs are expected.

The local reverse-proxy experiment failed before it could verify HTTP or
WebSocket forwarding and is not selected. The separate setup repo uses the
filtered console marker path; it identified the latest run's last phase but
not the stalled command. AWS
documents that [Session Manager encrypts session data and signs session
creation requests](https://docs.aws.amazon.com/systems-manager/latest/userguide/data-protection.html);
the helper's verified target selection and loopback-only tunnel are the trust
path for reading this VM's DCV leaf certificate. During
the next run, use OpenSSL through that tunnel to record the certificate's
SHA-256 and SAN in memory, then compare it with Chrome's presented leaf. Stop
before changing Login Keychain trust; show the fingerprint and SSL-only,
exact-leaf scope for action-time confirmation. If approved, remove that trust
after the test. Do not click through Chrome's warning, install a root CA,
change the launch template, broaden IAM, or use another identity. Keep all AWS
account, identity, fingerprint, credential, and raw-output data out of this
repository. After the desktop services are confirmed, continue the approved
Phase 8 checks in the same VM run, then terminate and report precisely which
cleanup resources the helper can verify.

## Recommended target

Use one temporary AWS EC2 `t3.large` in `us-east-1`, running Ubuntu 24.04
LTS on x86_64, with a 30 GiB `gp3` root volume. Install GNOME/GDM, keep the
desktop on X11, and use Amazon DCV to expose an interactive GNOME session in a
browser. Connect to DCV only through the owner-run helper's fixed SSM port
forward to a local port; allow no inbound SSH or public desktop ingress and do
not use an SSM shell. Use standard T3 CPU-credit mode. The VM must show a live
session D-Bus, the GNOME portal backend, and a working desktop audio stream
before it counts as the Phase 8 trigger.

AWS remains the default recommendation because its Ubuntu/DCV desktop and audio
path are directly documented. Hetzner is a valid lower-cost alternative if its
CCX13 capacity is available and we first configure and verify the desktop and
audio route. The earlier four-hour estimate differed by about four cents;
actual spend scales with runtime. AWS has the clearest path to a working
streamed desktop.

This is a real x86_64 Ubuntu VM with an interactive desktop session. Amazon DCV
creates an X11 virtual session for the desktop; this is distinct from an Xvfb
test display because the GNOME session is streamed to and controlled by an
interactive browser client. That interpretation should be confirmed by the
live session checks below before running the native feasibility plan.

## Why a local VM on this Mac does not meet the gate

The shared Mac is Apple Silicon (`arm64`), and the saved host inventory found
no VMware Fusion, UTM, or QEMU installation.

| Route | What it runs on this Mac | Meets the Phase 8 target? |
|---|---|---|
| VMware Fusion or Apple's Virtualization framework | ARM64 Ubuntu; Apple can translate selected x86_64 Linux applications inside ARM Linux, but cannot install an x86_64 Linux distribution here | No; the guest OS and desktop would be ARM64 |
| QEMU software TCG | An emulated x86_64 Ubuntu system | No; Phase 8 explicitly excludes emulated results |
| Existing Intel/AMD desktop host or VM | Ubuntu 24.04 x86_64 with the required interactive session services | Yes, after checking the live compositor, D-Bus, portal, and audio route |
| Temporary AWS x86_64 VM | Ubuntu 24.04 x86_64 with GNOME/DCV through a fixed SSM tunnel | Yes, after the same live service checks |
| Temporary Hetzner x86_64 VM | Ubuntu 24.04 x86_64; desktop and audio access must be configured | Potentially, after the same live service checks |

The existing phase plan also does not authorize installing virtualization
software on the shared Mac. Installing VMware or QEMU locally would not satisfy
the accepted target. An already available x86_64 desktop host or VM is the
preferred no-cloud-cost route; AWS is the prepared option if none exists.

AWS documents Ubuntu 24.04 x86_64 support for DCV and its browser client. Its
Linux X11 setup uses GNOME/GDM, DCV virtual sessions, and supports stereo audio
playback. The browser session can therefore satisfy the current access gate if
the actual VM session exposes D-Bus, the selected portal backend, and the audio
route. It does not establish those services merely by installing packages.

## Cost and cleanup

The four-hour US East estimates below are historical comparison baselines; they
include the VM's public IPv4 where priced separately and exclude tax and
outbound data transfer. Cloud providers bill the VM while it exists, including
during setup. The owner directs that one VM/stack stay running through all
Phase 8 checks and be explicitly terminated once the work is finished. The
24-hour auto-termination schedule must not interrupt active work; after
authentication is restored, remove only the active run's schedule and verify
the VM remains running. Do not terminate/recreate for ordinary diagnostics.
Use the least-privilege operator role with temporary credentials and SSO
auto-refresh; do not use static access keys or store credentials in this repo.
An EC2 instance profile is a separate guest identity and does not replace the
operator identity needed to manage the VM and SSM tunnel.

| Provider and size | Four-hour estimate | Practical tradeoff for this phase |
|---|---:|---|
| AWS `t3.large`, 2 vCPU/8 GiB, 30 GiB `gp3` | About **$0.37** | Ubuntu 24.04, browser-based DCV, and audio playback are documented; easiest route to qualify, with a small extra setup path for GNOME/X11 and session services. |
| Hetzner `CCX13`, 2 dedicated AMD vCPU/8 GB/80 GB NVMe | About **$0.33** ($0.0817/h compute + $0.001/h IPv4) | Real x86_64 and dedicated CPU. The current product page marks CCX13 unavailable. Hetzner's browser VNC is described as an emergency console; it can display a GUI but does not establish a streamed desktop audio path. If capacity is available, configure and verify an interactive session and guest audio before Phase 8. |
| DigitalOcean Basic, 4 shared vCPU/8 GiB/160 GiB | About **$0.29** ($0.07143/h) | Lowest quoted estimate and includes bandwidth, but CPU is shared and the desktop/session/audio setup is still ours to configure and verify. |

Hetzner rounds partial hours up and bills a server until deletion; DigitalOcean
uses per-second billing with a 60-second minimum. These figures are estimates,
not account-level spend caps. Current account pricing, tax, and any traffic
charges can change the final invoice.

AWS lists a Linux `t3.large` at $0.0835/hour in US East (Northern Virginia),
with 2 vCPUs and 8 GiB of memory. Four hours are about $0.334 of compute. A
public IPv4 address adds $0.005/hour, or $0.020 for four hours. A 30 GiB gp3
root volume at $0.08/GiB-month is about $0.013 for four hours. The estimated
total is about **$0.37 for four hours**, plus any outbound data transfer. Amazon
DCV has no additional server license charge when used on EC2. These are
estimates, not a hard account billing cap; regional prices, taxes, and account
credits may differ.

Use standard CPU-credit mode, so surplus T3 CPU-credit charges cannot accrue.
The current sandbox path has a four-hour account-side termination event with a
guest timer as backup; the next run must have a longer safety backstop so it
cannot interrupt the complete Phase 8 session. Set the root volume to delete on
termination. After qualification, explicitly terminate with the owner-run
helper and verify the tagged instance and attached volume are gone. Keep one
private, versioned desktop AMI as an intentional reusable asset after it passes
fresh-instance checks; remove temporary image-build instances and unneeded
volumes/snapshots. Do not bake credentials, machine identity, or DCV private
keys into the AMI.

## Execution sequence

1. Use only the owner-run sandbox helper with short-lived provisioner access.
   Verify the intended sandbox caller, fixed launch template, standard T3
   credit mode, and an expiry backstop long enough for all in-scope work, without
   printing or persisting account data or AWS output.
2. Use a pinned, private, versioned Ubuntu desktop AMI built from a repeatable
   recipe once the package/bootstrap path is proven. Keep the AMI free of
   credentials, fixed machine identity, and baked DCV private keys; establish
   those per instance. Until the image is ready, do not repeat the same
   launch-time package install. Do not use ad hoc SSH or expand the SSM policy.
3. Launch only one VM through the owner-run helper. Keep inbound
   security-group rules closed; do not create SSH ingress, a public DCV rule,
   or an interactive SSM shell. Start only its fixed SSM port forward and wait
   for verified readiness before opening the browser.
4. Compare the current DCV leaf against Chrome through the approved path. Stop
   for action-time approval of that exact leaf before changing Login Keychain
   trust; never bypass Chrome's warning or install a root CA.
5. Keep that ready VM alive through the complete Phase 8 checks; do not
   relaunch between checks. Verify the live GNOME window/compositor, session
   D-Bus, GNOME portal backend, and audio stream. Record the exact Ubuntu
   release, architecture, display/session, portal, and audio facts in the
   phase evidence without account identifiers or raw AWS output.
6. Only after the trigger is demonstrably met, create and review a separate
   Phase 8 native feasibility plan. Then run the planned window/fullscreen,
   picker open/cancel/retry/quit, and A78/DMG audio-stream checks.
7. Remove only the approved exact-leaf trust entry, explicitly terminate the
   VM, and verify cleanup through the helper where it has read access. Record
   any resource that cannot be independently checked as unverified. Then record
   the exact source identity and test evidence in the existing Phase 8 artifacts.
   Keep SDL unselected unless all required behavior passes.

## Hosted source/ref remains separate

Local inspection found the current committed checkout (`4177a43`) has no merge
base with GitHub `main` (`fa1908a`). The remote default branch has only a
manual macOS validation workflow, not the Linux desktop workflow. Publishing
the entire current tree as a new ref would produce a roughly 2,480-path,
310,554-line change, which is not a safe qualification-only branch. The
Linux desktop test can proceed on the isolated VM using a clean local source
snapshot; hosted Linux CI remains blocked until the repository history and
workflow are reconciled in a separately scoped, reviewable change.

A separate clean local API 8 preflight on `4177a43` stopped at 16/17 CTests
because the committed GabbaBoy CGB support record does not yet satisfy its
current documentation contract. The attempt was isolated under `/private/tmp`;
no shared source files were edited, and no further blind retries were made.
Repair and rerun that route only when resuming the hosted API 8 qualification
work; it is not Phase 8 desktop acceptance evidence.

## References

- [Amazon DCV supported platforms and browser client](https://docs.aws.amazon.com/dcv/latest/userguide/requirements.html)
- [Amazon DCV Linux X11 prerequisites and GNOME/GDM configuration](https://docs.aws.amazon.com/dcv/latest/adminguide/setting-up-installing-linux-x11-prerequisites.html)
- [Amazon DCV virtual sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-intro.html)
- [Amazon DCV Linux stereo audio support](https://docs.aws.amazon.com/dcv/latest/adminguide/servers.html)
- [Amazon DCV pricing on EC2](https://docs.aws.amazon.com/dcv/latest/adminguide/what-is-dcv.html)
- [EC2 T3 instance sizing and price](https://aws.amazon.com/ec2/instance-types/t3/)
- [EC2 On-Demand billing](https://aws.amazon.com/ec2/pricing/on-demand/)
- [gp3 storage pricing](https://aws.amazon.com/ebs/general-purpose/)
- [Public IPv4 pricing](https://aws.amazon.com/vpc/pricing/)
- [EC2 shutdown behavior and volume deletion](https://docs.aws.amazon.com/us_en/AWSEC2/latest/UserGuide/ec2-instance-lifecycle.html)
- [Hetzner CCX13 specs and current US availability](https://www.hetzner.com/cloud/general-purpose/)
- [Hetzner US CCX13 rate, excluding IPv4](https://docs.hetzner.com/general/infrastructure-and-availability/price-adjustment/)
- [Hetzner Primary IPv4 rate](https://docs.hetzner.com/cloud/servers/primary-ips/overview/)
- [Hetzner browser VNC console limitations and GUI support](https://docs.hetzner.com/cloud/servers/faq/)
- [Hetzner hourly billing and rounding](https://docs.hetzner.com/general/billing-and-account-management/billing-at-hetzner/billing-system-hetzner/)
- [DigitalOcean Droplet price and billing](https://www.digitalocean.com/pricing/droplets)
- [VMware Fusion guest architecture on Apple Silicon](https://knowledge.broadcom.com/external/article/315602/)
- [Apple Virtualization: Intel Linux binaries in ARM VMs](https://developer.apple.com/documentation/virtualization/running-intel-binaries-in-linux-vms)
- [QEMU system emulation](https://www.qemu.org/docs/master/about/emulation.html)

## Current checkpoint — 2026-11-29

The previously active VM is now terminated. Read-only checks found its exact
derived expiry schedule absent (the termination cause is unproven), the fixed
guest-timer SSM document absent, and zero temporary scopes or assignments.
The journal confirms no guest command was sent. No trust change or desktop
check occurred.

The desired template source is tagless with respect to `RuntimeHours` and
disables the guest shutdown timer. The current live default remains baseline;
three non-default versions exist and none match the reviewed source. The
current Lambda handler skips expiry scheduling when `RuntimeHours` is absent,
so no Lambda code or policy change is needed for the no-expiry path. The
runtime-policy tag checker mismatch was traced to equivalent split statements;
project/environment condition coverage matches the reviewed source.

Focused checks and full offline preflight pass. A template-only deploy stopped
at local validation before any confirmed write; a retry was rejected by
automatic approval review before execution because the authorization came via
delegation. No new AWS operation or VM launch occurred. The reviewer requires
direct in-chat approval for one more template-only deployment attempt. After
approval, set the reviewed template as default, verify live readback and
temporary cleanup, launch one VM, and keep it running through Phase 8 with no
automatic expiry. The owner will have the VM explicitly terminated after all
checks. Do not request another login or broaden permissions.

## Prior checkpoint — 2026-11-28

The owner completed the required sign-in and caller verification. Scoped
read-only checks reconciled previous failed transactions to baseline; retained
journal/template references match and temporary access is clean. Local tracing
found that the runtime-policy provisioning call omitted the isolated
scratch-config environment; that call is patched. The focused checker then
exposed an incomplete transaction fixture, which was updated with the required
temporary profile mapping and scratch-config sections. The focused transaction
checker and full offline preflight both pass. The next preserving deployment
stopped before workload writes because the execution context had read-only
access to the local SSO cache. The approved refresh helper then succeeded in a
write-enabled context without another interactive sign-in. The preserving deployment and all setting readbacks succeeded; temporary
access was cleaned up and historical journals and versions were preserved. One
VM is running with its 24-hour expiry verified. Its filtered bootstrap marker
is `FAILED dcv_certificate RC 1`. A gated diagnostic tunnel reached TCP, but TLS
chain validation rejected DCV’s self-signed leaf; no trust change occurred. No
desktop checks have run. Compare the exact endpoint leaf with Chrome’s viewer
using SAN/date/fingerprint checks without storing the fingerprint; then continue
with the same VM. Do not relaunch for this failure. No further permission change
or sign-in is needed.

## Console state follow-up — 2026-11-28

The state-only console helper was corrected and its focused checks plus full
offline preflight passed. One filtered read then passed caller and instance
selection and returned successfully from the console API, but the response body
was empty. This is not a live `READY`, `FAILED`, or `raw-no-bootstrap-lines`
state and does not prove the guest is ready or that DCV is currently listening.
No raw console text or certificate fingerprint was retained.

The prior same-run TLS diagnostic had reached TCP and rejected DCV's
self-signed certificate under strict chain verification. That observation
proves a listener existed at that earlier time, not that the current port
belongs to DCV. Static review therefore rejected opening a new tunnel from the
empty console response. The normal desktop tunnel remains gated on canonical
`READY`; the bootstrap-failure diagnostic remains gated on the exact current
DCV failure marker. Do not bypass browser certificate validation or change
trust. Next, identify a certificate-only inspection method that is bound to
the current VM and fixed port, sends no application data, and validates the
leaf SAN and dates without treating it as trusted; otherwise wait for a new
canonical guest state. Keep the same VM and its verified expiry backstop; do
not relaunch or ask for another sign-in.

A disposable local loopback fixture tested one candidate transport: OpenSSL
`s_client` with `-verify_ip 127.0.0.1 -verify_return_error -showcerts` reported
strict verification failure for a self-signed leaf while still making the
presented certificate available for in-memory SAN/date inspection. The client
sent no application data. The synthetic check passed, and its temporary
server, key, and certificate were removed. This does not establish the
current VM's listener or service identity and made no AWS call. It supported
building the separate diagnostic below behind the existing fixed-instance,
expiry, and caller gates.

The certificate-only helper was then wired to the owner command and passed its
focused checker plus full offline preflight. It checks the caller account and
role, exactly one running VM with the expected tags, and the exact enabled
expiry schedule before it starts the fixed SSM port forward. Its TLS probe
uses strict chain and IP checks, sends empty application input, parses only
the leaf IP SAN/date in memory, and closes SSM on all tested paths.

One live invocation stopped at role-credential retrieval with a generic
`diagnostic-error`, before instance or expiry reads and before starting SSM.
The local session closed. No tunnel, certificate output, trust change, login,
or VM lifecycle action followed. Five later bounded attempts returned the safe
OIDC category `invalid-request`, again before instance or expiry reads and
before starting SSM. Static source inspection and a localhost-only curl capture
confirmed the request method, regional token path, JSON content type, and
required fields match AWS's documented CreateToken request; no AWS request was
made by that fixture. The fixed code/region classifier found no more specific
structured detail, and the service's response explanation was discarded. The
cause remains unknown. The fixed-code, exact-phrase, paired-keyword, and
adversarial classifier checks plus full offline preflight now pass, but the
service response still maps only to `invalid-request`. The owner helper had
treated refreshable registration metadata as an active login even when the
access token was stale; AWS CLI's [login command](https://docs.aws.amazon.com/cli/latest/reference/sso/login.html)
retrieves a new access token each time. The explicit reauth path passed its
offline checks, and username clipboard prefill is best-effort. A bounded
device-code reauth reached the AWS authorization challenge but timed out with
the code captured; no successful login occurred. Static checks confirm the
selected profile, config path, and session. A temporary cache-write probe
showed the restricted helper cannot write the owner's SSO cache. The helper
added `login --reauth --safe-capture`, which uses AWS CLI's default same-device
browser flow, captures output in memory, and emits only fixed status; focused
checks and full offline preflight pass. A private-session attempt remained
pending and was interrupted before a result. No caller verification,
certificate probe, trust change, or VM lifecycle action occurred. The next
checkpoint (2026-11-29): the maintainer completed native sign-in, and the direct caller
check passed for all three expected roles. The full offline preflight passed
again. The active VM is confirmed running; direct GetSchedule found no matching
account expiry schedule. the maintainer approved a temporary SSM document and
instance-scoped grant to disable `libfuturo-expire.timer`. The recovered
journal confirms the command was not sent and the earlier temporary permission
assignment was cleaned up. The exact SSM document's existence remains unknown
because GetDocument returned an unclassified failure; the latest read check
created no new scope/document and sent no command. Do not ask for another
login. Diagnose the exact-name read locally before another read or resuming the
approved operation. Keep the same VM. Do not change certificate trust or open
the normal desktop tunnel until the current certificate identity is safely
confirmed.

## 2026-11-29 — No-Expiry Template Deployed; Launch Permission Blocked

The owner completed the requested SSO reauthentication after the helper
reported an invalid refresh grant. Caller verification passed for all three
expected roles. The corrected, journal-preserving deployment completed and
read back the reviewed no-expiry launch-template default; unrelated policies
were preserved and temporary access was removed. No VM was launched by this
deployment.

No project VM was active when the subsequent launch was attempted. The fixed
launch helper's EC2 request failed with a sanitized permission category, and
the read-only status check confirmed that no VM was created. The fixed
`RunInstances --dry-run` diagnostic also returned a permission failure. No
launch retry or IAM change followed. A safe policy-shape read found one extra
request-tag equality condition in the live runtime policy compared with the
reviewed source; the Project and Environment conditions match. The extra
condition may be related to the launch denial, but the link is unproven.

An initial private AWS helper diagnostic draft was not used after its focused
synthetic comparison failed. It was corrected and passed offline checks before
the follow-up read below. Continue with a bounded, read-only diagnosis of the
permission failure, then make only a concrete approved adjustment. Keep AWS
identifiers, policy values, raw responses, credentials, and personal data out
of this repository. Phase 8 desktop, DCV, picker, and audio checks remain
`not_run`.

The local comparison was subsequently corrected and passed focused synthetic
checks plus the full offline preflight. Its one no-refresh, no-scope live read
still returned `unknown` for both whether the extra request-tag condition
applies to `RunInstances` and whether the launch template supplies it. No
further live read, dry-run, IAM write, or launch followed. The denial remains
unresolved; continue from the sanitized result without repeating the launch.

## 2026-11-30 — Filtered authorization decode and boundary-read status

The later one-time shape-only diagnostic completed through the filtered decode
path. The result was `allowed=no`, `explicit_deny=no`, action
`ec2:RunInstances`, resource type `ec2:instance`. The launch-template context
and `IsLaunchTemplateResource=true` condition matched. The exact reviewed
`RunInstances` Allow statement matched as a whole: its action, resource, and
conditions all matched. Therefore, the fields of that statement do not explain
the denial; this does not identify which other effective-policy layer applies.

One exact-role, read-only `GetRole` check was then attempted through the
existing setup path. It ended with the fixed `transport-or-sdk` classification,
not a Botocore service error, so the call's arrival at AWS is unconfirmed and
permissions-boundary presence remains unknown. The helper is inspecting its
SDK client construction, endpoint/region selection, and exception mapping
locally. Static review found that the one-off `GetRole` runner did not reuse
the existing credential bridge's endpoint/config environment isolation,
although it did pass the setup region and temporary credentials explicitly;
no endpoint override was present in the inspected shell. This path difference
is a diagnostic lead, not a proven cause. A persistent, redacted read helper
was then wired to use the direct SSO bridge, avoid refresh, isolate SDK
configuration, and report only allowlisted service codes or SDK exception
classes. Its synthetic success/service-error/transport/redaction cases, focused
checker, and full offline preflight passed. The first invocation found the
matching SSO cache entry but stopped because its access token was stale while
refresh was disabled. No network call or login occurred in that invocation.
The existing noninteractive refresh helper then refreshed the cache once;
token-free metadata confirmed the access token is fresh and registration is
valid. The subsequent exact-role `GetRole` read failed at the transport layer
with `ConnectTimeoutError`, before receiving a service response or error code.
The setup helper closed SDK clients and cleared in-memory credentials; its
temporary SDK directory was removed. No retry followed. This is not evidence
of an IAM denial, and permissions-boundary presence remains unknown. No policy
change remains, no instance was launched by these DryRuns, and current VM
status is unverified. Phase 8 desktop, picker, and audio checks remain
`not_run`.

## 2026-11-30 — IAM endpoint review

After the connection timeout, local source/config inspection found the IAM
service client uses the configured setup region, with no endpoint override or
proxy setting. The diagnostic's fixed timeouts are 10 seconds to connect and
15 seconds to read, with one attempt. Botocore is not installed in that local
environment, so its resolved hostname could not be confirmed without another
network request. AWS's [IAM endpoint reference](https://docs.aws.amazon.com/general/latest/gr/iam-service.html)
lists `iam.amazonaws.com` as IAM's endpoint for supported commercial regions.
One unauthenticated TLS-only probe to that hostname then succeeded, without an
HTTP or AWS API request. A single alternate AWS CLI bridge attempt did not
reach IAM: it stopped at credential preflight with `credentials-unavailable`.
Local review found that this no-refresh path could not use an expired cached
access token. The helper was updated to refresh before requesting role
credentials; synthetic tests cover fresh/stale token ordering and fail-closed
cache writes, and the focused checker plus full offline preflight passed. Its
one refresh-enabled invocation then returned `invalid-request` during SSO
refresh, before IAM `GetRole`. No browser login occurred. The exact-role
boundary state remains unknown; the SDK call's earlier transport timeout and
the refresh failure are not service-level authorization results. No policy
change, VM launch, or further cloud configuration change occurred. No further
network request is in progress.

The final local review checked the selected cache/session match, stale access
token, present refresh/client fields, valid registration metadata, request
shape, and safe error mapping. It found no reproducible local mismatch. The
service's error explanation was discarded, so a new owner sign-in may be
needed but is not proven necessary. Under the maintainer's current no-login instruction,
stop here: do not retry the refresh or any AWS API. No browser login or
resource/policy change occurred. The filtered DryRun still establishes only
that the reviewed Allow statement matches while EC2 authorization is denied;
the responsible effective-policy layer and permissions-boundary presence are
unknown. Phase 8 desktop, picker, and audio checks remain `not_run`.

## Resume sequence

After clearing context, run `$gsd-resume-work --ws macos-player` to restore
this active v1.3 Phase 8 checkpoint. Do not run
`$gsd-new-milestone --ws browser-host`; that would start a browser-host
successor instead of resuming the current Linux-host milestone. The resume
workflow should continue with local diagnosis only while the current no-login
stop remains in effect. If identity access is later restored, first use the
approved read-only path to identify the effective-policy layer behind the
DryRun denial, then read current VM status before any launch decision. Keep any
existing run alive through the full Phase 8 checks. Once a valid Ubuntu
24.04 x86_64 desktop is available, run `$gsd-autonomous --only 8 --ws
macos-player`; terminate and verify cleanup only after the window, picker, and
audio checks finish.


## 2026-12-01 — IaC stack and access checkpoint

This update supersedes the prior “no VM was launched/current status unverified” statements for the November 30 diagnostic checkpoint.

The private `aws-personal` checkout now owns a fixed CloudFormation template and lifecycle helper for the Phase 8 desktop VM. Its complete offline preflight passed after routing tunnel and delete through the direct SSO credential bridge. The successful live status read reported one `CREATE_COMPLETE` stack and one tagged VM. The filtered bootstrap gate observed `READY`; a restricted SSM port-forward opened once. No public ingress or SSH was added, and the template configures no automatic shutdown.

A strict system-TLS probe through that tunnel rejected the DCV certificate as self-signed. No exception, trust-store change, or Keychain change was made. The browser automation host was unavailable; pinned Chrome for Testing later reached a connection-refused page after the SSM session had ended, so the exact current-leaf comparison and all window/picker/audio checks remain incomplete.

The subsequent tunnel retry reached the cached SSO-token refresh before any role credentials or EC2/CloudFormation call. The noninteractive refresh returned `invalid-request` with no fresh token. No interactive login, AWS resource call, policy change, VM deletion, or certificate trust change followed. Current live VM status is unverified; preserve the same VM and do not launch or terminate a replacement.

**Resume boundary:** Continue only after the owner restores the existing SSO identity. Then read the current stack/instance state once, reopen the tunnel on the same VM, compare the exact current DCV leaf, and obtain maintainer approval before any certificate exception. After the VM access trigger is met, use `$gsd-autonomous --only 8 --ws macos-player` to create and execute the separate native feasibility plan.

## 2026-12-01 — Browser access approved; Ubuntu session locked

This checkpoint supersedes the preceding SSO-refresh and pending-certificate-approval resume instructions for the fixed Phase 8 stack. Roles Anywhere supplied current AWS credentials without SSO. A fresh strict certificate-only probe confirmed the live DCV leaf still matches the VM's bootstrap record and closed SSM automatically.

The owner approved a browser-only exception for that exact leaf. It was applied only in the project's hash-verified, pinned Chrome for Testing build with a task-owned temporary `HOME`, profile, and `--use-mock-keychain`; macOS Keychain and system trust were not changed. The fixed SSM port-forward then opened the live DCV page. The visible Ubuntu frame is at the Ubuntu account's password prompt.

The existing private bootstrap enables GDM automatic login but does not disable GNOME screen locking or define a guest password. The runtime role and helper provide only the fixed DCV port-forward, not guest shell or arbitrary SSM command execution. No password was guessed or submitted, no policy changed, and no VM lifecycle operation occurred. The VM remains running without automatic shutdown/expiry. Window/fullscreen, picker/event-loop, compositor/session-service, and audio checks remain `not_run`.

**Current boundary:** The desktop session must be unlocked before the VM trigger is met. The maintainer can enter a known guest password directly in the visible DCV tab, or approve a narrowly scoped fixed SSM repair action for this existing VM. Do not expand to an interactive shell, SSH, or a replacement VM. After unlock and read-only service checks, use `$gsd-autonomous --only 8 --ws macos-player` to create and review the separate native feasibility plan before running the Phase 8 behavior checks.

## 2026-12-01 — Fixed unlock IaC prepared; administrator update pending

The maintainer approved the narrowly scoped repair. The private AWS checkout now defines a parameter-free `LibFuturo-DesktopUnlock` SSM Command document, restricted to EC2 instances, plus a Roles Anywhere permission for that exact document and tagged LibFuturo desktop instances. The document proceeds only when exactly one active graphical `ubuntu` session exists, applies the GNOME settings that disable idle locking, and requests an unlock for that session. The runtime role cannot edit the document, open a shell, or run another command document. Its helper verifies the unique running VM belongs to the fixed Phase 8 stack before sending the command.

The full offline AWS preflight passed, including generated CloudFormation, document JSON and shell syntax, and IAM resource/tag scope. The administrator SSO profile is locally configured, but its read-only identity check failed. No login, AWS stack update, SSM command, or VM action followed; the AWS-side policy and stack are unchanged, and the failure cause was not further diagnosed. This is a control-plane boundary: the existing machine role cannot grant itself new permissions. A working administrator SSO session is needed to install the approved document and policy; subsequent guest operations use Roles Anywhere without SSO.

**Current boundary:** The Ubuntu session is still locked. The owner restores the existing administrator SSO session once; the assistant then runs `python3 scripts/libfuturo-rolesanywhere.py --sync-authorization` followed by `python3 scripts/libfuturo-rolesanywhere.py --unlock-desktop` in the private AWS checkout, verifies the live DCV frame, checks the required desktop-session services, and proceeds with `$gsd-autonomous --only 8 --ws macos-player`. Keep the same VM and the current browser/tunnel; do not reboot, relaunch, terminate, use SSH, or grant general shell.

## 2026-12-01 — Readiness document synced; output route unresolved

This checkpoint supersedes the administrator-authentication, locked-desktop, and readiness-sync-pending statements above. The owner restored the existing administrator SSO identity and authorized the fixed, parameter-free readiness operation. The scoped CloudFormation sync completed (`changed=yes`); the full private AWS offline preflight passed. The existing VM and DCV tunnel remain active, with no expiry.

An earlier coarse read-only probe reported one active Ubuntu session, compositor, D-Bus, and portal ready, with audio unavailable. Repeated later detailed probes returned `marker-not-observed`. The last fixed document writes an immediate unknown-state marker, bounds session and service calls, and correctly invokes desktop commands through `timeout`. The offline checker passes. The guest was not modified. The Roles Anywhere policy still contains no `ssm:GetCommandInvocation` permission.

**Current boundary:** The exact SSM command outcome must be read using the already-restored administrator SSO identity, or a different fixed output route must be approved. The one-time SSM read would retrieve only the result of that exact readiness command and would not alter IAM, the VM, or the desktop; it requires maintainer authorization because the API action is account-level. Once status is visible, continue programmatic Linux validation and build the repeatable native test path. The maintainer does not need to operate the VM GUI. Do not reboot, relaunch, terminate, use SSH, or grant general shell.

## 2026-12-02 — Read-only readiness result retrieved

The owner authorized one read of the exact latest SSM invocation through the restored administrator SSO identity. The invocation succeeded with exit code 0 and contained a valid readiness record, confirming that the command ran; the missing EC2 serial marker is only an output-route problem. The session, GNOME compositor, D-Bus, and portal are ready. The audio check reports `audio_tool=unavailable` because `pactl` is missing; therefore it could not measure the PipeWire Pulse server or sink count. No guest state changed and no `ssm:GetCommandInvocation` permission was added to the Roles Anywhere profile.

The fixed bootstrap currently installs `pipewire-pulse` but omits `pulseaudio-utils`, which provides `/usr/bin/pactl` on Ubuntu 24.04. The smallest useful next change is to add `pulseaudio-utils` to the current VM through one parameter-free fixed SSM operation and to the bootstrap/image draft for future runs. It would install the diagnostic client only; it would not start or restart audio services. This changes guest state and private AWS authorization, so it is a separate approval boundary. Once approved and applied, rerun readiness and continue with the separate native feasibility plan. Do not ask the maintainer to operate the GUI.

## Latest continuation — audio-tools operation approved, sync awaits SSO

The owner approved the fixed install operation and matching private AWS changes. `pulseaudio-utils` is now included in the user-data and Image Builder draft, and a parameter-free `LibFuturo-DesktopAudioTools` document installs only that package if missing, verifies `pactl`, and does not start or restart services. The helper sends only that document to the unique running tagged Phase 8 VM, reads the exact command result through admin SSO, then invokes the fixed readiness document and reads its exact result. The new runtime permission is limited to that exact document and the project/environment instance tags.

The full private AWS offline preflight passed, including document and policy scope, image/bootstrap consistency, and synthetic install/readback/readiness behavior. The authorized CloudFormation sync stopped locally at `sso.token credentials-unavailable` before making an AWS request. Therefore the new document and permission are not deployed, the guest package was not installed, and no new readiness result exists. The same fixed DCV tunnel was reopened and its loopback listener verified; no browser or desktop UI was opened. No VM lifecycle change, shell, reboot, service restart, or guest change occurred.

**Next actor:** the maintainer restores the existing administrator SSO session. The assistant then resumes the already-approved stack sync, fixed package install, and exact SSM result readbacks without asking for another approval. Once the read-only readiness result confirms a real audio sink/route, create and review the separate native feasibility plan before window, picker, or audio behavior checks.

## 2026-12-02 — Audio readiness trigger met

The owner restored admin SSO; the approved CloudFormation sync completed (`changed=yes`) and verified the fixed audio-tools document and scoped permission. The fixed install result was `status=ready package=installed pactl=ready`. The exact follow-up readiness result was `session=ready compositor=ready dbus=ready portal=ready audio_tool=ready audio_server=ready audio_sink_count=1 audio_route=ready`.

The same VM and fixed tunnel remain in use. No browser, desktop UI, SSH, general shell, reboot, service start/restart, VM replacement, or termination was used. The service trigger is met, but Phase 8 behavior remains `not_run`: no native window/fullscreen, picker/event-loop, or A78/DMG audio stream was exercised. The next step is a separately planned and reviewed native feasibility slice; SDL 3.4.20 remains a candidate only.
