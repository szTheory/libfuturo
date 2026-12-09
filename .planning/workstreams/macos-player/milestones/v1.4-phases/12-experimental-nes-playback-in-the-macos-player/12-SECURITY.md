---
phase: "12"
slug: experimental-nes-playback-in-the-macos-player
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-07"
---

# Phase 12 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|---|---|---|
| Released package to native build | External package and receipt become native code only after digest, identity, architecture and path checks. | Provider archive and metadata |
| Local content to core session | Selected file bytes pass regular-file, size and profile validation before the in-process core receives them. | User-selected game content |
| Core session to AppKit/audio | The serial session validates core results and owns media before host callbacks. | Frames, audio and input state |
| Experimental bundle to Applications | Only the qualified signed candidate may replace the local app after a late process check. | App bundle and notices |
| Product/evidence to consumers | Support and diagnostic claims must reflect measured behavior and avoid user paths and ROM bytes. | UI, docs and sanitized test evidence |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|---|---|---|---|---|---|---|
| T-12-01 | Tampering | Combined SDK and installed imports | high | mitigate | Hash the private archive before extraction; validate members, architecture and imported paths. `cmake/NesturbatorReleasePackage.cmake`; relocated consumer checks. | closed |
| T-12-02 | Denial of service | Content read and native media | high | mitigate | Bound file reads, validate exact profile and frame results, guard stride arithmetic and cap PCM. `LFContentReader.m`, `LFHostSession.m`; native tests. | closed |
| T-12-03 | Elevation of privilege | In-process core | medium | mitigate | Load only the explicitly enabled, exact static provider and serialize guest access; document that the in-process core can still affect its host. `src/macos-host`; `docs/nesturbator-profile.md`. | closed |
| T-12-04 | Tampering | Experimental build and packaging | high | mitigate | Use dedicated experimental outputs, validate executable/notices and refuse the canonical release packaging path. `scripts/check-macos-player.sh`. | closed |
| T-12-05 | Denial of service | Reader and admission | high | mitigate | Enforce regular-file and 64 MiB limits before allocation; recheck identity and extent. Boundary tests cover below, at and above the limit. | closed |
| T-12-06 | Information disclosure | Alerts, title and evidence | medium | mitigate | Use fixed error copy, limit title display to a successful basename and test private-path sentinels. | closed |
| T-12-07 | Tampering | Session replacement | medium | mitigate | Drain prior sessions, clear frame/input state and fence stale callbacks before retry. Native recovery tests pass. | closed |
| T-12-08 | Tampering | Input mapping and console controls | medium | mitigate | Apply profile-owned mapping, release held input on focus/lifecycle changes and guard profile-specific commands. | closed |
| T-12-09 | Tampering | Local app update | high | mitigate | Validate old/new bundles; recheck the exact executable immediately before replacement; test late-active deferral and rollback; read back installed signature. | closed |
| T-12-10 | Information disclosure | App resources and evidence | medium | mitigate | Enforce exact product inventory, verify notices, and keep user paths and game bytes out of retained evidence. | closed |
| T-12-11 | Spoofing | Guide and support claims | medium | mitigate | Identify the exact experimental profile/package and distinguish published receipt checks from measured LibFuturo behavior. | closed |
| T-12-12 | Tampering | Release archive and receipt | high | mitigate | Validate receipt schema, source, asset and rights bindings; verify pinned hashes before import. | closed |
| T-12-13 | Tampering | Relocated SDK consumer | high | mitigate | Revalidate colocated receipt, archive and config digests; relocated tests reject substitutions and stale paths. | closed |
| T-12-14 | Tampering | Local app replacement | high | mitigate | Recheck process activity after staging; isolate late-active and post-backup rollback cases; compare installed bundle to candidate. | closed |
| T-12-15 | Information disclosure | App, errors and evidence | medium | mitigate | Exclude ROM/test resources from the bundle; sanitize errors and retain generated-fixture identities only. | closed |
| T-12-16 | Spoofing | Attestation and qualification claims | medium | mitigate | Record upstream attestations, local verification, consumer behavior and host qualification separately. | closed |
| T-12-SC | Tampering | Dependency installation | low | accept | Use only the exact reviewed provider archive and existing pinned cores; add no registry dependencies. | closed |

*Status: closed; no threats remain open at or above the high blocking threshold.*

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---|---|---|---|---|
| AR-12-01 | T-12-03 | The accepted architecture links the selected core in process. A core fault can affect its player host; this is not crash isolation. | Project architecture decision | 2026-12-07 |
| AR-12-02 | T-12-SC | The phase plan explicitly accepts use of the reviewed archive and existing pinned cores and adds no registry dependency. | Phase plan disposition | 2026-12-06 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|---|---:|---:|---:|---|
| 2026-12-07 | 17 | 17 | 0 | GSD security auditor |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

## Final source audit

The final-state audit returned **SECURED**: all 17 declared threats are closed at the configured high blocking threshold, with no unregistered threat flags. The audit checked the exact v0.1.20 package/receipt route, bounded cartridge and media handling, path-free error/evidence behavior, and the final process check plus guarded installer rollback. It was cross-checked against the final package-consumer evidence, 39/39 host-capable native suite, 14/14 installer controls, and the exact installed-bundle readback. Residual in-process core failure risk and missing NES save persistence remain explicit product limits.

**Approval:** verified 2026-12-07
