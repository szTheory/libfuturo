---
phase: "04"
status: qualified
source_commit: 22cb22b7340f881cabffe64a4923d67759b22479
platform: Darwin/arm64
---

# Phase 04 — Final Qualification

## Scope

This record qualifies one generated DMG MBC5 type `$1B` cartridge with 32 KiB ROM and 8 KiB battery RAM through the public source and relocated installed consumers. The result is local macOS arm64 software evidence for GabbaBoy v0.3.0; it is not a broad MBC5, hardware, release, or crash-durability claim.

## Bound source and fixture

| Identity | Qualified value |
|---|---|
| LibFuturo source | Commit `22cb22b7340f881cabffe64a4923d67759b22479` |
| Tracked source fingerprint | `sha256:87cfb6871929d25fa053b33c2cc26290fcdff2a915ef38afd5c3a84a506f0859` |
| Target | Darwin / arm64 |
| GabbaBoy core | v0.3.0, revision `a3f3390451f9a893aa47475f15a722ada86daaa6` |
| Profile/configuration | `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` |
| MBC5 media identity | `gabbaboy-dmg-mbc5-battery-v1`, 8,192-byte extent |
| Generated MBC5 fixture | 32,768 bytes, `sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197` |
| Fixture source provenance | `tests/installed-consumer/gabbaboy_mbc5_fixture.h`, `sha256:1dbff902b76a23ab095be219331dc0df872cdbc59aba453f922f77d11dda68d9` |
| Fixture license | Apache-2.0, `sha256:cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30` |

The source report bound the LibFuturo archive (`sha256:af8cd400ec30ce58254025b6ad5dc5c0e399dd76945570da97eaaf61b0cfc8ae`), GabbaBoy archive (`sha256:ae6542e625685b9045a5e9d369b851e5c2e38c10123502f5a3fe99fd6a32aa82`), and source consumer (`sha256:3c5943b0b392f3f1db5f9dd536f95742cb47c66e6d044b8f193926dd288cd563`). The relocated package report bound GabbaBoy v0.3.0 at the same source revision to archive `sha256:83736af4ea59b3adc9905e3a2311684f730a3a3120de615a8b9e96fc9fd6a3dc`.

## Required routes

| Route | Result | Evidence |
|---|---|---|
| MBC5 relocated preflight | Pass | Ran on the exact committed source in a clean clone before the canonical suite. Checkout/build access stayed denied to the consumer; no live path permissions changed. |
| `bash scripts/check.sh` | Pass | 64/64 CTests and 77/77 required evidence rows. Source GabbaBoy route: 17/17; relocated installed route: 16/16. Total CTest time: 302.14 seconds. |
| `bash scripts/check-muhtari-api8.sh` | Pass, after the canonical route | 17/17 API 8 tests; total CTest time 73.58 seconds. Script summary: configure 1s, build 1s, install 0s, CTest 74s (incremental exact-source clone). |

The canonical route retained default-off, ROM-only/MBC1, API 7, existing Muhtari checks, MBC5 save/restart, malformed-envelope refusals, recovery, and source/installed result controls. The installed report records all 16 consumer CTests as passed and the relocated package identity above.

The sequential API 8 route qualified Muhtari v0.12.0 at revision `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` (API 8, ABI 1, behavior 6, state format 1), with `muhtari-ntsc-v2` and `muhtari-pal-v1` profiles. Its source and installed reports bind the same LibFuturo commit and fingerprint. PAL fixture identity is 16,512 bytes, `sha256:783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`.

## Failure diagnosis and retest

The pasted MBC5 consumer compile failure came from the shared dirty CGB rewrite of `gabbaboy_session.c`, which replaced the MBC5 command handler. The exact committed-source clone, which excludes that unrelated experiment, compiled the consumer and passed the relocated preflight and canonical route. The shared worktree was not cleaned or reset, and its checkout/build permissions were not changed.

An earlier API 8 attempt hit slow GitHub transfer/DNS failures during the API 7 package-mode configure and timed out three contract tests. After a short GitHub connectivity preflight, the three timed-out checks passed individually (21s, 3s, and 15s); the complete sequential API 8 route then passed all 17 tests. No product change or CI change was made for the transient network/contention failure.

## Limits and deferred evidence

Qualification is limited to this generated fixture, the selected GabbaBoy v0.3.0 pin, local Darwin/arm64, and orderly save replacement including the injected pre-rename failure. Other MBC5 topologies, rumble, CGB battery media, RTC, snapshots, retail-game or physical-hardware accuracy, other platforms, hosted CI, crash/power-loss durability, a public save format, release, and publication are not qualified. No CI optimization was established by the measured local timings.
