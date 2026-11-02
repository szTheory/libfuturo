---
phase: 06
slug: durable-muhtari-progress-and-verification
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-02"
---

# Phase 06 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Host consumer → installed libfuturo → in-process Muhtari | The host supplies content, configuration, media identities, and bounded buffers to trusted in-process core code. | Content bytes, selectors, media bytes, progress |
| Relocated consumer → local filesystem | Test-only save files and reports cross a moved installation boundary. | Bounded fixture and save files, relative artifact identities, hashes |
| Test report → required-result validator | Reports are untrusted input and cannot establish success without matching route, status, marker, source pin, and installed artifact identities. | Structured result fields and paths |
| Existing caller → configuration-aware discovery API | Fixed in-repository selectors select profile metadata and capability results. | Configuration selector |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-06-01 | Tampering | Muhtari media import | medium | mitigate | Validate layout, exact extent, topology, identity, loaded state, configuration, and pre-advance timing before copying into core-owned storage. | closed |
| T-06-02 | Tampering | Installed save fixture and consumer | medium | mitigate | Stage the pinned MIT fixture under ignored build output; verify its digest and compare all 34,816 bytes with independent literal expectations. | closed |
| T-06-03 | Denial of Service | `lf_copy_media` destination sizing | medium | mitigate | Check native extent, adapter state, and caller capacity before copying; reject invalid requests without guest mutation. | closed |
| T-06-SC | Tampering | Muhtari dependency source | high | mitigate | Keep the exact declared CMake source pin; reject overrides and verify origin, revision, and clean fetched tree. No package-manager install task or new dependency was added. | closed |
| T-06-04 | Tampering | Save envelope decoding and import | high | mitigate | Bound file reads; validate framing, every content/configuration/media identity, exact extent, loaded state, and pre-advance state before import; verify rejected inputs leave the full live span unchanged. | closed |
| T-06-05 | Tampering | Same-directory save staging and rename | medium | mitigate | Inject a partial pre-rename write, compare the prior committed file and acknowledgment exactly, check staging cleanup, and restore the prior save in a distinct process. | closed |
| T-06-06 | Information Disclosure | Relocation failure diagnostics | low | mitigate | Emit stable diagnostic labels without original absolute paths; reports use relative artifact names and hashes and never expose raw battery bytes. | closed |
| T-06-07 | Tampering | Required-result evidence | high | mitigate | Require distinct session and save rows, current child outcomes, exact proof markers, source pin, fixture identity, and matching installed artifact identities; fail missing or unsuccessful evidence. | closed |
| T-06-08 | Tampering | Save-oracle negative control | medium | mitigate | Run the normal comparison first, then require the same comparator to return the exact expected mismatch and exit status for altered expectations. | closed |
| T-06-09 | Denial of Service | Canonical result inventory | low | mitigate | Bound test and relocation execution and distinguish missing, skipped, failed, cancelled, and unsupported results without a green fallback. | closed |
| T-06-10 | Tampering | Existing profile and capability callers | low | mitigate | Pass the null selector explicitly at each default-path caller and retain the existing conformance, boundary, and installed-consumer assertions. | closed |
| T-06-11 | Denial of Service | Configuration-aware public query callers | low | accept | In-repository callers use fixed profile identifiers and do not pass external data; unknown selectors are rejected by the API tracer. | closed |

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-06-01 | T-06-11 | Fixed in-repository profile identifiers are not external input, and unknown selectors are rejected by the public API tracer. This is the explicit `accept` disposition in the Phase 06 plan. | Maintainer-authorized Phase 06 execution of the 06-04 plan | 2026-11-02 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-02 | 12 | 12 | 0 | GSD security auditor and orchestrator after remediation |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-02
