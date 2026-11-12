# Stack Research: Browser PAL Profile Support

**Project:** LibFuturo browser-host workstream  
**Researched:** 2026-11-12  
**Confidence:** High for the current route/tooling and measured cost; medium for PAL browser runtime behavior until the new route is executed.

## Recommendation

Keep the existing build, package, browser, and CI stack. The only required version change is upgrading the consumed Muhtari source from v0.11.1 to the already released v0.12.0/API 8 revision that implements `muhtari-pal-v1`. That is a product input change, not a reason to move the Emscripten image, CMake floor, Node harness, or Chrome qualification row.

Implement profile selection and PAL verification inside the existing one-artifact public consumer, then extend `./scripts/check-browser-package.sh` and its one pinned Chrome route. Add no JavaScript package, browser automation library, duplicate workflow job, or separate build matrix.

## Existing stack to retain

| Area | Current exact stack | Recommendation |
|---|---|---|
| Product build | C17; CMake minimum 3.25; Emscripten SDK image `emscripten/emsdk:7.0.0` pinned by SHA-256 digest; requested container platform `linux/amd64` | Retain. The route already builds and relocates the API 8 package with this image. The new PAL path should be exercised through it before claiming browser support. |
| Core source | Muhtari v0.11.1/API 8 in the browser package; the selected PAL profile is in released v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a` | Upgrade to this exact release/source and keep it fixed across the NTSC regression and PAL scenario. Recheck the existing NTSC save journey because the dependency changed. |
| Browser | Chrome for Testing Headless Shell 157.0.8103.50, official archive SHA-256 checked by the route | Retain this exact row to isolate the profile change. Do not infer Safari, mobile, or general browser support. |
| Test host | Node.js built-ins and the project's direct Chrome DevTools Protocol client; no package-manager install | Retain. There is no measured flakiness or capability gap that justifies adding Playwright, Puppeteer, or another dependency. |
| Local/hosted runner | One Linux/amd64 Docker build/browser route; one Ubuntu 24.04 GitHub Actions job with `contents: read`, a 20-minute timeout, and the same canonical shell command | Retain one job and canonical command. The local Docker route is emulated on Darwin/arm64; it does not establish a current hosted result. |

## Alternatives considered

| Option | Benefit | Why it is not recommended now |
|---|---|---|
| Upgrade Emscripten, CMake, Node, or Chrome with Muhtari | Could pick up newer tools or fixes | The milestone changes which released profile the existing C API consumer selects. No current route defect or required feature calls for a toolchain/browser upgrade; changing multiple dimensions would muddy regression evidence. |
| Add a browser automation dependency | Could provide a higher-level API | Existing Node/CDP coverage already exercises the relocated artifacts, real Canvas/Web Audio, IndexedDB, lifecycle, and strict result reports. No concrete missing capability or reliability problem is recorded. |
| Build/install/test PAL as a second package variant | Keeps each artifact single-profile | Duplicates setup and browser execution for a profile that the same API-8 library selects at runtime. One truthful profile-set package identity plus run-time selection better preserves one canonical route. |
| Add a separate browser CI job or shard the scenarios | Might isolate or parallelize new coverage | The existing job has one exact artifact path and a one-attempt contract. There is no measured hosted bottleneck, and another job would duplicate setup and artifact coordination. |
| Pin the system package-manager packages as part of this milestone | Could make the container's full environment more reproducible | The pinned SDK image and official Chrome archive are already digest-verified. `apt` package versions are explicitly reported as unpinned/unverified, but the available run shows no failure or recurring drift attributable to them. Defer a pinning policy unless observed variation or a threat review makes it necessary. |

## Iteration-time and CI evidence

The final v2.0 current-source local route took 151.783 seconds overall, of which 151.378 seconds were in Docker and 72.669 seconds were serial scenario time; those nested intervals overlap. The pinned SDK image and Chrome archive were verified cache hits. The route completed all eight browser scenarios on the first attempt. The earlier v1.9 hosted comparison used a different runner, cache state, and scenario set, so it cannot establish a current hosted speedup or bottleneck. The CI job's 20-minute timeout is a hang bound, not time added to a passing run; reducing it without comparable hosted timing could turn cold-cache or transient setup variation into a failure without reducing normal runtime.

No measured opportunity currently supports more caching, concurrency, retries, sharding, job removal, a shorter timeout, or another dependency. Reuse the cache behavior already keyed to the SDK image digest and verified browser archive. Capture phase timings in the next final route; only propose changes if they identify a repeated critical-path cost while preserving artifact identity and all current negative controls.

## Sources

- Local stack and exact pins: [`scripts/check-browser-package.sh`](../../../../../scripts/check-browser-package.sh), [`CMakeLists.txt`](../../../../../CMakeLists.txt), [`tests/browser/qualification.mjs`](../../../../../tests/browser/qualification.mjs), and [`.github/workflows/browser.yml`](../../../../../.github/workflows/browser.yml).
- Current performance and cache evidence: [v2.0 milestone audit](../../milestones/v2.0-MILESTONE-AUDIT.md) and [Phase 5 execution summary](../../milestones/v2.0-phases/05-browser-save-qualification-and-guidance/05-03-SUMMARY.md).
- Selected released API 8 source and exact PAL profile evidence: [core-profiles milestone context](../../../core-profiles/MILESTONE-CONTEXT.md) and [Muhtari v0.12.0 release](https://github.com/szTheory/muhtari/releases/tag/v0.12.0). Browser qualification against the release remains unrun until this milestone's route executes.
- The browser build still has a single NTSC identity in its package fingerprint (`CMakeLists.txt:73`); the profile-set fingerprint change belongs to v2.1 architecture/requirements work.
