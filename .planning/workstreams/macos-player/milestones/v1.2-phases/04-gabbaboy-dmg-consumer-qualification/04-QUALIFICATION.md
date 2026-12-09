# Phase 4 Qualification: GabbaBoy DMG Consumer

**Current closeout result: PASS.** The same-source qualification was refreshed after Phase 6 and passed for the selected generated GabbaBoy DMG route on macOS arm64. Current source, fixture, both consumers, package identity and relocated path-denial evidence are bound in the [route record](evidence/source-route.json) and [qualification manifest](evidence/qualification-manifest.json).

- Source consumer: 3/3 focused cases passed; four oracle/package/result controls passed.
- Relocated installed consumer: 41/41 cases passed with checkout, source-build and original-stage reads denied in the downstream child.
- The current commit is `cef893e39ad5e4c5aa9b09bf37059b12bf1f2883`; effective input fingerprint is `4006eba6c44fddd76e58eadd4824028b8e8db7a936e49a1e21ce544ac2e9fe5a`.
- The generated battery fixture is 32 KiB, MBC1+RAM+battery, and independently matches the expected header and digest.

See [the post-Phase 6 refresh](04-POST-PHASE6-REFRESH.md) for the exact toolchain, commands, timing, identities, first-attempt sandbox diagnosis, final validation, and evidence paths. The earlier [post-Phase 5 refresh](04-POST-PHASE5-REFRESH.md) is historical and does not replace this current-source record.
