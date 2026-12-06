# Phase 8 Bounded Recovery Review

**Verdict:** PASS — no blockers found in the reviewed recovery or oversized-template paths.
**Scope:** Read-only review of the two named source files, two named test files, and the fixed provisioning/read-policy inputs below. The send-intent gate, exact-policy readback, and oversized-template transport changes are included.
**Cloud operations:** None. No AWS, SSM, or CloudFormation commands were run.
**Offline tests:** Both scoped test files passed locally: 10 recovery tests and 13 delivery/readback tests. No cloud operations were run.

## Operation fingerprint

- One CloudFormation update to the existing Roles Anywhere stack, requiring the deployed template to equal the regenerated baseline and permitting only one new inline IAM policy.
- Oversized templates use the existing private S3 transport path: transport identity and template digests are journaled, uploaded content is checked by size/checksum/metadata, and the update-pending state plus client request token is durably written before `UpdateStack`.
- Stack reads, update, reconciliation, and cleanup are bound to the recorded stack identity. Cleanup requires terminal stack state and a readback equal to the exact proposed or baseline template, and verifies the uploaded object before deleting it.
- That policy permits only `ec2:RebootInstances` against the bound instance in `us-east-2`, conditioned on the existing `Project=libfuturo` and `Environment=spike` resource tags.
- The one-shot runtime path confirms the bound attempt-3 document/version, exact instance tags, running state, system health `ok`, instance health `impaired`, and a successful EC2 dry-run authorization before durably reserving and sending one reboot. AWS CLI retries are set to one; later invocations refuse.
- Sanitized source fingerprint: attempt-3 document SHA-256 `6dfcf482bd5b40cc7ade8ec2c5398ce63bb1539f91cbcd323af1efd9df2574c`.

## File hashes

SHA-256 values identify the exact reviewed files; paths and content remain within the authorized review scope.

| File | SHA-256 |
|---|---|
| `scripts/libfuturo-rolesanywhere.py` | `ed4ecb57ccdac8e6ea79a16cf123de182a9cf5246fb8534f1d32cd256b1070b7` |
| `scripts/libfuturo-aws` | `69c21fb5e276b714d165b70a07f4ba1bc4a76f43a5b98f42e9ee69afe24cdce6` |
| `tests/test_phase8_recovery.py` | `2a89777820b023a7aad9d1c10f7e434a315e90c09975e33328804c4664310b7b` |
| `tests/test_phase8_delivery_readonly.py` | `afc83c8f451535c842145bae012d9bd108726f88ddfc0c7f1758811ef3fd28f3` |
| `infra/libfuturo-provisioner-policy.json` | `3897ae7036c173b17d85f6deaa04eb8b3133e4e8bb1d23bb6119720c9d3754f9` |
| `infra/libfuturo-phase8-invocation-read-policy.json` | `bdb747ff3bbbeca20a93d2dd9fbc215f17c3d8aeaba5a7b2794e52a60ab192b9` |

## Findings

None. Both permission sync and reboot target validation require `send_started_at` to be an integer, with negative and positive coverage. The oversized-template test checks the exact baseline/proposal digests, recorded stack identity, TemplateURL validation, update-pending journal state before update, exact template readback, and cleanup after readback. Source cleanup reconciliation additionally refuses deletion while the stack is active or when its readback does not match either recorded template hash.

## Assessment

The fixed IAM policy is exact-instance, region, and tag scoped; template construction and update enforce a single-policy delta against the live baseline and read back the exact stack template and policy. The ordinary authorization sync preserves the installed reboot policy. Provisioner-policy readback fetches and checks the reboot inline policy document exactly. Permission sync and reboot execution both require the validated attempt-3 send intent. Oversized templates follow the existing private TemplateURL path with durable pre-update journaling, exact stack pinning, and terminal-state/readback-gated cleanup. The reboot CLI path uses a durable exclusive reservation, disables AWS CLI retries, emits sanitized status, and refuses a second send. The two scoped offline test files pass.
