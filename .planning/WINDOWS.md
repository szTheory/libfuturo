---
schema_version: 1
open_count: 0
waived_count: 0
fixed_count: 2
total_count: 2
last_updated: 2026-11-02T22:49:42.319Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | deviation | tests/nesturbator_session.c |  | The specified load and frame behaviors were already implemented, so the RED targets passed before production changes; regression tests and profile evidence were added without a redundant adapter edit. | fixed |  | 2026-11-01T03:02:02.876Z | 2026-11-01T03:02:30.978Z |
| 2 | 06 | deviation | cmake/ExpectMuhtariPackage.cmake |  | Canonical verification fails in muhtari_package_modes because the temporary enabled-consumer copy omits tracked muhtari_save.c and muhtari_save_oracle.h required by copied installed-consumer CMakeLists; outside Plan 06-04 caller-migration scope. | fixed |  | 2026-11-02T22:42:55.736Z | 2026-11-02T22:49:42.319Z |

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
  },
  {
    "id": 2,
    "kind": "deviation",
    "phase": "06",
    "file": "cmake/ExpectMuhtariPackage.cmake",
    "line": null,
    "description": "Canonical verification fails in muhtari_package_modes because the temporary enabled-consumer copy omits tracked muhtari_save.c and muhtari_save_oracle.h required by copied installed-consumer CMakeLists; outside Plan 06-04 caller-migration scope.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-02T22:42:55.736Z",
    "resolved_at": "2026-11-02T22:49:42.319Z",
    "milestone": "v1.1"
  }
]
````
