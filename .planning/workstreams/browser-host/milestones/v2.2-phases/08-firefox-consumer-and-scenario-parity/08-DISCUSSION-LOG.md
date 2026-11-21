# Phase 8 Discussion Log

**Date:** 2026-11-12  
**Scope:** Firefox/Gecko installed-consumer parity for the existing eight browser scenarios.

## Bounded fan-out

Three read-only reviews considered product/QA oracles, BiDi/harness architecture, and browser/runtime/CI operations. Primary sources were checked for current Firefox releases, the WebDriver BiDi protocol, Mozilla's remote protocol and geckodriver support/usage guidance. No files, browser installations, tests, or CI runs were performed during research.

| Lens | Evidence and trade-off | Recommendation adopted |
|---|---|---|
| Product and browser QA | The eight existing routes cover independent behavior, not merely launch smoke: profile/render/cadence, audio activation/PCM, trusted input/repeat, lifecycle, storage/save boundaries, privacy, and accessible/UI modes. CDP's BFCache reason, screenshots, and protocol IDs are engine details. | Preserve every behavioral oracle. Keep screenshots and BFCache eviction reasons diagnostic; retain the semantic pause/input-clear/audio-retire/no-hidden-catch-up/resume/stop requirements. No synthetic visibility or activation, no skipped scenario, and no smoke-only claim. |
| Harness architecture | `cdp.mjs` is about 5,000 lines and directly owns CDP commands. Its Node built-in WebSocket transport is a useful starting pattern but has CDP-specific errors/result decoding. A second copied runner creates drift; a large generic browser framework creates more abstraction than this route needs. | Build a focused BiDi adapter with Node built-ins by default. Share only the high-level scenario operations/assertions needed to avoid duplicated behavior; keep CDP/BiDi transports and engine-specific evidence explicit. Add a test-only dependency only if an exact-pair probe demonstrates a concrete reliability/maintenance benefit. |
| CI/runtime and artifacts | The existing canonical script runs Chrome inside the digest-pinned Linux/amd64 Emscripten container and can share one compiled, relocated consumer. An outer hosted runner's preinstalled Firefox/driver is mutable and adds a container boundary. The route has no measured hosted timing for Firefox. | Run Chrome and Firefox serially inside the existing SDK container with one build and existing single job; pin official browser/driver archives and report versions/build ID. Keep timeout, job count, cache/shard policy unchanged until new timings justify a change. |
| Security and failure behavior | Mozilla says Firefox removed CDP in 141 and warns geckodriver is not fully feature-complete. The BiDi specification is a Working Draft and does not establish exact Firefox implementation support. | Probe required capabilities against the selected exact Firefox/driver/container before porting all scenarios. Bind endpoints to loopback; no system/chrome access. Fail closed on unsupported or semantically weakened evidence, record the blocker, then move to another unblocked project outcome. |

## Version and source resolution

- Mozilla's official Firefox 160.0 release notes say it was first offered on 2026-11-10; it is the latest stable release as of this discussion date. Select `160.0` rather than the older `159.0.1` suggested in an interim review.
- Mozilla's official release `SHA256SUMS` lists the `linux-x86_64/en-US/firefox-160.0.tar.xz` digest as `fde774e9757c8878534c05ec210db592bf6a1b244c57941ffb2e364c04f35fcd`. Planning must verify the signed manifest and bind this exact archive.
- Mozilla's official geckodriver release page lists `0.37.1` as latest and identifies its signed release commit; Mozilla's support page lists Firefox 115 ESR as the minimum and no maximum. The official GitHub release API publishes the `linux64` archive SHA-256 `e815130ea95983e162ae91843b48d3a3ce991735635fce83a647afde21e09f7e` and an adjacent signature asset. Planning must verify the signature/release identity.
- Security update before execution: the archive's detached signature is from Mozilla subkey `09BEED63F3462A2DFFAB3B875ECB6497C1A20256`, which Mozilla revoked in its 2026-08-10 signing-key notice. Do not accept that signature as current artifact authentication. Verify the exact official GitHub API archive digest and bind it to source commit `3ae7e7879ac7eb3ee6c3bde6c63959b874948d9a`, whose GitHub API verification status is `valid`.
- WebDriver BiDi commands in a Working Draft are candidate protocol operations, not proof of shipped Firefox support. The exact pinned pair must demonstrate the required operations.

Primary references:

- [Firefox 160.0 release notes](https://www.firefox.com/en-US/firefox/160.0/releasenotes/)
- [Mozilla Firefox release archive](https://ftp.mozilla.org/pub/firefox/releases/160.0/)
- [Firefox 160.0 signed SHA-256 manifest](https://ftp.mozilla.org/pub/firefox/releases/160.0/SHA256SUMS) and [signature](https://ftp.mozilla.org/pub/firefox/releases/160.0/SHA256SUMS.asc)
- [Mozilla geckodriver 0.37.1 release](https://github.com/mozilla/geckodriver/releases/tag/v0.37.1) and [supported platforms](https://firefox-source-docs.mozilla.org/testing/geckodriver/Support.html)
- [Official geckodriver v0.37.1 release metadata](https://api.github.com/repos/mozilla/geckodriver/releases/tags/v0.37.1)
- [Mozilla 2026 signing-key revocation notice](https://blog.mozilla.org/security/2026/08/10/updated-gpg-key-for-signing-firefox-and-thunderbird-releases/) and [GitHub verification result for the exact geckodriver release commit](https://api.github.com/repos/mozilla/geckodriver/commits/3ae7e7879ac7eb3ee6c3bde6c63959b874948d9a)
- [Mozilla remote protocol preferences](https://firefox-source-docs.mozilla.org/remote/Prefs.html) and [geckodriver container guidance](https://firefox-source-docs.mozilla.org/testing/geckodriver/Usage.html)
- [W3C WebDriver BiDi Working Draft](https://www.w3.org/TR/webdriver-bidi/)

## Synthesis and adversarial pass

The coherent route is one shared relocated consumer build, the preserved full Chrome route, and a serialized Firefox BiDi route with all eight existing scenario outcomes. An adapter should expose only operations actually needed by current scenarios; the report should distinguish portable behavior from browser diagnostics. The highest-risk capability is genuine hidden/visible transition in the pinned container, followed by browser-received asset bytes, trusted activation/input semantics, and same-origin cross-context storage.

Adversarial checks considered: could a fake `visibilitychange` conceal missing OS/window behavior; could a scripted click bypass browser user activation; could server-side hashes be mistaken for bytes observed by Firefox; could a separate context use a distinct storage partition; could BFCache policy differences be mistaken for product failure; could a mutable runner binary be reported as an exact browser pin; could a partial smoke silently stand in for the eight-scenario route; and could adding an unmeasured job or duplicate build slow CI. The decisions above preserve the behavioral evidence, separate diagnostics, bind exact artifacts, reuse the build, and explicitly fail rather than weaken qualification.

## Decisions / open items

- Proceed with Firefox 160.0 / geckodriver 0.37.1 as the frozen candidate row, exact archive hashes, and current digest-pinned Linux/amd64 container.
- Plan a bounded exact-pair feasibility probe first. Required browser actions must remain real and trusted. No dependency is selected; Node built-ins are the default.
- Full parity remains unproven until the route runs. If an oracle is unsupported, leave the requirement unqualified and continue to another independent, unblocked project outcome rather than waiting on an external gate or changing the acceptance bar.
- Hosted source/ref/workflow binding, release publication, and user UAT are not Phase 8 tasks.

## Implementation references

- [v2.2 milestone context](../../milestones/v2.2-MILESTONE-CONTEXT.md)
- [Phase 8 roadmap and requirements](../../ROADMAP.md#phase-8-firefox-consumer-and-scenario-parity)
- [Current Chrome scenario runner](../../../../../tests/browser/cdp.mjs)
- [Current browser package route](../../../../../scripts/check-browser-package.sh)
