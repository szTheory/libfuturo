---
phase: "04"
status: qualified
source_commit: 58dafe9d7670d925b8e629aa6c6c6d7b8df498a2
platform: Darwin/arm64
---

# Phase 04 — Final Qualification

## Scope

This record qualifies one generated DMG MBC5 type `$1B` cartridge with 32 KiB ROM and 8 KiB battery RAM through the public source and relocated installed consumers. The result is local macOS arm64 software evidence for GabbaBoy v0.3.0; it is not a broad MBC5, hardware, release, or crash-durability claim.

## Bound source and fixture

| Identity | Qualified value |
|---|---|
| LibFuturo source | Commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2` |
| Tracked source fingerprint | `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76` |
| Target | Darwin / arm64 |
| GabbaBoy core | v0.3.0, revision `a3f3390451f9a893aa47475f15a722ada86daaa6` |
| Profile/configuration | `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` |
| MBC5 media identity | `gabbaboy-dmg-mbc5-battery-v1`, 8,192-byte extent |
| Generated MBC5 fixture | 32,768 bytes, `sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197` |
| Fixture source provenance | `tests/installed-consumer/gabbaboy_mbc5_fixture.h`, `sha256:1dbff902b76a23ab095be219331dc0df872cdbc59aba453f922f77d11dda68d9` |
| Fixture license | Apache-2.0, `sha256:cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30` |

The final source report bound the LibFuturo archive (`sha256:f83495cee0f08be5390c0b53110cc6dba8ebd4ea5d43f46a3e1a3a86a85643f3`), GabbaBoy archive (`sha256:ae6542e625685b9045a5e9d369b851e5c2e38c10123502f5a3fe99fd6a32aa82`), and source consumer (`sha256:cb01567df8235300fc65f4cf4937fdd79b46fab76233d8bbdb0047191198fef7`). The relocated package report bound the same source commit and fixture to the installed GabbaBoy archive (`sha256:3050670f138fc261b8d962ceb695c1277f9d89ee31ca735df5aab9fd03c217c8`) and consumer (`sha256:17cfd1f31fa80494af1f7c0ea6cdf6906c35bdcd9c6eea4e25c6846af3d8eb4d`).

## Required routes

| Route | Result | Evidence |
|---|---|---|
| MBC5 relocated preflight | Pass | Exact committed source; media and save/restart cases passed with checkout/build denied to the downstream consumer. No live path permissions changed. |
| `bash scripts/check.sh` | Pass | 64/64 CTests and 77/77 required evidence rows. Source GabbaBoy route: 17/17; relocated installed route: 16/16, including all five MBC5 installed cases. Total CTest time: 373.18 seconds. |
| `bash scripts/check-muhtari-api8.sh` | Pass, after the canonical route | 17/17 API 8 tests; total CTest time 107.66 seconds. Script summary: configure 2s, build 2s, install 0s, CTest 108s. |

Both final reports bind commit `58dafe9d7670d925b8e629aa6c6c6d7b8df498a2` and fingerprint `sha256:d97b456a32bf3d315c09702679729607dd6bb09798c07b988e85a73b574bff76`. Machine evidence is under the exact-source clone's `build/check/source-route.report`, `build/check/relocation-reports/libfuturo-gabbaboy-relocate.1870BqlB/installed-route.report`, and `build/muhtari-api8/evidence/api8-20261115T013226Z-88890/installed-route.report`.

The canonical route retained default-off, ROM-only/MBC1, API 7, existing Muhtari checks, MBC5 save/restart, malformed-envelope refusals, recovery, and source/installed result controls. The installed report records all 16 consumer CTests as passed and the relocated package identity above.

The sequential API 8 route qualified Muhtari v0.12.0 at revision `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` (API 8, ABI 1, behavior 6, state format 1), with `muhtari-ntsc-v2` and `muhtari-pal-v1` profiles. Its installed report binds the same LibFuturo commit and fingerprint. PAL fixture identity is 16,512 bytes, `sha256:783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`.

## Failure diagnosis and retest

Two distinct failures were diagnosed from retained logs. The earlier source compile error (`GABBABOY_BATTERY_EXTENT` undeclared) was from the shared dirty CGB rewrite of `gabbaboy_session.c`, which had removed MBC5 save handlers. The later relocated-consumer compile failure was because the older relocation script snapshot did not stage `gabbaboy_mbc5_fixture.h`; commits `2fa82cf` and `590ade0` added both required MBC5 headers and an early staging check. The current exact committed source compiled and passed its relocated preflight and canonical installed route. The shared worktree was not cleaned or reset, and its checkout/build permissions were not changed.

After the security audit found source-test scratch directories lacked explicit owner-only modes, commit `58dafe9` made both newly created directories mode `0700`. The direct runtime probe observed `scratch_root_mode=700 storage_mode=700`; the four focused source save/recovery CTests, exact-source contract check, short relocated preflight, full canonical check, and API 8 regression all passed afterward. The security auditor closed all nine unique planned threats, and the code review is clean.

An earlier API 8 attempt hit slow GitHub transfer/DNS failures during the API 7 package-mode configure and timed out three contract tests. After a short GitHub connectivity preflight, the three timed-out checks passed individually (21s, 3s, and 15s); the complete sequential API 8 route then passed all 17 tests. No product change or CI change was made for the transient network/contention failure.

## Limits and deferred evidence

Qualification is limited to this generated fixture, the selected GabbaBoy v0.3.0 pin, local Darwin/arm64, and orderly save replacement including the injected pre-rename failure. Other MBC5 topologies, rumble, CGB battery media, RTC, snapshots, retail-game or physical-hardware accuracy, other platforms, hosted CI, crash/power-loss durability, a public save format, release, and publication are not qualified. No CI optimization was established by the measured local timings.
