# Phase 9: Released Package Gate and Installed Consumer - Context

**Gathered:** 2026-11-03
**Status:** Ready for planning; candidate-specific work remains gated

<domain>
## Phase Boundary

Phase 9 verifies the published Nesturbator release receipt and its required exact-candidate and resulting-main CI evidence, then proves that a separate macOS arm64 consumer builds and runs against the exact released Nesturbator package and installed LibFuturo package after relocation.

The maintainer selected bounded, candidate-independent preparation while the receipt is missing. Stop before adding a version-specific dependency, package pin, profile assumption, or fixture. Candidate-independent preparation is not NES qualification, and GATE-01, GATE-02, and PKG-01 remain unqualified until the actual receipt, both matching passing CI results, and released package are verified. Do not substitute v0.1.12 or dispatch upstream CI. Phase 9 does not include the licensed gameplay proof assigned to Phase 10.

</domain>

<decisions>
## Implementation Decisions

### External gate and work before receipt
- **D-01:** Proceed with bounded candidate-independent Phase 9 preparation. Keep the release-specific dependency, profile, fixture, and acceptance run behind the published receipt and matching passing exact-candidate/resulting-main CI evidence. Do not describe preparation as qualification. The user selected this option.

### the agent's Discretion

These are evidence-backed implementation recommendations for planning, not additional maintainer choices or requirements:

- Accept the publisher's existing receipt format when it records every required source/package/build/profile/scenario identity, digest, license/notice term, and both complete passing CI results. Preserve a compact local machine-checkable record of the accepted receipt and identity fields so subsequent checks can fail closed. Do not require a new upstream receipt schema, signature, attestation, CI workflow, or dependency; use existing attestations as supplementary evidence if available, never as a substitute for the required CI results.
- Reuse the existing relocated-consumer proof machinery if the released Nesturbator package interface fits it. Feed the exact released package as an explicit input, verify its digest and package/config/archive resolution under the moved prefix, and build/run a separate consumer through a public `lf_*` call. The current source-fetch route is not evidence for the released package. If its package interface cannot fit the existing route cleanly, use a minimal separate consumer while retaining the same identity, path-isolation, failure, and cleanup controls.
- The receipt's permitted-use terms must cover the planned repeatable consumer verification. Keep protected scenario bytes out of tracked files and evidence logs; retain only allowed identity, digest, notice, and result information. Reject a candidate whose terms cannot support the scoped verification.
- Preserve the project's flat dependency preference. Use existing CMake and shell capabilities or small owned helpers; add a dependency only if the actual receipt/package format demonstrates a concrete need.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase scope and accepted boundaries
- `.planning/ROADMAP.md` — Phase 9 goal, success criteria, hard external gate, and prohibition on older-release substitution or upstream CI dispatch.
- `.planning/REQUIREMENTS.md` — GATE-01, GATE-02, and PKG-01; receipt identity, CI evidence, consumer, and licensing requirements.
- `.planning/PROJECT.md` — v1.3 scope, trust model, deployment and platform limits, and current external-gate status.
- `.planning/WORKFLOW.md` — evidence-led research and verification, dependency policy, and external-action boundaries.

### Consumer and evidence patterns
- `docs/bootstrap/architecture.md` — ownership, package boundaries, trusted in-process core model, and dependency guidance.
- `docs/bootstrap/verification.md` — installed-consumer evidence, fixture provenance, negative controls, and release evidence.
- `CMakeLists.txt` — current package exports and the build's Nesturbator integration point.
- `cmake/NesturbatorProbe.cmake` — current exact-source FetchContent flow; this source-built route does not prove a released package.
- `tests/installed-consumer/CMakeLists.txt` — separate consumer package resolution and path assertions.
- `tests/installed-consumer/relocate-consumer.sh` — current moved-prefix, source/build/staging isolation, and consumer-run machinery.
- `scripts/check.sh` — canonical local verification entry point to retain when the released-package route is integrated.
- `.planning/phases/09-released-package-gate-and-installed-consumer/09-EXTERNAL-GATE-AUDIT.md` — current public release/CI lookup and why v0.1.12 evidence does not satisfy the accepted candidate gate.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `tests/installed-consumer/relocate-consumer.sh` — stages installed artifacts, moves the prefix, blocks access to the checkout/build/original staging paths, configures and runs a separate consumer, and records package identity evidence.
- `tests/installed-consumer/CMakeLists.txt` — resolves the installed CMake packages explicitly and asserts that package configs and imported archives are under the moved prefix.
- `scripts/check.sh` — canonical local check route already includes the installed-consumer verification.

### Established Patterns
- Test the installed consumer from a separate source/build directory after moving the installed prefix; don't rely on source-level tests for package claims.
- Assert resolved package configs and archive paths and retain identity/digest evidence. The existing directory-permission isolation proves path exclusion for its tested process; it is not a general security sandbox.
- Keep the source-built Nesturbator integration's exact commit and clean-source checks explicit. Do not reuse that source identity as a substitute for a release receipt or package digest.
- Keep generated or licensed test content traceable and lawful; don't commit protected scenario bytes or include them in logs.

### Integration Points
- Root `CMakeLists.txt` and `cmake/NesturbatorProbe.cmake` currently fetch and add the pinned Nesturbator source tree. Phase 9 must consume the released package identity after the gate is satisfied.
- The installed consumer currently checks LibFuturo and colocated core package resolution under one relocated prefix. Adapt this boundary to the actual release package only after its receipt establishes the artifact and package layout.
- The canonical route belongs in `scripts/check.sh`; it must fail closed on missing, failed, skipped, or mismatched required evidence and must not trigger upstream CI.

</code_context>

<specifics>
## Specific Ideas

- The maintainer requested broad but relevant stakeholder review, an adversarial pass, primary sources where external facts matter, and a preference for small owned helpers over extra dependencies.
- Official guidance reviewed: [CMake package guidance](https://cmake.org/cmake/help/v3.25/manual/cmake-packages.7.html), [CMake package-config helpers](https://cmake.org/cmake/help/v3.25/module/CMakePackageConfigHelpers.html), [GitHub artifact attestations](https://docs.github.com/en/actions/concepts/security/artifact-attestations), and the [SLSA provenance specification](https://slsa.dev/spec/v1.2/provenance). Provenance can add build-origin evidence, but it does not replace the two required passing CI results or establish scenario-use rights.
- A later read-only public lookup found successful exact-tag and resulting-main CI runs for v0.1.12, but the approved roadmap prohibits using v0.1.12 as a substitute and no complete profile/scenario/license receipt was found in the reviewed release materials. Phase 9 remains blocked for version-specific work. See `09-EXTERNAL-GATE-AUDIT.md` for run identities, the asset digest, the skipped optional-job rule, and search limits.
- A further read-only lookup found upstream PR #64 proposing NTSC provider-package qualification. It remains open; the PR says the published receipt is still a release gate, and its latest exact-head hosted CI has a failing required summary. Its draft profile marks release binding pending and names DABG as the scenario; the pinned DABG source is Zlib-licensed. The receipt generator records the ROM digest but not DABG's upstream source commit, license, permitted-use terms, or notice location/digest, and the current third-party notices and install rules do not include a DABG notice. GATE-01 remains unsatisfied until the published receipt binds those terms to the actual package/profile and the required source-distribution notice is preserved. The proposed CMake target resembles our current consumer's expected target, but remains a draft. Nesturbator's release-source CI is its additional release gate; LibFuturo GATE-02 remains limited to exact-candidate and resulting-main CI. No durable provider-independent code task was identified in the local context; the existing relocation machinery is already present and the package boundary is release-dependent. See `09-EXTERNAL-GATE-AUDIT.md`.

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within Phase 9 scope.

</deferred>

---

*Phase: 9-released-package-gate-and-installed-consumer*
*Context gathered: 2026-11-03*
