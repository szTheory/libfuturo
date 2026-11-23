---
phase: 10-api-7-web-package-and-relocated-consumer
status: secured
reviewed: 2026-11-21T07:07:29Z
threats_open: 0
---

# Phase 10 Security Review

The plans did not include a formal threat register, so this review maps threats from the phase boundaries and evidence claims. The final focused audit closed T-10-06. This is a source and evidence review, not a security attestation.

| Threat | Severity | Disposition | Evidence |
|---|---|---|---|
| Substituted SDK, core, or colocated package | High | Closed | The route checks the digest-pinned SDK, exact Muhtari source/API identity, and installed package archive locations. [Package route](../../../../../../scripts/check-browser-package.sh), [core probe](../../../../../../cmake/MuhtariProbe.cmake), [installed config](../../../../../../cmake/libfuturoWebConfig.cmake.in) |
| Relocated consumer reads checkout, build, or staging paths | High | Closed | The API 7 consumer runs in a separate container with those paths unmounted and verifies actual relocated header/archive paths. [API 7 consumer runner](../../../../../../scripts/check-browser-api7-consumer.sh) |
| Wrong profile or unsupported capability passes API 7 | Medium | Closed | API 7 identity, generated fixture and PCM oracles, refusal controls, capability boundaries, and relocation evidence are checked both by the route and hosted validator. [API 7 consumer](../../../../../../tests/installed-consumer/api7-web-consumer/CMakeLists.txt), [hosted validator](../../../../../../tests/browser/hosted-evidence.mjs) |
| Local evidence is misattributed to another source or workspace | Medium | Closed | The snapshot excludes unrelated planning/build files, and the canonical report binds each child report to one source revision/tree and runner. Local synthetic evidence remains separate from hosted status. [Snapshot route](../../../../../../scripts/check-browser-host-worktree.sh), [canonical report](evidence/10-final-route.md) |
| Unauthorized hosted ref or workflow passes validation | High | Closed | The validator requires the configured repository/workflow, `main`-target PR merge ref, main push/manual ref, main merge queue, first attempt, successful job/step, exact source, and report runner identity. [Hosted-ref evidence](evidence/10-hosted-ref-policy.md) |
| API 8 evidence is mistaken for the combined API 7/API 8 hosted route | Medium | Closed | The validator requires API 7, API 8 consumer, qualification, and canonical reports from the same run/ref/workflow/job/attempt/source. It checks each report digest, API 8 package equality with the qualification aggregate, API 7 fixture/oracles and isolation, and the full scenario projection. The canonical job log emits the sanitized reports in bounded markers. [Hosted validator](../../../../../../tests/browser/hosted-evidence.mjs), [contract tests](../../../../../../tests/browser/hosted-evidence-contract.test.mjs) |
| Canonical route retries or reclassifies the stopped Firefox v2.2 attempt | Medium | Closed | Firefox remains behind an explicit opt-in branch; the canonical report and hosted validator require the historical one-attempt, zero-retry stop. [Firefox route and contracts](../../../../../../scripts/check-browser-package.sh) |

**Remaining external limits:** no hosted workflow was dispatched; the local Linux/amd64 route ran under emulation on macOS arm64. Hardware, publication, tags, and releases remain unrun and unauthorized by this review.

**Verification:** 61 hosted-evidence contract cases, 7 browser workflow contract cases, 332 focused browser docs/hosted/profile/qualification cases, syntax checks, `git diff --check`, independent code review, and adversarial review. The preserved canonical API 7/API 8 route remains the earlier local snapshot and was not rerun for hosted-report binding changes.
