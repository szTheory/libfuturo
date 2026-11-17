# Phase 10 Research: Fresh-Process Restore and Independent Save Revisions

**Date:** 2026-11-17  
**Scope:** Approved source-built public consumer route on local macOS arm64; no implementation or tests were run during this research.

## Summary

The repository already has both halves of the proof, but in separate scenarios: the DMG MBC1 consumer captures/restores snapshots in one process, while its host-save supervisor runs distinct writer and restorer processes. The simplest Phase 10 path is to join these existing public-consumer patterns with one narrow CMake supervisor and new explicit consumer roles. Keep the same generated 32 KiB `$03` fixture and exact Phase 9 snapshot identity.

The save envelope stores guest generation and media bytes but no durable host revision counter. `save_acknowledgment.host_revision` is process-local state derived from the current acknowledgment. For this phase, identify R2 and R3 by the generated full-span media oracle and exact envelope digest; in the fresh restorer, reconstruct the acknowledgment from the validated selected R3 envelope, then prove that snapshot restore leaves that acknowledgment and the selected file unchanged. Do not imply that the existing helper persists a monotonic host revision number across process restarts.

## Existing patterns

| Need | Existing code | Reusable behavior |
|---|---|---|
| Exact generated route and media oracle | `tests/installed-consumer/gabbaboy_session.c`: `k_save_route_mbc1`, fixture builder and `lf_gabbaboy_battery_matches`; snapshot helpers around `verify_snapshot_replay` / `verify_snapshot_capture` | Reuses the same selected fixture and literal progress/tail expectations through the public API. Snapshot replay confirms frame 2 media, frame 3 continuation, and receiver-local generation changes. |
| Distinct producer and restorer processes | `cmake/ExpectGabbaBoySaveRestart.cmake` | Creates a unique private scratch directory, emits and hashes the fixture against an independent literal, invokes role-specific subprocesses sequentially, checks ordinary exit and exact markers, and preserves the scratch path in failures. |
| Host save write and acknowledgment ordering | `tests/installed-consumer/gabbaboy_session.c`: `save_commit_for`, `save_publish_acknowledgment`, `save_import_validated_for` | Stages beside the selected file, writes all bytes, closes, renames, reopens and validates exact bytes, then publishes acknowledgment. Identical commits are idempotent. |
| Fresh save import before execution | `run_save_restorer_for` in `gabbaboy_session.c` | Reads and validates the envelope, loads a fresh instance, imports before positive advance, then checks an independent literal continuation. |
| Failure before replacement | `run_save_failed_writer_for` and `save_commit_for(..., inject_prefix_failure=1, ...)` | Injects a partial stage write before rename, then checks the old selected envelope and acknowledgment remain exact and the staging file is removed. |
| Independent consumer-side atomic-save implementation | `tests/installed-consumer/muhtari_save.c`: `commit_save`, `run_writer`, `run_restorer`, `run_failed_update` | Reinforces stage/rename/readback-before-ack, fresh-process import ordering, and pre-rename failure semantics. The GabbaBoy helper is the closer fit for this phase. |

## Recommended implementation shape

1. Add a combined source-consumer producer role that opens the selected MBC1 route, advances to the literal R2 media state, captures a public snapshot, and commits the R2 save. It then advances to R3 and commits the newer selected save using the existing atomic helper and same acknowledgment object. Persist the snapshot and selected R3 envelope in the supervisor's scratch directory; exit normally and report the generated fixture digest and producer PID.
2. Have the CMake supervisor launch a separate restorer process and require its PID to differ. The restorer validates the exact R3 envelope and generated fixture, imports R3 before any positive work, retains a byte-for-byte copy of the selected record and its reconstructed acknowledgment, restores the snapshot to R2, and proves guest media is R2 while the selected envelope and acknowledgment are unchanged.
3. Before an accepted replacement, inject the existing pre-rename R2 write failure and assert the selected R3 envelope, acknowledgment, and restored live machine remain unchanged. Then explicitly commit the restored R2 bytes, reopen and validate that exact R2 record, and only then acknowledge the new selection. Finally advance the restored guest and check the independent literal continuation.
4. Register the journey in the existing source CTest inventory with exact markers, per-process timeouts, required-test membership, and a distinct-process assertion. Add a wrong-oracle negative control that fails ordinarily with a class-specific diagnostic and never emits the normal success marker. Keep existing save and snapshot regressions intact.

This sequence proves the important separation directly: importing R3 initializes the host's current acknowledgment; machine restore rewinds only emulated media to R2; a controlled failed R2 replacement cannot acknowledge; a successful R2 replacement is acknowledged only after exact reopen verification.

## Footguns and anti-patterns

- Do not use snapshot restore as a save operation. It must not call the host save commit or publish a new acknowledgment.
- Do not pass the live acknowledgment to `save_import_validated_for` before establishing the selected R3 record; that helper can publish an acknowledgment as part of import. Keep the import/selection step explicit and snapshot the acknowledgment before restore.
- Do not infer R2/R3 from `guest_generation` alone. It is receiver-local and can change on media import/restore. Assert the complete 8 KiB media span against independent literal expectations and compare exact envelope bytes/digests.
- Do not say the existing `host_revision` counter survives restart: it is not serialized in the envelope. Use the exact R3 envelope identity for selection and compare the restorer's in-process acknowledgment before/after snapshot restore. A durable monotonic host revision ledger would be a separate mechanism and is not required here.
- Do not acknowledge a successful R2 replacement before same-path reopen, exact byte comparison, and envelope validation finish.
- Do not treat the injected prefix-write control as abrupt-exit, crash, or power-loss testing. It is an orderly pre-rename failure path only.
- Keep the snapshot opaque and bound to the exact Phase 9 build/profile/configuration/content identity. Do not weaken the existing checksum/identity refusals or add a second snapshot format.
- Do not stage or execute the relocated package consumer here; that evidence belongs to Phase 11.

## Verification guidance

- Fast feedback should use the affected source consumer object/link preflight, then the new focused CTest and existing snapshot/save cases.
- Final acceptance should use the canonical Phase 10 source gate on the exact final source fingerprint, with its generated fixture digest, explicit test inventory/JUnit membership, zero skips, normal producer/restorer exits, distinct PIDs, exact R2/R3 spans, exact R3 preservation across restore and failed replacement, reopened R2 acknowledgment, and independent continuation.
- Re-run the relevant compatibility/default-off/API 8 checks already required by the canonical snapshot gate only if Phase 10 changes those inputs; do not claim Phase 9's retained evidence belongs to a new source fingerprint.
- No hosted CI, release, publication, alternate target, installed relocation, or Playstead runtime test is in scope.

## Evidence basis and limitations

The primary evidence is the live repository code named above, Phase 9's exact-source qualification, and the Phase 10 approved context/requirements. A delegated researcher supplied a checkpoint identifying the same existing save helpers and the need to retain R3 acknowledgment across a snapshot restore, but did not produce a durable research file before its bounded wait ended. This artifact records independently inspected local code patterns and deliberately keeps the unresolved serialization boundary visible: the current host revision counter is not part of the envelope.
