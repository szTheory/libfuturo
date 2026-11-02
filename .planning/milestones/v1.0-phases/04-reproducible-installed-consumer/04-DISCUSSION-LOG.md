# Phase 4: Reproducible Installed Consumer - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in `04-CONTEXT.md` — this log preserves the alternatives considered.

**Date:** 2026-11-01  
**Phase:** 4-reproducible-installed-consumer  
**Areas discussed:** normative baseline organization, installed package/dependency boundary, relocation isolation, artifact identity, required-result aggregation

The maintainer asked for bounded, role-relevant research using reputable primary sources, an adversarial synthesis, and automatic application of coherent recommendations within approved scope. All five relevant areas were researched in separate GSD advisor lanes. The Phase 4 recommendations below were applied; no live CI, hardware, external publication, or work in another repository was performed.

---

## Normative baseline organization

| Option | Description | Selected |
|--------|-------------|----------|
| Single normative baseline with profile annexes and stable IDs | Gives authors a shared entry point and maps requirements to declarations and conformance checks. | ✓ |
| Normative rules distributed across API and profile docs | Keeps details near implementations but leaves common rules and obligation mapping fragmented. | |
| Machine-readable contract as canonical source | Could generate tables, but adds a schema/generator and a second language for lifecycle and postconditions. | |

**User's choice:** Follow the researched recommendation: one human-readable normative baseline, stable obligation IDs, linked profile-specific values, and obligation-linked failure diagnostics. RFC 2119/8174 keywords are defined explicitly.
**Notes:** The agent researcher found that profile differences are meaningful (for example, synthetic steps versus real frames); the baseline should link to profile rules rather than copy them. No spec generator is justified for the current two profiles.

---

## Installed SDK/core package and dependency boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Relocatable libfuturo CMake package with Nesturbator as a declared dependency in the staged prefix | Uses normal imported targets and preserves the core's package identity and notices. | ✓ |
| One combined package/archive containing both implementations | Simplifies the consumer prefix but makes libfuturo own more upstream packaging and provenance. | |
| Direct headers and archives with manual linker instructions | Avoids CMake package discovery but moves paths, order, and dependency details to each consumer. | |

**User's choice:** Follow the recommendation: install/export a relocatable `libfuturo` target and stage the exact pinned Nesturbator package beside it in the same prefix as a declared dependency.
**Notes:** Existing project research records Nesturbator's installed CMake/pkg-config route and MIT notice. CMake's 3.25 package guidance supports config packages, installed exports, and dependency declaration. The SDK and dependency remain separate packages; no new combined archive or package dependency is added.

---

## Installed consumer path-isolation strength

| Option | Description | Selected |
|--------|-------------|----------|
| Move the staged prefix and inspect package metadata | Cheap smoke check; cannot prove a separate consumer can use it. | |
| Move the prefix and run an external consumer while original paths remain available | Exercises the real seam but can be masked by a source/staging path leak. | |
| Isolate an out-of-tree consumer from source and original stage | Directly proves the relocated files and declared dependencies suffice for the selected profile. | ✓ |

**User's choice:** Follow the recommendation: relocate the full staged prefix, then build and run the real consumer with source/build/original-stage paths unavailable and package lookup constrained to the moved prefix plus declared system toolchain inputs.
**Notes:** The check remains a local macOS arm64 path-isolation proof, not a clean-machine sandbox, another-OS qualification, or supply-chain attestation. If future artifacts are dynamic, runtime install-name behavior needs its own evidence; the selected current core integration is static.

---

## Installed consumer identity evidence

| Option | Description | Selected |
|--------|-------------|----------|
| Runtime and build metadata only | Reports profile and source details but does not identify the installed bytes or consumer executable. | |
| SHA-256 inventory plus source/dependency/build/profile manifest | Identifies the installed public files and consumer binary alongside the sources, toolchain and exact profile. | ✓ |
| Signed provenance and SBOM tooling | Could bind artifact digests to a trusted release builder but adds infrastructure and trust claims beyond this local proof. | |

**User's choice:** Follow the recommendation: record digests for installed public artifacts and the consumer executable together with full source/core identities, working-tree state, build inputs, profile, fixture identity, and verification outcomes.
**Notes:** Digests identify exact bytes; they do not authenticate who produced them or guarantee a reproducible rebuild. The existing Nesturbator real-profile build ID identifies the core source revision, so the report also needs the libfuturo host identity. Signed provenance/SBOM work remains a later release decision.

---

## Required-result aggregation

| Option | Description | Selected |
|--------|-------------|----------|
| Thin validator over the existing CMake required manifest and CTest/JUnit route | Keeps policy explicit and reuses the current canonical command without a new dependency. | ✓ |
| CTest exit status and JUnit alone | Provides execution results but does not encode this project's required/advisory/unsupported policy. | |
| New result schema or separate aggregation framework | Could help multiple evidence producers but duplicates current reporting and adds ownership/versioning. | |

**User's choice:** Follow the recommendation: separate applicability (required/advisory/unsupported) from outcome (passed/failed/skipped/cancelled/missing); fail on any non-passing or absent required evidence, retain advisory/unsupported distinctions, and calibrate representative negative controls.
**Notes:** Official CTest documentation marks configured skip return codes as `Not Run`; a passing command exit alone is not enough for the project's acceptance policy. CTest/JUnit remains the execution evidence, with a thin project-owned validator. Conformance failures should include the stable obligation ID and the specific mismatch.

---

## the agent's Discretion

- Exact install destinations/config filenames, manifest encoding, test source placement, and status field spelling remain implementation choices within the selected contracts.
- Choose focused negative controls that cover materially different high-risk obligations without building a generic mutation framework.
- Do not claim stable ABI/package compatibility, bit-for-bit rebuildability, artifact authenticity, unrun target support, or a new hosted CI result.

## Deferred Ideas

- Signed release provenance, broad SBOM automation, other target profiles, browser/player work, additional real-core comparison, and plugin/isolation models remain deferred.
- The existing CORE-03 parser-input coverage gap remains outside Phase 4 and needs a bounded milestone-close follow-up or explicit requirement revision.

