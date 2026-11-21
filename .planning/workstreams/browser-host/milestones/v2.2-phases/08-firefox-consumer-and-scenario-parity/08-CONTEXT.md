# Phase 8: Firefox Consumer and Scenario Parity — Context

**Gathered:** 2026-11-12  
**Status:** Ready for planning

<domain>
## Phase Boundary

Qualify the same relocated Muhtari v0.12.0/API 8 NTSC/PAL browser consumer in Firefox on Linux/amd64 while preserving the current full Chrome route. The Firefox route must execute the same eight scenario outcomes—identity, host-tracer, host-content, host-input, host-input-audio, host-lifecycle, host-saves, and host-ui—with the current independent product oracles, negative controls, strict source/artifact identity, one attempt, and no skips or retries.

Use Firefox 160.0 (Linux x86_64, en-US) with geckodriver 0.37.1 as the selected candidate row. Firefox 160.0 was the latest stable release when this phase was discussed (released 2026-11-10); Mozilla's official release archive lists the x86_64 tar.xz and its SHA-256. Freeze the archive digest and verify the official signed checksum manifest during planning. Geckodriver 0.37.1 is the latest listed official release; bind its exact Linux x86_64 artifact digest and verify the release identity before use. Report both versions and Firefox build ID. Do not treat a digest alone as provenance or attestation.

Run Chrome and Firefox serially inside the existing digest-pinned `linux/amd64` Emscripten container and reuse the one relocated package/consumer build. Keep the public API, runtime dependency surface, selected core/profile set, generated fixtures, and host behavior unchanged. Hosted binding and release publication remain outside this phase.
</domain>

<decisions>
## Implementation Decisions

### Browser, driver, runtime, and execution boundary
- Pin Firefox 160.0 from Mozilla's official Linux x86_64 en-US release archive (`sha256:fde774e9757c8878534c05ec210db592bf6a1b244c57941ffb2e364c04f35fcd`) and geckodriver 0.37.1 from the official Mozilla release (`linux64` tarball `sha256:e815130ea95983e162ae91843b48d3a3ce991735635fce83a647afde21e09f7e`). Bind and validate archive hashes, exact reported versions, and Firefox build ID; authenticate Mozilla's checksum manifest/release identity where supported.
- Use the current digest-pinned Emscripten SDK image for both browser routes. Do not depend on mutable Firefox/geckodriver preinstalls on the outer GitHub runner, and do not introduce a host-to-container WebDriver connection.
- Build/package/install/relocate the consumer once, then run the existing Chrome route and Firefox's full route serially against those same consumer bytes. Keep the existing single Linux job and 20-minute timeout until actual timing shows a need to change them.
- Keep the local server loopback-only and `Cache-Control: no-store`. Bind any geckodriver/WebDriver/BiDi endpoints to loopback. This is web-content automation; do not enable Firefox chrome/system access.

### BiDi and scenario reuse
- Implement a focused Firefox WebDriver BiDi adapter using existing Node built-ins (`fetch`, `WebSocket`, child-process and filesystem APIs) by default. Do not add a runtime dependency. Add at most one test-only client dependency only if a bounded implementation probe demonstrates a concrete reliability or maintenance benefit over the built-in approach.
- Reuse the scenario behavior and assertions, not a copied second 5,000-line runner or a general-purpose browser abstraction. Define the smallest high-level driver seam needed for evaluation/waits, preload observations, real pointer/key actions, file inputs, navigation/reload/context lifecycle, and required network/log evidence. Keep the CDP transport and Chrome-only protocol diagnostics explicit and separate. Preserve Chrome's current route and source contracts while extracting shared behavior.
- Use BiDi preload scripts/messages for selected-profile observations and real browser actions for trusted activation. Keep the current exact rendering, cadence, PCM/sample-count, input, storage, save/restore/refusal, privacy, and UI oracles. Browser-specific screenshots and BFCache eviction reasons may remain diagnostics; retain the product lifecycle requirements (pause/clear input/retire audio on hide or pagehide, no hidden catch-up, explicit resume, and exactly-once stop) without requiring Chrome's particular BFCache reason strings.
- Preserve same-origin storage/context behavior in save tests, including fresh realm after reload, cross-tab persistence, stale-writer/abort controls, and refusal/preservation/deletion checks. Do not weaken artifact-received-byte or privacy evidence to server-side claims if BiDi cannot observe equivalent browser-received facts.

### Feasibility gate and failure policy
- Before implementing the full route, probe the exact Firefox/driver pair in the selected container for the commands and events required by the existing oracles: session creation and event subscription; evaluate/preload; context create/navigate/reload; trusted pointer/key and file actions; genuine browser hidden/visible transition and `document.hidden`; network request/response/failure and browser-received asset bytes; logs; same-origin shared storage; viewport/media/forced-colors behavior.
- Firefox/geckodriver implementation may lag the W3C WebDriver BiDi draft. Treat the draft as a protocol reference, not evidence that the selected pair implements every feature. Fail the probe closed for missing or semantically different behavior. Never synthesize visibility changes or user activation in page JavaScript, label a partial smoke as qualification, skip an unsupported scenario, add an automatic retry, or substitute the Chrome result.
- If a required oracle cannot be preserved without fragile or disproportionate machinery (especially a real hidden/visible transition, trusted audio activation, browser-received bytes, or same-origin storage), record the exact technical blocker and leave HOST-10/VERIFY-05 unqualified. Do not loop on the external gate; finish any independent useful local work and route to the next unblocked project-owned outcome.

### Qualification and verification
- Keep all eight scenario outcomes and their negative controls in one unfiltered Firefox route and one attempt. Missing, failed, skipped, cancelled, retried, mismatched, stale, or privacy-unsafe evidence fails qualification.
- Bind Firefox evidence to the exact LibFuturo source/build, Muhtari source/release, profile/configuration set, fixture, relocated consumer and served artifact digests, Firefox archive/version/build ID, geckodriver artifact/version, Node runtime, Linux/amd64 image, scenario inventory/results, and final validation.
- Use focused transport/report/schema contracts and the smallest scenario-specific checks first, then one final full Firefox route and one final full Chrome route after all relevant changes. Run automated checks in the background. No maintainer-only UAT is needed for these observable behaviors.
- Preserve current hosted source/ref/workflow binding as a separate gate. Complete local engineering without dispatching a workflow that cannot bind the exact tested source and artifacts; do not report hosted qualification from local evidence.
- Measure the added Firefox setup and execution time separately. Reuse the consumer build; do not add cache, sharding, another CI job, timeout changes, or more dependencies without measured critical-path benefit.
</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/check-browser-package.sh` already builds the API 8 package, relocates/inspects it, builds the installed consumer, runs Chrome inside the pinned Linux/amd64 SDK container, records stage timings, and enforces a clean source snapshot.
- `tests/browser/cdp.mjs` owns the current eight browser scenarios and their strict behavior checks. It already uses Node's built-in WebSocket and explicit command deadlines, but its protocol operations and Chrome metadata are directly coupled to CDP.
- `tests/browser/qualification.mjs` owns strict aggregation, scenario inventory, attempt-one/no-retry behavior, and an injectable runner path. Preserve this ownership and extend evidence allow-lists deliberately.
- `tests/browser/qualification.test.mjs`, `qualification-fixtures.mjs`, `hosted-evidence.mjs`, and workflow/doc contract tests provide mutation and acceptance patterns. Some tests inspect `cdp.mjs` source structure, so protocol refactoring must update those contracts without weakening them.
- `tests/browser/hosted-evidence.mjs` and `.github/workflows/browser.yml` are the evidence/CI integration points for Phase 9; no hosted dispatch is currently bound to the selected source/ref/workflow.

### Established Patterns
- A support row is tied to exact source and artifact identities, not a browser name alone.
- The package's declared NTSC/PAL profile set is separate from per-scenario selected-profile observations.
- The Chrome route is one serialized, no-retry acceptance route; a second browser must keep the same acceptance strength while sharing the expensive build stages.
- Keep raw content/save bytes and identifying filenames out of reports and logs; use generated deterministic fixtures and privacy-safe booleans/digests.
- CDP-specific events such as `Page.backForwardCacheNotUsed` are Chrome diagnostics, not portable product behavior. Preserve semantic product oracles and accurately label engine-specific diagnostics.
</code_context>

<specifics>
## Specific Ideas

- Firefox 160.0 x86_64 en-US archive: `https://ftp.mozilla.org/pub/firefox/releases/160.0/linux-x86_64/en-US/firefox-160.0.tar.xz`; Mozilla's `SHA256SUMS` lists digest `fde774e9757c8878534c05ec210db592bf6a1b244c57941ffb2e364c04f35fcd`. Verify against the signed `SHA256SUMS.asc` as part of the artifact-pin task.
- Geckodriver 0.37.1 is the latest official release found for this planning date and Mozilla documents support from Firefox 115 ESR upward, with no listed upper bound. Verify the `linux64` archive against its official GitHub release API digest and bind to its exact GitHub-verified source commit. Do not trust its detached artifact signature because Mozilla revoked the signing subkey in August 2026.
- Mozilla's remote-protocol documentation says CDP support ended and WebDriver BiDi is the remaining remote protocol from Firefox 141. Mozilla also warns that geckodriver is not fully feature-complete; the bounded target-pair capability probe is therefore an acceptance prerequisite.
- The top feasibility risk is genuine window visibility/lifecycle behavior in the selected container. A BiDi window-state command or headless mode is not itself proof that the page experienced the existing visibility transition; observe `document.hidden` and the product lifecycle state.
</specifics>

<deferred>
## Deferred Ideas

- Safari/WebKit, mobile browsers, other operating systems or architectures, other cores/profiles, hardware output, broader portability claims, public API changes, runtime dependencies, release tags/publication, and unsupported browser modes.
- Hosted Firefox qualification until exact tested-source, authorized-ref, workflow, and artifact binding exists.
- General CDP/BiDi framework design or speculative CI infrastructure beyond the smallest adapter and shared scenario seams needed for this row.
</deferred>

---

*Phase: 8 — Firefox Consumer and Scenario Parity*  
*Context gathered: 2026-11-12*
