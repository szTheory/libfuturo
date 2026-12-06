# Phase 8 Plan 08-14 Readiness Follow-up 02 Operation Review

**Status: APPROVED AND COMPLETED. ONE READ-ONLY SSH OBSERVATION; NO GUEST CHANGE.**

## Purpose

The approved diagnostic-02 observation isolated the strict DCV parser mismatch to a quoted session ID. The parser now accepts only a balanced single- or double-quoted ID whose contents already satisfy the strict `[A-Za-z0-9_-]{1,64}` rule. Tests also preserve refusal for malformed and unmatched quoted IDs. This operation gathers a new readiness snapshot without overwriting the earlier blocked readiness evidence.

## Exact proposed operation

After independent review of this record, the current plan, and all source hashes below, run the private helper exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --session-readiness-follow-up-02
```

The route verifies the pinned 08-13 policy review, atomically creates a distinct `.started` marker before any cloud request, performs a fresh Roles Anywhere target/EC2-health/SSM-heartbeat/version preflight to a new evidence path, pushes one ephemeral EIC key to the already-bound Ubuntu instance, and opens one SSH session through the reviewed `AWS-StartSSHSession` document. The remote command embeds the reviewed `session-unlock.py` and `session-recovery.py` sources and invokes only `inspect_readiness()`, whose DCV/logind/Xdcv observations are read-only. It records only the strict fixed readiness schema: status/blocker, bounded counts, owner/client/session/lock/display/Xdcv categories, branch, and timestamp. It never persists session IDs, usernames, display strings, raw command output, keys, account values, or target identity.

The marker is exclusive-create with no-follow where supported, mode `0600`, and file/directory fsync. It remains after any result or interruption; repeated/concurrent calls stop locally before AWS/SSH. The separate preflight and readiness writers reject overwrite. An invalid pin, unavailable credentials, unhealthy/stale preflight, key-push/transport/schema failure, or blocked readiness stops without guest mutation. A `ready` result only enables preparation of Task 3's separate, reviewed operation; it does not authorize session creation/closure, locking, package installation, service changes, or the native probe.

## Preconditions and limits

- The 08-13 operation review remains pinned at SHA-256 `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`.
- No intervening IAM/CloudFormation write or unresolved update is known. This route cannot detect out-of-band policy changes since that readback; stop if such drift is known or uncertain. AWS still enforces current authorization at EIC/SSM request time.
- The read-only diagnostic-02 result and marker are preserved. The readiness follow-up uses separate preflight/readiness/marker paths; it cannot overwrite the initial readiness record or diagnostic records.
- Roles Anywhere is used; no administrator SSO login or permission change is required.
- Local checks passed: recovery self-test; 10 readiness/privacy tests including accepted/rejected quote variants; 28 private SSH helper tests including atomic marker, immutable evidence, fixed-path, and no-retry controls; AST parsing of five modules; whitespace checks for both repositories.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `00a3e85413732965b595e9115663af9efcf4a5f5515ef78432da70381ea51786` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `../aws-personal/tests/test_phase8_ssh.py` | `53fefba8bfd082468e81c9233aa6af930aa2046b944417476b7435c32364611d` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `897a527d22a025deaada01ff242ed0b707700e9b3f4141a882fdc06dbd1581ce` |
| `tests/ubuntu-desktop-feasibility/session-unlock.py` | `d1220139063a74efcb02f2d646f8312f16cc1d34ddb0340b2e0e98b4064ffde6` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `e619d7ed166e721aab906443875b20e09d9fd64b583b0960cccd6f6e6bb262d7` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `2f792959c96547ec11b1cbf60f4706f2c162cfc2a8b549130e7fb5692d608813` |
| `08-14-PLAN.md` | `9535a1310a0e6ad541228d1931b9ccb3bca832fbc5ff32f48e8eabde5654f14f` |

## Independent review result

The implementation reviewer confirmed all exact source hashes match, and that the parser accepts only balanced single/double quotes around the original bounded ID alphabet, with malformed, unmatched, and mismatched quotes rejected. It verified the one-shot marker precedes preflight/network activity, separate paths are immutable, remote execution is limited to `inspect_readiness()`, and a `ready` result cannot authorize Task 3 mutation. The plan/operation reviewer independently recomputed the source/plan hashes, confirmed the same gate order and no-mutation boundary, and verified the explicit mismatched-quote regression case. Neither reviewer ran AWS, SSH, or guest operations.

## Result

The command ran once at `2026-12-05T06:43:03Z`. The fresh Roles Anywhere preflight was ready. The remote strict readiness record remained blocked with `dcv_inventory_invalid` and `candidate_branch=stop`; no guest or infrastructure mutation occurred and no administrator SSO login was used. The preflight/readiness evidence validate at the separate follow-up paths, and the one-shot marker remains. The new observation does not select a session branch or authorize a guest change. A further read-only parser-stage observation is needed to isolate why strict DCV inventory remains invalid after the quoted-ID compatibility fix.

