# Phase 10 hosted-ref policy evidence

The hosted evidence validator accepts only the refs that can represent the configured browser and native CI qualification routes. It also binds API 7, API 8, the qualification aggregate and canonical route report to the same hosted run before reporting combined browser evidence.

## Accepted refs

| Event | Required ref | Binding |
|---|---|---|
| `pull_request` | `refs/pull/<number>/merge` | Exactly one matching PR must target `main`; the workflow ref's PR number must match. |
| `push` | `refs/heads/main` | The API run's `head_branch` must be `main`. |
| `workflow_dispatch` | `refs/heads/main` | The API run's `head_branch` must be `main`. |
| `merge_group` | `refs/heads/gh-readonly-queue/main/<queue>` | The workflow ref must include a nonempty queue suffix and match `head_branch`. |

The accepted workflow path/name, repository, candidate source SHA, completed first attempt, job, canonical step, and report/artifact identity checks remain in place. Successful evidence records the authorized workflow ref and base branch. This policy matches the triggers in [browser.yml](../../../../../../../.github/workflows/browser.yml) and [native.yml](../../../../../../../.github/workflows/native.yml). GitHub documents the pull-request merge ref and workflow-ref format in its [Actions contexts reference](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts), and the queue branch format in [managing a merge queue](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-a-merge-queue).

## Combined API 7 and API 8 evidence

The full canonical browser route prints the sanitized API 7 consumer, API 8 consumer and canonical route JSON between bounded markers in the browser job log. The qualification aggregate already has its own final marker. The validator reads all four records from that one log, then checks each report's GitHub runner identity against the Actions run metadata: source SHA, ref, workflow ref/name, job, run ID, first attempt and event. It also checks the archived source tree, package identity, API 7 fixture/oracle and relocated-consumer boundary, the API 8 package identity, canonical child-report digests, and the eight attempt-one scenario results. The canonical report must identify Firefox as stopped with one historical v2.2 attempt and zero retries.

To validate a hosted run, pass the browser **job log** as `--qualification` together with the saved run/jobs records and PR metadata. The log must contain the final qualification marker and exactly one each of `API7_CONSUMER`, `API8_CONSUMER` and `CANONICAL_ROUTE`. A standalone qualification JSON file cannot establish combined API 7/API 8 status. The route does not add an artifact-upload action or a new dependency.

## Checks

- `node --test tests/browser/hosted-evidence-contract.test.mjs` — 61/61 passed, including missing/failed reports, digest and source mismatches, API 8 package cross-link mismatch, null scenario records, unauthorized refs, and authorized main and merge-queue records.
- `node --test tests/browser/browser-docs-contract.test.mjs tests/browser/hosted-evidence-contract.test.mjs tests/browser/profile-contract.test.mjs tests/browser/qualification.test.mjs` — 332/332 passed.
- `node --test --test-name-pattern=browser tests/browser/workflow-contract.test.mjs` — 7/7 browser workflow contracts passed.
- JavaScript/shell syntax checks and `git diff --check` — passed.
- Review and security re-audit records are maintained in [10-02-REVIEW.md](../10-02-REVIEW.md) and [10-SECURITY.md](../10-SECURITY.md).

The broad `node --test tests/browser/*.test.mjs` diagnostic was not a completed suite: 386 tests passed, the existing native-route source digest contract failed because dirty `scripts/check.sh` hashes to `a30982ecd679285c46b8a3afdaab817cfd255271b00b6d905a73e92a7436f740` instead of expected `7a737aef3027a1246a0caec1e3ae309aec0b6194bb940b4c25e2490c711a86ce`, and I stopped the duplicate `host-lifecycle.tdd.test.mjs` route after about 90 seconds. That interrupted test is unrun, not passed. The independent canonical Phase 10 route result remains the exact earlier snapshot recorded in [10-final-route.md](10-final-route.md).

## Boundary

No hosted workflow was dispatched. The local snapshot has no authorized remote ref binding, so hosted qualification remains pending. This policy does not change the preserved Firefox v2.2 one-attempt stop or authorize a hosted run, hardware, publication, tag, or release.
