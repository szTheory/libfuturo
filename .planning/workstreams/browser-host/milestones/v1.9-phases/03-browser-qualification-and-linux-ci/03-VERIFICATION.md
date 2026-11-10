---
phase: 03-browser-qualification-and-linux-ci
verified: 2026-11-10T23:18:17Z
status: passed
score: 18/18 must-haves verified
covered_files:
  - .github/workflows/browser.yml
  - .github/workflows/native.yml
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-01-PLAN.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-01-SUMMARY.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-02-PLAN.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-02-SUMMARY.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-03-PLAN.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-03-SUMMARY.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-04-PLAN.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-04-SUMMARY.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-05-PLAN.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-05-SUMMARY.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-HOSTED-EVIDENCE.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-REVIEW.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-SECURITY.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-UAT.md
  - .planning/workstreams/browser-host/phases/03-browser-qualification-and-linux-ci/03-VALIDATION.md
  - CMakeLists.txt
  - README.md
  - cmake/CheckWorkflow.cmake
  - cmake/ExpectNesturbatorOracleFailure.cmake
  - docs/browser-host.md
  - docs/ci-activation.md
  - docs/development.md
  - docs/muhtari-profile.md
  - scripts/check-browser-host-worktree.sh
  - scripts/check-browser-package.sh
  - tests/browser/browser-docs-contract.test.mjs
  - tests/browser/cdp.mjs
  - tests/browser/hosted-evidence-contract.test.mjs
  - tests/browser/hosted-evidence.mjs
  - tests/browser/qualification-fixtures.mjs
  - tests/browser/qualification.mjs
  - tests/browser/qualification.test.mjs
  - tests/browser/workflow-contract.test.mjs
covered_digest: "v4:sha256:d4ce8bdadf713610249e4c34c1d895c274aa54d0510854519466844c86345a83"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 0
  total: 0
  not_honored: []
---

# Phase 3: Browser Qualification and Linux CI Verification Report

**Phase Goal:** The maintainer can reproduce and assess the exact browser host page and public-consumer journey from one canonical local command and the same required Linux CI route, with artifact identity, failure visibility and accurate consumer instructions.

**Verified:** 2026-11-10T23:18:17Z  
**Status:** passed  
**Re-verification:** No — initial phase verification.

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | One canonical no-argument command builds, installs and relocates the package and public consumer once, then runs the identity case and all six host scenarios against the same final JS/Wasm artifacts. | ✓ VERIFIED | The local aggregate from clean candidate `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0` is `qualification-pass`; its exact ordered seven results are `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, and `host-ui`, all attempt 1 with empty retry history. The report SHA-256 is `abc027be7239a2a0cdf04a003b29145c1328f5490004811ad4ddfa75ea6c4d96`. |
| 2 | The local and hosted results bind the actual source, core/API/profile/configuration, fixture, SDK/compiler/platform/link settings, installed package, served JS/Wasm, Chromium, runner and scenario evidence. | ✓ VERIFIED | The clean candidate commit is `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, source tree `665c6e7a0e5e002b321687e9a774e78755a8d9b9`. The hosted PR job executed merge commit `1929fb105f3f5ec02d4d31f0918c4651c54d9b22` with the same tree. The aggregate records the released Muhtari API 8 tuple and exact generated fixture; it derives ordered linker settings from the generated link command and keeps the outer runner separate from the Linux/amd64 SDK container. |
| 3 | Qualification fails closed on missing, duplicate, skipped, cancelled, failed, retried or identity/timing-mismatched scenario and hosted evidence, without retrying extra browser attempts. | ✓ VERIFIED | The aggregate validator requires the exact seven-result inventory, one result per scenario, matching run and source identities, attempt 1, no retry history, child exit/signal/timeout facts and complete timing fields. Mutation tests cover missing/duplicate/skipped/cancelled/failed/mismatched/retried cases. Hosted controls also reject wrong repository/workflow/path, run attempt, job/step, PR identity and missing or mismatched embedded reports. |
| 4 | Focused diagnostic and synthetic-snapshot routes cannot be mistaken for canonical clean archived-HEAD evidence. | ✓ VERIFIED | The canonical script records `archived-head`; the diagnostic wrapper labels worktree snapshots separately. The report validator requires the canonical archived source identity, and the documentation says focused modes do not qualify the complete route. |
| 5 | Timing records distinguish setup/build/browser stages, monotonic clock domains, hosted queue observations, and local versus hosted runner/container profiles. | ✓ VERIFIED | The hosted browser run/job evidence reports 3 seconds queue, 1 second checkout, 134 seconds canonical step and 139 seconds job. The validated aggregate reports 132.68 seconds total with nested package/build/relocation/browser/scenario intervals and separate host, container and scenario clocks. Its cache fields say `sdk_image: miss` and `browser_archive: downloaded`; outer setup took 44.25 seconds and browser setup 20.49 seconds, but the report cannot isolate cache-related savings. The native job reports 4 seconds queue, 4 seconds checkout, 467 seconds canonical step and 480 seconds total. Local Linux/amd64 emulation is not presented as a hosted baseline. |
| 6 | Browser and native CI are separate unconditional workflows on pull request, main push, manual and merge-queue check events. | ✓ VERIFIED | `.github/workflows/browser.yml` and `.github/workflows/native.yml` each declare those four routes and one job; neither uses a conditional skip gate. |
| 7 | The single Linux browser job runs the exact canonical command under a stable check name, bounded timeout and read-only checkout permissions. | ✓ VERIFIED | The browser workflow uses job name `Linux browser qualification`, `ubuntu-24.04`, a 20-minute timeout, `contents: read`, checkout without persisted credentials, and exactly `./scripts/check-browser-package.sh`. Workflow mutation controls enforce the authored contract. |
| 8 | The existing macOS native command and test profile remain separate from browser qualification. | ✓ VERIFIED | The native workflow still runs only `./scripts/check.sh` on `macos-15`; the local native route and hosted native job pass independently. The timeout adjustment only raises bounds on the deliberate negative-control subprocess and its outer CTest, preserving the 120-frame workload and mismatch assertions. |
| 9 | Workflow controls reject missing or filtered triggers, conditional coverage, changed commands, weak action pins, excess permissions and success-masking settings. | ✓ VERIFIED | `tests/browser/workflow-contract.test.mjs` and `cmake/CheckWorkflow.cmake` encode positive workflow contracts and one-fault mutations for trigger, job, command, permission, pinning and masking changes. |
| 10 | Repository branch-protection enforcement remains explicitly unverified because the available administrative read returned 403. | ✓ VERIFIED | The Phase 3 security and hosted-evidence records separate successful job execution from unobservable repository enforcement; no report claims that GitHub requires these checks for merges. |
| 11 | Integrators can find the browser reproduction guide from README, development documentation and the Muhtari profile. | ✓ VERIFIED | All three entry points link to `docs/browser-host.md`; the profile link is relative (`browser-host.md`) from `docs/`. The documentation contract checks the links. |
| 12 | The guide states the exact released core, contract tuple, profile/configuration, generated fixture, SDK/platform and pinned Headless Shell row. | ✓ VERIFIED | `docs/browser-host.md` lists Muhtari v0.11.1/API 8/ABI 1/behavior 6, `muhtari-ntsc-v2`, `muhtari-ntsc-battery-diagnostic`, the 16,512-byte generated fixture, Emscripten 7.0.0 Linux/amd64 and Chrome for Testing Headless Shell 157.0.8103.50. Drift controls derive expected identity from route inputs. |
| 13 | Documentation separates session-only battery behavior, absent browser save/snapshot paths, graph-only audio evidence, BFCache and portability/ABI/release limits from the native snapshot contract. | ✓ VERIFIED | The browser guide and separate browser section in `docs/muhtari-profile.md` state those limits; the documentation tests reject missing scope limitations and conflation with the native snapshot route. |
| 14 | Documentation controls catch identity, links, source-mode and scope drift. | ✓ VERIFIED | `tests/browser/browser-docs-contract.test.mjs` reads current route inputs and contains deliberate one-fault mutations for pins, links, canonical versus diagnostic source, and omitted limitations. |
| 15 | The exact reviewed candidate passes the canonical local browser route and unchanged native route. | ✓ VERIFIED | The candidate checkout is clean at `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, tree `665c6e7a0e5e002b321687e9a774e78755a8d9b9`. The browser aggregate passes seven attempt-one scenarios. The native output records 40/40 CTests and 51/51 required rows passed; CTest elapsed 314.02 seconds. |
| 16 | First-attempt hosted Linux and macOS jobs pass on the same candidate, and actual run/job/step/PR/report metadata validate together. | ✓ VERIFIED | Browser run `42910520359`, job `130159658394`, and native run `42910520712`, job `130159661588`, are completed/successful attempt 1. Their canonical steps passed. The saved run/job/PR/log/aggregate objects validate together, binding the candidate head, PR base and executed merge commit; hosted aggregate SHA-256 is `d312f880176fea5d50117a74ac836f81b0db9e931a1a3e6d4bf8d7f5dbd00863`. |
| 17 | Code review, security review and UAT cover project-owned Phase 3 behavior without requiring the maintainer to repeat automated checks. | ✓ VERIFIED | `03-REVIEW.md` records no unresolved code findings; `03-SECURITY.md` records zero open project-owned threats, with branch-rule visibility transferred; `03-UAT.md` records seven passing automated rows with `human_judgment: false`. |
| 18 | Unsupported profiles and external policy remain explicit rather than being promoted to product guarantees. | ✓ VERIFIED | The guide and hosted evidence limit results to one generated fixture, one Muhtari API 8 profile, pinned Chromium/Linux amd64 and the named macOS native route. They do not claim pinned apt dependencies, hardware audio, other browsers/platforms, stable ABI/state-format policy, branch enforcement or release readiness. No release occurred and PR #1 remains draft and unmerged. |

**Score:** 18/18 truths verified (0 present, behavior-unverified).

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `scripts/check-browser-package.sh` | One-build canonical browser route | ✓ VERIFIED | Builds and relocates the consumer, invokes the aggregate route, and emits finalized evidence only after validation. |
| `tests/browser/qualification.mjs`, `qualification-fixtures.mjs`, `cdp.mjs` | Scenario orchestration, independent test inputs and actual browser driver | ✓ VERIFIED | Exact seven-scenario inventory; bounded serial children use the shared relocated artifacts; scenario reports are embedded and validated. |
| `tests/browser/qualification.test.mjs` | Aggregate positive and refusal controls | ✓ VERIFIED | Required identity/timing/result fields are checked; malformed-result and cancellation controls are present. |
| `tests/browser/hosted-evidence.mjs` and `hosted-evidence-contract.test.mjs` | Validate actual hosted run, job, step, PR and aggregate records | ✓ VERIFIED | The helper imports `validateAggregate` from `./qualification.mjs`, and the saved records for the final browser/native jobs validate as one matching result. |
| `.github/workflows/browser.yml` and `.github/workflows/native.yml` | Separate recurring Linux/browser and macOS/native checks | ✓ VERIFIED | Exact jobs, commands, triggers, timeout and least-privilege settings are present. |
| `cmake/CheckWorkflow.cmake` and `tests/browser/workflow-contract.test.mjs` | Enforce workflow contracts and mutation refusals | ✓ VERIFIED | The workflow-check script and Node controls are wired to the current workflow files. |
| `docs/browser-host.md`, `README.md`, `docs/development.md`, `docs/muhtari-profile.md` | Reproduction guide and discoverable scope-specific links | ✓ VERIFIED | The current guide contains exact route identity and limitations; each entry point links to it. |
| `tests/browser/browser-docs-contract.test.mjs` | Detect documentation drift | ✓ VERIFIED | Reads the source route pins and verifies expected links, identity and limits. |
| `03-HOSTED-EVIDENCE.md` and `03-UAT.md` | Preserve exact source/run/timing evidence and automated acceptance status | ✓ VERIFIED | Candidate and run identities, final cache observations, timing limits, report digests and automated UAT rows match the saved final-candidate evidence. |
| `03-VERIFICATION.md` | Goal-backward phase report | ✓ VERIFIED | This report captures the source identity, observable truths, requirement evidence and remaining limits. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `scripts/check-browser-package.sh` | `tests/browser/qualification.mjs` | Container invokes canonical aggregate suite after relocation/build | ✓ WIRED | The script runs `node /src/tests/browser/qualification.mjs --run` against the relocated consumer and final artifacts. |
| `tests/browser/qualification.mjs` | `tests/browser/cdp.mjs` | Bounded child process for each scenario | ✓ WIRED | The runner derives a sibling `cdp.mjs` path from `import.meta.url`; this dynamic relative form explains the static key-link helper's false negative. |
| `tests/browser/qualification.mjs` | `tests/browser/qualification.test.mjs` | Preflight negative controls before compilation | ✓ WIRED | `check-browser-package.sh` discovers and runs the qualification contract suite before package compilation. |
| `tests/browser/hosted-evidence.mjs` | `tests/browser/qualification.mjs` | Reuse strict aggregate validator | ✓ WIRED | Direct import of `validateAggregate` and `SCENARIO_INVENTORY` from `./qualification.mjs`; actual evidence also validates. |
| `.github/workflows/browser.yml` | `scripts/check-browser-package.sh` | One canonical required workflow step | ✓ WIRED | Workflow-contract check passes and the hosted browser step ran this exact command successfully. |
| `.github/workflows/native.yml` | `scripts/check.sh` | Independent native check | ✓ WIRED | Workflow runs the unchanged native command; local and hosted native routes pass. |
| `docs/browser-host.md` | `tests/browser/qualification.mjs` and package route inputs | Source-derived identity and drift contracts | ✓ WIRED | Documentation tests read the route's actual pins and reject changed identity, links or limitations. |
| `docs/muhtari-profile.md` | `docs/browser-host.md` | Separate browser evidence section | ✓ WIRED | Relative link `browser-host.md` points to the browser-specific guide without altering the native snapshot contract. |
| `03-VERIFICATION.md` | `03-HOSTED-EVIDENCE.md` | Requirement evidence references the exact run records | ✓ WIRED | This report cites the recorded candidate, hosted runs and local/hosted report digests. |

The structured key-link helper reported three false negatives because it searches literal source paths while these connections use a dynamic sibling path, a relative Markdown target, or a JavaScript module import. I checked each connection in its owning source and confirmed it is wired; those helper results are not treated as proof.

### Data-Flow Trace

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| `qualification.mjs` → `cdp.mjs` → public consumer | Scenario result, browser state, frame/audio/lifecycle observations | Actual relocated JS/Wasm and generated fixture in pinned Chromium | Yes; seven observed scenario reports are attempt 1 and pass; frozen frame/PCM expectations and changed-value controls are independent | ✓ FLOWING |
| `qualification.mjs` → aggregate | Source, package, toolchain, browser, runner and timing identities | Build/link outputs, served-artifact hashes, runtime reports and monotonic timers | Yes; required fields are validated before final `qualification-pass` | ✓ FLOWING |
| `hosted-evidence.mjs` → saved qualification result | Candidate head, executed PR merge SHA, run/job/step identities and aggregate | GitHub run/job/PR records and the final marked job-log aggregate | Yes; saved API/log evidence is bound and validates as one report | ✓ FLOWING |
| `docs/browser-host.md` → route identity | Core, browser, SDK, fixture and scenario values | Existing script/consumer/qualification inventory | Yes; contract tests derive expected values from those files and reject drift | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Preserved route/evidence | Result | Status |
|---|---|---|---|
| All required browser scenarios share one relocated consumer and exact source identity | Candidate local `browser-qualification.json`, SHA-256 `abc027be7239a2a0cdf04a003b29145c1328f5490004811ad4ddfa75ea6c4d96` | `qualification-pass`; seven named scenarios pass once with no retries | ✓ PASS |
| Hosted browser job executed its canonical command on the PR candidate merge tree | Run/job/PR records and hosted aggregate SHA-256 `d312f880176fea5d50117a74ac836f81b0db9e931a1a3e6d4bf8d7f5dbd00863` | First attempt; job and canonical step successful; all seven embedded reports match | ✓ PASS |
| Native consumer/integration behavior remains green on the candidate | Candidate `build/check/ctest-output.log`, `required-results.tsv`, and verification identity | 40/40 CTests and 51/51 required result rows pass; hosted native first attempt also passes | ✓ PASS |
| Timeout negative control still detects the deliberately wrong oracle | Focused and full native evidence at `51a639c` | Wrong-oracle assertion and bounded workload remain intact; test passes on local and hosted runners | ✓ PASS |
| Hosted evidence rejects invalid or mismatched states | `tests/browser/hosted-evidence-contract.test.mjs`; saved validation record | Mutation controls cover missing, duplicate, failed, skipped, cancelled, retried and identity-mismatched evidence | ✓ PASS |

These routes were executed on the exact final candidate before this verification refresh. The canonical browser/native commands and hosted jobs were not rerun solely to regenerate the GSD report.

### Probe Execution

No `scripts/*/tests/probe-*.sh` files or phase-declared standalone probe paths were found. The browser feasibility and scenario probes are already part of the named canonical/browser evidence above; no probe was missing or substituted.

### Test Quality Audit

| Test file | Linked requirement | Disabled tests | Circular oracle | Assertion strength | Verdict |
|---|---|---:|---|---|---|
| `tests/browser/qualification.test.mjs` | VERIFY-01, VERIFY-02 | none found | none found | Value and behavior | Pass; checks result identity, timing, refusal, cancellation and no-retry behavior. |
| `tests/browser/hosted-evidence-contract.test.mjs` | VERIFY-02 | none found | none found | Behavioral | Pass; validates positive saved evidence and mutations of run/job/step/PR/report identities. |
| `tests/browser/workflow-contract.test.mjs` | VERIFY-02 | none found | none found | Behavioral | Pass; mutates authored triggers, permissions, commands, pins and masking settings. |
| `tests/browser/browser-docs-contract.test.mjs` | DOC-01 | none found | none found | Value | Pass; compares guide values/links against current route inputs. |
| `tests/browser/cdp.mjs` and its preserved scenario reports | VERIFY-01 | none found | none found | Behavioral/value | Pass; actual browser sessions exercise public-consumer behavior and independent frame/PCM expectations. |

The expected frame and PCM values come from the frozen independent Muhtari oracle, not the host's observed output. No requirement-linked test was found skipped or marked todo. Static `return null` matches in the hosted validator and CDP helpers represent explicit malformed-input/absence handling, not placeholder implementations. No unreferenced TODO/FIXME/TBD/XXX or implementation stub was found in the phase files.

### Requirements Coverage

| Requirement | Description | Status | Evidence |
|---|---|---|---|
| VERIFY-01 | Canonical local browser route, identity-bound aggregate and public-consumer journey | ✓ SATISFIED | Exact candidate local aggregate and seven scenario results; source, package, core, fixture, toolchain, artifact, browser and runner identity verified. |
| VERIFY-02 | Required recurring Linux browser job fails closed and preserves separate native checks | ✓ SATISFIED | Workflow contract/mutation evidence plus first-attempt hosted Linux and native run/job/step records; exact hosted aggregate validates. |
| DOC-01 | Consumer/profile instructions describe exact scope and limitations | ✓ SATISFIED | Guide, three discoverable links, and source-derived documentation drift controls. |

All Phase 3 requirements are assigned to plans. No Phase 3 requirement is orphaned.

### Decision Coverage

The supported decision-coverage gate returned `skipped: true`, `reason: no trackable decisions`, total 0, honored 0, no unhonored decisions.

### Closeout Evidence Reconciliation

The closeout record now matches the saved evidence: the hosted browser aggregate reports `sdk_image: miss` and `browser_archive: downloaded`, and the final exact-candidate contract run records 169/169 in `build/browser-package/20261110T215551Z-39240/evidence/compile-route.log`. The CI efficiency discussion treats persistent-cache savings as unmeasured; no new cache was added. The final Phase 3 summary records that the Phase 2 verification refresh passed against preserved evidence. The normalized Nyquist ledger is `validated` with zero gaps; this ledger reconciliation is complete and is not a pending discrepancy.

### Human Verification Required

None. The user-facing browser journey and its visual/behavioral acceptance are checked by the pinned Chromium consumer route, including layout assertions and captured control screenshots. The maintainer does not need to repeat automated UAT.

### Scope Limits

Evidence covers one Muhtari v0.11.1/API 8 profile, one generated fixture, one pinned Chrome for Testing Headless Shell on Linux/amd64, and the named macOS arm64 native route. The apt runtime package inventory is installed but unpinned. Web Audio evidence is graph-only; physical speaker output, other browsers/platforms, mobile, broad Wasm portability, BFCache restore, stable ABI/state-format policy and release readiness are not established. Branch-protection enforcement remains unobservable through the available administration read. The PR remains draft and unmerged; no release occurred.

### Gaps Summary

All 18 observable truths and all three Phase 3 requirements are verified against the exact final candidate and preserved local/hosted records. The local browser aggregate and hosted browser job both contain seven passing first-attempt scenarios; local and hosted native routes pass independently. No human UAT or additional long test run is required. The cache, focused-test and Phase 2 verification records were reconciled before milestone audit; no in-scope verification gap remains.

---

_Verified: 2026-11-10T23:18:17Z_  
_Verifier: gsd-verifier agent_
