# Phase 08: Ubuntu Window, Picker, and Audio Feasibility - Pattern Map

**Mapped:** 2026-12-04
**Files analyzed:** 5 conditional Plan 08-06 outputs
**Analogs found:** 4 / 5

## Current Gate and Scope

This map follows the current D8-09 decision and the conditional 08-06 plan. The two reviewed 08-08 snapshots were blocked (`instance_status=impaired`, `ping_status=ConnectionLost`, stale heartbeat); they are observations at their recorded times, not proof of current health. No polling, AWS/SSM request, guest or VM action, reservation, dispatch, IAM change, SSH, GUI interaction, or sibling-repository write is in scope for this preparation.

Plan 08-06's conditional implementation and attempt-4 evidence remain unrun while the delivery gate is blocked. A future attempt requires a useful fixed read showing the same VM running, both EC2 checks `ok`, attempt-3 invocation fields consistent, and SSM `Online` with a last ping no older than five minutes. Independent review and separate explicit approval remain required before any guest command.

**Private-helper blocker:** Plan 08-06 requires a distinct fixed attempt-4 readback-only selector and guard: durable exclusive reservation and send-intent binding, exact target/document/policy/history binding, overlap rejection, bounded readback, and no redispatch. The current tracked checkout does not establish that capability. Its attempt-3 runner is a send-capable wrapper path; it is not evidence of an attempt-4 capture-only route. The private helper was not inspected for this pattern map. Do not assign or assume its route. If that route cannot later be proven from tracked source and offline fixtures, record the exact blocker and stop before code, reservation, operation review/approval, or guest work.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/check-ubuntu-desktop-feasibility.py` | utility | transform / file-I/O | Same checker: attempt-3 evidence validator and authorized diagnostic writer | role-match; conditional |
| `tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py` | test | file-I/O / transform | `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py` | strong role and flow match; conditional |
| `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-06-OPERATION-REVIEW.md` | utility (review artifact) | file-I/O | None for a fixed-operation review with this separate approval and private-route gate | no analog |
| `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-06-SUMMARY.md` | utility (phase record) | transform / file-I/O | `.planning/milestones/v1.0-phases/01-executable-synthetic-session/01-01-SUMMARY.md` | role-match |
| `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-4.json` | utility (evidence record) | file-I/O | Attempt-3 evidence schema and exclusive evidence writer in `scripts/check-ubuntu-desktop-feasibility.py` | role-match; conditional on reservation/readback |

## Pattern Assignments

### `scripts/check-ubuntu-desktop-feasibility.py` (utility, transform / file-I/O)

**Analog:** `scripts/check-ubuntu-desktop-feasibility.py` (tracked; the existing Phase 8 checker).

**Imports and project conventions** (lines 4-23): standard-library only; use `Path`, typed values, explicit hashing/JSON, and `ValidationError` rather than adding a dependency.

```python
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import stat
import sys
from typing import Any
```

**Strict record pattern** (lines 3115-3148): build a new attempt-specific exact-key schema; bind source and fixed-document digests; derive selection from validated evidence instead of trusting a submitted boolean. Keep earlier schemas and records unchanged. The planned attempt-4 public schema and nested `document` field set are specified by `08-06-PLAN.md`.

```python
def validate_attempt3_evidence_record(evidence: Any) -> dict[str, Any]:
    keys = {
        "schema", "attempt_number", "runner_result", "runner_process_exit",
        "source_sha256", "proposed_document_sha256", "send_count",
        "private_envelope", "candidate_selected",
    }
    if (not isinstance(evidence, dict) or set(evidence) != keys
            or evidence.get("schema") != ATTEMPT3_EVIDENCE_SCHEMA
            or evidence.get("attempt_number") != 3):
        raise ValidationError("attempt-3 evidence schema is invalid")
    if evidence["source_sha256"] != source_hashes():
        raise ValidationError("attempt-3 evidence source hashes are stale")
```

**Sanitized input and immutable writer pattern** (lines 3614-3670): cap input size, reject duplicate JSON keys, validate before writing, create an owner-only temporary file, fsync it, link exclusively, then fsync the parent directory. The authorized diagnostic adapter hard-codes zero sends and false candidate selection. Reuse these local evidence mechanics for a distinct schema only; they do not prove private reservation provenance.

```python
payload = sys.stdin.buffer.read(MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES + 1)
if len(payload) > MAX_AUTHORIZED_DELIVERY_DIAGNOSTIC_BYTES:
    raise ValidationError("authorized delivery diagnostic input exceeds the size limit")
value = json.loads(payload.decode("utf-8"), object_pairs_hook=_unique_json_object)
...
os.fchmod(fd, 0o600)
stream.write(canonical_json(value) + b"\n")
stream.flush()
os.fsync(stream.fileno())
os.link(temporary, path)
```

**Guest validation and errors** (lines 733-785, 4188-4198): pass bounded guest data through `validate_guest_record`; keep invalid, blocked, and passing outcomes separate. The CLI turns `ValidationError` into a fixed sanitized JSON blocker and exit 2. Do not log service bodies, command/instance identifiers, or raw guest output.

```python
except ValidationError as error:
    print(json.dumps({"status": "blocked", "reason": str(error)}, sort_keys=True), file=sys.stderr)
    return 2
except (OSError, subprocess.SubprocessError):
    print(json.dumps({"status": "blocked", "reason": "local operation failed"}, sort_keys=True), file=sys.stderr)
    return 2
```

**Dispatch boundary:** current CLI modes include `--run-native-attempt-3` and its branch calls `run_native_attempt_3()` (lines 4122-4124, 4150-4154). That path starts a wrapper process (lines 3036-3060), so it must not be reused for the planned capture-only mode. No tracked attempt-4 capture mode or private fixed readback-only selector was found. Keep any future capture mode separate and incapable of reaching dispatch; do not implement it until the private-helper blocker above is resolved.

---

### `tests/ubuntu-desktop-feasibility/attempt-4-evidence-test.py` (test, file-I/O / transform)

**Analog:** `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py` (tracked).

**Fixture isolation and round-trip pattern** (lines 26-105, 125-176): use generated synthetic envelopes and a disposable checkout with copied tracked inputs. Exercise CLI capture/validation in that temporary path and assert historical records retain their original hashes. Do not feed real service data or persist synthetic evidence in the phase directory.

**Offline negative controls** (lines 177-282, 503-518): cover malformed/duplicate/extra fields, stale or mismatched digests, untrusted provenance, partial native scenarios, replay, send-count contradictions, and cleanup failures. Monkeypatch process and network entry points to prove offline modes cannot call them. For attempt-4 tests, also prove arbitrary inputs cannot reach a production evidence writer and no fixture can create authoritative evidence.

```python
with (
    patch.object(checker.subprocess, "run", side_effect=AssertionError("process call")),
    patch.object(checker.subprocess, "Popen", side_effect=AssertionError("process call")),
    patch.object(socket, "create_connection", side_effect=AssertionError("network call")),
    redirect_stdout(io.StringIO()),
):
    self.assertEqual(checker.main(["--record-delivery-diagnostic-evidence"]), 0)
    self.assertEqual(checker.main(["--validate-delivery-diagnostic-evidence"]), 0)
```

**Current applicability:** this test file is a conditional plan output, not a task to create while D8-09 blocks the route. If the helper capability is not verified, record the blocker and leave the attempt-4 code and fixtures unrun.

---

### `08-06-OPERATION-REVIEW.md` (review artifact, file-I/O)

**Analog:** no tracked close analog found. Existing checker reviews do not establish the required fixed private attempt-4 guard or the separate approval boundary.

The plan requires this artifact to record either a fully bound, independently reviewed operation or the pre-approval blocker. Under the current D8-09 gate, no operation can be presented. Record that the snapshots are blocked and time-bound, the later read-only resume conditions, and the unverified private-helper capability. Do not record an approval, reservation, current healthy state, or request for the guest operation.

---

### `08-06-SUMMARY.md` (phase record, transform / file-I/O)

**Analog:** `.planning/milestones/v1.0-phases/01-executable-synthetic-session/01-01-SUMMARY.md` (tracked).

**Summary structure** (lines 1-30): keep phase/plan metadata, outcome and key files concise; separate checked results from blocked or unrun work. The new summary should state the read-only stop, leave HOST-13 and QUAL-05 pending, and name the precise resumption gate. Do not claim current target health from the timestamped 08-08 snapshots.

```yaml
phase: 01-executable-synthetic-session
plan: "01"
requires: []
provides:
  - ...
key-files:
  created: []
  modified: []
coverage: []
```

**Current applicability:** a concise offline blocker summary can be prepared if the parent execution asks for it; this pattern map itself changes no summary or status file.

---

### `evidence/desktop-feasibility-replacement-attempt-4.json` (evidence record, file-I/O)

**Analog:** attempt-3 evidence record and file validator in `scripts/check-ubuntu-desktop-feasibility.py` (tracked; lines 3015-3030, 3115-3172), plus its exclusive evidence writer (lines 3896-3928).

Use a separate attempt-specific exact schema, pin the exact diagnostic/review/source digests and document/request identities, validate sanitized guest data, and create the result exclusively with owner-only permissions. The plan permits this evidence file only after a distinct reservation and bounded terminal readback; lost terminal proof remains unresolved. The current blocked gate means do not create or alter this record, and do not treat an absent file as a zero-send result.

## Shared Patterns

### Exact schemas and provenance

**Source:** `scripts/check-ubuntu-desktop-feasibility.py`, lines 3115-3172 and 3593-3637.
**Apply to:** attempt-4 validator, capture result, and evidence file.

Keep the attempt-4 field allowlist separate from attempts 1-3; reject extra keys, duplicate JSON keys, stale digests, malformed nested records, and inconsistent outcome fields. Do not weaken or rewrite pinned historical validators or evidence.

### Atomic, immutable evidence

**Source:** `scripts/check-ubuntu-desktop-feasibility.py`, lines 3628-3670.
**Apply to:** future attempt-4 evidence after its reservation/readback conditions are met.

Validate before write, enforce owner-only mode, fsync, and use exclusive creation. The local writer pattern does not replace or prove the private reservation guard.

### Offline fixtures and no-send controls

**Source:** `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py`, lines 125-176 and 503-518.
**Apply to:** the conditional attempt-4 evidence test.

Use synthetic data in a disposable checkout; assert positive and blocked result cases; preserve historical file digests; patch network and process APIs to fail if touched. No fixture should write to the production phase evidence path.

### Private-helper capability gate

**Source:** `08-06-PLAN.md` Task 1 and the D8-09 decision in `08-CONTEXT.md`; no tracked implementation analog found.
**Apply to:** attempt-4 capture, reservation, pre-send audit, and exact readback.

Do not copy the attempt-3 send wrapper as a capture pattern. Before any conditional implementation or operation review, the fixed private route must be proven from tracked source and offline fixtures to reserve durably, bind the reviewed operation and exact prior history, reject active/ambiguous commands, and read back without redispatch. If that proof is unavailable, keep the plan blocked and identify the missing capability explicitly.

## No Analog Found

| File or capability | Reason |
|--------------------|--------|
| `08-06-OPERATION-REVIEW.md` operation/approval structure | No tracked close analog for this specific fixed one-shot operation review and independent approval boundary. |
| Private attempt-4 selector, exclusive reservation, overlap audit, and readback route | Not established by tracked checkout source; the private helper was not inspected. Attempt-3's wrapper launches a send-capable route and cannot stand in for capture-only proof. |

## Metadata

**Analog search scope:** tracked `scripts/`, `tests/ubuntu-desktop-feasibility/`, the conditional Plan 08-06 file list, and one tracked milestone summary. No sibling repository or cloud service was inspected.
**Tracked source analogs:** `scripts/check-ubuntu-desktop-feasibility.py`; `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py`; `.planning/milestones/v1.0-phases/01-executable-synthetic-session/01-01-SUMMARY.md`.
**Pattern extraction date:** 2026-12-04.
