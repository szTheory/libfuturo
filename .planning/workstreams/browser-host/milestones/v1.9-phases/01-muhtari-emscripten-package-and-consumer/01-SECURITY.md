---
phase: 01-muhtari-emscripten-package-and-consumer
status: verified
threats_open: 0
asvs_level: 1
created: 2026-11-10
---

# Phase 1 — Security

## Trust Boundaries

| Boundary | Description | Data Crossing |
|-----------|-------------|---------------|
| Core source and toolchain to browser package | The opt-in Emscripten build fetches one exact Muhtari source revision through a digest-pinned SDK and exports a distinct web target. | Pinned source, build settings, package metadata and static library bytes. |
| Installed package to public consumer | The copied C consumer configures and links against relocated install artifacts without access to the checkout or build tree. | Public headers, exported target metadata and package archives. |
| Relocated browser artifacts to pinned Chromium | The test server serves only moved JavaScript/WebAssembly over loopback; browser identity and mismatch behavior are recorded. | Final JS/Wasm bytes, generated fixture inputs and sanitized result metadata. |

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-01-01 | Tampering | CMake dependency graph | high | mitigate | Exact Muhtari pin and browser graph controls reject Nesturbator targets, fetches and link edges. The final candidate package route records the expected graph and absence. | closed |
| T-01-02 | Tampering | Emscripten source and toolchain inputs | high | mitigate | The SDK image is pinned by digest; platform, compiler and link settings are included in package and qualification identity. | closed |
| T-01-03 | Spoofing | Installed package identity | medium | mitigate | The exported web target has a distinct identity; relocation checks validate the exact core/profile/toolchain metadata. | closed |
| T-01-04 | Tampering | Relocated package and JS/Wasm outputs | high | mitigate | The public consumer links relocated artifacts and the browser verifies the served final JS/Wasm digests against the build outputs. | closed |
| T-01-05 | Spoofing | Profile/build/configuration gate | high | mitigate | Positive identity succeeds; a deliberate mismatch refuses before content access or `lf_load`. | closed |
| T-01-06 | Information disclosure | Browser test origin and evidence | medium | mitigate | Only loopback artifacts and generated fixture data are used; reports contain identity and outcome metadata, not raw fixture bytes or private filenames. | closed |
| T-01-SC | Tampering | Package/runtime dependencies | high | accept | The browser harness uses Node built-ins and an exact official browser artifact; no new shipped or test package dependency was added. This shared threat is declared in both Phase 1 plans. | closed |

## Accepted Risks

None. Scope remains one released Muhtari API 8 profile and one pinned Chromium route. This does not qualify physical audio, other browsers or targets, broad Wasm portability, stable ABI, release readiness, or repository branch-rule enforcement.

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-11-10 | 8 declarations (7 unique IDs) | 8 | 0 | GSD L1 mitigation check |

The plan-authored threat register was present, all mitigations had matching implementation or exact-candidate evidence, and ASVS level 1 applies. GSD's documented short-circuit therefore did not require a separate auditor pass.

## Sign-Off

- [x] All planned threats have a disposition and supporting evidence.
- [x] No accepted risks are hidden; none were accepted.
- [x] `threats_open: 0` confirmed.
- [x] `status: verified` set in frontmatter.
