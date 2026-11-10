---
phase: 03
review_type: code
scope: Plans 03-01 through 03-05 implementation and workflow/documentation diff
reviewed_at: 2026-11-10
status: pass
---

# Phase 3 code review

The full Phase 3 diff was reviewed with the configured code-review workflow. Findings below were fixed in Plan 03-05 and covered by the required focused test command. No unresolved code finding remains for Task 1.

| Finding | Severity | Resolution |
|---|---|---|
| The browser reports were referenced as seven sidecar files that were not available from the GitHub job log; the run log only retained a provisional aggregate before timing finalization. | High | Embed each sanitized scenario report in the aggregate. Emit the finalized report in a distinct final-marker pair after final timing validation. The parser selects that block and rejects duplicate final blocks. |
| Workflow display name, job name, and step names alone could accept a similarly named workflow or a run from another repository. | Medium | Require REST `repository.full_name == szTheory/libfuturo` and the expected workflow file path (`browser.yml` or `native.yml`, with ref suffix allowed); add wrong-repository/path controls. |
| Missing job API `total_count` or numeric job ID was accepted. | Medium | Require `total_count` to equal the returned job list and a positive numeric job ID. Add missing-field controls. |
| Nested browser report data was copied wholesale into the log, allowing future unexpected fields to enter durable evidence. | Medium | Allowlist nested SDK, runner, container, input, link-command, browser, qualification and scenario record shapes. Preserve the explicitly defined `container.node_versions` `process.versions` map as runtime version metadata. A leak-canary test verifies unexpected top-level, input, link-command, browser and container fields are absent. |
| An initial nested projection reduced `process.versions` to three fields and could reject the real container's complete Node runtime identity. | Medium | Preserve the explicitly named `container.node_versions` metadata as a whole under the allowlisted container shape; a synthetic extra `node`/`undici` key control verifies strict identity equality across Node patch data. |

The saved-evidence CLI test writes run, job, PR and log evidence to files, validates a complete browser/native PR result, and rejects a wrong expected source. Mutation controls also reject first-attempt, repository/path, job/step, embedded-report, PR mergeability, head/base/merge and native-correlation faults.

## Verification

- `node --test tests/browser/qualification.test.mjs tests/browser/workflow-contract.test.mjs tests/browser/browser-docs-contract.test.mjs tests/browser/hosted-evidence-contract.test.mjs` — PASS after final relevant edits.
- `git diff --check` — PASS.
- Canonical local and hosted route verification belongs to Plan 03-05 Task 2 and is not claimed here.

## Supplemental review: native audio graph fix

**Reviewed:** 2026-11-10; diff from `7bf5b0f` in `LFAudioOutput.m`, `LFAudioOutput.h`, `LFHostAudioTests.m`, the installed-host CMake/evidence markers, and `relocate-consumer.sh`.

**Status:** clean. No BLOCKER or WARNING findings.

The live and offline player-to-mixer graphs now use the same deinterleaved Float32 mono format, while `LFHostSession` continues to pass the core's S16 interleaved samples. Scheduling converts each S16 sample to normalized Float32 before submitting the retained pool buffer. The live-format test checks construction and shutdown; the existing offline test checks converted block samples; the installed native smoke path observes actual playback. Apple documents that `connect:to:format:` sets the source output format and matches the destination input bus to it, and that deinterleaved Float32 is AVAudioFormat's standard format ([connection format](https://developer.apple.com/documentation/avfaudio/avaudioengine/connect%28_%3Ato%3Aformat%3A%29?language=objc), [standard format](https://developer.apple.com/documentation/avfaudio/avaudioformat/isstandard)).

The graph-format description was updated consistently in the local CMake expectation, evidence fixtures, and relocated-consumer marker. The first local canonical run exposed one missed old marker in `relocate-consumer.sh`; the submitted diff updates it. No source, ownership, callback-lifetime, or evidence-consistency issue remains in this reviewed change. Execution results are recorded by Plan 03-05 Task 2, not this review.

## Supplemental review: native oracle timeout adjustment

**Reviewed:** 2026-11-10; `CMakeLists.txt` and `cmake/ExpectNesturbatorOracleFailure.cmake` at candidate `51a639c`.

**Status:** clean. The prior hosted native run on `0526cdd` showed the deliberately wrong video oracle was killed by its 10-second child timeout before the full bounded 120-frame mismatch check could finish. The change raises the two child-process timeouts from 10 to 25 seconds and the outer CTest timeout from 30 to 60 seconds. It preserves the frame bound, expected failure code, mismatch checks and output assertions; it only gives the existing test more time on a slower runner. The focused test passed locally in 9.76 seconds, and the full local native command plus the first hosted macOS attempt on `51a639c` passed. No correctness or test-coverage finding remains.
