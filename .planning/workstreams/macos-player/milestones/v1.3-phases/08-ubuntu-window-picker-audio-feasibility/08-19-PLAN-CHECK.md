## ISSUES FOUND

**Phase:** 08 — Ubuntu Window, Picker, and Audio Feasibility  
**Plans checked:** 1  
**Issues:** 0 blockers, 1 warning, 0 info

### Coverage Summary

| Requirement | Plan | Status |
|---|---|---|
| HOST-13 | 08-19 establishes the exact-package prerequisite; native stream behavior remains downstream | Partial; plan does not claim audio acceptance |
| QUAL-05 | 08-19 establishes package readiness; native desktop acceptance remains downstream | Partial; plan does not claim desktop acceptance |

### Review Incorporation and Validation Records

The plan includes each source-review correction: preserve and exercise the `Release` constructor with offline mapping; incrementally scan the archive without retaining every member and enforce member-count and expanded-byte limits; extract the validated package in a second bounded pass; cap `dpkg-deb -f` metadata output before buffering at 256 KB and control/data streams at 2 MB/64 MB, all with fixed timeouts; require the exact install-03 readiness blocker; and accept only the named architecture-stage failure values (`architecture_unsupported`, `command_timeout`, `command_unavailable`, and `command_output_invalid`). It also requires the SSH transport-output overflow path to return a schema-valid fixed blocked result. The task’s regression criteria cover these cases.

The Task 1 verify block records the observed results: 98 focused helper tests, 190 full private helper tests, 15 installer tests, plus AST parsing, generated guest compilation (37,641 bytes), static mutation checks, and whitespace checks. Task 2 now records all three post-operation validators: policy `exact`, preflight `ready`, and the v2 result `ready` with `stage=complete` and `blocker=none`. The operation review records ten passing predecessor validators, unchanged predecessor evidence hashes, and both route markers consumed. These records were read from the plan and operation artifacts; no tests or validators were rerun for this check.

### Plan Checks

The plan structure query is valid: two complete tasks, with Wave 10 depending on Plan 08-18 Wave 9. The estimate is 24,370 tokens against a 100,000-token budget, with medium confidence. The four implementation/test paths are the private SSH helper and its tests, plus the LibFuturo `install-nice-xdcv.py` helper and its tests.

Plan 08-18’s saved result confirms Ubuntu 24.04, amd64, the supported DCV mapping, `nice-xdcv` absent, and `stage=complete`; its predecessor policy reconciliation is exact historical evidence, not a freshness gate. Plan 08-19’s own route-specific Roles Anywhere readback is the one required to be no older than 300 seconds before marker reservation and again immediately before exact-target preflight. Ephemeral EIC and private SSH follow that preflight. The final [08-19-SUMMARY.md](08-19-SUMMARY.md) is present and records the completed simulation, exact `nice-xdcv`-only package delta, and remaining install/native acceptance gates.

The guest operation remains limited to a read-only simulation for the verified `nice-xdcv` package. The plan forbids installs, index updates, other packages, persistent APT caches, and raw-output persistence; it bounds archive/package inspection and subprocess streams, requires cleanup, and keeps stage-aware results. Its live continuation is within the existing D8-19 authorization; it does not ask for another per-dispatch approval. Native desktop, picker, and audio acceptance remains pending. The failing-direction probe was not included in this check prompt, so that probe-dependent check was not evaluated.

### Warnings — these properties should hold

**1. [scope_sanity] Each plan stays within the per-plan file budget.**

- Plan: 08-19
- Evidence: `files_modified` lists 14 files, above the 10-file warning threshold. The 24,370-token estimate is below the 100,000-token budget with medium confidence, and the work is organized in two tasks, but the file count is high.
- Example fix (non-binding): Keep the helper and installer changes together if their shared behavior requires it, and reconsider whether any review or evidence artifacts can be generated without further implementation scope.

### Plan Summary

| Plan | Tasks | Files | Wave | Status |
|---|---:|---:|---:|---|
| 08-19 | 2 | 14 | 10 | Complete; one scope warning |

### Structured Issues

```yaml
issues:
  - plan: "08-19"
    dimension: "scope_sanity"
    severity: "warning"
    required_property: "Each plan stays within the per-plan file budget"
    description: "The plan lists 14 modified files, above the 10-file warning threshold. Its 24,370-token estimate is below the 100,000-token budget with medium confidence, and it has two tasks."
    fix_hint: "Keep the helper and installer changes together if their shared behavior requires it, and reconsider whether any review or evidence artifacts can be generated without further implementation scope."
```

### Recommendation

One scope warning remains; no blockers remain. The plan structure is valid, review findings are reflected in the implementation and test actions, all three post-operation validators passed, and the summary records the exact simulated outcome. No tests or operational commands were run for this recheck.
