---
phase: "04"
slug: "reproducible-installed-consumer"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-01"
---

# Phase 04 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Installed package metadata → downstream CMake consumer | Imported paths must resolve inside the moved prefix or declared toolchain. | Package configs, headers, static archives |
| Generated fixture/save envelope → trusted in-process core and consumer | Test inputs are project-authored and bounded; the selected core remains trusted in-process code. | Generated test media and save bytes |
| Normative text → implementation and conformance assertions | Obligation mapping and independent expected results must keep conformance evidence meaningful. | Public API rules and test assertions |
| CTest/process facts → required-result validator | Missing or incomplete evidence must not become a passing required result. | Test inventory, process status, markers, reports |
| Identity record → integrator | The record identifies observed bytes and profile without claiming authenticity or broader support. | Relative paths, version/profile facts, digests, result references |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-04-01 | Tampering | Exported CMake target/config paths | high | mitigate | The installed libfuturo config directly includes its colocated Nesturbator config, bypassing ambient package redirects; the consumer asserts configs, archives, headers, and resolved dependencies remain under the moved prefix or declared toolchain. Negative controls cover conflicting `nesturbator_DIR` and CMake redirects. `cmake/libfuturoConfig.cmake.in`, `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh` | closed |
| T-04-02 | Denial of Service | Bounded verification and relocation drivers | medium | mitigate | Bounded commands run in dedicated process groups. Timeout and signal handlers TERM/KILL and reap the group, including a late descendant after leader exit. The relocation controls also verify source/build path restoration and scratch cleanup. `scripts/process-tree-cleanup.sh`, `scripts/probe-process-tree-cleanup.sh`, `scripts/check.sh`, `tests/installed-consumer/relocate-consumer.sh` | closed |
| T-04-SC | Tampering | CMake dependency acquisition | high | mitigate | The public source revision is pinned and checked. The installed consumer keeps libfuturo’s Apache license under its own license directory and copies Nesturbator’s separately installed MIT license to its own directory; no new dependency was added. `cmake/NesturbatorProbe.cmake`, `CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh` | closed |
| T-04-03 | Tampering | Consumer save fixture/oracle | medium | mitigate | The consumer generates the fixture from project-authored source, compares against a separate literal oracle, and records digest, provenance, and notice markers. `tests/installed-consumer/nesturbator_save_fixture.h`, `tests/installed-consumer/nesturbator_save_oracle.h`, `tests/installed-consumer/relocate-consumer.sh` | closed |
| T-04-04 | Denial of Service | Writer/restorer child processes | medium | mitigate | Writer/restorer runs are bounded by process-group cleanup and use isolated scratch state, exact result markers, and cleanup checks. `scripts/process-tree-cleanup.sh`, `tests/installed-consumer/relocate-consumer.sh` | closed |
| T-04-05 | Tampering | Obligation index and conformance harness | high | mitigate | Stable obligation IDs map to implementation and assertions; the positive conformance run must pass before isolated negative variants are accepted, and each negative case requires its exact mismatch. `cmake/CheckContract.cmake`, `cmake/ExpectConformanceFailure.cmake`, `tests/conformance.c`, `docs/contract.md` | closed |
| T-04-06 | Information Disclosure | Contract examples and profile documentation | low | accept | The phase plan accepts this low risk: examples use generated public fixtures and documented values; project privacy rules exclude credentials, private saves, and protected content. Reviewed examples and profile docs use generated or documented values. `examples/synthetic/main.c`, `docs/contract.md`, `docs/synthetic-profile.md`, `docs/nesturbator-profile.md` | closed |
| T-04-07 | Tampering | Required-result aggregation | high | mitigate | Controlled missing-registration, missing-report, disabled, failed, skipped, cancelled, and evidence-free cases must be rejected as required proof; the process-group cancellation test verifies cleanup; advisory and unsupported outcomes remain distinct. `cmake/ValidateRequiredResults.cmake`, `scripts/probe-ctest-cancellation.sh`, `scripts/probe-process-tree-cleanup.sh`, `CMakeLists.txt` | closed |
| T-04-08 | Information Disclosure | Identity/result report | medium | mitigate | The canonical route rejects absolute local paths and records relative artifact references and hashes rather than credentials, PII, or save payloads. `scripts/check.sh`, `tests/installed-consumer/relocate-consumer.sh`, `docs/development.md` | closed |
| T-04-09 | Repudiation | Profile/result identity | medium | mitigate | The identity record binds source/worktree, exact upstream revision, toolchain/profile, fixture, installed-file hashes, executable hash, and result references while documenting the evidence limits. `scripts/check.sh`, `docs/development.md` | closed |

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-04-01 | T-04-06 | Low residual disclosure risk is limited to generated public fixtures and documented values; private saves and protected content remain excluded by project policy. | Phase 04 plan decision | 2026-11-01 |

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-01 | 10 | 10 | 0 | Codex (ASVS L1 implementation/evidence review) |

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-11-01

## Security Audit 2026-11-02

| Metric | Count |
|---|---|
| Threats found | 0 |
| Closed | 0 |
| Open | 0 |
