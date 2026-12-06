# Plan 08-20 Check

## ISSUES FOUND

**Phase:** Ubuntu Window, Picker, and Audio Feasibility  
**Plan checked:** 08-20  
**Status:** No blockers; two scope warnings

Plan 08-20 is a bounded package-install prerequisite for Plan 08-14 Task 4. It does not claim native desktop/audio acceptance or select SDL; those remain pending until the native probes pass.

### Gate review

- **Predecessors and freshness:** The plan revalidates the immutable install-03, diagnostic-03/04, stage-diagnostic-05, and Plan 08-19 diagnostic-06 chain. Historical policy readbacks are treated as provenance only. A distinct install-04 Roles Anywhere reconciliation must be no older than 300 seconds at marker reservation and again immediately before the original-target preflight. Both EC2 checks and a fresh SSM `Online` heartbeat precede ephemeral EIC and private SSH.
- **One-shot behavior:** Install-04 has unique result and marker paths. Consumed predecessors are not reused for new attempts, and an ambiguous or failed invocation is not retried.
- **Package boundary:** Only the DCV-matched, checksum-verified `nice-xdcv` archive/package is allowed. The plan requires package control-script and payload inspection, an exact one-package simulation, `--no-download`, no index update, and no extra package, service/session/Xorg, IAM/ingress, or VM lifecycle changes.
- **Result contract:** The install result and separate fresh readiness/preflight records have exact post-operation validators. A blocked result does not count as ready, and installation does not imply native acceptance.
- **Plan 08-14 handoff:** Task 4 explicitly rejects `close_idle_console_create_virtual`, which cannot restore the original console. It proceeds to the existing reviewed native operation only when fresh readiness is ready; the allowed recovery branches restore the reused session's prior lock state or remove the task-owned virtual session. Native acceptance and SDL selection remain pending until the probes and restoration checks pass.
- **Validation records:** Task 1 records focused/full helper and installer results; Task 2 records the prior-policy and predecessor-chain validator results. Task 3's post-install validators and Task 4's summary validator are correctly marked unvalidatable until their outputs exist. No tests or live operations were run for this plan check.

### Plan summary

| Plan | Tasks | Files | Wave | Dependency | Result |
|------|------:|------:|-----:|------------|--------|
| 08-20 | 4 | 13 | 11 | 08-19 (Wave 10) | Valid with warnings |

### Warnings

1. **[scope_sanity] File count:** The plan lists 13 files, above the usual 10-file warning threshold and below the 15-file blocker threshold. Consider splitting a noncritical artifact slice if execution scope starts to crowd the task.
2. **[scope_sanity] Task count:** The plan has four tasks, above the usual two-to-three-task target. The package operation and its separate review justify the grouping, but the plan is somewhat broad.

### Structured issues

```yaml
issues:
  - plan: "08-20"
    dimension: "scope_sanity"
    severity: "warning"
    required_property: "The plan stays within the usual per-plan file budget."
    description: "The plan lists 13 files, above the 10-file warning threshold; it remains below the 15-file blocker threshold."
    fix_hint: "Consider splitting a noncritical artifact slice if the execution scope becomes difficult to manage."
  - plan: "08-20"
    dimension: "scope_sanity"
    severity: "warning"
    required_property: "The plan stays within the usual per-plan task budget."
    description: "The plan has four tasks, above the usual two-to-three-task target."
    fix_hint: "Consider a small task split if it improves reviewability without duplicating the one-shot gates."
```

**Recommendation:** 0 blockers, 2 warnings. No revision is required. Execute Plan 08-20 only after its existing local checks and independent source/operation review pass; after successful package readiness, continue with Plan 08-14 Task 4 without another per-dispatch approval.
