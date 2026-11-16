# Deferred Items

- `gabbaboy_installed_consumer` is outside Plan 09-01's required check set. Its relocation isolation probe failed before the consumer run because the local sandbox denied `sandbox-exec` (`Operation not permitted`). The test implementation belongs to the pre-existing shared working-tree changes; rerun it in its owning workflow with the required isolation capability.
- A whole-working-tree `git diff --check` surfaced trailing whitespace in pre-existing Phase 06 Gabbaboy review and verification notes. Plan 09 commit diffs passed `git diff --check`; the unrelated documentation was left untouched.
