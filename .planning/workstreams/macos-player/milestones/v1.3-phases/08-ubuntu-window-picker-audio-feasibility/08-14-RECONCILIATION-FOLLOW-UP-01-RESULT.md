# Phase 8 D8-18 Roles Anywhere Reconciliation Follow-up 01 Result

**Result: PASS.** The separately reviewed fixed read-only Roles Anywhere route ran once and returned `status=exact` at `2026-12-05T17:12:05Z`. It confirmed the exact deployed template and SSH policy. No admin SSO, IAM/CloudFormation write, SSH, SSM guest command, package change, or GUI action occurred.

## Immutable evidence

- Result: `evidence/phase8-private-ssh-policy-reconciliation-14-rolesanywhere-follow-up-01.json`
- SHA-256: `67971620622554e02ac5d7fe2bdd9dadfa64d3b23aa1bab76b2e5f5437d39f53`
- Status: `exact`; template status: `exact`; SSH policy status: `installed`
- Template SHA-256: `f2b51eb09a46fc4e3e514e8218e7bada3986990ce1a9a7d3d00ec72c38d5d6ae`
- Expected template SHA-256: `f2b51eb09a46fc4e3e514e8218e7bada3986990ce1a9a7d3d00ec72c38d5d6ae`
- SSH policy SHA-256: `da4b20bb477dbdf76985c483fbfbcf430a4f62db870757af2cb01d67411ddabc`

The helper validated the exact IAM policy, read the full template by its embedded physical stack ARN using `GetTemplate`, and did not request `DescribeStacks` or stack outputs. The first blocked v2 reconciliation remains unchanged at SHA-256 `57a86c769cd9681d4a357a159012a01f7b0ed60dbb23f0032b34a77ab7baf967`.

## Review and verification

- The fixed read-only operation review passed for artifact SHA-256 `a69434430ae378afaef82790fb0b367d6d260de362e84196ea4164134022e5f8`.
- The independent source review passed for `libfuturo-rolesanywhere.py` `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f`, `libfuturo-phase8-ssh.py` `94cd6685483b61361b6453363eb1a71154515a176ed2308640ad8924358d140c`, and `test_phase8_ssh.py` `8f2b719d6df2356031fb2279d4bcc4fd91ae29d521f5c53377b79383b7cdfc30`.
- `--validate-policy-reconciliation-follow-up-01` returned `status=exact` after the read.
- The machine record is checked again by the install helper before its one-shot reservation and before SSH preflight. No package operation is implied by this result.
