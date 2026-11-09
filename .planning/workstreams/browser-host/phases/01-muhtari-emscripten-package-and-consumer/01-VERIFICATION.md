---
phase: 01-muhtari-emscripten-package-and-consumer
verified: 2026-11-09T23:02:33Z
status: passed
score: 3/3 phase requirements verified
---

# Phase 01 Verification: Muhtari Emscripten Package and Consumer

**Status:** PASS  
**Verified source:** `a28cccd03bc47e0b066aca668c99e00a6b45d85a`  
**Scope:** One Muhtari v0.11.1/API 8 profile and generated fixture identity; Emscripten 7.0.0; Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64.

## Phase Requirements

| Requirement | Result | Evidence |
|---|---|---|
| BUILD-01 | PASS | [Plan 01 summary](01-01-SUMMARY.md): exact API 8 package builds through the Nesturbator-free web graph; the native default remains separate. |
| BUILD-02 | PASS | [Plan 02 summary](01-02-SUMMARY.md): copied public C consumer configures/links using only the moved `libfuturo::web` package; positive identity creates/destroys the instance, and mismatch refuses before content access. |
| BUILD-03 | PASS | [Browser report](../../../../../build/browser-package/20261109T223611Z-73774/evidence/browser-report.json): final JavaScript/WebAssembly execute in the pinned browser, both scenarios pass, and fetched artifact digests match. |

## Required Verification

- `scripts/check-browser-package.sh --consumer-only` passed for the relocated package and public consumer. Final full-route evidence supersedes its earlier build-only scenario results.
- `scripts/check-browser-package.sh` passed against the exact committed source above. The Emscripten SDK image and official browser archive were pinned by digest. The final report records source, core, profile/configuration, fixture metadata, package, compiler, link options, browser and artifact identities. The browser served only relocated artifacts on loopback and did not load fixture content.
- `./scripts/check.sh` passed after final browser changes with host AudioToolbox visibility: 40/40 CTests and 51/51 required results. The installed host and process-tree cleanup tests passed, as did relocated save/restart and snapshot consumers. Full native evidence is under `build/check/`.

The first sandbox-restricted native run failed before the host audio tests could construct `AVAudioPlayerNode`; the process-tree cleanup timeout case then missed its two-second host deadline. A read-only host-access probe found 134 registered AudioToolbox components. The same canonical native command passed unchanged with those system components visible. This was an execution-environment limitation; no test was skipped, weakened or edited.

## Boundaries and Residuals

No human-only Phase 1 acceptance remains. This result does not establish file loading, guest play, physical audio, Phase 2 lifecycle/input/render/audio behavior, hosted Linux CI, another browser or operating system, broad WebAssembly portability, stable ABI, or release readiness. The hosted-current-profile result remains explicitly unsupported for this local Darwin/arm64 run.

**Phase 1 outcome:** BUILD-01, BUILD-02 and BUILD-03 are complete. Phase 2 remains unplanned and is not started by this verification.

GSD phase closeout emitted advisory warnings that `01-VALIDATION.md` remains `draft` and a separate `SECURITY.md` audit artifact is absent. The phase transition completed, but those audit records were not produced by this plan.

**Next command:** `$gsd-discuss-phase 2 --ws browser-host` — scope the real browser host phase using this verified Phase 1 package and its limits.
