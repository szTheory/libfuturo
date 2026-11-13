---
status: complete
phase: 01-product-a78-playback-app
source: 01-01-SUMMARY.md, 01-02-SUMMARY.md, 01-03-SUMMARY.md
started: 2026-11-13T02:10:00Z
updated: 2026-11-13T02:10:00Z
---

## Current Test

[testing complete]

## Tests

### 1. Product launch and picker boundary
expected: The product bundle has its expected identity, opens the initial picker, and exits cleanly under exact-process supervision.
result: pass
source: automated
evidence: Plan 01 focused product launch smoke; final canonical relocated macOS host route.

### 2. Shared product session and lifecycle checks
expected: Product and test targets use the promoted session source, and timing/tracer checks pass after relocation.
result: pass
source: automated
evidence: Plan 01 focused host_tracer, host_timing, and product launch checks; final canonical run.

### 3. Focused content and keyboard path
expected: Bounded content reading, keyboard input, session sampling, and product picker launch pass against product-owned sources.
result: pass
source: automated
evidence: Plan 01 focused host_content, host_input, host_input_session, and product launch checks; final canonical run.

### 4. Relocated consumer source ownership
expected: The relocation script is syntactically valid and the copied consumer uses its explicit source root.
result: pass
source: automated
evidence: Plan 01 shell syntax, diff check, source ownership check, and Plan 03 canonical relocated route.

### 5. Product-owned display adapter
expected: Production and test targets use one product-owned display adapter and palette-provenance source.
result: pass
source: automated
evidence: Plan 02 focused host_display check and final canonical run.

### 6. Product-owned native audio path
expected: Production and test targets use one product-owned native audio output and buffer-pool implementation.
result: pass
source: automated
evidence: Plan 02 focused host_audio check and final canonical run.

### 7. Standalone product bundle and notices
expected: The product builds against the installed public package, contains required notices, and contains no diagnostic A78 fixture.
result: pass
source: automated
evidence: Plan 02 standalone product build and Plan 03 actual bundle-boundary check.

### 8. User documentation contract
expected: The guide accurately documents picker-only A78 use, controls, supported target, and product limits.
result: pass
source: automated
evidence: Plan 02 documentation checker and canonical product_documentation result.

### 9. Product host smoke checks
expected: Product launch, documentation, tracer, display, and audio checks pass on local macOS arm64.
result: pass
source: automated
evidence: Plan 02 focused host_tracer, host_display, host_audio, product launch, and documentation checks; final canonical run.

### 10. Product bundle negative controls
expected: The actual product bundle excludes test-only controls and game fixtures, and calibrated contamination and forbidden-argument controls are rejected.
result: pass
source: automated
evidence: Plan 03 product_bundle_boundary and product_bundle_boundary_controls in the final canonical run.

### 11. Picker cancellation and replacement
expected: Initial cancellation leaves the app idle; selecting caller-owned A78 content enters the shared host path; replacement cancellation preserves the same advancing session.
result: pass
source: automated
evidence: Plan 03 product_launch_smoke, native_open_retry, and relocated installed macOS host route.

### 12. Invalid-content feedback and retry
expected: Invalid or changing caller files produce bounded accessible feedback, release failed candidates once, avoid private-path/content leaks, and allow successful retry.
result: pass
source: automated
evidence: Plan 03 host_content, native_open_retry, product_picker_contract, product_picker_controls, macOS host evidence controls, and relocated installed route.

## Summary

total: 12
passed: 12
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

[]

All recorded coverage is agent-run automated evidence. There are no manual UAT actions for the maintainer to repeat. The evidence applies to the selected local macOS arm64 A78 route and does not establish named-game compatibility, other targets, public signing/notarization, or release readiness.
