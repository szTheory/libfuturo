# Phase 9: Released Package Gate and Installed Consumer - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-11-03
**Phase:** 9-released-package-gate-and-installed-consumer
**Areas discussed:** Work before receipt; release receipt and CI evidence; relocated released-package consumer; scenario license boundary

---

## Work before receipt

| Option | Description | Selected |
|--------|-------------|----------|
| Bounded candidate-independent preparation | Prepare only work that makes no specific release, profile, or fixture assumption; stop before version-specific integration and qualification. | ✓ |
| Hold all Phase 9 preparation | Defer planning and implementation until the complete receipt and both required CI results are available. | |

**User's choice:** Bounded candidate-independent preparation.
**Notes:** The external gate remains mandatory. Phase 9 cannot qualify the exact release until its published receipt, both matching passing CI results, and the released package are available.

---

## Release receipt and CI evidence

| Option | Description | Selected |
|--------|-------------|----------|
| Human-reviewed release notes and CI links | Simple first review, but weaker repeatability and easier to misread or mismatch. | |
| Existing publisher receipt plus a small local normalized check | Verify all required receipt fields and exact artifact/CI identities; keep a machine-checkable local record without imposing a new publisher format or dependency. | Agent recommendation; no separate user selection |
| Require signed build/CI attestations | Adds provenance when available, but requires a new trust policy and does not replace test results or license terms. | |

**User's choice:** No separate choice requested; carry the evidence-backed implementation recommendation and existing requirements forward.
**Notes:** The candidate receipt is still missing. Do not create or imply evidence for it.

---

## Relocated released-package consumer

| Option | Description | Selected |
|--------|-------------|----------|
| Add a released-package input to the existing canonical relocation route | Reuse the moved-prefix and separate-consumer proof while verifying the actual release digest and package resolution. | Agent recommendation; conditional on package compatibility |
| Create a separate minimal consumer and relocation driver | Keep Phase 9 isolated if the released package layout cannot fit the current route, at the cost of duplicating controls. | Fallback only if needed |

**User's choice:** No separate choice requested; prefer reuse, with a separate consumer only if the real package interface requires it.
**Notes:** Current relocation tests use source-built Nesturbator and do not qualify a release package.

---

## Scenario license boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Require terms that permit the planned repeatable verification; keep protected bytes out of the repository and evidence logs. | Apply the approved project rights and fixture policy to the future scenario run. | Agent recommendation based on project policy |
| Accept terms that allow only private/manual use | Would not support the planned repeatable canonical consumer proof. | |

**User's choice:** No separate choice requested; apply the existing licensed-content and no-protected-bytes policy.
**Notes:** Rights and notices must be receipt-backed before the scenario is used.

---

## the agent's Discretion

- Preserve the external gate while allowing only bounded candidate-independent preparation.
- Avoid new receipt-format, signature, dependency, or upstream-workflow requirements beyond the approved v1.3 requirements.
- Reuse the existing relocated-consumer controls where the actual released package fits them.

## Deferred Ideas

None.
