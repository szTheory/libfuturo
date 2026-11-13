---
phase: quick-261112-fps
plan: "01"
type: quick
wave: 1
depends_on: []
files_modified:
  - scripts/check.sh
  - scripts/verification-identity-fields.sh
  - tests/verification_identity_fields.sh
  - CMakeLists.txt
  - docs/development.md
autonomous: true
requirements: []
estimate:
  tasks: 1
  confidence: high
must_haves:
  truths:
    - "The aggregate verification identity names the Nesturbator battery snapshot and GabbaBoy build-input fingerprints with distinct keys."
    - "Missing, duplicate, or malformed fingerprint identity data fails closed."
    - "The canonical required-test inventory includes the focused identity control."
  artifacts:
    - path: scripts/verification-identity-fields.sh
      provides: "Dependency-free scoped fingerprint serialization for the aggregate identity record."
    - path: tests/verification_identity_fields.sh
      provides: "Positive and negative controls for scoped evidence identity fields."
---

# Quick 261112-fps: Clarify verification fingerprint scopes

## Task

Rename the generic Nesturbator battery-snapshot fingerprint key only when it is copied into the aggregate `verification-identity.txt`, and add the GabbaBoy declared-build-input fingerprint with its source commit. Keep the route-local report schema unchanged. Add a required CTest regression for the positive identity and missing, duplicate, and malformed cases; document the two aggregate keys.

## Validation

- Run the focused identity script and its registered CTest.
- Confirm the generated CMake required-test manifest matches `scripts/check.sh`'s expected list.
- Run the documentation contract, shell syntax/lint, and whitespace checks.
- Do not rerun the multi-minute canonical route: this changes aggregate report labels only, and the new controls execute independently.

## Evidence boundary

This clarifies future aggregate evidence. It does not rewrite the archived v1.0 evidence or change GabbaBoy qualification claims.
