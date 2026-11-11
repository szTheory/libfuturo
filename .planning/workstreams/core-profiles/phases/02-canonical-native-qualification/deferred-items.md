# Deferred items — Phase 2 canonical native qualification

## PAL fixture digest is mislabeled in route reports

- **Status:** Open; discovered during final report review on 2026-11-11.
- **Evidence:** `scripts/check-muhtari-api8.sh` takes the first `muhtari_api8_fixture_identity` line from `LastTest.log` for both `fixture_sha256` and `pal_fixture_sha256`. The line is emitted by the NTSC snapshot test. `tests/installed-consumer/muhtari_pal.c` instead builds its input with `lf_build_muhtari_fixture`; `lf_build_muhtari_snapshot_fixture` starts from that base, then overwrites the title and ROM. The source and installed reports therefore put the snapshot input digest in the PAL-labeled field.
- **Impact:** Both PAL consumers passed, and their source, executable, and oracle hashes are recorded. The `pal_fixture_sha256` value itself does not identify the bytes loaded by the PAL consumer; do not cite that field as a measured PAL-input digest.
- **Scope:** This plan explicitly kept the route script and production result validator unchanged. No route, validator, or consumer edits were made for this pre-existing issue.
- **Recommended follow-up:** Correct the field at its source by computing/reporting the PAL input digest from the exact generated fixture (or rename/remove the digest field if source and consumer identity is the intended evidence), then add a negative control that rejects a mismatched PAL fixture identity. Run the focused evidence contract and one final canonical route after the fix.

## Native Linux and hosted qualification

- **Status:** External gate remains open as planned.
- **Next action:** The maintainer establishes the exact authorized source/ref/workflow mapping; the agent then validates it and runs the existing native Linux workflow. Do not repeat unchanged remote discovery or use emulation as a substitute.
