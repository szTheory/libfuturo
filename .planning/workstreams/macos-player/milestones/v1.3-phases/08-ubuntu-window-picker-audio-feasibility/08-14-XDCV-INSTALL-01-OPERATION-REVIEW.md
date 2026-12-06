# Phase 8 D8-17 Xdcv Package Operation Review

**Current status: PENDING INDEPENDENT REVIEW; NOT DISPATCHED.** This review binds one already-authorized package-only operation to the current Phase 8 helper, installer, target, diagnostic, and fresh policy reconciliation. The package, policy, target, and SSH boundaries remain fixed.

The earlier review was correctly blocked while the machine role could not read the deployed template. D8-18 is now complete: its temporary read-only policy was installed and read back exactly, and the separately reviewed Roles Anywhere reconciliation returned `exact`. The old blocked reconciliation remains immutable. No package or guest change has occurred.

## Exact operation

Only after independent review passes and the helper's five-minute freshness checks still pass, run exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-follow-up-01
```

The helper requires the existing 08-13 exact SSH grant review, the immutable Xdcv diagnostic proving `nice-xdcv` is missing, and a fresh exact Roles Anywhere follow-up-02 reconciliation. It checks reconciliation age before its one-shot reservation and again immediately before fresh SSH preflight. If the first check is stale or mismatched, it stops before reserving. If the second check is stale, the marker is already consumed; the helper writes a blocked result and stops before EIC or SSH. Any later preflight or guest blocker also consumes the operation; do not retry it.

After reservation, it performs a fresh Roles Anywhere preflight for the original VM, including current target binding, EC2 health, and SSM heartbeat. It then pushes a temporary ED25519 public key through EC2 Instance Connect and uses the existing `AWS-StartSSHSession` document. It emits only fixed status values and validated version/hash fields; it never opens a general shell or local GUI. The package path does not use SSM Run Command and makes no IAM or CloudFormation write.

On the guest, the installer requires Ubuntu 24.04 x86_64 and reads the installed `nice-dcv-server` release. It derives the matching official versioned archive, verifies the vendor `.sha256sum`, selects one AMD64 Ubuntu 24.04 `nice-xdcv` package, and inspects its control archive and payload. Apt simulation must contain exactly one install action for `nice-xdcv`; installation uses only the local `.deb` with downloads, recommendations, upgrades, and removals disabled. It performs no apt index refresh. It verifies package state and checks the Xorg hash, dpkg diversion state, and GDM/DCV active/enabled state are unchanged. The same SSH session then performs only the strict read-only readiness inspection and writes separate immutable package and readiness records.

## Fixed evidence and gates

| Evidence | SHA-256 | Required interpretation |
|---|---|---|
| Plan 08-14 | `c1b1bb75fdb3eb810b1deadc0d98cf069a66c35f43587dbb665946e37a7b1db0` | D8-17 package-only scope and D8-18 exact readback/freshness gates |
| Phase 8 context | `b6727d7b181a4ba0620ed12711e83907c9224fff3496f8b928cb0b40df1a9b0c` | Accepted same-VM scope and no-repeat-SSO boundary |
| D8-18 policy operation | `7e5512e42aad06a97732619e47d54275bcda1cc16a2144acfde1d7299979ac9c` | Temporary physical-stack/AgentRole read scope and completed one-time sync |
| D8-18 policy review result | `b9178f1a6908309f5f11b95e9a50efa496d4317d8762a1ea6da861b748d28a7d` | Exact policy/template/output readback succeeded; sync is complete |
| Reconciliation follow-up operation review | `a69434430ae378afaef82790fb0b367d6d260de362e84196ea4164134022e5f8` | Fixed one-shot Roles Anywhere read-only path passed independent review |
| Reconciliation follow-up 01 | `67971620622554e02ac5d7fe2bdd9dadfa64d3b23aa1bab76b2e5f5437d39f53` | Exact at observation time, but stale now; not accepted by this install review |
| Reconciliation follow-up 02 operation review | `4dd1f64edc971b7cb7a1b2c50b9c239497a141574f05aa1d55a7bcfefe5a81c1` | Must pass before the one fresh read; its immutable result must be exact at the install gates |
| Earlier blocked v2 reconciliation | `57a86c769cd9681d4a357a159012a01f7b0ed60dbb23f0032b34a77ab7baf967` | Preserved historical blocker; not used as authorization |
| Existing 08-13 grant review | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` | Exact same-VM SSH grant; no new access permission |
| Xdcv diagnostic follow-up 01 | `d7d80ea4ba281752f0a4413b66398627a0052bec2ca23d8484a08eabbc38ff85` | `nice-xdcv` package record and executable are missing |
| Readiness follow-up 03 | `5bcb55e0e5056cc2a8c1b971dfab02640b9bd48ab3c065fce34119d8acbf9c37` | Immutable result blocked only at virtual-session Xdcv support |
| Preflight used by diagnostic 01 | `eab308077d87c2036bc5c609ed63ba9f4de43a8da49ae7cefc72622dac70cd7e` | Historical diagnostic preflight only; operation requires fresh preflight |

The package evidence, `.started` marker, fresh install preflight, and post-install readiness paths were confirmed absent before this review. No later guest operation has been run. Follow-up 01 is historical only because its five-minute window elapsed before review completed. The separately reviewed follow-up-02 read must produce `status=exact`; the install command accepts only that record and checks its age immediately before reservation and again immediately before SSH preflight. A stale first gate stops before reservation; a stale second gate consumes the install marker but stops before EIC/SSH, with a sanitized blocked result.

## Source binding

| File | SHA-256 |
|---|---|
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `43b28586e81c38cac40907cdf2a5927c3a5f4dba7d4190d6fe07e77c745adc23` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `157dfb3fb28eccbf5c4fcd55310de344836b1eb1d7419fdfba18675f4a374a70` |
| `tests/ubuntu-desktop-feasibility/check-runner-safety.sh` | `62ed05346d19f6cbc5ad3aa0509e650fff14be406cd4e2dbe7e86334e2f68d6d` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `94eb9b0d6ff19db808c11657fcc6d127f50886f363dd8d6d7824e6f518640424` |
| `tests/ubuntu-desktop-feasibility/session-unlock.py` | `d1220139063a74efcb02f2d646f8312f16cc1d34ddb0340b2e0e98b4064ffde6` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `57937edbbeb3045964901de34fd83c81adef72d135eff286805a4e4b5a670e1a` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `77adbbd4805270ccfb0cc2580b4bc0a205b9a7a50acea229c1ec8acbe4057aa3` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/tests/test_phase8_ssh.py` | `8c12cf7b952cf3d3cac10901c9cf4ac51d9785d3f7b8904010363a0b06d327d9` |
| `../aws-personal/tests/test_phase8_recovery.py` | `660bd37ca9ad7e6a5f7b8eae89c77c1889413b672a345fd0f36ebb897ce0fe5f` |
| `../aws-personal/tests/test_phase8_delivery_readonly.py` | `26de939935db018a5f838c7a42156b25940b5f90516ce3579ffb3ab492df970e` |
| `../aws-personal/infra/libfuturo-user-data.sh` | `afa1a1d9c18f565b5af96a4a396eae46f44bddd47c51c931de307866335fb191` |
| `../aws-personal/infra/libfuturo-image-builder-component.json` | `98a9df13ffb73a40913221c9e5e4e04901f3658dad7994abcca0bcaadfdf6090` |
| `../aws-personal/infra/libfuturo-image-recipe.json` | `51edfa34352c49ccf4b8838eedc65a36accc7e9c8985ae59b36d479ae42ac405` |
| `../aws-personal/infra/libfuturo-launch-template-data.json` | `41a9b6e5d7534bd3625c78fef9280eac1a78ceae9ee51f3c8f9ca1f2d9779550` |
| `../aws-personal/scripts/check-libfuturo-runtime-image.py` | `c7a87b8e5b3cb53f6abfa6e38f8b8247e48d4a6c72229200f00e6b60d8f7fd14` |

## Local checks

- `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py`: 7 tests passed.
- `../aws-personal/tests/test_phase8_ssh.py`: 48 tests passed, including fresh reconciliation timing, one-shot refusal, and exact-source guards.
- `../aws-personal/tests/test_phase8_recovery.py`: 13 tests passed.
- `../aws-personal/tests/test_phase8_delivery_readonly.py`: 13 tests passed.
- `../aws-personal/scripts/check-libfuturo-runtime-image.py` passed; `bash -n ../aws-personal/infra/libfuturo-user-data.sh` passed.
- `scripts/check-ubuntu-desktop-feasibility.py --preflight` passed offline with `aws_called=false`, `network_used=false`, and `gui_launched=false`; generated document size remains below CloudFormation's inline limit.

The installer was previously checked against official Amazon DCV package contents and checksum metadata as a package-structure fixture. The live guest operation independently derives and verifies the archive matching that guest's installed server version; the old fixture version is not treated as live VM state.

## Boundaries

Only the approved matching `nice-xdcv` package may be added on the original Ubuntu VM. Do not use `apt-get update`, add dependencies, alter Xorg or dpkg diversions, restart services, change sessions, reboot, invoke SSM Run Command, perform a native probe, or use local GUI/full-screen automation. Stop before installation if package identity, server-matched archive, exact apt plan, or desktop invariants do not match. After installation, D8-17 requires fresh readiness and a separately reviewed readiness-bound native operation before any Phase 8 native probe.
