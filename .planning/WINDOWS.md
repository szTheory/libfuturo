---
schema_version: 1
open_count: 0
waived_count: 0
fixed_count: 1
total_count: 1
last_updated: 2026-11-01T03:02:30.978Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | deviation | tests/nesturbator_session.c |  | The specified load and frame behaviors were already implemented, so the RED targets passed before production changes; regression tests and profile evidence were added without a redundant adapter edit. | fixed |  | 2026-11-01T03:02:02.876Z | 2026-11-01T03:02:30.978Z |

````json
[
  {
    "id": 1,
    "kind": "deviation",
    "phase": "02",
    "file": "tests/nesturbator_session.c",
    "line": null,
    "description": "The specified load and frame behaviors were already implemented, so the RED targets passed before production changes; regression tests and profile evidence were added without a redundant adapter edit.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-01T03:02:02.876Z",
    "resolved_at": "2026-11-01T03:02:30.978Z",
    "milestone": null
  }
]
````
