# Phase 8 SSH Policy Sync Operation Review

**Status: APPROVED; EXACT GRANT APPLIED AND READ BACK; ONE READ-ONLY SSH DIAGNOSIS COMPLETED.**

An initial `--install-policy` attempt could not write its local private transport journal and stopped before an AWS write. A later attempt reached an IAM read but returned a transport error. Read-only reconciliation then confirmed no pending journal, the exact deployed baseline template, and no SSH policy. After the administrator session was restored, the reviewed sync completed with `PHASE8_SSH_PERMISSION status=granted changed=yes`; the helper read back the exact deployed template and role policy and returned `PHASE8_SSH_POLICY status=verified`. The follow-up one-time SSH diagnosis succeeded through the exact original instance and returned only the allowlisted fields in [diagnosis evidence](evidence/phase8-private-ssh-diagnosis-13.json). No guest mutation, SSM shell, local GUI, ingress change, or further feasibility send occurred. The earlier SSO blocker is resolved; routine AWS and SSH operations use Roles Anywhere.

## Exact operation

Run the fixed `libfuturo-phase8-ssh.py --install-policy` path once. It first verifies the Roles Anywhere machine identity, the locally bound original VM, both EC2 health checks, a fresh SSM `Online` heartbeat, and the minimum SSM Agent version. It then uses the existing CloudFormation transport to add one inline policy, `LibFuturoPhase8SSH`, to the existing Roles Anywhere AgentRole and reads the deployed template and IAM policy back. The helper stops on template drift, a different role/profile assignment, an unexpected inline or attached policy, an unhealthy target, or a policy mismatch.

The policy contains only:

1. `ssm:StartSession` on the exact bound EC2 instance, conditioned on the existing `Project=libfuturo` and `Environment=spike` tags.
2. `ssm:StartSession` on the regional AWS-managed `AWS-StartSSHSession` document.
3. `ec2-instance-connect:SendSSHPublicKey` on the exact instance, conditioned on `ec2:osuser=ubuntu` and the same project/environment tags.

It does not change the provisioning policy, trust anchor/profile, SSM documents, security groups, network ACLs, public addresses, guest packages, guest services, VM lifecycle, or any prior feasibility-attempt record. It does not send an SSM command. The route uses no inbound SSH rule and no public ingress.

## Credential and key boundaries

The machine preflight at `2026-12-05T04:37:55Z` passed through the existing Roles Anywhere `credential_process`: the exact target was running, both EC2 checks were healthy, the SSM heartbeat was fresh/Online, and the SSM Agent version met the plan minimum. Its sanitized, schema-validated result is [saved here](evidence/phase8-private-ssh-preflight-13.json), SHA-256 `78cc81693bf514e1e0eb78ad031e2dd43ea7ba14b1c34a6e8296b11d396788f6`. The administrator identity was restored locally for the single permission bootstrap; no authentication challenge or credential is stored here. The verified grant is used by the existing machine profile, so the diagnosis and routine future SSH connections do not invoke SSO.

The read-only diagnosis evidence is schema-valid, SHA-256 `9564cf6b3ccdf4824a284256382c0580601375e95694e04d20055e1febe392f8`. It reports valid DCV inventory, active SSHD, available portal and audio server, and no active X11 session; SSHD configuration/port, EIC authorized-key state, and guest-side SSM Agent service/version are unknown or unavailable. The result is a diagnosis only: it does not identify why attempt 5 earlier reported `dcv_inventory_invalid`, prove an accepted X11 session, or authorize a guest repair. Control-plane preflight reported a fresh SSM heartbeat and minimum agent version; the guest-side service/version observations are not reconciled and must be treated as uncertain.

The single CloudFormation authorization sync uses the already-configured administrator SSO identity only for that stack operation. The helper does not start an interactive SSO login; if the cached administrator session cannot be used, it stops. After the policy is installed, routine AWS calls use the existing Roles Anywhere machine profile and temporary credentials. Each SSH connection creates a one-use ED25519 key; EC2 Instance Connect accepts its public half for up to 60 seconds. SSH disables local/system client configuration and agents, and uses an isolated temporary `known_hosts` file with strict change rejection. First-contact trust is anchored to the TLS-authenticated SSM target channel, not an independently provisioned OS host-key pin.

## Exact local projection binding

The offline validator checked the complete generated CloudFormation delta against the locally bound VM for both possible existing states of the separately reviewed reboot policy. Each candidate differs only by appending `LibFuturoPhase8SSH` to `AgentRole.Properties.Policies`; the operation sync must match the actual deployed baseline exactly or stop.

| Projection | Before template SHA-256 | After template SHA-256 | SSH policy SHA-256 |
|---|---|---|---|
| Existing reboot policy absent | `831d6f0a8d79d6efa1c997e364e939dfffe5eba1ae07d1be3bf2672341a804d2` | `ed6725579bed144432fb700fc9ab9b439895e6716dcf4110bbdfd1e88d5d6e9e` | `da4b20bb477dbdf76985c483fbfbcf430a4f62db870757af2cb01d67411ddabc` |
| Existing reboot policy present | `91257797cd7792b5aa9262bd905fd8238ed681bc94fbe6687a421f96970ee3ea` | `95976cb6c6c194bbde613d222051d52c64685146af4b7029440420f584c12a79` | `da4b20bb477dbdf76985c483fbfbcf430a4f62db870757af2cb01d67411ddabc` |

The source reviewed for this operation is bound by these SHA-256 digests:

| File | SHA-256 |
|---|---|
| `scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `scripts/libfuturo-phase8-ssh.py` | `51eeabcbb4c6af1a5374233cadb821883262edee5a67c17fd508eeff6eced152` |
| `tests/test_phase8_ssh.py` | `9ce22ffe7ca3f128c070692115fccae97e62a7e1f5dad741516c60cacf2e6cea` |
| `tests/test_phase8_delivery_readonly.py` | `d2569658bb744f45b3293d8f196093adb477c2df7cef3a6d8c965912299a98aa` |

## Review limitation

The existing machine role does not have `ec2:DescribeSecurityGroups`, and this operation deliberately does not add that broad read permission or use administrator SSO for a separate security-group query. Review proves this change and the fixed launcher do not alter or depend on inbound rules. The existing no-public-ingress state remains an external precondition; this record does not claim live security-group-rule readback.

## Stop conditions and post-check

The Plan 08-13 grant operation is complete and exactly read back. Before any later SSH operation, recheck the exact target, health, SSM heartbeat, and current deployed template/Role policy; do not resync an installed grant. If any state is unknown or drifted, stop without guest changes. The current diagnosis does not justify a parser change, session creation, package install, service restart, or other repair. Plan 08-14 must first reconcile the attempt-5 inventory error with the actual valid inventory/absent-X11 diagnosis, add a current read-only session-readiness gate, and bind any specific repair/probe to independent source and operation reviews. If no diagnosis-grounded repair exists, preserve the guest unchanged and keep HOST-13/QUAL-05 pending.
