# Phase 8 SSH Source Review

**Status: PASS with a documented network-state precondition.** An independent GPT-6 Luna reviewer inspected the fixed SSH launcher, Roles Anywhere CloudFormation changes, and focused tests without running AWS or guest operations.

The review confirmed the new inline policy is limited to the bound Phase 8 instance, the regional AWS-managed `AWS-StartSSHSession` document, and `ec2-instance-connect:SendSSHPublicKey` for `ubuntu` with the existing project/environment tags. Normal authorization sync preserves an already-installed SSH policy; only the explicit Phase 8 install command adds it. Existing role policies and own-session channel/lifecycle controls remain unchanged.

The initial review found three issues, all corrected before any AWS update:

- Removed a separate administrator security-group read. It was outside the single reviewed CloudFormation permission sync.
- Added `ssh -F /dev/null`, an isolated per-run `known_hosts`, and `IdentityAgent=none`, so local SSH configuration and agents cannot add identities or alter host-key checks.
- Restricted the machine profile to only `region` and the exact Roles Anywhere `credential_process`, and verified AWS environment credentials, shared credential files, and metadata fallbacks are disabled.

Tests now cover exact policy scope and template delta, no implicit grant, preservation of an installed grant, the explicit one-update path, credential-source refusals, readiness gates, temporary ED25519 file permissions, SSH configuration isolation, and diagnosis allowlisting.

**Network-state limitation:** the existing machine role cannot read security-group rules (`ec2:DescribeSecurityGroups` is not granted). This implementation does not add that broader read permission. The reviewed template delta does not change security groups, network ACLs, public addresses, or ingress, and SSH uses the outbound Session Manager route without requiring inbound port 22. Treat the existing no-public-ingress state as an external precondition; proving current ingress rules would require a separately reviewed read permission.

The independent reviewer also confirmed that first-contact SSH host-key trust is anchored to the TLS-authenticated SSM target channel, not to an independently provisioned OS host-key pin. The temporary `known_hosts` file is discarded after the operation.
