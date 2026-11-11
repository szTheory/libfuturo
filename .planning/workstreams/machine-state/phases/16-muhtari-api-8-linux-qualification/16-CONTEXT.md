# Phase 16: Muhtari API 8 Linux Qualification - Context

**Gathered:** 2026-11-11  
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify only the released Muhtari v0.12.0/API 8 battery-backed fresh-process snapshot route for `muhtari-ntsc-v2`, `muhtari-ntsc-battery-diagnostic`, and the existing generated HSC/SaveKey fixture on Linux/x86_64 and the retained macOS arm64 route. Prove source and relocated installed consumers independently, preserve API 7/default-off regressions, add one recurring fail-closed Linux CI route, and document the exact limits. Do not change public API/ABI/state format, weaken the literal continuation or refusal oracles, expand to other profiles/platforms, touch sibling repositories, or publish a software release.

</domain>

<decisions>
## Implementation Decisions

### POSIX declaration visibility and C language mode
- Define `_POSIX_C_SOURCE=200809L` only for Linux and at the very top of `src/muhtari_adapter.c`, before every project or system header.
- Keep strict C17 and existing compile flags. Do not make a global compiler-mode change or expose the macro as a public consumer definition.
- If the macro is already defined, validate that the selected level still exposes the required POSIX declarations; fail clearly on an incompatible predefinition instead of silently changing its value.
- Keep the existing monotonic clock behavior. Do not switch the identity clock to wall-clock `timespec_get` merely to bypass hidden POSIX declarations.

### Source, package and compatibility evidence
- Bind the new API 8 selection to Muhtari v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state format 1, profile `muhtari-ntsc-v2`, the battery configuration, and the exact existing generated fixture and literal replay vector.
- Keep Linux source and relocated-installed consumer results separate. Each result must identify the tested LibFuturo/Muhtari bytes, executable, target, fixture, profile, configuration, and checkpoint; a source-tree or ambient-package fallback cannot qualify an installed consumer.
- Retain the full R2/R3 journey, receiver-local generation check, complete media preservation vector, refusal controls, literal frame/video/audio/battery oracle, and exact readback. Do not update expected literals from observed Linux output unless a real product difference is independently diagnosed and shown to be in scope.
- Run the complete v0.12.0 API 8 route on both selected target environments and preserve the existing API 7/default-off macOS canonical regression. Historical v1.8/v0.11.1 results remain historical and do not qualify v0.12.0.
- Validators fail closed on absent, stale, mismatched, skipped, cancelled, failed, or wrong-oracle results. Do not retry a scenario or reuse a previous report.

### Recurring Linux CI
- Add one dedicated Muhtari API 8 Linux GitHub Actions workflow rather than changing the existing native or browser workflow contracts, which each assume one job and have their own evidence parsers.
- Use the feasibility-proven `ubuntu-24.04` x86_64 runner and the complete no-filter `./scripts/check-muhtari-api8.sh` route. Keep the job unconditional on pull requests, `main` pushes, merge-queue checks, and manual dispatch; use read-only repository permissions and disable persisted checkout credentials.
- Follow the existing native/browser workflow security pattern: pin the checkout action to its reviewed commit, grant only `contents: read`, and keep `persist-credentials: false`.
- Keep workflow triggers, contract checks, and result validation explicit. The hosted check must use the same canonical command as local validation and cannot turn a skipped route into success.
- Retain the existing timeout initially. Use the first hosted run's queue/setup/build/test timing to decide whether any later CI optimization is justified; do not add caches, shards, retries, or a second build without measured benefit.
- Local Docker success and hosted GitHub Actions success are distinct evidence. The current checkout has no Git remote; continue local implementation while finding an authorized hosted execution path. Keep CI-01 pending until an actual hosted run passes against the exact source.

### Package and product guidance
- State that the route qualifies one released core version, profile, configuration, fixture, and Linux/x86_64 Ubuntu 24.04 environment, with a separate macOS arm64 result and API 7/default-off regression.
- Make no broad Linux, other-core/profile/architecture, cross-build snapshot portability, crash/power-loss, authentication, hardware, or software-release claim. No new production dependency, Git tag, software release, or publication is part of this phase.

### the agent's Discretion
- Choose the exact CMake result fields and test-helper organization needed to preserve the required artifact and platform identity.
- Choose the Linux CI workflow filename and concise user-facing wording, provided the selected canonical command, trigger contract, permissions and failure behavior remain explicit.
- Arrange the implementation into plans and dependency waves that keep each source, installed-consumer, validator, workflow and documentation seam independently reviewable.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `cmake/MuhtariProbe.cmake` pins Muhtari API/version/source and validates its clean public origin.
- `scripts/check-muhtari-api8.sh` is the existing complete API 8 source/relocated-consumer entry point; `scripts/check.sh` owns the API 7/default-off macOS regression.
- `cmake/ValidateMuhtariApi8Results.cmake` and the Muhtari API 8 test registrations already enforce route results and artifact identity.
- `tests/installed-consumer/muhtari_snapshot.c` and `muhtari_snapshot_host.h` implement the R2/R3 process route, literal oracles, refusal-preservation vector, host-owned checkpoint/save I/O, and exact readback.
- `.github/workflows/native.yml` and the browser workflow have executable structural contracts and one-job evidence assumptions that should remain intact.

### Established Patterns
- Keep source and relocated installed package consumers as separate public-boundary proofs.
- Validate exact source origin/revision, actual linked artifacts and moved-prefix paths rather than relying on configuration claims alone.
- Use generated lawful fixtures; keep host-selected durable saves, guest media generation and machine snapshots distinct.
- The prior Linux prototype is feasibility evidence only; all product validators and final reports must be generated by current LibFuturo source and the selected exact Muhtari release.

### Integration Points
- Feature-test macro placement must precede every include in `src/muhtari_adapter.c`.
- Exact Muhtari v0.12.0 identity flows through `cmake/MuhtariProbe.cmake`, CMake package metadata, both consumer builds, script result metadata and the shared CMake validator.
- Linux target identity and result paths must pass through the canonical API 8 script and separate source/installed reports into the new unconditional workflow and its structural contract tests.
- Public package/profile guidance must agree with the new source identity, tested target boundaries, canonical command, and retained API 7/default-off regressions.

</code_context>

<specifics>
## Specific Ideas

The Linux prototype showed that adding `_POSIX_C_SOURCE=200809L` before headers resolves strict-C17 `clock_gettime` declarations without changing the C dialect. The selected file-local Linux guard mirrors the existing narrow feature-test-macro pattern in `src/nesturbator_adapter.c` while avoiding a target-wide definition. The primary source references are the [pinned Muhtari v0.12.0 CMake and runner clock](https://github.com/szTheory/muhtari/tree/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a), the [glibc feature-test macro rules](https://sourceware.org/glibc/manual/latest/html_node/Feature-Test-Macros.html), and [GCC C dialect options](https://gcc.gnu.org/onlinedocs/gcc/C-Dialect-Options.html). Use the dedicated workflow to protect existing single-job workflow contracts; follow GitHub's [workflow and runner syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax) and [merge-queue status-check guidance](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks).

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within the selected Linux/API 8 qualification scope.

</deferred>
