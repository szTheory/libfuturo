# Phase 3: Browser Qualification and Linux CI - Context

**Gathered:** 2026-11-10
**Status:** Ready for planning

<domain>
## Phase Boundary

Make the existing Muhtari API 8 browser proof reproducible through one clean-source command and the same recurring Linux CI route, with a strict identity-bound report and integrator documentation. This phase closes the current gap between the identity-only no-argument package check and the six separately rebuilt browser-host scenarios. It does not expand the qualified core, content, browser, platform, or persistence contract.

</domain>

<decisions>
## Implementation Decisions

### Canonical route and scenario coverage
- Extend the no-argument `scripts/check-browser-package.sh` route to build, install, relocate, and compile the public consumer once, then exercise the required browser suite against those same JS/Wasm artifacts: `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, and `host-ui`.
- Retain focused compile/package/consumer and individual-scenario modes for fast diagnosis. They do not substitute for the complete canonical route.
- Reuse the existing Node built-in WebSocket/CDP harness and generated fixtures. Do not add a browser automation dependency or rebuild the package for each scenario.
- Preserve the exact clean committed-source boundary. The report must identify whether evidence came from an archived commit or a focused synthetic worktree snapshot; only the clean archived-HEAD full route qualifies the canonical result.

### Evidence and fail-closed aggregation
- Produce one aggregate result for the canonical route, retaining useful per-scenario reports. Require every named result exactly once and reject missing, duplicate, skipped, cancelled, failed, identity-mismatched, or retried cases.
- Add executable negative controls proving the validator rejects each required malformed aggregate class; controls must not create extra qualification attempts or turn retries into passing evidence.
- Bind the report to source revision, core version/revision, API/ABI/behavior tuple, profile/configuration, generated fixture size/digest, SDK image/platform/compiler, actual link options, package/core archive hashes, final JS/Wasm hashes, browser archive/version/revision, runner/container identity, scenario results, and timings.
- Derive link settings from the actual generated link command; do not maintain a partial hard-coded list. Keep outer GitHub runner identity separate from the Linux SDK container. Record Node and runtime versions and inventory currently resolved apt runtime packages; do not imply those apt packages are pinned.
- Report identity binds accidental mismatch and evidence lineage; it is not authentication or a security attestation.

### Linux and native CI
- Add one unconditional Linux browser job that invokes the exact canonical command, with a stable check name, bounded timeout, read-only permissions, and PR, main-push, manual, and merge-queue triggers where applicable. Keep it in a separate workflow from native macOS checks and avoid a multi-job aggregator for this single qualification row.
- Make the separate macOS native workflow run on the same recurring change routes and remove its activation skip so it can serve as a real check. Keep `./scripts/check.sh` and its native profile unchanged.
- Workflow files can make checks run, but branch-protection enforcement is repository administration state. The available GitHub read path could not inspect classic branch protection (403); do not claim a check is enforced as required until that setting is observable. Record this as an external enforcement limitation while completing all project-owned work.
- Preserve least permissions, pinned action revisions, explicit failure visibility, and cancellation behavior that does not hide required results. Do not use a conditional job for required coverage; GitHub treats a skipped required job as successful ([status-check semantics](https://docs.github.com/en/pull-requests/reference/status-checks)).

### Timing and CI efficiency
- Record local setup/image acquisition, configure/build, package/install/relocation, browser setup, scenario execution, and total timings. Obtain hosted queue duration from the Actions run/job record rather than broadening workflow token permissions for queue polling.
- Run the first hosted qualification and use measured queue/setup/execute times to decide whether any optimization is worthwhile. Keep the current verified browser archive cache and one-pass setup. Add no Docker image, dependency, cache layer, sharding, or concurrency change without a measured benefit and matching identity-safe cache keys.
- Existing local timing under macOS x86 emulation is not a hosted Linux baseline. State the actual Ubuntu hosted runner separately from the Linux/amd64 SDK container and do not infer a bottleneck from the old total alone.

### Integrator documentation
- Create `docs/browser-host.md` as the dedicated scope and reproduction guide; link it from README, `docs/development.md`, and `docs/muhtari-profile.md` without mixing browser limits into the native snapshot contract.
- State the exact qualified row: Muhtari v0.11.1 source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8 / ABI 1 / behavior 6, profile `muhtari-ntsc-v2`, configuration `muhtari-ntsc-battery-diagnostic`, the generated 16,512-byte fixture with SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`, digest-pinned Emscripten 7.0.0 SDK image targeting Linux/amd64, and Chrome for Testing Headless Shell 157.0.8103.50 (revision 1717349).
- Explain how to run the canonical command and interpret its identity-bound report. Explicitly limit evidence to the named fixture and pinned browser route: battery is session-only; the browser host has no persistent-save or snapshot path; Web Audio/PCM graph checks do not qualify physical speakers; no BFCache, cross-browser, broad Wasm, mobile, hardware, stable ABI, or release promise is made. The test launcher's no-sandbox and disabled-GPU settings are test-route details, not production security or GPU claims.

### Agent discretion
- Choose the smallest maintainable report validator/control interface and workflow filenames that satisfy the accepted contracts. Keep helpers local and dependency-free unless implementation evidence shows the built-in Node/shell tools are unsuitable.
- Keep documentation concise and generated or validated from the same identity inputs where practical, avoiding a second source of truth.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/check-browser-package.sh` already archives committed HEAD, uses the digest-pinned Emscripten image, relocates the installed package, builds the downstream public consumer, fetches and verifies the official Headless Shell archive, installs/inventories runtime packages, and emits consumer/browser reports.
- `tests/browser/cdp.mjs` already runs identity and six host scenarios through the browser with the public consumer. `scripts/check-browser-host-worktree.sh` provides focused scenario runs but rebuilds from synthetic snapshots.
- `scripts/check.sh` is the existing native macOS command; `.github/workflows/native.yml` is its currently manual, activation-gated workflow.
- `docs/muhtari-profile.md` owns native Muhtari and API 8 snapshot claims; browser documentation must stay clearly separate.

### Established Patterns
- Qualification uses generated licensed fixtures, exact source/artifact identities, independent expected values, bounded browser control, and explicit negative checks.
- Keep the C library contract behind the public consumer boundary; browser orchestration remains test-host JavaScript and Node built-ins.
- A single strict canonical route should use one package/consumer build and one browser/runtime setup. Focused diagnostics may use snapshots but must not be misreported as canonical archived-HEAD evidence.

### Integration Points
- Extend the package check and CDP report path, adding a focused validator/control test if needed.
- Add a separate Linux Actions workflow and update the existing macOS workflow triggers while preserving their separate job identities and commands.
- Add `docs/browser-host.md` and cross-links in README, development, and Muhtari profile documentation.
- Keep GSD acceptance tied to VERIFY-01, VERIFY-02, and DOC-01 in the browser-host workstream.

</code_context>

<specifics>
## Specific Ideas

Use GitHub's documented workflow and job semantics when deciding triggers, permissions, concurrency, cancellation, and required-check behavior. Use Chrome's Headless Shell documentation and the official Chrome for Testing availability listing to describe the exact browser target; use the W3C Web Audio API specification to distinguish PCM/graph evidence from audible hardware output. The existing UAT policy requires agent-run verification and no maintainer repetition of checks the harness can execute.

References:
- [GitHub Actions workflow syntax](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax)
- [GitHub status checks](https://docs.github.com/en/pull-requests/reference/status-checks)
- [GitHub workflow cancellation](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-cancellation)
- [Chrome Headless mode](https://developer.chrome.com/docs/automation-and-testing/headless)
- [Chrome for Testing availability](https://googlechromelabs.github.io/chrome-for-testing/)
- [Web Audio API](https://www.w3.org/TR/webaudio/)

</specifics>

<deferred>
## Deferred Ideas

- Browser snapshots, persistent battery saves, crash/power-loss recovery, or cloud synchronization.
- Additional browsers, operating systems, mobile, broad Wasm portability, hardware audio, GPU acceleration, or general A78 compatibility.
- Browser-hosted Nesturbator, stable ABI/state formats, or a software release/public compatibility claim.
- CI caching, derived images, sharding, or other speed changes without measurements from the recurring route.

</deferred>

---

*Phase: 03-Browser Qualification and Linux CI*  
*Context gathered: 2026-11-10*
