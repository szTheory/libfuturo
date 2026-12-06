# Phase 8 temporary grant cleanup

The final Ubuntu run passed the native backend gate and selected SDL 3.4.20. The existing machine role remains scoped to the original fixture. The cleanup entry point validates the saved native result before it can contact AWS. The cached administrator identity check returned credentials unavailable before any CloudFormation update. [Native qualification](08-MANAGED-DESKTOP-DECISION.md) · [Cleanup readiness](evidence/phase8-grant-cleanup-readiness.json)

The new helper verifies the physical Roles Anywhere stack, its outputs, the original desktop binding and its complete deployed template. Its first update removes the exact SSH and reboot grants together and preserves the provisioner, invocation-read and temporary readback permissions. The independent review confirmed the inverse template deltas. Offline tests cover refusing incomplete native evidence, applying only the exact delta, idempotent re-entry and rejecting unrelated drift. The existing second operation requires both grants to be absent before it removes the temporary readback resource. Both operations use existing administrator identity and the journaled stack transport.

## Verified outcome

On 2026-12-06 one restored administrator session covered both updates and their final readbacks. The first operation verified removal of SSH and reboot permissions. The second applied the final removal, then stopped during a read of S3 bucket versioning. The exact journal reported a completed stack update. An independent read of the journaled bucket succeeded and confirmed that versioning was disabled. The existing reconciler verified the deployed template and removed the temporary bucket and journal. Rerunning the reviewed readback helper returned `already-removed` with exit status 0. It verified the final template, the absence of all three temporary grants, and the required remaining role policies. No guest operation ran.

The commands below record the two reviewed update entry points. The verification result closes this operation.

```bash
python3 -B ../aws-personal/scripts/libfuturo-rolesanywhere.py --remove-phase8-ssh-and-reboot-permissions &&
python3 -B ../aws-personal/scripts/libfuturo-rolesanywhere.py --remove-phase8-policy-readback
```

| Reviewed source | SHA-256 |
| --- | --- |
| Private Roles Anywhere helper | `490410c8f3e0b3516ffa465902c2ea57a68f2d9d9556f902917f2373f8ea4aea` |
| Private recovery tests | `3d9bd064d41553342528412d301b7758471582d6cc4a600becdf3ee1e37e7c6a` |
| Public native result | `f8bc3be15e6fb973d0fd817027629dfc47c2438b54851d08e218b048b49b60d2` |
