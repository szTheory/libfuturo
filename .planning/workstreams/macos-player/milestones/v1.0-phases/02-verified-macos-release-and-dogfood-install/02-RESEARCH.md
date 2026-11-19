# Phase 2 Research: Verified macOS Release and Dogfood Install

**Date:** 2026-11-12  
**Status:** Sufficient for planning; no further research needed unless release inputs change.

## Recommendation

Build the existing product-only `.app`, package it as one ZIP with all required notices inside the bundle, and implement a staged artifact path that can run locally without publishing or installing. For an eventual release: qualify the exact source on its authorized hosted ref/workflow, sign the app with Developer ID and hardened runtime, submit a temporary ZIP, inspect Apple's result, staple and validate the app, recreate the final ZIP, then verify the extracted final archive and its digest. Publish and install only that final artifact after all gates pass.

## Alternatives

| Choice | Recommendation | Trade-off |
|---|---|---|
| ZIP | Select | Smallest fit for one app; ZIP cannot be stapled, so rebuild it after stapling the app. |
| DMG | Defer | Adds signed-container, mount, and copy-path checks without a current user need. |
| `.pkg` | Defer | Adds installer UX and Developer ID Installer concerns without multiple components or a fixed install path requirement. |
| Hosted Apple signing | Defer | Would require secret and release-permission management in Actions; local signing keeps Apple credentials out of hosted CI. |

## Implementation findings

- The product-only target already embeds LibFuturo, Muhtari, and palette notices and builds separately from the test harness. Existing app tests cover launch, bundle boundary, linked artifacts, and behavior.
- The dedicated macOS check script builds the arm64 product app. Phase 2 should extend this route only for archive creation, isolated extraction, identity/notice/content checks, and artifact evidence.
- Keep the final archive validator fail-closed for wrong bundle identity/version/architecture, missing notices or linked artifacts, test harness/test controls, game content, invalid signature/ticket, missing evidence, and digest mismatch.
- Keep canonical hosted checks on the existing native workflow. The observed local route is about 290 seconds; no hosted timing or duplicated setup demonstrates an optimization opportunity. Do not add caching, sharding, Docker, or a second workflow without new measurements.
- A valid Developer ID Application identity is present locally. Notarization credentials are not yet verified. The exact authorized source/ref/workflow mapping is a known pending gate; do not repeat unchanged discovery or dispatch a run against a different source.

## Required Apple sequence

1. Verify the exact app and entitlement/signing inputs; sign with Developer ID, hardened runtime, and secure timestamp.
2. Create the temporary notary submission ZIP and submit with `notarytool`; retain submission identity and inspect the notarization log.
3. On acceptance, staple and validate the app.
4. Rebuild the final ZIP from the stapled app. Test ZIP integrity, extract to an isolated prefix, and check signature, ticket, app identity/version/architecture, notices, content/test-control absence, and final SHA-256.
5. Bind publication and local `~/Applications` installation to that same validated final archive; record installed version/digest and bounded launch result.

The source-to-hosted-run binding, Apple notarization credentials, and publication/install are independent gates. Finish available local package work and preserve exact pending evidence if a gate stays unavailable.

## Sources

- Apple, [Packaging Mac software for distribution](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)
- Apple, [Customizing the notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow)
- Apple, [Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)
- Apple, [Hardened Runtime](https://developer.apple.com/documentation/security/hardened-runtime)
- Apple, [Inside Code Signing: Hashes](https://developer.apple.com/documentation/technotes/tn3126-inside-code-signing-hashes)
- GitHub, [Workflow events that trigger workflows](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows)
- GitHub, [Artifact attestations](https://docs.github.com/en/actions/concepts/security/artifact-attestations)
- GitHub, [REST API endpoints for workflow runs](https://docs.github.com/en/rest/actions/workflow-runs) and [workflow jobs](https://docs.github.com/en/rest/actions/workflow-jobs) — exact source binding uses the run's repository/path/ref/SHA/status/conclusion and the required job's conclusion.
- GitHub CLI, [`gh release create`](https://cli.github.com/manual/gh_release_create) and [`gh release download`](https://cli.github.com/manual/gh_release_download) — use the exact validated commit as the tag target, then download the named release asset and compare its digest before installation.
