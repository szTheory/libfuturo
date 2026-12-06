# Phase 8 SSH Plans 08-13/14 — Independent Check

**Status: PASS** (2026-12-05)

An independent GSD plan checker reviewed Plans 08-13 and 08-14 against the Phase 8 context, state, roadmap, and workflow. Both plans pass structural validation, sequence SSH diagnosis before diagnosis-bound repair/native acceptance, and cover HOST-13 and QUAL-05.

The review confirmed the accepted boundaries: the exact original VM; AWS-StartSSHSession through the existing Roles Anywhere credential process; exact-target `ssm:StartSession` and EIC key-push permissions; per-connection ephemeral keys; no public port 22; no routine SSO; no guest SSHD/EIC preflight before the first connection; explicit first-contact host-key trust limitation; and sanitized evidence. D8-16 explicitly authorizes only the necessary private `aws-personal` helper/IaC/tests. Phase-close grant removal requires an independently reviewed exact operation and readback; it remains skipped while Phase 8 is blocked.

The checker findings were resolved in the plans: prior no-SSH text was superseded, the cleanup gate excludes other active Phase 8 tasks/sessions while allowing its own reviewed sync, and each check whose target is created later carries a specific validation note. No AWS, SSO, IAM, SSM, EIC, SSH, or guest operation occurred during planning or review.

A focused recheck after implementation-driven updates also passed: Task 1 now includes the existing authorization-sync regression test, and the plan proves no ingress change from the full before/after template projection and fixed launcher. It records that the runtime role cannot read live security-group rules, makes no readback claim, and treats the approved no-public-ingress state as an external precondition. No extra IAM read permission is added.

## 08-14 execution update (2026-12-05)

The Plan 08-14 reviewer accepted a no-repeat-SSO adjustment after the cached administrator read returned `administrator_credentials_unavailable`: bind the read-only readiness route to the exact same-day 08-13 template/Role-policy readback, confirm no subsequent IAM/CloudFormation write is known, then use the existing Roles Anywhere preflight and fixed SSH observation. AWS still enforces the exact target/document grant at key push and session creation. The residual limitation—no detection of an out-of-band policy broadening after that readback—is explicit, with a stop if any intervening change is known or uncertain. No permission is added.

Implementation review found and closed two readiness-validator inconsistencies plus a missing `stat` import in secure evidence validation. Focused tests and the pinned-review validator pass. An independent code review then approved one read-only readiness observation under the pinned prior-policy gate; no guest mutation was approved.

The first 08-14 readiness observation then passed the fresh Roles Anywhere preflight and reached the guest, but the strict parser blocked with `dcv_inventory_invalid`. Its schema-valid sanitized record is preserved and does not authorize mutation. The independent plan reviewer approved a bounded diagnostic follow-up: the same strict parser returns only a fixed failure-stage enum and count, with a new source/operation review and fresh preflight before that separate SSH connection. A parser-stage result can guide a future review but cannot override the blocked readiness result or authorize a repair.
