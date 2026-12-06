# Phase 8 Plan 08-14 Readiness Observation Operation Review

**Status: APPROVED FOR ONE READ-ONLY TASK 2 OBSERVATION. NO GUEST CHANGE IS APPROVED HERE.**

## Operation

Run the fixed private helper once with `--session-readiness`. It first verifies the pinned prior-policy review, then performs fresh Roles Anywhere checks for the exact bound instance, EC2 health, current SSM heartbeat, and minimum agent version. If those pass, it pushes one ephemeral EC2 Instance Connect key and opens one SSH-over-SSM session using the existing `AWS-StartSSHSession` grant. The remote command is the fixed `sudo -n python3 -` program assembled from the reviewed readiness source. It runs only DCV inventory/description, logind session listing, package-status, and Xdcv availability reads; its output is reduced to the fixed readiness schema and saved to [readiness evidence](evidence/phase8-private-session-readiness-14.json).

No SSM command, shell, package install, service change, reboot, guest repair, local GUI/fullscreen action, public ingress, extra permission, or SSO login is part of this operation. The EIC public key is one-use and expires; the SSH process closes after the fixed report. The operation stops on any preflight, host-key, transport, inventory, or schema failure. It does not authorize Task 3 guest mutation; that requires a separate review bound to the exact readiness evidence and branch.

## Policy authority and limitation

The exact prior grant readback is the 08-13 operation review, SHA-256 `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`. The cached-administrator attempt at `2026-12-05T05:30:15Z` failed to resolve credentials before CloudFormation/IAM policy reads; it performed no policy write and no SSH/guest operation. No intervening IAM or CloudFormation write is known. The fresh AWS EIC and SSM authorization checks still enforce the existing exact-instance/document permission; revoked or narrowed access fails closed.

This path cannot detect an out-of-band broadening after the saved readback. The independent plan review and independent implementation review accepted that bounded limitation for this single read-only observation, subject to stopping if any intervening IAM/CloudFormation change is known or uncertain. No permission is added.

## Independent review and source binding

The independent reviewer approved this single observation: the pin is checked before preflight; the target is fixed; the remote command is read-only; no SSO or IAM change is introduced; and the out-of-band drift limitation is explicit. The reviewer did not run AWS, SSH, or guest operations.

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `826a6cec8785f89ffb7d9c1f973cc856d015f68f0402f31bb41c484b40ce8c6b` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `156a70e12273d27265571f79ca733d8f67592af5462238e54e6977059d7a5039` |
| `tests/ubuntu-desktop-feasibility/session-unlock.py` | `d1220139063a74efcb02f2d646f8312f16cc1d34ddb0340b2e0e98b4064ffde6` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `534779e00518cfb69622ea3e931d4fd3f5027896c24b4e8d3727e9dc33ba9c78` |
| `08-13-OPERATION-REVIEW.md` | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `08-14-PLAN.md` | `93783c83a0c6e494de9cdcc01659def11f0f36f6c130f999e4da916b7fa15ee5` |

## Result

Executed once at `2026-12-05T05:47:56Z`. The fresh Roles Anywhere preflight passed (`status=ready`), and the SSH observation reached the guest but the strict parser returned `status=blocked`, `blocker=dcv_inventory_invalid`, `candidate_branch=stop`. The private record is SHA-256 `472fe9917145fcd9d808eed9e6019ed7698adb5e1f4fecfd21ddf94b123f928a`; the preflight record is SHA-256 `def14b1ae79d2630fa6f2a1a5646e555b549511d8b991de414f28c28d119a3e8`. Both private and public validators accepted the record schemas; readiness remains blocked. No DCV/logind mutation, package change, or guest repair occurred.

The result does not identify which strict DCV input failed. Preserve this observation. A separate reviewed, read-only diagnostic is required to narrow the failure to a fixed parser-stage enum; do not relax the parser or mutate the guest.
