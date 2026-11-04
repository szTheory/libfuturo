# Phase 9 External Gate Audit

**Checked:** 2026-11-03 (America/New_York)
**Method:** Read-only public GitHub release, tag, branch, Actions run/job, and source-workflow lookups. No artifact was downloaded, no upstream CI was dispatched, and no sibling repository was changed.

## Findings

| Gate evidence | Public record | Result |
|---|---|---|
| Latest published Nesturbator release | [`v0.1.12`](https://github.com/szTheory/nesturbator/releases/tag/v0.1.12), published 2026-10-31. The tag points to source commit `2338608ab184f040620a30d17756f5e06a42d4e3`. | This is the release explicitly barred as a substitute by the approved v1.3 roadmap. It is not selected for Phase 9. |
| macOS arm64 library archive | Release asset `nesturbator-0.1.12-library-macos-arm64.zip`; GitHub's release API reports SHA-256 `8213d4c648a7ceac29cacc431066669f54e0b99412bbb7c3ba24aaf41711cc10`. | Identity is available for v0.1.12 only. The archive was not downloaded or inspected and cannot be pinned under the current decision. |
| Exact-tag CI | [Run 41212164724](https://github.com/szTheory/nesturbator/actions/runs/41212164724), CI workflow, completed successfully for the v0.1.12 tag commit. All 18 jobs completed; 17 succeeded and the optional `perf` job was skipped on a push event. The `CI required` summary succeeded. | Passing CI evidence exists for v0.1.12, but it is not accepted as the selected candidate's evidence. |
| Resulting-main CI | [Run 41218727221](https://github.com/szTheory/nesturbator/actions/runs/41218727221), CI workflow, completed successfully for resulting `main` commit `b25146c6efaac41c58f60555f59f0fe79a90ca68`. All 18 jobs completed; 17 succeeded and the optional `perf` job was skipped on a push event. The `CI required` summary succeeded. | Passing CI evidence exists for the main commit following v0.1.12, but it is not accepted as the selected candidate's evidence. |
| Receipt with profile, scenario, and terms | The v0.1.12 release notes and listed assets do not expose a complete receipt naming the version-bound NTSC profile/build, a licensed scenario digest, and its permitted-use/notice terms. A path search of the tagged source tree found no separately published receipt or scenario manifest. The [tagged source tree](https://github.com/szTheory/nesturbator/tree/v0.1.12) was read-only. | GATE-01 remains unsatisfied. This audit did not inspect the contents of release archives or claim that no such information exists outside the reviewed public release materials. |

The tagged [`ci.yml`](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/.github/workflows/ci.yml) explicitly allows `perf` to be skipped on push events; its `CI required` job requires all other jobs to succeed and was successful in both runs above. This establishes the scope of the run-level CI result, not the missing receipt.

The approved roadmap's statement that no CI status had been queried describes the evidence available when that roadmap was approved. This audit is the subsequent read-only lookup; it does not change the approved no-substitution rule.

## Gate Decision

**Phase 9 is still blocked for version-specific work and qualification.** The public CI runs are successful but belong to v0.1.12, which the approved roadmap says not to substitute. No complete eligible-candidate receipt was found. Therefore the public evidence does not satisfy the release gate, and no package/profile/fixture assumption may be introduced from these records.

To clear the gate, the publisher of the intended candidate must publish a receipt that identifies its immutable package/source/build and version-bound profile, names the licensed scenario by digest with permitted-use and notice terms, and records complete passing exact-candidate and resulting-main CI results for that same release identity. LibFuturo can then validate the receipt and package without triggering upstream CI.

The maintainer-approved candidate-independent preparation remains possible, but it will not clear this external gate. No package was built or installed as part of this audit.
