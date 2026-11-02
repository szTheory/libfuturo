# Phase 01: User Setup Required

**Generated:** 2026-10-31
**Phase:** 01-executable-synthetic-session
**Status:** Complete

Read-only account review and the maintainer's publication decision are complete.
The approved source-only package was published to `szTheory/libfuturo`, and its
single bounded manual hosted run passed. Detailed account and run evidence is in
[`01-05-SUMMARY.md`](01-05-SUMMARY.md).

## Environment Variables

No local secrets or credentials are required. Do not add GitHub credentials to
the checkout. The repository variable below enables the approved manual
workflow; no other secrets are configured by this plan.

| Status | Variable | Source | Add to |
| --- | --- | --- | --- |
| [x] | `LIBFUTURO_CI_ACTIVATED` | Set to `true` after the approved publication decision | `szTheory/libfuturo` repository variables |

## Dashboard Configuration

- [x] Confirm the authenticated owner and intended public destination. The
  target was absent from the paginated owner-repository listing immediately
  before creation; the created repository is verified public under `szTheory`.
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
  The exact initial tree and file list are recorded in
  [`01-05-PUBLIC-CANDIDATE.md`](01-05-PUBLIC-CANDIDATE.md). The maintainer
  approved the package and Apache-2.0 license before publication.
- [x] Approve publication and one bounded manual hosted run; destination absence
  and public visibility prerequisites were rechecked before remote action.

## Verification

The local canonical route passed on both the approved initial candidate and the
follow-up documentation tree. The one hosted run passed all five required
CTests on the exact initial source commit. No additional run or retry occurred.

---

**Complete:** the approved package was published and the required hosted
verification passed. Broader real-core session, save, and installation work
remains with its assigned later phases.
