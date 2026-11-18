# Deferred Items

## `gabbaboy_installed_consumer`

- **Status:** resolved
- The original Plan 09 probe stopped before running the consumer because the local sandbox denied `sandbox-exec` (`Operation not permitted`). The later Phase 11 exact-source installed qualification passed all 33 installed cases and recorded child read denial for checkout, build, and original staging in [11-VERIFICATION.md](../11-relocated-installed-snapshot-qualification/11-VERIFICATION.md). This supersedes the earlier failed probe for the documented installed-consumer evidence.

## Archived Phase 06 documentation whitespace

- **Status:** resolved
- The whole-working-tree `git diff --check` found trailing Markdown hard-break spaces in the archived Gabbaboy Phase 06 review and verification notes. They are now explicit `<br>` markers, preserving the rendered line breaks; the scoped `git diff --check` passes. Plan 09's own commit diffs had already passed.
