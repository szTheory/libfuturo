## ISSUES FOUND — ADVISORY ONLY

**Phase:** 06 — Local DMG Battery Saves  
**Plans checked:** 3  
**Status:** No blockers or warnings; one verification advisory.

### Goal and requirement coverage

| Requirement / decision | Coverage |
|---|---|
| SAVE-07 | 06-01 and 06-03 plan normal app close, fresh app-process restore, and session restart coverage. |
| VERIFY-05 | 06-01 and 06-03 cover independent guest checkpoints, identity refusal, stale-version refusal, pre-rename failure preservation, orderly stop, and fresh-process recovery. |
| DOC-03 | 06-02 updates the player guide and its focused documentation contract. |
| D-01 through D-07 | Implementing tasks are present; snapshots, sync, CGB, other platforms, and power-loss guarantees remain excluded. |

### Plan validity and latest-change review

All three `verify.plan-structure` checks returned `valid: true`; each task has files, action, verification, and done criteria. Plans 01 and 02 are Wave 1; Plan 03 depends on both and is Wave 2. The selected test/build commands match the task-owned files and remain focused.

The updated D-04 actions now capture the record digest at session load, serialize writes with a private cross-process lock, and compare the expected digest under that lock before replacing the record. The store test checks a stale expected version is rejected while newer bytes remain intact. The D-03 actions open candidates nonblocking and reject non-regular files; the store test exercises a FIFO, and CTest bounds it with a 15-second timeout. The session test covers the no-import/default-RAM refusal path.

The latest 06-03 Task 2 also includes the post-rename readback-failure path: its store-test injection verifies rollback to the previous committed bytes, and a failed first-record readback removes that unconfirmed record. Its `<done>` criteria now include these outcomes, and the targeted `host_dmg_battery_save` CTest is in the task's verification command. The normal hidden AppKit restart and headless three-process injected-failure recovery remain separate cases. These planned failure injections make no OS-crash or power-loss claim.

### Advisory

**1. [verification_derivation] The D-04 cross-process lock has no direct concurrent-process test.**

- **Severity:** info
- **Required property:** The evidence for cross-process writer serialization exercises two live writers contending for the same save record.
- **Evidence:** `host_dmg_battery_save` writes a newer record and then attempts a stale write sequentially in one process. The three-process restart test is also sequential; neither exercises simultaneous writers contending on the lock. The current implementation does use `flock`, but these planned checks would not catch a regression that removes or misorders the interprocess lock while retaining the version comparison.
- **Example fix:** Add a bounded two-process contention case using one scratch save root and independent expected record versions.

### Evidence boundary

This review inspected the current plan text, relevant save-store/session source and test definitions, and the existing CTest registrations. It reran only the three read-only plan-structure checks; no product tests were run by this reviewer. The parent reports the latest focused six-case gate passed in 1.81 seconds and the docs check passed; this review did not rerun them. Previously recorded product evidence remains historical: the hidden app restart and focused DMG/A78/product-boundary cases passed, while the recorded headless restart test covers the injected pre-rename failure. No OS-crash or power-loss guarantee is claimed. The hidden app case establishes save lifecycle behavior with an ordered-out window; it does not qualify visible rendering or full-screen behavior.

### Structured issues

```yaml
issues:
  - plan: "06-03"
    dimension: "verification_derivation"
    severity: "info"
    required_property: "The evidence for cross-process writer serialization exercises two live writers contending for the same save record"
    description: "The stale-version test is sequential within one process, and the three-process restart case is sequential; neither exercises simultaneous writers contending on the cross-process lock. The implementation uses flock, but the planned checks would not catch a regression that removes or misorders that lock while retaining version comparison."
    task: 1
    fix_hint: "Add a bounded two-process contention case using one scratch save root and independent expected record versions."
```

Advisory only; no blocker or warning requires plan revision before execution.
