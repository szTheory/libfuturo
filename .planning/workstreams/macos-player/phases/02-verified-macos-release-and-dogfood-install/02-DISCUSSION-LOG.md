# Phase 2 Discussion Log

## Execution discovery — native workflow coverage (2026-11-12)

While implementing release evidence, the selected `.github/workflows/native.yml` was checked against the Phase 2 source gate. It ran only `./scripts/check.sh`; a green run therefore would not qualify the user-facing macOS player bundle. Keep the existing single macOS job and add the product build, artifact-only ZIP/extraction validation, archive rejection controls, product-boundary checks, and documentation contract to that job. Keep the actual LaunchServices launch in the bounded local staged/release checks because the hosted GUI session has not been qualified as reliable. The exact-source gate now requires the package and boundary commands in the selected workflow before accepting its successful run. This adds recurring release-relevant coverage without introducing a second job or speculative cache.

**Date:** 2026-11-12  
**Mode:** Autonomous recommendation synthesis under the maintainer's rolling-progress authorization.

## Inputs

- Phase 2 owns the verified product bundle, exact release archive, gated publication, and `~/Applications` dogfood install.
- The maintainer asked to progress autonomously through useful local work, keep CI efficient based on evidence, automate verification, and install only an exact gated release.
- The saved milestone context records an absent exact hosted source/ref mapping. The worktree has unrelated active workstream changes; this phase will touch only its own artifacts and files assigned by its plan.

## Fan-out and synthesis

Three independent Phase 2 advisor passes evaluated archive format, artifact identity, notarization sequence, and hosted/local CI boundaries. They converged on one ZIP for the single app with notices embedded in the app bundle. Apple documents that ZIP itself cannot be stapled, so the submitted ZIP and final release ZIP have different bytes: staple/validate the app, then rebuild and verify the final ZIP. A DMG adds container and install-path checks without a current need; a `.pkg` adds installer identity and UX without a fixed-location or multi-component requirement.

The artifact recommendation is to bind the exact source/profile and hosted run to the locally signed app, inspect notarization evidence, and validate the post-staple bundle and extracted final archive by identity and digest. Keep Apple credentials out of hosted Actions. The final archive should be tested from an isolated extraction before any publication or Applications installation.

The CI review found one existing native macOS job and local canonical timing around 290 seconds, with no hosted timing or duplicated setup establishing a bottleneck. No cache, sharding, Docker, or workflow redesign is justified by current evidence. Additional fan-out would not change the selected recommendation, so discussion stops here.

## Decisions recorded

- Use a ZIP with notices embedded in the signed app bundle; avoid DMG/pkg and packaging dependencies.
- Validate the final post-staple archive from an isolated extraction and bind evidence to source, selected Muhtari profile, app identity, notices, and archive digest.
- Keep signing/notarization local and hosted CI source-only; do not dispatch hosted CI until exact tested source/ref/workflow binding is available.
- Keep `~/Applications` untouched until all release gates pass; install the exact published/validated app and record its digest and bounded launch outcome.
- Do not add speculative CI optimization or rerun the canonical suite for documentation-only changes.

## Plan validation

- Both Phase 2 plans pass GSD plan-structure validation; decision coverage passes 10/10.
- Manual goal-backward review confirmed the staged ZIP plan covers the local product boundary and the release plan preserves exact source, Apple notarization, publication, and install gates.
- The archive plan explicitly rejects unsafe ZIP paths/types before extraction. Local evidence can describe a dirty checkout as local-only; release eligibility still requires a clean exact source commit.
- The existing app supervisor launches without activating the app, so the staged launch smoke can run in the background.

## Evidence and references

- Local build route: `scripts/check-macos-player.sh`; bundle target and notice resources: `src/macos-host/CMakeLists.txt`; app launch/boundary checks: `tests/installed-macos-host/CMakeLists.txt`, `product_app_supervisor.m`, and `check-product-boundary.py`.
- Current code signing inventory has a valid `Developer ID Application` identity. Notarization credentials still require a safe availability check before submission.
- Apple: [Packaging Mac software for distribution](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution), [Customizing the notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow), [Hardened Runtime](https://developer.apple.com/documentation/security/hardened-runtime), and [Inside Code Signing: Hashes](https://developer.apple.com/documentation/technotes/tn3126-inside-code-signing-hashes).
- GitHub: [Workflow events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows) and [Artifact attestations](https://docs.github.com/en/actions/concepts/security/artifact-attestations). Attestation is supplementary and cannot replace exact ref/run/source checks.

