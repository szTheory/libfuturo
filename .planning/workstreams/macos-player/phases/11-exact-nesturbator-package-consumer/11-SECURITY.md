---
phase: "11"
slug: "exact-nesturbator-package-consumer"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-12-06"
---

# Phase 11 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| GitHub asset to local acquisition | HTTPS release asset and optional attestation metadata enter private run scratch. | ZIP bytes, attestation result |
| Checked package to build/install | Digest-checked package config, headers, native archive, and notices are evaluated and installed. | CMake config, native code, licenses |
| Moved prefix to fresh consumer | Installed package metadata and static archives are resolved by an isolated consumer. | CMake lookup, archive paths, generated cartridge |
| Run scratch to durable evidence | Sanitized identity and result fields are published after the route succeeds. | Digests, profile and test outcomes |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-11-01 | Tampering | Download and extraction | high | mitigate | Pin the HTTPS asset, check its size and digest before extraction, verify the copied archive, and require the reviewed exact package layout. `cmake/NesturbatorReleasePackage.cmake`; `scripts/check-nesturbator-package.sh`. | closed |
| T-11-02 | Spoofing | Package selection and imported targets | high | mitigate | Require exact version, profile, architecture, file digests, and colocated imported targets; mismatch controls reject substitutions and foreign targets. `cmake/NesturbatorReleasePackage.cmake`; `cmake/libfuturoConfig.cmake.in`; consumer refusal checks. | closed |
| T-11-03 | Tampering | Relocated consumer and stale-path fallback | high | mitigate | Move the prefix, deny checkout/build/original-stage access to the consumer, and verify stale-path refusal. `scripts/check-nesturbator-package.sh`; `tests/installed-consumer/nesturbator-package/`. | closed |
| T-11-04 | Information disclosure | Fixture and evidence | medium | mitigate | Generate the licensed cartridge in memory, allowlist evidence fields, and clean run-owned scratch. `tests/installed-consumer/nesturbator-package/session.c`; evidence writer and cleanup in `scripts/check-nesturbator-package.sh`. | closed |
| T-11-05 | Repudiation | Experimental evidence | medium | mitigate | Bind the package, source revision, installed archives, consumer, fixture, and profile; record absent receipt and attestation without claiming formal support. `scripts/check-nesturbator-package.sh`; `evidence/exact-package-consumer.json`. | closed |
| T-11-06 | Denial of service | Download/build/consumer subprocesses | medium | mitigate | Apply finite stage limits, process-tree cleanup, private scratch, bounded content, and one-frame work requests. `scripts/check-nesturbator-package.sh`; `tests/installed-consumer/nesturbator-package/session.c`. | closed |
| T-11-07 | Elevation of privilege | Native library linked in process | medium | accept | The exact digest-pinned library is trusted native input under LibFuturo's selected in-process core model. A core fault can affect the consumer process; this integration does not claim crash isolation. | closed |
| T-11-SC | Tampering | Dependency acquisition | high | mitigate | No npm, pip, or Cargo installation is required. The exact ZIP preflight and native import checks govern the external artifact. `cmake/NesturbatorReleasePackage.cmake`. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*  
*Severity: critical > high > medium > low — only open threats at or above `workflow.security_block_on=high` count toward `threats_open`.*

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-11-01 | T-11-07 | The approved deployment links this exact selected core in-process. A native core failure can affect its host; crash isolation is deferred and no sandbox claim is made. | Maintainer-approved project architecture | 2026-12-06 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-06 | 8 | 8 | 0 | Codex, ASVS L1 mitigation check |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-06
