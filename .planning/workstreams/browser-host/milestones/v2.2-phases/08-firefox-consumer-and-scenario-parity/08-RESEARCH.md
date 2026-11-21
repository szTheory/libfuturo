# Phase 8 Research: Firefox Consumer and Scenario Parity

**Date:** 2026-11-12  
**Status:** Planning guidance; runtime qualification remains unrun.

## Executive summary

The Firefox row is bounded enough to plan, but browser behavior is not established by version support or the BiDi specification. Use Firefox 160.0 and geckodriver 0.37.1 in the existing digest-pinned Linux/amd64 SDK container, then prove the exact pair can preserve the current browser oracles before building the full adapter. Run Firefox and Chrome serially against one relocated consumer build. Keep the eight-scenario contract, attempt-one behavior, strict evidence, and no-retry policy.

The decisive feasibility risk is a genuine hidden/visible browser-window transition in the current container. Do not simulate `document.hidden`, synthetic user activation, or trusted input. If a required behavior cannot be induced without disproportionate environment machinery, retain the limitation and leave Firefox unqualified while the next independent project work advances.

## Exact browser and driver pins

| Artifact | Candidate pin and identity | Evidence and caveat |
|---|---|---|
| Firefox | Mozilla Firefox 160.0, Linux x86_64, en-US, `firefox-160.0.tar.xz`; SHA-256 `fde774e9757c8878534c05ec210db592bf6a1b244c57941ffb2e364c04f35fcd` | Mozilla release notes state 160.0 first reached the Release channel on 2026-11-10. The official `SHA256SUMS` and detached `SHA256SUMS.asc` are published with the archive. The signature was checked as valid during research, but the colocated signing key alone does not establish independent key trust. Keep the manifest/signature verification and expected archive digest in the pinned setup. |
| geckodriver | 0.37.1 Linux x86_64, `geckodriver-v0.37.1-linux64.tar.gz`; SHA-256 `e815130ea95983e162ae91843b48d3a3ce991735635fce83a647afde21e09f7e` | The official GitHub release API exposes this exact asset digest, and the release's source commit `3ae7e7879ac7eb3ee6c3bde6c63959b874948d9a` has GitHub verification status `valid`. The archive's detached `.asc` signature identifies Mozilla subkey `09BEED63F3462A2DFFAB3B875ECB6497C1A20256`; Mozilla revoked that Firefox/Thunderbird signing key in August 2026. Do not use the now-revoked key as the artifact trust anchor. Bind the download to the exact API digest and the GitHub-verified release commit, both pinned in project source. |

### Artifact-signing update (2026-11-12)

Mozilla's August 10, 2026 security notice says the prior Firefox/Thunderbird Linux signing key was revoked after an unencrypted copy was committed to a private repository and publishes replacement subkey `827E658608679618CD349F93678E455D76767AA3`. Direct inspection of geckodriver 0.37.1's `.asc` shows it was signed by old subkey `09BEED63F3462A2DFFAB3B875ECB6497C1A20256`. That signature may be historically valid, but the revoked key is not accepted for current artifact authentication. The GitHub release's API digest for the exact Linux64 archive is `e815130ea95983e162ae91843b48d3a3ce991735635fce83a647afde21e09f7e`; its exact source commit is `3ae7e7879ac7eb3ee6c3bde6c63959b874948d9a`, which GitHub reports as a valid verified commit. The feasibility setup must verify the downloaded archive against the pinned digest and check the exact release commit identity; it must not import or trust the revoked signing key.
| Execution environment | Existing `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, `linux/amd64` | This is already the route's pinned build/Chrome container. Record the Node `process.version` and installed runtime package versions for the Firefox run. Avoid mutable runner-preinstalled Firefox/driver and host/container WebDriver bridging. |

Mozilla's geckodriver support page lists Firefox 115 ESR as the minimum, no listed upper bound, and warns that geckodriver is not fully WebDriver-feature-complete. That is compatibility guidance, not proof that every BiDi feature needed by this route works in 160.0/0.37.1.

## BiDi integration shape

Firefox removed CDP in version 141; the current `tests/browser/cdp.mjs` cannot be pointed at Firefox unchanged. A focused BiDi adapter is appropriate. Start with built-in Node `fetch`, `WebSocket`, process, crypto, and filesystem APIs. The existing harness already uses Node's built-in WebSocket and explicit deadlines. A dependency is unnecessary unless the exact-pair prototype demonstrates a concrete reliability or maintenance advantage.

Keep the current CDP transport and Chrome diagnostics explicit. Share the smallest high-level scenario operations and the behavioral assertion functions needed to avoid a copied second large runner: evaluate/wait, preload observations, trusted pointer/key actions, file selection, navigation/reload and context lifecycle, required network/log observations, and capability-backed viewport/media behavior. Do not create a general CDP/BiDi framework.

The current scenarios use protocol features in these groups; the exact BiDi mechanism and Firefox support must be demonstrated during the preflight:

- `browsingContext` lifecycle for navigation, reload, history, companion contexts, and page activation/close.
- `script` evaluation and preload observation for page state and per-scenario profile evidence.
- `input` actions and file selection that preserve trusted activation and real keyboard/pointer semantics.
- `network` request/response/failure events and response data for loopback/privacy checks and bytes actually received by Firefox; keep `Cache-Control: no-store` and avoid a 304-dependent evidence path.
- `log` events for browser exceptions and console errors.
- Browser window state, viewport, media preferences, and forced-colors controls where a current oracle requires them.

The current CDP runner also asserts exact Chrome BFCache eviction reasons and captures screenshots. Treat those as engine diagnostics. Preserve the product lifecycle invariants (pause on hide/pagehide, clear input, retire audio, no hidden catch-up, require explicit resume, stop once), DOM/computed-style behavior, and accessible/focus assertions.

## Reuse, tests, and CI

- `scripts/check-browser-package.sh` already creates a committed source snapshot, builds and relocates the package/consumer in the SDK container, runs Chrome there, and records stage timing and runtime package inventory. Add the Firefox browser setup after the shared build rather than duplicate package/consumer compilation.
- `tests/browser/qualification.mjs` owns strict all-scenario aggregation and attempt-one/no-retry behavior. Keep evidence aggregation there and version it explicitly for engine identity rather than loosening the existing Chrome schema.
- Add focused tests for BiDi message correlation, response/error decoding, event subscription, deadlines, connection close, evidence allow-lists, version mismatch, missing evidence, and a single-fault mutation per new required Firefox fact. Existing contract tests inspect `cdp.mjs`; update those contracts deliberately when shared behavior is extracted.
- Run the exact-pair capability probe first; then focused scenario checks; then one full Firefox route and a final full Chrome route after all relevant changes. The canonical final run must use the relocated installed consumer and exact pinned binaries, no skipped scenario, and one attempt.
- Reuse one build and keep browsers serial in the existing single Linux job. Current Chrome timing does not prove a hosted Firefox bottleneck. Do not change the timeout, add jobs/shards/caches, or add dependencies without timing evidence.

## Bounded feasibility probe

Before the full scenario adapter, run one local route inside the selected container that checks only required protocol/environment capabilities: session creation; script evaluate/preload; same-origin context create/navigate/reload; trusted pointer and keyboard actions; file input; observed `document.hidden` and corresponding host lifecycle state after a genuine window-state transition; network and log events including received response bytes; same-origin shared storage; and viewport/color/forced-colors capabilities.

The probe must record exact browser/driver/runtime identity and return a clear first-attempt failure if a required behavior is missing. Do not add a retry to turn an unsupported or flaky capability into a pass. If window visibility fails in headless execution, a bounded Xvfb/window-manager experiment may establish whether the existing container can support a real transition; do not proceed into a fragile desktop stack without evidence.

## Primary sources

- [Firefox 160.0 release notes](https://www.firefox.com/en-US/firefox/160.0/releasenotes/)
- [Mozilla Firefox 160.0 archive](https://ftp.mozilla.org/pub/firefox/releases/160.0/), [official SHA-256 manifest](https://ftp.mozilla.org/pub/firefox/releases/160.0/SHA256SUMS), and [manifest signature](https://ftp.mozilla.org/pub/firefox/releases/160.0/SHA256SUMS.asc)
- [geckodriver v0.37.1 release](https://github.com/mozilla/geckodriver/releases/tag/v0.37.1), [official release metadata](https://api.github.com/repos/mozilla/geckodriver/releases/tags/v0.37.1), [Mozilla supported platforms](https://firefox-source-docs.mozilla.org/testing/geckodriver/Support.html), and [container packaging guidance](https://firefox-source-docs.mozilla.org/testing/geckodriver/Usage.html)
- [Mozilla's 2026 signing-key revocation notice](https://blog.mozilla.org/security/2026/08/10/updated-gpg-key-for-signing-firefox-and-thunderbird-releases/), [GitHub-verified geckodriver release commit](https://api.github.com/repos/mozilla/geckodriver/commits/3ae7e7879ac7eb3ee6c3bde6c63959b874948d9a)
- [Mozilla remote protocol preferences](https://firefox-source-docs.mozilla.org/remote/Prefs.html)
- [W3C WebDriver BiDi Working Draft](https://www.w3.org/TR/webdriver-bidi/)
- [Current route](../../../../../scripts/check-browser-package.sh), [Chrome scenarios](../../../../../tests/browser/cdp.mjs), and [strict qualification](../../../../../tests/browser/qualification.mjs)

## Confidence and limits

High confidence: the exact Firefox and geckodriver release artifacts can be identified and pinned; the current CDP route needs a BiDi transport; build reuse in the existing SDK container is the lowest-duplication route. Moderate confidence: a focused custom BiDi adapter can preserve all eight oracles without additional dependencies. Low confidence until runtime evidence: Firefox's window-state behavior in this container, network response-data availability, forced-colors emulation, and the full eight-scenario parity route.
