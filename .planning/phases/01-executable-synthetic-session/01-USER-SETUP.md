# Phase 01: User Setup Required

**Generated:** 2026-10-31
**Phase:** 01-executable-synthetic-session
**Status:** Incomplete

GitHub Actions activation needs account and billing facts that were not available
to this local plan. The current evidence and complete pending-facts table are in
[`docs/ci-activation.md`](../../../docs/ci-activation.md).

## Environment Variables

No local secrets or credentials are required. Do not add GitHub credentials to
the checkout. The repository variable below is a future activation switch; this
plan does not set it, and its current remote value was not inspected.

| Status | Variable | Source | Add to |
| --- | --- | --- | --- |
| [ ] | `LIBFUTURO_CI_ACTIVATED` | Repository Settings → Actions → Variables; only after account review and separate approval | GitHub repository variables |

## Dashboard Configuration

- [ ] Confirm the actual repository owner and intended visibility. The
  read-only lookup for `szTheory/libfuturo` returned HTTP 404, which is
  inconclusive about existence or access.
- [ ] In the owner account's **Settings → Billing and licensing → Actions**,
  record the plan, included compute, overage/payment/budget state, and any
  accepted spend cap. No billing/usage tool was available to inspect these.
- [ ] Confirm the standard runner SKU and measure rounded billable minutes per
  run and expected run volume before any potentially paid execution.
- [ ] Review the concrete code and CI package. Repository creation/upload,
  setting the activation variable, enabling triggers, and hosted dispatch each
  remain outside this plan and require the separate approval called for by
  Plan 05.

## Verification

The agent ran the local canonical route and verified the gated workflow
contract. No repository settings changed and no hosted workflow ran. After the
pending facts are supplied and the separate authorization is granted, the
maintainer can decide whether to proceed with publication and activation.

---

**Once all items complete:** update this status only after the pending account
facts and required authorization are actually resolved.
