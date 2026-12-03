# Phase 8: Ubuntu Window, Picker, and Audio Feasibility — Pattern Map

**Mapped:** 2026-12-03  
**Files analyzed:** 1 named implementation file, 1 inferred evidence artifact, 1 diagnostic test role with no path specified  
**Analogs found:** 2 / 3 (one exact implementation analog, one partial test-pattern analog)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/check-ubuntu-desktop-feasibility.py` (extend the offline diagnostic/evidence path) | utility | request-response, transform, file-I/O | `scripts/check-ubuntu-desktop-feasibility.py` | exact |
| New sanitized delivery-diagnostic evidence record (exact filename not named in CONTEXT/RESEARCH) | model | transform, file-I/O | Evidence writer and validators in `scripts/check-ubuntu-desktop-feasibility.py` | role-match |
| Diagnostic-specific offline fixture/test module (path not named in CONTEXT/RESEARCH) | test | transform | `tests/ubuntu-desktop-feasibility/session-recovery.py` self-test structure | partial; no delivery-diagnostic test analog |

The refreshed inputs explicitly call for a separate diagnostic schema/record and offline controls, but do not name a new source or evidence filename. Keep the attempt-3 record and all historical evidence paths unchanged. The checker is the only named checkout implementation file for this work. The research does not establish that the approved private adapter currently exposes any of the requested read operations.

## Pattern Assignments

### `scripts/check-ubuntu-desktop-feasibility.py` (utility, request-response / transform / file-I/O)

**Analog:** `scripts/check-ubuntu-desktop-feasibility.py` (tracked; current Phase 8 helper)

**Imports and path conventions** (lines 6–22, 30–36):

```python
import argparse
import ast
import base64
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import signal
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
PHASE_DIR = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"
EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility.json"
ORIGINAL_RECOVERY_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement.json"
REPLACEMENT_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-2.json"
ATTEMPT3_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-3.json"
PROBE_DIR = ROOT / "tests/ubuntu-desktop-feasibility"
```

Use the standard library and the established repo-root/phase-relative path pattern. A separate diagnostic file must have its own evidence path and schema; do not point it at any existing attempt path.

**Auth/guard boundary:** The checkout helper has no reusable cloud-auth implementation. It invokes fixed private operations only through explicit CLI modes (lines 3364–3377). Keep identity, command IDs, instance IDs, and any raw service response inside the already-approved private readback boundary. The diagnostic path should consume only its exact reserved/readback result and already-approved read-only signals; it must not reuse a send mode or add permissions.

**Core schema pattern** (lines 1347–1353, 1419–1425):

```python
ATTEMPT3_PRIVATE_FIELDS = {
    "contract", "attempt_number", "outcome", "document_name", "document_sha256",
    "document_service_sha256", "send_document_hash_sha256", "document_hash_type",
    "document_version", "readback_step_name", "target_scope", "dispatch_state",
    "send_count", "terminal_status", "readback_status", "guest_result",
    "guest_response_code", "error", "prior_attempts", "preflight_audit", "send_error",
}

def normalize_attempt3_envelope(value: Any, expected_doc_hash: str) -> dict[str, Any]:
    """Validate the one new private attempt-3 contract without touching v1/v2 parsing."""
    if (not isinstance(value, dict) or set(value) != ATTEMPT3_PRIVATE_FIELDS
            or value.get("contract") != "libfuturo.desktop-sdl-feasibility-attempt-3.v1"
            or value.get("attempt_number") != 3
            or value.get("outcome") not in {"preflight_blocked", "attempt_3_sent"}):
        raise ValidationError("attempt-3 private result contract is invalid")
```

Copy the exact-key allowlist and versioned schema approach for the diagnostic record. Keep its parser separate from `normalize_attempt3_envelope` so adding `StatusDetails` or health observations does not silently widen the immutable attempt-3 contract. Reject duplicate JSON keys as the existing evidence reader does, and accept only the status enums, timestamps/ages, and fixed marker values that the research specifies.

**Offline preflight and negative controls** (lines 1550–1560, 1616–1623):

```python
def run_preflight() -> dict[str, Any]:
    if lzma is None:
        raise ValidationError("Python stdlib lzma support is unavailable; bounded SSM payload generation cannot proceed")
    attempt3_saved_evidence_digest = None
    if ATTEMPT3_EVIDENCE_PATH.exists() or ATTEMPT3_EVIDENCE_PATH.is_symlink():
        validate_attempt3_evidence_file(ATTEMPT3_EVIDENCE_PATH)
        attempt3_saved_evidence_digest = hashlib.sha256(ATTEMPT3_EVIDENCE_PATH.read_bytes()).hexdigest()
    missing = [tool for tool in ("cmake", "cc", "python3", "bash", "tar") if shutil.which(tool) is None]
    if missing:
        raise ValidationError("local preflight tools missing: " + ",".join(missing))

    def must_reject(label: str, operation) -> None:
        try:
            operation()
        except ValidationError:
            rejected.append(label)
        else:
            raise ValidationError(f"negative control accepted {label}")
```

Use this offline `must_reject` style for missing, stale, mismatched, duplicate, ambiguous, malformed, and disallowed-policy diagnostic fixtures. Keep fixture runs away from the approved live readback/send wrapper. Existing Phase 8 preflight also compares a saved attempt-3 digest before and after in-memory fixtures (lines 2116–2125); retain that non-mutation guarantee.

**Evidence file validation** (lines 3130–3141):

```python
def validate_attempt3_evidence_file(path: Path = ATTEMPT3_EVIDENCE_PATH) -> dict[str, Any]:
    verify_historical_attempt_records()
    if not path.is_file() or path.is_symlink():
        raise ValidationError("attempt-3 evidence file is missing or unsafe")
    try:
        info = os.lstat(path)
        if stat.S_IMODE(info.st_mode) != 0o600 or info.st_uid != os.getuid():
            raise OSError("evidence permissions")
        evidence = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_unique_json_object)
    except (OSError, json.JSONDecodeError, ValueError) as error:
        raise ValidationError("attempt-3 evidence is unreadable or has unsafe permissions") from error
    return validate_attempt3_evidence_record(evidence)
```

Apply the ownership/mode, symlink, duplicate-key, and strict-record checks to any new sanitized diagnostic file. Do not edit or normalize the historical attempt records to add missing delivery metadata.

**Evidence write and error handling** (lines 3144–3172, 3364–3413):

```python
    path.parent.mkdir(parents=True, exist_ok=True)
    fd = -1
    temporary: Path | None = None
    try:
        fd, name = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".tmp", dir=path.parent)
        temporary = Path(name)
        os.fchmod(fd, 0o600)
        with os.fdopen(fd, "wb") as stream:
            fd = -1
            stream.write(canonical_json(evidence) + b"\n")
            stream.flush()
            os.fsync(stream.fileno())
```

The writer then links a reserved attempt file or atomically replaces the ordinary evidence path and syncs the parent directory (lines 3164–3175). Preserve the separate-path and no-overwrite rule. The existing command-line interface uses mutually exclusive modes and emits a sanitized `{"status":"blocked","reason":...}` on validation or local-operation failure. Add an offline diagnostic validator as its own mutually exclusive mode; do not make it fall through to a native operation. Raw console buffers must be parsed only in memory, and only validated fixed markers may reach the record.

**Testing pattern:** `tests/ubuntu-desktop-feasibility/session-recovery.py` (lines 819–852, 1206–1218) shows temporary-directory fixtures, injected fake state/clock, explicit expected blockers, and a separate `--self-test` mode. It is a partial harness analogue only: those tests exercise guest session recovery, not AWS delivery diagnosis. The existing checker’s inline `run_preflight` negative controls are the closer place to add the new parser/refusal fixtures if no separate test module is needed.

---

### New sanitized delivery-diagnostic evidence record (filename not specified)

**Analog:** `scripts/check-ubuntu-desktop-feasibility.py`

**Pattern:** Use a distinct versioned JSON schema and path. Reuse the checker’s canonical JSON encoding, strict allowlisted validation, owner-only file safeguards, and no-overwrite behavior where appropriate. Preserve the exact attempt-3 evidence bytes and hash. Store only sanitized facts needed to report invocation `StatusDetails`, EC2 lifecycle/status checks, an already-permitted heartbeat, and optional recognized marker state/timestamp. Never include command/instance identifiers or raw response/console output.

**Readback and interpretation:** The local codebase contains no implementation for the approved AWS read-only adapter. Research requires exact attempt-3 command/plugin reconciliation, complete matching target reads, five-minute heartbeat freshness when already permitted, and a no-send stop on any missing or ambiguous required evidence. Console markers are supplementary; absent or stale markers remain inconclusive. Do not infer desktop, picker, portal, or audio readiness from those control-plane signals.

---

## Shared Patterns

### Strict schema and immutable history

**Source:** `scripts/check-ubuntu-desktop-feasibility.py`, lines 1347–1425 and 3130–3141.  
**Apply to:** Diagnostic parser, evidence model, and validator.

Use separate exact-key schemas for new records; reject unexpected and duplicate keys. Verify historical record hashes and source identity without rewriting the records.

### Offline fixtures and fail-closed result

**Source:** `scripts/check-ubuntu-desktop-feasibility.py`, lines 1616–1623 and 2116–2125; `tests/ubuntu-desktop-feasibility/session-recovery.py`, lines 819–852.  
**Apply to:** New parser, status/age gates, marker allowlist, and zero-send decision tests.

Inject service-shaped values into local fixtures. Assert both accepted states and explicit refusal for malformed, missing, stale, inconsistent, duplicate, or ambiguous evidence. Prove fixtures do not alter the pinned historical evidence.

### Sanitization and no-send boundary

**Source:** Refreshed `08-CONTEXT.md` delivery-diagnosis amendment; `08-RESEARCH.md` patterns 1–3.  
**Apply to:** Any diagnostic adapter and the serialized diagnostic result.

Keep raw control-plane/console output and identifiers private and in memory. A read-only diagnostic path must not invoke the fixed guest send. Keep optional `GetConsoleOutput` use conditional on existing active permission; never add an IAM action to obtain heartbeat.

## No Analog Found

| File/Role | Reason |
|-----------|--------|
| Any standalone delivery-diagnostic helper or diagnostic-specific fixture/test module (new path not named by CONTEXT/RESEARCH) | No tracked checkout code reads SSM delivery details, EC2 health, SSM heartbeat, or console markers into a separate sanitized diagnostic schema. `session-recovery.py` is only a generic fake-driven self-test pattern, not a delivery-diagnostic implementation. Use the checker’s schema and fixture conventions above; do not invent an AWS adapter pattern. |

## Metadata

**Analog search scope:** `scripts/`, `tests/ubuntu-desktop-feasibility/`, and Phase 8 research/context paths in this checkout. No sibling repository or cloud service was inspected.  
**Tracked analogs named:** `scripts/check-ubuntu-desktop-feasibility.py`, `tests/ubuntu-desktop-feasibility/session-recovery.py`.  
**Pattern extraction date:** 2026-12-03.
