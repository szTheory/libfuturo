---
status: complete
phase: 03-browser-qualification-and-linux-ci
source: 03-01-SUMMARY.md, 03-02-SUMMARY.md, 03-03-SUMMARY.md, 03-04-SUMMARY.md, 03-05-SUMMARY.md
updated: 2026-11-10
human_judgment: false
---

## Current Test

[testing complete]

## Tests

### 1. Run the canonical browser proof from committed source
expected: The no-argument command builds, installs and relocates the Emscripten package, serves the final JS/Wasm artifacts, and exercises the installed public consumer in the pinned Chromium build without relying on a dirty source tree.
result: pass
source: automated
coverage_id: 03-05-B1
evidence: Candidate `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, archived-head report under the isolated candidate's `build/browser-package/20261110T215551Z-39240/evidence/`; seven scenarios and relocated-consumer route passed.

### 2. Bind the browser report to source and artifacts
expected: The report and strict validator bind the exact candidate/tree, Muhtari API/profile/configuration, generated fixture, SDK and browser, link settings, JS/Wasm/package digests, scenario inventory and first-attempt results.
result: pass
source: automated
coverage_id: 03-05-B2
evidence: `node tests/browser/qualification.mjs --validate` passed on the actual aggregate; aggregate SHA-256 `abc027be7239a2a0cdf04a003b29145c1328f5490004811ad4ddfa75ea6c4d96`.

### 3. Reject invalid hosted evidence and validate actual CI records
expected: Synthetic controls reject malformed, missing, duplicate, mismatched, skipped, failed and retried evidence; the actual hosted run/job/step/PR/report identities validate together.
result: pass
source: automated
coverage_id: 03-05-B3
evidence: 169 browser qualification, workflow, documentation and hosted-evidence contract tests passed; actual `hosted-evidence.mjs --validate` passed for browser run `42910520359` and native run `42910520712` on the same candidate and PR test-merge identity.

### 4. Keep native acceptance independent and green
expected: The existing native route remains separate from browser qualification and passes locally and in its recurring macOS workflow.
result: pass
source: automated
coverage_id: 03-05-B4
evidence: `./scripts/check.sh` passed 40/40 CTests and 51/51 required rows on local macOS arm64; first-attempt [hosted native run](https://github.com/szTheory/libfuturo/actions/runs/42910520712) passed its canonical step.

### 5. Document the exact browser route and limits
expected: An integrator can find the consumer instructions and understands session-only battery media, supported browser scope, software-audio evidence and unsupported portability/stability claims.
result: pass
source: automated
coverage_id: 03-05-B5
evidence: `docs/browser-host.md`; `node --test tests/browser/browser-docs-contract.test.mjs`; guide links and scope mutation controls pass.

### 6. Measure CI costs before changing the workflow
expected: Queue, setup and canonical execution costs are read from hosted run/job/step records and the aggregate; optimization is recommended only for a measured recurring bottleneck.
result: pass
source: automated
coverage_id: 03-05-B6
evidence: Exact timing observations and the no-change efficiency assessment are in `03-HOSTED-EVIDENCE.md`; no cache, sharding, concurrency or dependency change was justified.

### 7. Preserve unobservable and unsupported boundaries
expected: Branch-protection enforcement and unqualified platforms, hardware audio, persistence and release claims remain explicitly unverified or out of scope.
result: pass
source: automated
coverage_id: 03-05-B7
evidence: `03-HOSTED-EVIDENCE.md`, `03-VERIFICATION.md`, `03-SECURITY.md`; the PR remains draft and unmerged.

## Summary

total: 7
passed: 7
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

No Phase 3 project-owned acceptance gap remains. Branch-rule enforcement and broader target/audio/release claims remain explicitly outside the observable qualified scope. Phase 2's covered-file digest is stale due later source changes and must be refreshed before the overall v1.9 milestone is marked complete.
