# Phase 01: User Setup Required

**Generated:** 2026-10-31
**Phase:** 01-executable-synthetic-session
**Status:** Incomplete

Read-only account review completed on 2026-10-31. The authenticated owner and
account billing controls were inspected; the destination is absent from the
authenticated owner-repository listing. Detailed evidence and the current
publication blockers are recorded in
[`01-05-SUMMARY.md`](01-05-SUMMARY.md). This review does not authorize creating
the repository, publishing files, or running hosted CI.

## Environment Variables

No local secrets or credentials are required. Do not add GitHub credentials to
the checkout. The repository variable below is a future activation switch; this
plan does not set it, and its current remote value was not inspected.

| Status | Variable | Source | Add to |
| --- | --- | --- | --- |
| [ ] | `LIBFUTURO_CI_ACTIVATED` | Repository Settings → Actions → Variables; only after account review and separate approval | GitHub repository variables |

## Dashboard Configuration

- [x] Confirm the authenticated owner and intended public destination. The
  target is absent from the paginated owner-repository listing using the
  authenticated account's `repo` scope. Recheck the destination immediately
  before any future creation; intended public visibility can only be confirmed
  after creation.
- [x] Inspect the personal plan, included compute, current Actions billing,
  payment-method presence, and Actions budget/stop setting through the account's
  read-only billing pages. Exact evidence is in `01-05-SUMMARY.md`; payment
  identifiers are omitted.
- [x] Confirm the selected standard `macos-15` arm64 runner and current published
  pricing. The workflow bounds one manual run to 20 minutes with no retry;
  public standard-runner compute is currently free, while a private 20-minute
  run would have a published upper estimate of $1.24 before included compute.
  This is not permission to dispatch privately.
- [x] Prepare and review a clean source-only candidate that excludes internal
  planning/account records, the original history, and its workstation paths.
  The exact staged tree and file list are recorded in
  [`01-05-PUBLIC-CANDIDATE.md`](01-05-PUBLIC-CANDIDATE.md). Its proposed
  Apache-2.0 license remains unapproved and is only in the local candidate.
- [ ] Decide whether to approve publication of this exact candidate under the
  proposed license and one bounded manual hosted run. Destination absence and
  public visibility prerequisites must be rechecked before any remote action.

## Verification

The agent reran the local canonical route on the exact source-only candidate;
all five required CTests passed and the workflow contract is locally checked.
No repository settings changed and no hosted workflow ran. The remaining user
decision is whether to approve the proposed license, exact package, and one
bounded public hosted run.

---

**Once all items complete:** update this status only after the license and
notices are resolved, the exact package is approved, and the required hosted
verification has actually passed.
