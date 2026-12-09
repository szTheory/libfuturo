# Phase 2 Plan Review and Revision Disposition

**Current result:** READY FOR EXECUTION — initial findings addressed  
**Date:** 2026-11-19  
**Plans checked:** 02-01, 02-02, 02-03  
**Scope:** Goal-backward review of PAL-01 and PAL-09 through PAL-12, plan wiring, test commands, installed product boundaries, and CI constraints. No builds, implementation tests, Git commands, or hosted CI were run.

## Revision disposition

The initial independent GSD plan check below found three blockers and two warnings. I revised the plans and `02-VALIDATION.md` to address them. On re-review, the independent checker sent a checkpoint confirming all five targeted findings were resolved: profile-specific API 7/API 8 bundle selection; PAL boundary and product-launch CTests wired to the PAL bundle and included in the moved-prefix command; both API 7 supervisor build targets; all six task/requirement rows aligned; and no reliance on hidden passing CTest output. The checker did not save a replacement artifact after its bounded handoff, so this disposition preserves its checkpoint and records my residual scan of the revised plan set.

The residual scan found no further plan blocker. The remaining local command-path probe reports `not_applicable` for the new test mode because implementation has not started; this is not test evidence. The decision-coverage gate correctly skips because Phase 2 context introduces no new trackable decision. The validation map is plan coverage only; all execution results remain pending.

No source code, application bundle, local install, hosted CI, Git operation, or commit was performed as part of this plan review.

## Initial independent review findings

The initial review found issues; the dispositions above supersede its original overall verdict.

## Coverage and structure

The plans claim all five Phase 2 requirements. The declared dependency order is valid: 02-01 in Wave 1, 02-02 in Wave 2, and 02-03 in Wave 3. Each plan has two complete tasks, and GSD's structure check reports all three plans valid. The failing-direction probe also accepts all six verify blocks. The command-path probe reports `not_applicable` for these future CTests/modes; that does not establish that they exist or pass.

The high-level scope is appropriate: separate API 7 and API 8 products, a cached-package moved-prefix consumer route, existing generated PAL diagnostics and oracles, API 7 regression checks, and a least-privilege workflow update. The plans retain the no-Git, no-hosted-run, no-install, no-release, and no-new-dependency boundaries and avoid speculative CI caching or sharding.

## Initial blockers (addressed)

### 1. PAL product boundary and launch checks are not concretely wired

- **Plan:** 02-01 task 1 and 02-02 tasks 1–2
- **Required property:** The PAL bundle identity and PAL product launch check must be CTests explicitly wired to the PAL-specific bundle target, and the moved-prefix command must build and run those tests.
- **Evidence:** Plan 02-01 asks to “expose” a bundle path and add `pal_product_bundle_boundary`, but does not state the `add_test` registrations or connect the test to `$<TARGET_BUNDLE_DIR:libfuturo_pal_player>`. Plan 02-02 says to register a product app smoke test, while its command names only `pal_product_bundle_boundary`, `host_pal_view`, and `native_lifecycle`. In the current test CMake file, `product_bundle_boundary` and `product_launch_smoke` both point to `libfuturo_player`; `host_pal_view` launches the test target `installed_macos_host`, not the PAL product bundle.
- **Needed revision:** Make the PAL target path, expected identity fields, checker invocation, PAL launch-smoke CTest, and script build-target list explicit. Keep test-host behavior checks distinct from checks against `LibFuturo PAL.app`.

### 2. API 8 configuration can still produce an API 7-identified product

- **Plan:** 02-01 task 1
- **Required property:** An API 8 build must not emit a product carrying the API 7 product name or identifier; the existing API 7 identity must remain attached only to the API 7 configuration.
- **Evidence:** The current standalone host CMake selects `LF_HOST_PROFILE_PAL` when it finds API 8, but still builds `libfuturo_player` with `LibFuturo` / `org.libfuturo.player`. The plan says both to preserve that target unchanged and add a PAL target, without specifying that the API 7 target is conditional on API 7 or that the API 8 configuration emits only the PAL identity.
- **Needed revision:** State the profile-specific target selection for both standalone and installed-host CMake paths, so API 7 remains unchanged in its own configuration and API 8 cannot create an API 7-identified bundle.

### 3. API 7 regression command omits a required build target

- **Plan:** 02-02 task 2
- **Required property:** Every binary consumed by the listed API 7 CTests must be built by the task's preceding build command.
- **Evidence:** The task runs `product_bundle_boundary_controls`, which passes `$<TARGET_FILE:product_app_supervisor>` to the boundary checker. The explicit `cmake --build build/macos-player --target ...` list includes `native_smoke_supervisor` but omits `product_app_supervisor`; the test command invokes CTest directly and does not build missing targets.
- **Needed revision:** Include `product_app_supervisor` in the explicit API 7 target list or otherwise make its build an explicit prerequisite.

## Initial warnings (addressed)

### 4. Validation map does not match the plans

- **Plan:** `02-VALIDATION.md`
- **Required property:** Every actual task has one accurate validation-map row and every task row refers to an existing task and requirement.
- **Evidence:** The map contains nonexistent task `02-02-03`, omits actual task `02-03-02`, and attributes PAL-12 workflow-contract coverage to `02-03-01` (the package-preparation task). It also splits Plan 02's API 7 regression coverage into a task that is not present. The file remains `status: draft` and `nyquist_compliant: false`.
- **Needed revision:** Reconcile task IDs, requirement coverage, CTest names, commands, and the full-suite command after the plan changes; update Nyquist status only when the map and registrations match.

### 5. Plan 02-01's pass-output condition cannot be observed by its command

- **Plan:** 02-01 task 1
- **Required property:** The verification command's stated pass condition must be observable when the check succeeds.
- **Evidence:** The command runs CTest without verbose output, while the `fails_when` clause requires the successful output to identify the app name, identifier, and `result=pass`. CTest normally suppresses a passing test's program output.
- **Needed revision:** Have the script or CTest success output expose the checked identity, or make the success condition rely on the test's exit/result contract instead of suppressed output.

## Initial structured issues

```yaml
issues:
  - plan: "02-01"
    task: "02-01-01"
    dimension: key_links_planned
    severity: blocker
    required_property: "The PAL bundle boundary CTest is explicitly wired to the PAL bundle target and the moved-prefix command builds and runs it."
    description: "The plans name pal_product_bundle_boundary but do not specify its CTest registration; the current boundary test targets libfuturo_player. The described host view test launches installed_macos_host, not the PAL product bundle, and no explicit PAL product launch-smoke registration is in the command."
    fix_hint: "Specify CTest registrations and target bundle arguments for PAL identity and app smoke checks, and include their targets in the script build list."
  - plan: "02-01"
    task: "02-01-01"
    dimension: context_compliance
    severity: blocker
    required_property: "An API 8 host build cannot produce a bundle carrying the API 7 identity."
    description: "The current standalone CMake auto-selects PAL when the package is API 8 but still uses libfuturo_player / LibFuturo / org.libfuturo.player. Plan 01 preserves that target without specifying profile-conditional target selection."
    fix_hint: "Constrain the API 7 target to API 7 configuration and make API 8 configuration emit the PAL-specific target and identity."
  - plan: "02-02"
    task: "02-02-02"
    dimension: task_completeness
    severity: blocker
    required_property: "Every binary consumed by the API 7 regression CTests is built by the preceding explicit build command."
    description: "product_bundle_boundary_controls consumes product_app_supervisor, but the explicit build target list omits it and CTest does not build targets."
    fix_hint: "Add product_app_supervisor to the API 7 build targets."
  - plan: "02-VALIDATION"
    dimension: nyquist_compliance
    severity: warning
    required_property: "The validation map accurately maps every task and requirement in the final plans."
    description: "The map includes nonexistent 02-02-03, omits 02-03-02, and assigns workflow coverage to package-preparation task 02-03-01; Nyquist remains draft/non-compliant."
    fix_hint: "Regenerate or reconcile the task map after revising plans and CTest registrations."
  - plan: "02-01"
    task: "02-01-01"
    dimension: verify_command_format_sanity
    severity: warning
    required_property: "The stated verification pass condition is visible to the command that is run."
    description: "The verify block requires identity strings in output, but the command uses non-verbose CTest output, which suppresses passing test output."
    fix_hint: "Expose the identity on success or state a result-based condition that CTest can observe."
```

## Initial recommendation (superseded)

Revise the product target/test wiring and API 7 build list, then align `02-VALIDATION.md`. The plan set is not ready to execute until the three blockers are resolved. No implementation or source files were changed by this review.
