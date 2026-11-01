---
status: testing
phase: 02-Real-Core Session and Defined Failures
source:
  - 02-01-SUMMARY.md
  - 02-02-SUMMARY.md
  - 02-03-SUMMARY.md
started: 2026-11-01T03:42:54.081Z
updated: 2026-11-01T03:42:54.081Z
---

## Current Test

All nine deliverables below are covered by passing automated checks. Awaiting maintainer confirmation of this evidence summary.

## Tests

### 1. Exact pinned real session
expected: A public-only consumer loads generated NROM content through the pinned Nesturbator core, samples both controller ports, advances frames, and matches literal RGB24 and silent PCM output.
result: pass
source: automated
coverage_id: 02-01-D1
verification: "./scripts/check.sh — nesturbator_session; source 2338608ab184f040620a30d17756f5e06a42d4e3"

### 2. Real-session output and boundaries
expected: Frame budget, zero-work behavior, two-port sampling, padded output stride, audio tails/counts, tick units, independent instance state, and retained host copies are checked at the public boundary.
result: pass
source: automated
coverage_id: 02-01-D2
verification: "./scripts/check.sh — nesturbator_session boundary assertions"

### 3. Pinned real-core session result
expected: The pinned core runs through the public consumer and reports real-frame output.
result: pass
source: automated
coverage_id: 02-02-D1
verification: "./scripts/check.sh — nesturbator_session"

### 4. Refused replacement loads preserve the session
expected: Malformed, unsupported, over-limit, and allocator-refused replacement loads preserve the active session, pending input, metadata, and caller storage against a same-history control.
result: pass
source: automated
coverage_id: 02-02-D2
verification: "./scripts/check.sh — nesturbator_load_failures"

### 5. Frame rejection and terminal JAM behavior
expected: Frame preflight rejection preserves state and buffers; JAM stays latched without partial output, and a successful reload recovers.
result: pass
source: automated
coverage_id: 02-02-D3
verification: "./scripts/check.sh — nesturbator_frame_failures"

### 6. Profile and seam documentation
expected: The real-core profile and seam documents distinguish measured current behavior from source facts and unrun claims.
result: pass
source: automated
coverage_id: 02-02-D4
verification: "docs/nesturbator-profile.md and docs/nesturbator-seams.md reviewed against local consumer results"

### 7. Deterministic synthetic boundaries
expected: Public synthetic checks distinguish invalid, unsupported, limit, output-pressure, and controlled allocation failures while checking missing/empty load spans, canaries, and unchanged continuation.
result: pass
source: automated
coverage_id: 02-03-D1
verification: "./scripts/check.sh — synthetic_boundaries"

### 8. Calibrated real RGB oracle
expected: The normal pinned real-session literal comparison passes, while changing one expected byte fails with exit 1 and the exact mismatch diagnostic.
result: pass
source: automated
coverage_id: 02-03-D2
verification: "./scripts/check.sh — nesturbator_session and nesturbator_oracle_negative_control"

### 9. Required local verification route
expected: The canonical route requires all scoped synthetic, real-session, load-failure, frame-failure, and oracle-calibration tests and records the generated fixture identity.
result: pass
source: automated
coverage_id: 02-03-D3
verification: "./scripts/check.sh — all nine required CTests; fixture SHA256 e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"

## Summary

total: 9
passed: 9
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

None reported.

## Known Limits

- CORE-03 remains pending for broad parser-input coverage; the passing checks cover the named refusal and allocation cases only.
- No additional hosted CI dispatch or hardware execution was performed.

## Confirmation

Awaiting maintainer confirmation of the automated evidence summary above.
