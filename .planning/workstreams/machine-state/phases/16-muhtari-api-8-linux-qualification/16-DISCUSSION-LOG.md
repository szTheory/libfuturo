# Phase 16 Discussion Log — Muhtari API 8 Linux Qualification

**Date:** 2026-11-11  
**Outcome:** Recommendations accepted under the maintainer's rolling-progress and autonomous-execution authorization. Phase scope remains the seven v1.9 requirements. No user decision or maintainer-run UAT is outstanding.

## Review fan-out

Three independent passes covered (1) C/POSIX portability and feature-test macro placement with primary standards/vendor documentation, (2) GitHub Actions workflow structure and efficiency, and (3) code-backed assumptions around package identity, FFI, refusal preservation, save custody, test oracles and artifact validation. The evidence-backed Docker prototype was considered feasibility only, not product qualification.

## Decision 1: expose POSIX clock declarations

| Option | Benefits | Costs and footguns | Decision |
|---|---|---|---|
| Linux-only file-local `_POSIX_C_SOURCE=200809L` at the top of `src/muhtari_adapter.c` | Narrowest impact; keeps strict C17; no public or cross-translation-unit compiler setting; follows an existing file-local adapter pattern | Must precede every project/system header; a later include added above it can reintroduce the defect; reject an incompatible predefinition | **Selected.** Put the setting before all headers and validate a conflicting definition clearly. |
| Linux/API-8 `PRIVATE` CMake definition | Centralizes platform flags; remains private from consumers | Applies to every source in the LibFuturo target; helper/test targets need duplicate settings; builds that bypass CMake do not receive it | Not selected because the C feature is needed in one translation unit. |
| Compile-time detection and the existing `timespec_get(TIME_UTC)` fallback | Avoids requiring POSIX declarations | Adds guards/probes and changes a monotonic clock path to wall-clock time where the fallback runs; clock adjustment can weaken identity/timing assumptions | Not selected; keep the existing clock behavior. |

The glibc manual says feature-test macros must be defined before system headers and identifies `200809L` with POSIX.1-2008. GCC's C dialect options keep C17 distinct from GNU dialects. The pinned Muhtari v0.12.0 top-level CMake applies its own POSIX setting only to its runner target; the embedded build returns before that setting reaches LibFuturo's adapter. See [glibc feature-test macros](https://sourceware.org/glibc/manual/latest/html_node/Feature-Test-Macros.html), [GCC C dialect options](https://gcc.gnu.org/onlinedocs/gcc/C-Dialect-Options.html), and Muhtari's [pinned CMake](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/CMakeLists.txt) and [runner clock source](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/runner/clock.c).

## Decision 2: add recurring Linux qualification

| Option | Benefits | Costs and footguns | Decision |
|---|---|---|---|
| Add a Linux job to `.github/workflows/native.yml` | Keeps native checks in one workflow; shares triggers/concurrency | Existing one-job workflow contract and hosted evidence parser must change; both jobs share cancellation behavior | Not selected; preserve the existing macOS gate contract. |
| Add a dedicated API 8 Linux workflow | Isolates the newly qualified core/profile route and result path; keeps existing native/browser contracts unchanged | Small, deliberate duplication of workflow trigger/security settings; requires its own structural contract | **Selected.** Use the full canonical command as the single route and keep the workflow unconditional on required events. |
| Add a job to `.github/workflows/browser.yml` | Existing Linux runner pattern is available | Browser and native qualification are separate targets; no build sharing; adds an unrelated contract and evidence surface | Not selected; avoid grouping unrelated checks. |

Use `ubuntu-24.04` x86_64, `pull_request`, `push` to `main`, `merge_group` for merge queues, and manual dispatch. Keep `contents: read`, the repository's pinned `actions/checkout` revision, and `persist-credentials: false`; do not place the route behind a conditional that can skip while reporting success. GitHub's [workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) documents runner and trigger behavior; its [merge-queue guidance](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks) requires a `merge_group` check. Retain the existing 20-minute bound initially; review setup/build/test timings after the first hosted run before changing cache, shard, timeout or job design.

## Decision 3: preserve independent consumer evidence

- Muhtari v0.12.0 is a new exact dependency identity. Historical v1.8/v0.11.1 results cannot qualify it. Run current source and relocated installed consumers independently on Linux and the selected macOS regression environment.
- Keep the installed consumer source and build outside the LibFuturo checkout/build tree. Bind the report to actual linked libraries, executable, exact release, profile, configuration, fixture and checkpoint.
- Preserve the complete R2/R3 contract, literal continuation oracle, receiver-local generation comparison, refusal state-preservation vector, host-owned checkpoint/save custody, and exact readback. Never rewrite the expected Linux literal values to match observations without diagnosing an in-scope product difference.
- Reject missing/stale/wrong-target/mismatched/failed/skipped/cancelled evidence. Run each scenario at most once. Keep source and installed results separate and use the same no-filter command locally and in CI.

## Adversarial scope check and unresolved execution access

The milestone proceeds because v1.8 left a real, reproducible strict-C17 Linux build defect for a selected released API 8 profile, and the narrowly patched Docker prototype passed sampled source and relocated-consumer checks. Waiting for the blocked NES route or for another adopter request would leave this independently executable compatibility question idle. Broader profiles, cores, architectures, crash/power-loss recovery and checkpoint authentication would introduce different contracts and are excluded.

This checkout has no configured Git remote. The dedicated workflow and local Linux/Docker implementation can proceed, but CI-01 remains pending until a hosted run passes on the exact source. A local emulated Docker pass cannot be described as a hosted Linux result. Use available authorized GitHub access to resolve the hosted execution path; do not operate on sibling repositories.

