# Deferred items — Phase 2 canonical native qualification

## PAL fixture digest is mislabeled in route reports

- **Status:** Closed in Quick `261111-pcs` on 2026-11-11; later hardened in commit `4fb7d1c` after code review.
- **Evidence:** `scripts/check-muhtari-api8.sh` takes the first `muhtari_api8_fixture_identity` line from `LastTest.log` for both `fixture_sha256` and `pal_fixture_sha256`. The line is emitted by the NTSC snapshot test. `tests/installed-consumer/muhtari_pal.c` instead builds its input with `lf_build_muhtari_fixture`; `lf_build_muhtari_snapshot_fixture` starts from that base, then overwrites the title and ROM. The source and installed reports therefore put the snapshot input digest in the PAL-labeled field.
- **Resolution:** The PAL consumer now hashes the exact input buffer supplied to `lf_load`; both source and relocated-installed scripts extract PAL-specific records from their own CTest output. The validator independently checks PAL bytes/digest against standalone PAL records while retaining the NTSC identity checks. Negative controls cover mismatches, shared false claims, missing/conflicting output, distinct PAL and NTSC fixture sizes, and an identity marker embedded in unrelated text. The parser accepts only a line-boundary record, optionally preceded by CTest's numeric `N:` prefix.
- **Current evidence:** `build/muhtari-api8/evidence/api8-20261111T235435Z-37076/` has passing source and installed reports. Both report 16,512 PAL bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256` and 16,512 NTSC snapshot bytes with SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`. Their own logs each contain five matching standalone PAL records. The distinct-size smoke baseline uses 16,513 PAL bytes versus 16,512 NTSC bytes. See the [Quick summary](../../quick/261111-pcs-correct-api-8-pal-fixture-identity-bindi/261111-pcs-SUMMARY.md).
- **Historical evidence:** Reports from runs before the Quick fix retain the mislabeled PAL digest; do not reinterpret those historical fields as PAL input hashes.

## Native Linux and hosted qualification

- **Status:** External gate remains open as planned.
- **Next action:** The maintainer establishes the exact authorized source/ref/workflow mapping; the agent then validates it and runs the existing native Linux workflow. Do not repeat unchanged remote discovery or use emulation as a substitute.
