## ISSUES FOUND

**Phase:** API 7 Web Package and Relocated Consumer  
**Plans checked:** 2  
**Status:** Issues found; no blocker prevents starting after the warnings below are corrected or explicitly dispositioned.

### Coverage Summary

| Requirement | Plans | Status |
|---|---|---|
| BUILD-05 | 10-01, 10-02 | Covered: separate API identities, exact source/profile/configuration, API 8 regression, and package reports. |
| HOST-11 | 10-01, 10-02 | Covered: relocated public C consumer, denied private paths, generated fixture/oracle, capability checks, and mismatch refusals. |
| CI-03 | 10-02 | Covered: one Linux workflow job, exact-once package builds, API 8 scenario retention, and hosted-source binding boundary. |

### Warnings — these properties should hold

**1. [verification_derivation] API-specific contract metadata must be checked against the selected core**

- Plan: 10-01, Task 1
- Evidence: The current `cmake/libfuturoWebConfig.cmake.in` hardcodes `libfuturo_web_CORE_BEHAVIOR_REVISION` to `6`. The action says to derive contract fields from the verified source/profile, but the behavior assertions and test description do not explicitly require the installed API 7 behavior revision to match the exact API 7 core or require API 8 to remain `6`.
- Example fix (non-binding): Name ABI/behavior metadata as fields to parameterize, and add an assertion that installed metadata agrees with the exact core/profile contract for both API versions.

**2. [task_completeness] Task 1's completion condition is not proven by its verification command**

- Plan: 10-01, Task 1
- Evidence: The task's `done` says the API 7 CMake branch configures in the pinned SDK, but its `<automated>` command runs only the Node profile/workflow contract tests. The later consumer route may catch this, but it is not part of Task 1's own verification.
- Example fix (non-binding): Add a focused API 7 configure/compile check to Task 1 or move that completion statement to Task 2, whose verification exercises the package runner.

**3. [task_completeness] The workflow YAML is listed as modified without a defined change**

- Plan: 10-02, Task 1
- Evidence: `.github/workflows/browser.yml` is in both `files_modified` and the task `<files>`, while the action says the existing one-job workflow remains and the route change is in `scripts/check-browser-package.sh`. The plan does not identify a required YAML edit.
- Example fix (non-binding): Remove the workflow YAML from the modified-file lists, or state the exact workflow-level change and its contract test if one is needed.

### Advisories (info)

**1. [dependency_correctness] The two plans intentionally share package-runner files in sequential waves**

- Plans: 10-01 and 10-02
- Evidence: Both plans modify `scripts/check-browser-package.sh` and `scripts/check-browser-host-worktree.sh`; Plan 10-02 correctly depends on Plan 10-01 and is assigned Wave 2, so no undeclared same-wave race exists.
- Example fix (non-binding): None required; retain the declared dependency if the plan split changes.

### Structural Check

Both plans pass `gsd_run query verify.plan-structure`: two tasks each, all required task fields present, and valid frontmatter. No implementation tests were run as part of this review.

### Structured Issues

```yaml
issues:
  - plan: "10-01"
    dimension: "verification_derivation"
    severity: "warning"
    required_property: "Installed API-specific contract metadata agrees with the exact selected core and profile."
    description: "The current package template hardcodes API 8 behavior revision 6; the plan does not explicitly require API 7 behavior metadata to be derived from or compared with the exact API 7 contract."
    task: 1
    fix_hint: "Parameterize and assert API/ABI/behavior metadata for both API versions."
  - plan: "10-01"
    dimension: "task_completeness"
    severity: "warning"
    required_property: "Every task completion statement is established by that task's verification."
    description: "Task 1 claims the API 7 CMake branch configures in the pinned SDK, but its automated check runs only Node contract tests."
    task: 1
    fix_hint: "Add a focused configure/compile check or move the claim to Task 2."
  - plan: "10-02"
    dimension: "task_completeness"
    severity: "warning"
    required_property: "Files listed for modification have a defined planned change."
    description: "The browser workflow YAML is listed for modification, but the action only changes the invoked script and does not describe a YAML edit."
    task: 1
    fix_hint: "Remove it from the modified-file lists or specify the required YAML contract change."
  - plans: ["10-01", "10-02"]
    dimension: "dependency_correctness"
    severity: "info"
    required_property: "Shared mutable files are ordered across plans."
    description: "Both plans edit the package and snapshot scripts, and the declared 10-01 to 10-02 dependency/Wave 2 correctly orders them."
    fix_hint: "Keep the declared dependency if the plan split changes."
```

### Recommendation

0 blockers and 3 warnings. Correct or disposition the warnings, then proceed to execution; the goal and all Phase 10 requirements have task coverage.

### Recheck Addendum

The requested warning remediations are present in the revised plans:

- API 7 now declares API revision 7 / behavior revision 6, API 8 retains API revision 8 / behavior revision 6, and the relocated API 7 consumer is required to compare those values with the installed profile/package metadata and explicitly check that `LF_CAP_IN_MEMORY_MEDIA_COPY` (the battery-media capability) is unsupported.
- Task 10-01.1's completion statement now matches its focused contract-test command; it no longer claims that this task configures the SDK branch.
- `.github/workflows/browser.yml` is no longer listed as a modified file. The plan states the existing one-job workflow stays unchanged unless its current invocation proves insufficient.

**Recheck result:** These three warnings are resolved. No blocker remains from the reviewed findings; the plans may proceed to execution. This addendum does not claim that implementation checks have run.
