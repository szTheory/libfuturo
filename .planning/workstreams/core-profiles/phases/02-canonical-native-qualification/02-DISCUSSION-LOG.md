# Phase 2 Discussion Log: Canonical Native Qualification

**Date:** 2026-11-11

Three bounded read-only reviews covered the API 8 route/evidence contract, public profile documentation, and an adversarial DevOps/security/release pass. Their recommendations were reconciled against the accepted roadmap, source code, current tests, and exact local route evidence.

| Decision | Alternatives considered | Selected recommendation and rationale |
|---|---|---|
| PAL qualification topology | Keep PAL inside the existing API 8 route; create a separate PAL command/job | Keep one route. It already requires source and relocated-installed PAL results and binds their profile, fixture, build, consumer, and result identities. A second route/job would duplicate builds and evidence. |
| Public guide layout | Add PAL to `docs/muhtari-profile.md`; create a separate PAL page | Extend the existing authoritative guide with a separate PAL section and update the README summary. This avoids duplicated core identity, ownership, and platform-limit statements. |
| Required-evidence controls | Rely on current general validator controls; add PAL-specific cases; duplicate all route controls | Add only direct PAL registration and skipped-JUnit mutations not covered by the current specific cases. The existing matrix already tests failed/skipped PAL result rows, identity mismatch, and general registration/JUnit refusal. |
| Workflow artifact retention | Keep in-run validation; add an upload action | Keep the existing job and its validator. The current acceptance requires a passing run bound to the exact source and reports; it does not require downloadable post-run artifacts. An upload action adds workflow and contract surface without a demonstrated need. Revisit only if that acceptance changes. |
| CI efficiency | Add caching/sharding/retries or change timeout; leave measured path unchanged | Leave it unchanged. The local route is short, and there are no hosted queue/setup/runtime measurements establishing a bottleneck. Do not count emulated Linux as native qualification. |
| External gate | Retry GitHub discovery or dispatch on a nearby ref; preserve the gate and continue local work | Preserve it. The checkout has no Git remote and the exact tested commit `9b15ecca701db382582c4b420a2b0891c9906620` was not found in `szTheory/libfuturo`. Do not repeat this read-only lookup unless the source/ref changes; continue local docs and validator work and keep CI-01 pending. |

## Evidence reviewed

- Phase 1 verification: source and relocated installed PAL consumers passed on macOS arm64 in `api8-20261111T211112Z-19824`, bound to `9b15ecca701db382582c4b420a2b0891c9906620` and the same nonempty source fingerprint; 17 source and 7 installed CTests passed.
- Current canonical route files: `scripts/check-muhtari-api8.sh`, `cmake/ValidateMuhtariApi8Results.cmake`, `tests/muhtari_api8_result_controls.cmake`, and `.github/workflows/muhtari-api8-linux.yml`.
- Existing public documentation and contract checks: `docs/muhtari-profile.md`, `README.md`, `cmake/ValidateMuhtariDocs.cmake`, and `tests/muhtari-api8-docs-contract.cmake`.
- GitHub repository and exact tested-commit lookup were performed read-only because the local source commit changed; the exact commit was absent. No workflow run or remote write was attempted.

## Open decisions

None for the locally accepted scope. The exact remote ref/branch mapping is an external maintainer gate; it does not prevent this phase's local documentation and evidence-control work.
