# Phase 03 Integration Audit

**Verdict:** PASS — all expected runtime and package connections are wired end-to-end; no blockers or orphaned routes. One qualification note: evidence is local macOS arm64 only. Audit used retained artifacts; no tests were rerun.

## Wiring Summary

| Seam | Status | Evidence |
|---|---|---|
| GabbaBoy adapter → LibFuturo public API | WIRED | `synthetic.c` dispatches profile, load, advance, media copy, and import to `gabbaboy_adapter.c`; adapter enforces the selected DMG MBC1 topology and stages complete media before publishing it. |
| Public API → source consumer | WIRED | `gabbaboy_session.c` includes the public LibFuturo header and calls `lf_get_profile`, `lf_get_capability`, `lf_load`, `lf_copy_media`, `lf_import_media`, and `lf_advance`; it does not call private GabbaBoy media functions. The final source CTest log records the battery, refusal, restart, recovery, and oracle-control cases as passed. |
| Consumer → host save/restart flow | WIRED | The harness writes and validates its test-owned envelope, then starts distinct restorer and recovery processes. Retained output records import before guest advance, checkpoint 1→2 continuation, malformed-record zero-import refusals, and recovery of the previous save after an injected pre-rename failure. |
| Source package → relocated installed consumer | WIRED | `relocate-gabbaboy.sh` installs and moves the package, stages only consumer inputs in scratch, configures with the moved prefix, and links the downstream consumer through `libfuturo::libfuturo`. Retained package-resolution and process facts bind the package and executed binary; the child isolation record marks checkout, build, and staging paths unavailable. All 14 installed tests passed. |
| Route evidence → canonical validation | WIRED | `scripts/check.sh` requires the source and installed routes; `ValidateGabbaBoyResults.cmake` validates both reports as a pair and their artifact/test identities. The retained final inventory marks both required rows passed. Report hashes match the qualified source and installed reports. |
| API 8 compatibility route | WIRED | The separate `scripts/check-muhtari-api8.sh` route retains source and installed reports plus required-result rows, both bound to the same final LibFuturo source commit/fingerprint. Its retained evidence records 17/17 CTests passed, including NTSC API 8 and PAL profile consumers. |

No route or key export is orphaned. The active milestone contains one phase; the substantive cross-phase boundary is Phase 03 consuming the public API/package contract established by the earlier GabbaBoy phases, with CGB and API compatibility retained through the installed consumer and canonical checks.

## End-to-End Flows

- **Battery media:** generated MBC1 fixture → source/installed public `lf_load` → 8,192-byte caller-owned `lf_copy_media` with identity and generation → independent full-span oracle → `lf_import_media` before positive advance → literal checkpoint continuation. Refusal and injected wrong-oracle controls fail closed in both routes.
- **Durable host save:** public media copy → host-owned envelope validation and staged replacement → distinct-process reopen → profile/content/media/extent checks before import → restored checkpoint and next progress. Malformed envelopes cause zero imports; the controlled pre-rename failure preserves the selected prior save and acknowledgment, which a fresh process restores.
- **Installed compatibility:** moved installed package → `find_package` consumer using the public header/target → relocated CTest under per-process path denial → package, executable, logs, and route report bound into required-result validation. API 8 compatibility is separately exercised by its source and installed consumer pair.

## Requirements Integration Map

| Requirement | Integration path | Status | Issue |
|---|---|---|---|
| PROFILE-07 | Public profile/capability dispatch → GabbaBoy adapter → source and installed assertions | WIRED | — |
| CONTENT-01 | Public load → exact adapter admission predicate → replacement/refusal matrix and continuation | WIRED | — |
| MEDIA-01 | Public copy → native battery span → independent literal oracle and source/installed report pair | WIRED | Route reports use the validator-approved topology label `mbc1-battery-ram-v1`; consumer assertions check the public API identity `gabbaboy-dmg-mbc1-battery-v1`. The report writers and validator agree, so this is not a broken connection. |
| MEDIA-02 | Public import → adapter identity/extent/pre-advance checks → rejection preservation and failure controls | WIRED | — |
| SAVE-01 | Public copy → test-host save → distinct restorer imports before advance → checkpoint continuation | WIRED | — |
| SAVE-02 | Host envelope identity/shape validation → import only after validation → mutation matrix and zero-import evidence | WIRED | — |
| SAVE-03 | Staged host replacement → injected pre-rename failure → prior save/ack preserved → fresh recovery process | WIRED | Limit is the selected pre-rename failure only. |
| CONS-03 | Source and relocated installed package consumers → paired reports and required-result validator | WIRED | — |
| COMPAT-03 | Canonical local check plus separate API 8 source/installed route | WIRED | — |
| DOC-03 | Public guide/contract and fixture provenance → implementation and qualification boundaries | WIRED | Documentation requirement; no runtime call path is expected. |

**Requirements with no runtime cross-phase wiring:** DOC-03 is documentation and provenance coverage, so it has no runtime call path. The other nine requirements connect implementation, public consumers, package evidence, or compatibility routes.

## Evidence Limits and Remaining Debt

Qualification is for pinned GabbaBoy v0.3.0, generated fixtures, source and relocated-installed consumers, and local Darwin/arm64. Hosted CI, other platforms, hardware, retail games, CGB battery media, RTC catch-up, snapshots, and crash/power-loss durability are not established and are outside this phase's accepted scope. The host envelope is test-only.

The qualification record leaves fallback bookkeeping unresolved: 18 spec-less assumption rows, three descriptor-less prohibition rows, and the DOC-03 fallback projection. These are recorded as remaining planning/traceability debt, not passing evidence and not a broken end-to-end flow. The milestone audit should preserve that distinction.
