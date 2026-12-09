---
schema_version: 1
open_count: 7
waived_count: 0
fixed_count: 6
total_count: 13
last_updated: 2026-12-04T06:13:40.230Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 02 | deviation | tests/nesturbator_session.c |  | The specified load and frame behaviors were already implemented, so the RED targets passed before production changes; regression tests and profile evidence were added without a redundant adapter edit. | fixed |  | 2026-11-01T03:02:02.876Z | 2026-11-01T03:02:30.978Z |
| 2 | 06 | deviation | cmake/ExpectMuhtariPackage.cmake |  | Canonical verification fails in muhtari_package_modes because the temporary enabled-consumer copy omits tracked muhtari_save.c and muhtari_save_oracle.h required by copied installed-consumer CMakeLists; outside Plan 06-04 caller-migration scope. | fixed |  | 2026-11-02T22:42:55.736Z | 2026-11-02T22:49:42.319Z |
| 3 | 02 | deviation | .planning/workstreams/core-profiles/phases/02-canonical-native-qualification/deferred-items.md |  | PAL route report labels the NTSC snapshot fixture digest as the PAL fixture digest; source/artifact hashes bind PAL generator code, but the measured PAL input digest is absent. | fixed |  | 2026-11-11T23:05:07.845Z | 2026-11-12T00:01:24.692Z |
| 4 | 03 | deviation | .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-01-SUMMARY.md |  | Task 2 expanded boundaries and oracle over Task 1 implementation; its tests passed on first run, so no separate Task 2 RED assertion was captured. | open |  | 2026-11-13T19:19:15.254Z |  |
| 5 | 03 | deviation | .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-02-SUMMARY.md |  | Task 2 RED covered the undispatched refusal CLI route after helper bodies had been drafted; full algorithm-level TDD ordering was partially bypassed. | open |  | 2026-11-13T19:58:43.296Z |  |
| 6 | 05 | deviation | .planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-01-SUMMARY.md |  | Plan 05-01 omitted the CGB fixture builders required by its source consumer; only the native and compatibility builder hunks were added. | open |  | 2026-11-15T07:12:27.190Z |  |
| 7 | 06 | deviation | src/synthetic.c |  | Added public CGB profile dispatch required for the native MBC5 battery capability. | open |  | 2026-11-15T20:53:28.079Z |  |
| 8 | 09 | deviation | src/gabbaboy_adapter.c | 884 | Snapshot checksum assembly omitted cursor advancement over the copied header tail, producing an incorrect digest input; cursor tracking and a final extent check are now covered by the refusal CTests. | fixed |  | 2026-11-16T20:19:11.868Z | 2026-11-16T20:19:15.643Z |
| 9 | 07 | deviation | .planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-01-SUMMARY.md |  | No-commit boundary: task and metadata commits omitted at maintainer direction; results remain uncommitted in the shared checkout. | open |  | 2026-11-19T00:24:52.833Z |  |
| 10 | 07 | deviation | tests/installed-consumer/gabbaboy_session.c |  | TDD=true task validation was implemented and checked in the same uncommitted edit pass under tdd_mode=false; no separate RED-first target run was captured. | open |  | 2026-11-19T00:25:13.206Z |  |
| 11 | 7 | unrun-verify | tests/installed-consumer/relocate-gabbaboy.sh |  | The focused installed CGB MBC1 route stopped before downstream configure because sandbox-exec could not apply a process profile; installed consumer tests remain unrun. | fixed |  | 2026-11-19T00:59:39.054Z | 2026-11-19T01:08:06.153Z |
| 12 | 7 | deviation | tests/installed-consumer/gabbaboy_session.c |  | Task 1 is marked tdd=true, but no separate RED-only run was captured before the source consumer changes passed their focused CTests. | fixed |  | 2026-11-19T01:00:45.823Z | 2026-11-19T01:01:07.440Z |
| 13 | 08 | unrun-verify | .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-08-PLAN.md |  | The private helper verification and fixed diagnostic read were not run after automatic review rejected the two sibling-repository writes. | open |  | 2026-12-04T06:13:40.230Z |  |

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
  },
  {
    "id": 3,
    "kind": "deviation",
    "phase": "02",
    "file": ".planning/workstreams/core-profiles/phases/02-canonical-native-qualification/deferred-items.md",
    "line": null,
    "description": "PAL route report labels the NTSC snapshot fixture digest as the PAL fixture digest; source/artifact hashes bind PAL generator code, but the measured PAL input digest is absent.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-11T23:05:07.845Z",
    "resolved_at": "2026-11-12T00:01:24.692Z",
    "milestone": null
  },
  {
    "id": 4,
    "kind": "deviation",
    "phase": "03",
    "file": ".planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-01-SUMMARY.md",
    "line": null,
    "description": "Task 2 expanded boundaries and oracle over Task 1 implementation; its tests passed on first run, so no separate Task 2 RED assertion was captured.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-13T19:19:15.254Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 5,
    "kind": "deviation",
    "phase": "03",
    "file": ".planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-02-SUMMARY.md",
    "line": null,
    "description": "Task 2 RED covered the undispatched refusal CLI route after helper bodies had been drafted; full algorithm-level TDD ordering was partially bypassed.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-13T19:58:43.296Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 6,
    "kind": "deviation",
    "phase": "05",
    "file": ".planning/workstreams/gabbaboy/phases/05-cgb-profile-current-baseline-requalification/05-01-SUMMARY.md",
    "line": null,
    "description": "Plan 05-01 omitted the CGB fixture builders required by its source consumer; only the native and compatibility builder hunks were added.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-15T07:12:27.190Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 7,
    "kind": "deviation",
    "phase": "06",
    "file": "src/synthetic.c",
    "line": null,
    "description": "Added public CGB profile dispatch required for the native MBC5 battery capability.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-15T20:53:28.079Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 8,
    "kind": "deviation",
    "phase": "09",
    "file": "src/gabbaboy_adapter.c",
    "line": 884,
    "description": "Snapshot checksum assembly omitted cursor advancement over the copied header tail, producing an incorrect digest input; cursor tracking and a final extent check are now covered by the refusal CTests.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-16T20:19:11.868Z",
    "resolved_at": "2026-11-16T20:19:15.643Z",
    "milestone": null
  },
  {
    "id": 9,
    "kind": "deviation",
    "phase": "07",
    "file": ".planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-01-SUMMARY.md",
    "line": null,
    "description": "No-commit boundary: task and metadata commits omitted at maintainer direction; results remain uncommitted in the shared checkout.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-19T00:24:52.833Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 10,
    "kind": "deviation",
    "phase": "07",
    "file": "tests/installed-consumer/gabbaboy_session.c",
    "line": null,
    "description": "TDD=true task validation was implemented and checked in the same uncommitted edit pass under tdd_mode=false; no separate RED-first target run was captured.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-19T00:25:13.206Z",
    "resolved_at": null,
    "milestone": null
  },
  {
    "id": 11,
    "kind": "unrun-verify",
    "phase": "7",
    "file": "tests/installed-consumer/relocate-gabbaboy.sh",
    "line": null,
    "description": "The focused installed CGB MBC1 route stopped before downstream configure because sandbox-exec could not apply a process profile; installed consumer tests remain unrun.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-19T00:59:39.054Z",
    "resolved_at": "2026-11-19T01:08:06.153Z",
    "milestone": null
  },
  {
    "id": 12,
    "kind": "deviation",
    "phase": "7",
    "file": "tests/installed-consumer/gabbaboy_session.c",
    "line": null,
    "description": "Task 1 is marked tdd=true, but no separate RED-only run was captured before the source consumer changes passed their focused CTests.",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-11-19T01:00:45.823Z",
    "resolved_at": "2026-11-19T01:01:07.440Z",
    "milestone": null
  },
  {
    "id": 13,
    "kind": "unrun-verify",
    "phase": "08",
    "file": ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-08-PLAN.md",
    "line": null,
    "description": "The private helper verification and fixed diagnostic read were not run after automatic review rejected the two sibling-repository writes.",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-04T06:13:40.230Z",
    "resolved_at": null,
    "milestone": null
  }
]
````
