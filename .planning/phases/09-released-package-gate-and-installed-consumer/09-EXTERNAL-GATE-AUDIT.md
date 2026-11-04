# Phase 9 External Gate Audit

**Checked:** 2026-11-03 (America/New_York)
**Method:** Read-only public GitHub release, tag, branch, pull request, Actions run/job, and source-workflow lookups. No artifact was downloaded, no upstream CI was dispatched, and no sibling repository was changed.

## Findings

| Gate evidence | Public record | Result |
|---|---|---|
| Latest published Nesturbator release | [`v0.1.12`](https://github.com/szTheory/nesturbator/releases/tag/v0.1.12), published 2026-10-31. The tag points to source commit `2338608ab184f040620a30d17756f5e06a42d4e3`. | This is the release explicitly barred as a substitute by the approved v1.3 roadmap. It is not selected for Phase 9. |
| macOS arm64 library archive | Release asset `nesturbator-0.1.12-library-macos-arm64.zip`; GitHub's release API reports SHA-256 `8213d4c648a7ceac29cacc431066669f54e0b99412bbb7c3ba24aaf41711cc10`. | Identity is available for v0.1.12 only. The archive was not downloaded or inspected and cannot be pinned under the current decision. |
| Exact-tag CI | [Run 41212164724](https://github.com/szTheory/nesturbator/actions/runs/41212164724), CI workflow, completed successfully for the v0.1.12 tag commit. All 18 jobs completed; 17 succeeded and the optional `perf` job was skipped on a push event. The `CI required` summary succeeded. | Passing CI evidence exists for v0.1.12, but it is not accepted as the selected candidate's evidence. |
| Resulting-main CI | [Run 41218727221](https://github.com/szTheory/nesturbator/actions/runs/41218727221), CI workflow, completed successfully for resulting `main` commit `b25146c6efaac41c58f60555f59f0fe79a90ca68`. All 18 jobs completed; 17 succeeded and the optional `perf` job was skipped on a push event. The `CI required` summary succeeded. | Passing CI evidence exists for the main commit following v0.1.12, but it is not accepted as the selected candidate's evidence. |
| Receipt with profile, scenario, and terms | The v0.1.12 release notes and listed assets do not expose a complete receipt naming the version-bound NTSC profile/build, a licensed scenario digest, and its permitted-use/notice terms. A path search of the tagged source tree found no separately published receipt or scenario manifest. The [tagged source tree](https://github.com/szTheory/nesturbator/tree/v0.1.12) was read-only. | GATE-01 remains unsatisfied. This audit did not inspect the contents of release archives or claim that no such information exists outside the reviewed public release materials. |
| Upstream qualification work in progress | [PR #64](https://github.com/szTheory/nesturbator/pull/64), “feat(package): qualify NTSC provider package,” is open against `main` at head `a79b98350e97043d7851ddead7bf562ebb47931f`. Its description says the published archive receipt and hosted exact-head evidence remain release gates after merge. The latest [exact-head CI run](https://github.com/szTheory/nesturbator/actions/runs/41756835289) failed: 7 of 18 jobs failed, 10 succeeded, 1 was skipped, and `CI required` failed. An earlier [run](https://github.com/szTheory/nesturbator/actions/runs/41756792282) was cancelled. | This is evidence that qualification work is underway, not a published eligible receipt or passing candidate CI. It does not clear GATE-01 or GATE-02. |

The tagged [`ci.yml`](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/.github/workflows/ci.yml) explicitly allows `perf` to be skipped on push events; its `CI required` job requires all other jobs to succeed and was successful in both runs above. This establishes the scope of the run-level CI result, not the missing receipt.

The approved roadmap's statement that no CI status had been queried describes the evidence available when that roadmap was approved. This audit is the subsequent read-only lookup; it does not change the approved no-substitution rule.

The roadmap's `Phase 9 discussion has not started` status line is likewise an approval-time snapshot: Phase 9 context was gathered on 2026-11-03 and records the selected candidate-independent preparation boundary. Running `$gsd-plan-phase 9` now would not clear the external gate. At most it could plan candidate-independent preparation; it cannot satisfy GATE-01, GATE-02, or PKG-01 without the eligible release receipt and package. With the publisher's qualification PR still open and its required exact-head CI failing, a version-specific plan would require assumptions the accepted context prohibits.

## Gate Decision

**Phase 9 is still blocked for version-specific work and qualification.** The public CI runs for v0.1.12 are successful, but the approved roadmap says not to substitute it. The currently open upstream qualification PR has no published release receipt and its latest exact-head CI failed. No complete eligible-candidate receipt was found. Therefore the public evidence does not satisfy the release gate, and no package/profile/fixture assumption may be introduced from these records.

To clear the gate, the publisher of the intended candidate must complete and publish the eligible release, publish a receipt that identifies its immutable package/source/build and version-bound profile, names the licensed scenario by digest with permitted-use and notice terms, and record complete passing exact-candidate and resulting-main CI results for that same release identity. LibFuturo can then validate the receipt and package without triggering upstream CI.

The maintainer-approved candidate-independent preparation remains possible, but it will not clear this external gate. No package was built or installed as part of this audit.
