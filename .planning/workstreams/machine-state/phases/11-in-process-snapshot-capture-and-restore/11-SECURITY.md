---
phase: "11"
slug: "in-process-snapshot-capture-and-restore"
status: verified
threats_open: 0
asvs_level: 1
created: "2026-11-05"
---

# Phase 11 — Security

> Threat mitigations for the in-process snapshot contract and its required local evidence route.

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Host caller to LibFuturo snapshot API | Snapshot spans are caller-owned and may be malformed or altered; validation protects state consistency, not authenticity. | Opaque snapshot bytes and public API arguments. |
| LibFuturo adapter to Nesturbator | The selected trusted core receives a bounded native payload after LibFuturo preflight; both execute in the host process. | Native state and adapter continuation fields. |
| Test runner to required-result validator | Local manifests and relocation reports determine whether acceptance evidence counts. | Test status, exact source/core/profile/fixture identity, child status, and installed artifact hashes. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-11-01 | Tampering | Snapshot envelope and native restore path | medium | mitigate | The adapter validates bounded lengths and exact profile/configuration/build/state-format/load-session identity before native load; adapter continuation fields are committed only after native success. Source refusal tests compare the next literal continuation. Evidence: `src/nesturbator_adapter.c`, `tests/nesturbator_session.c`, canonical CTest report. | closed |
| T-11-02 | Tampering | Restore envelope validation and refusal behavior | medium | mitigate | Malformed, truncated, mismatched-content, and corrupted-native payloads are refused; the private test-build counter distinguishes envelope preflight from native restore, and continuation tests verify state preservation. Evidence: `tests/nesturbator_session.c`, `build/check/ctest-results.junit.xml`. | closed |
| T-11-03 | Tampering | Relocated consumer artifact and snapshot report | medium | mitigate | The moved-prefix child runs with a reduced environment and reports exact source/core/profile/configuration/fixture identity, exit status, and archive/executable hashes. Evidence: `tests/installed-consumer/relocate-consumer.sh`, `build/check/relocation-reports/relocate-libfuturo-relocate.vqTGEZ.txt`. | closed |
| T-11-04 | Tampering | Required-result and relocation evidence validator | high | mitigate | Required registration, enabled/executed/passed status, exact markers, child completion, accepted identities, and installed artifact hashes are validated. Negative controls reject missing evidence, wrong fields and hashes, nonzero exit, timeout, and cancellation. Evidence: `cmake/ValidateRequiredResults.cmake`, `build/check/required-results.tsv`, `./scripts/check.sh`. | closed |
| T-11-SC | Tampering | npm/pip/cargo installs | high | mitigate | No npm, pip, or cargo installation was introduced or used in this phase. The existing CMake dependency fetch remains pinned to the accepted Nesturbator revision. | closed (not applicable to this phase) |

The canonical run passed all 33 CTests and validated `required=39 passed=39`. Its relocation report records source commit `f78aed302aac43c525abd640473129e67aef34e0`, the accepted Nesturbator pin, profile, configuration, fixture, child exit, and hashes matching the moved installed artifacts. The report also records `source_worktree=dirty` because pre-existing untracked files were preserved; the committed implementation files were unchanged after the source commit.

## Accepted Risks Log

No additional accepted risks. Snapshot bytes are explicitly not an authentication boundary, and the selected trusted core remains in-process under the accepted project trust model.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-05 | 5 | 5 | 0 | Codex (inline verification) |

## Sign-Off

- [x] All threats have a disposition.
- [x] Accepted risks are documented.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.

**Approval:** verified 2026-11-05

## Security Audit 2026-11-05

| Metric | Count |
|---|---|
| Threats found | 5 |
| Closed | 5 |
| Open | 0 |
