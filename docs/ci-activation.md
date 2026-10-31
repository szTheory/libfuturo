# GitHub Actions preparation and activation record

**Status:** Local configuration preparation only. Repository publication,
workflow activation, and hosted execution remain pending identity-bound facts
and explicit authorization.

## Prepared configuration

The proposed job uses the standard GitHub-hosted `macos-15` runner. GitHub's
current runner reference lists that label as macOS arm64 on a 3-core M1 with
7 GB RAM. The label holds the OS major and architecture, not a frozen image or
compiler patch. Each actual run must log the provider image version, macOS
version, Clang, CMake/CTest, and SDK. The canonical script records these values
and invokes the same `./scripts/check.sh` route used locally.

The workflow is manual-dispatch only. Its single job runs only when the
repository variable `LIBFUTURO_CI_ACTIVATED` is exactly `true`, has a bounded
20-minute timeout, and cancels a previous run of this workflow on the same ref.
The job grants only `contents: read`. Its checkout step pins the official
[`actions/checkout` v7.0.1 release](https://github.com/actions/checkout/releases/tag/v7.0.1)
to full commit
[`3d3c42e5aac5ba805825da76410c181273ba90b1`](https://github.com/actions/checkout/commit/3d3c42e5aac5ba805825da76410c181273ba90b1)
and sets `persist-credentials: false`. The full SHA was checked against the
public tag in the official `actions/checkout` repository on 2026-10-31.

The workflow calls no second configure, build, or test recipe. A job skipped by
the activation guard, or a workflow that has not been dispatched, is unrun
evidence and never a required passing check. The local CMake contract checker
verifies the selected runner, manual trigger, read-only permission, full-SHA
checkout, disabled credential persistence, activation guard, and canonical
command before the local build starts. The checker passed the authored file and
rejected a temporary copy whose only change replaced the canonical command.
That is a local configuration check, not GitHub-side workflow validation or a
hosted run.

GitHub's [workflow syntax reference](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
documents manual `workflow_dispatch`, job permissions, timeouts, and
same-ref concurrency. The workflow is deliberately not configured for push or
pull-request events. Adding those triggers requires the later activation
review and is not part of this local preparation.

## Account and cost evidence

The authorized read-only GitHub connection reported the authenticated login as
`szTheory`. A metadata lookup for `szTheory/libfuturo` returned HTTP 404; that
result does not establish whether the repository is absent or merely
inaccessible. No billing or Actions-usage tool was available, so no account
settings or usage were inspected.

| Fact | Evidence and status |
| --- | --- |
| Connected GitHub login | `szTheory` — confirmed by the read-only connection. This alone does not confirm the repository's actual owner or visibility. |
| `szTheory/libfuturo` existence/access | Pending — metadata lookup returned HTTP 404, which is inconclusive. |
| Repository visibility and intended destination state | Pending — no accessible repository metadata or settings. |
| Owner plan and included Actions compute | Pending — billing settings were not accessible. |
| Overages, payment state, and any account budget/spend cap | Pending — billing settings were not accessible. |
| Selected runner target | Standard `macos-15` arm64; current published runner reference lists 3-core M1/7 GB. |
| Published standard macOS runner SKU/rate | `actions_macos`, currently $0.062 per billable minute for private-repository standard macOS runs, after eligible included compute is used. The account's actual eligibility and charge are pending. |
| Public-repository compute policy | GitHub currently describes standard hosted runner compute as free and unlimited for public repositories. This is conditional on the repository actually being public and does not cover larger runners or storage. |
| Hosted minutes per run and expected run volume | Pending — the workflow has not run and no run frequency was authorized or measured. |
| Cache/artifact use and account retention | This workflow configures no cache or artifact upload. Account retention settings were not inspected. |

Current policy references: [GitHub-hosted runner specifications](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)
and [GitHub Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions).
Published policy does not replace account-specific cost evidence. If execution
could be billable, estimate exposure only after measuring rounded billable
minutes per run and reading the actual account rate and included usage:

```text
rounded billable minutes per run × actual account rate after included compute
```

Expected volume and a concrete accepted spend cap are also required before any
paid execution. No account forecast is supportable from the facts available.
Public standard-runner compute may be conditionally zero under current policy;
do not extend that statement to private staging, larger runners, artifact/cache
storage, or another runner SKU. No timing optimization is claimed; there is no
hosted timing evidence.

## Activation and publication stop

This local plan does not create a repository, upload a workflow, set
`LIBFUTURO_CI_ACTIVATED`, change triggers, or dispatch hosted CI. The remote
variable's current value was not inspected. Even though the job is guarded, a
successful local check proves only that the prepared source and configuration
meet the local contract; it does not resolve account identity, visibility,
cost, or authorization.

Before publication or activation, the maintainer must provide or confirm the
actual repository owner and visibility, plan and included usage, overage and
payment/budget state, account-appropriate runner SKU, measured run duration,
expected volume, and accepted spend cap. The code/workflow review package must
then receive the separate approval required by Plan 05 before repository
creation/upload or hosted execution. If those facts are unavailable, the stop
remains in place. No confirmation is needed merely to preserve that stop.
