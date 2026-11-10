---
phase: 03
review_type: security
asvs_level: 1
block_on: high
reviewed_at: 2026-11-10
status: pass
threats_open: 0
---

# Phase 3 security review

The configured security review covered the complete Phase 3 source, test, workflow and documentation changes. The hosted validator and log output changes below received a follow-up review after fixes. Fourteen threats are mitigated and two are transferred to external enforcement visibility. The exact reviewed source was published by a fast-forward to the project-owned candidate branch and passed first-attempt hosted Linux and native checks; no project-owned high threat remains open.

| Threat | Severity | Status | Evidence or remaining work |
|---|---|---|---|
| T-03-01 | High | Closed | Strict seven-scenario inventory, child results and report identities; qualification mutation controls. |
| T-03-02 | Medium | Closed | Bounded child cleanup, cancellation propagation, fake-child negative controls. |
| T-03-03 | Medium | Closed | `archived-head` and `worktree-snapshot` are distinct; only the clean committed-source route is canonical. |
| T-03-04 | High | Closed | Full package/core/browser/fixture tuple and actual generated link evidence; per-field controls. |
| T-03-05 | Medium | Closed | Runner observations are explicitly selected; no raw fixture bytes or environment dump is retained. Hosted scenario reports now use nested allowlists. |
| T-03-06 | Low | Closed | Clock domains, timing intervals and source lineage are recorded without claiming authentication or attestation. |
| T-03-07 | High | Closed | Workflow permissions remain read-only; checkout credentials are not persisted; ordinary pull-request triggers are used. |
| T-03-08 | High | Closed | Workflow contract controls require unconditional canonical jobs/steps and reject skip/failure masking. |
| T-03-09 | Medium | Transferred | Branch-rule administration was not observable through the available API (403); prior phase record preserves this limit. |
| T-03-10 | Medium | Closed | Browser guide identity, scope and claims are checked by the documentation contract. |
| T-03-11 | Low | Closed | Generated lawful fixture only; no private media, raw save, or credentials are included in reports. |
| T-03-12 | High | Closed for validator | Exact repository/workflow path, candidate head, run attempt, required job/step, PR head/base/test-merge relationship, and all embedded reports are checked; mutation controls cover refusals. This binds evidence lineage, not authenticity. |
| T-03-13 | Medium | Closed for report output | Nested report shapes are allowlisted; the explicitly typed `container.node_versions` `process.versions` map remains intact as runtime component metadata. The canary confirms unrelated report/container fields are dropped while extra real runtime version keys survive identity comparison. |
| T-03-14 | High | Closed | Candidate `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0` was fast-forwarded onto the existing project-owned PR branch from its verified public ancestry. First-attempt Linux/browser and macOS/native runs passed; exact head, base, PR test-merge SHA and report identity validated together. |
| T-03-15 | Medium | Transferred | Branch-protection enforcement remains externally unverified; record actual check execution separately from admin policy. |
| T-03-SC | High | Closed | Validator uses Node built-ins and existing code only; no new dependency was added. |

## Reviewed boundaries

- Pull-request events bind `run.head_sha`/PR API `head.sha` to the candidate SHA. The report's executed `GITHUB_SHA` must equal the saved PR REST `merge_commit_sha`, and that REST object must be `mergeable: true` and `merged: false`. The source tree and seven scenario reports are then checked by the existing strict aggregate validator.
- The hosted validator does not authenticate GitHub API responses, attest a build, prove branch protection, or claim a green badge is sufficient evidence.
- No sibling repository, release, remote ref, token scope, or branch rule was changed by this review.

## Primary API references

- [GitHub Actions events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows) documents that `GITHUB_SHA` for `pull_request` is the merge-branch commit.
- [GitHub REST pull request endpoint](https://docs.github.com/en/rest/pulls/pulls) documents that before merge, `merge_commit_sha` is the test merge commit when `mergeable` is true, and that `mergeable` may be null while GitHub computes the result.
- [GitHub REST workflow runs](https://docs.github.com/en/rest/actions/workflow-runs) and [workflow jobs](https://docs.github.com/en/rest/actions/workflow-jobs) define the run, repository/path, attempt, job-count, job-ID and step fields consumed by the validator.

## Follow-up

Branch-protection enforcement remains unverified because the connected GitHub API cannot read the required administration endpoint. The PR remains a draft and unmerged; no release or broader platform claim is made. See `03-HOSTED-EVIDENCE.md` for the exact candidate and run records.
