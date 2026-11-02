---
phase: 01-executable-synthetic-session
verified: 2026-11-02T01:50:02Z
status: passed
score: 20/20 must-haves verified
covered_files:
  - .planning/phases/01-executable-synthetic-session/01-01-PLAN.md
  - .planning/phases/01-executable-synthetic-session/01-01-SUMMARY.md
  - .planning/phases/01-executable-synthetic-session/01-02-PLAN.md
  - .planning/phases/01-executable-synthetic-session/01-02-SUMMARY.md
  - .planning/phases/01-executable-synthetic-session/01-03-PLAN.md
  - .planning/phases/01-executable-synthetic-session/01-03-SUMMARY.md
  - .planning/phases/01-executable-synthetic-session/01-04-PLAN.md
  - .planning/phases/01-executable-synthetic-session/01-04-SUMMARY.md
  - .planning/phases/01-executable-synthetic-session/01-05-PLAN.md
  - .planning/phases/01-executable-synthetic-session/01-05-SUMMARY.md
  - .planning/phases/01-executable-synthetic-session/01-REVIEW.md
  - .planning/phases/01-executable-synthetic-session/01-SECURITY.md
  - .planning/phases/01-executable-synthetic-session/01-VALIDATION.md
  - CMakeLists.txt
  - build/check/ctest-output.log
  - build/check/ctest-process-facts.txt
  - build/check/ctest-results.junit.xml
  - build/check/instrumentation-scope.txt
  - build/check/required-results.tsv
  - build/check/verification-identity.txt
  - cmake/CheckInstrumentationScope.cmake
  - docs/contract.md
  - docs/development.md
  - docs/nesturbator-seams.md
  - docs/synthetic-profile.md
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
covered_digest: "v4:sha256:249198fed555b30d192c2d540d3eeefc95ba53d3b69467aec57d04743e3e0186"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 20/20
  gaps_closed: []
  gaps_remaining: []
  regressions: []
decision_coverage:
  honored: 12
  total: 12
  not_honored: []
---

# Phase 1: Executable Synthetic Session Verification Report

**Phase Goal:** As a host author, I want to compile and run a small C program against the public SDK, so that I can observe a complete prescribed synthetic session with explicit ownership, timing, and output behavior.
**Verified:** 2026-11-02T01:50:02Z
**Status:** passed
**Re-verification:** Yes — stale-report refresh against current source and retained evidence; the prior report passed, and this refresh did not repeat its approved hosted checkpoint.

## User Flow Coverage

User story: “As a host author, I want to compile and run a small C program against the public SDK, so that I can observe a complete prescribed synthetic session with explicit ownership, timing, and output behavior.”

| Step | Expected | Evidence | Status |
|---|---|---|---|
| Build and run the checkout-local C consumer | C17 host compiles from the public header and runs through the selected native check route. | `examples/synthetic/main.c` includes the public header; generated host compile flags contain only `include/`. The current route’s host output identifies base commit `c4d908401ba4b89471812c8edb9e80dff44fd3ff` with a dirty worktree. | ✓ |
| Inspect the selected profile | Identity, limits, supported features, and unsupported results are explicit. | The current `synthetic_tracer` output in `build/check/ctest-output.log` prints synthetic-v1, numeric limits, supported capabilities, and explicit unsupported results. | ✓ |
| Observe the prescribed session | Inputs 0, 1, 2 with work 1, 2, 1 yield cumulative steps 1, 3, 4 and the stated video, audio, and media bytes. | The current tracer log contains all three rows; `synthetic_session` independently compares those values to literal expectations in the same 20-test route. | ✓ |
| Check ownership, time, and failure bounds | Output buffers remain host-owned; guest progress has explicit units and limits; representative failures preserve state. | Current `synthetic_session` and `synthetic_boundaries` CTests pass. The boundary test covers partial allocation failure, rejection atomicity, limits, arithmetic, capacities, canaries, and adjacent disjoint spans. | ✓ |
| Reach the stated outcome | A host author can interpret this synthetic profile's complete output and its limitations. | The program prints the exact output values and metadata; current profile, contract, README, and developer docs describe ownership, guest time, compatibility distinctions, and in-memory-only media. | ✓ |

The MVP user-story validator returned true. The programmatic user flow is complete. Current retained evidence is in `build/check/`: 20/20 CTests, 22/22 required result rows, and 10 instrumentation controls passed. The run used Darwin/arm64, macOS 26.6.2, Apple Clang 21.0.0, CMake/CTest 4.4.3, and macOS SDK 26.5. Its identity records base commit `c4d908401ba4b89471812c8edb9e80dff44fd3ff` and `source_worktree=dirty`, so this is local qualification of the captured dirty checkout, not an immutable clean commit. Hosted qualification remains limited to the single historical approved run on the original reviewed commit; no dispatch was authorized or run during this refresh, and that allowance remains spent.

## Goal Achievement

### Observable Truths

The five roadmap success criteria are included. Plan declarations that restate them are mapped to the same evidence instead of being double-counted; distinct plan-only truths are listed separately.

| # | Source | Truth | Status | Evidence |
|---:|---|---|---|---|
| 1 | Roadmap SC1 | A C host builds with public SDK declarations, and adopter docs distinguish experimental API, ABI, behavior, persistent-media, and snapshot compatibility. | ✓ VERIFIED | Public header and CMake public include interface; generated consumer flags have only include/. Compatibility axes appear in the synthetic profile, README, and developer guide. |
| 2 | Roadmap SC2 | The host queries identity, capabilities, and limits; unsupported features are explicit; owned lifecycle, serialization, and partial-init cleanup are covered. | ✓ VERIFIED | synthetic_session checks profile/capabilities; synthetic_boundaries runs the fail-on-second-allocation case, balanced cleanup, null-owner clearing, and repeat-null destruction. Serialized-call rules are explicit in the header/profile docs. |
| 3 | Roadmap SC3 | Logical input yields prescribed bounded software video/audio with enough ordering, format, extent, and ownership metadata to interpret it. | ✓ VERIFIED | The three rows in tests/synthetic_oracle.h are literal and compared by synthetic_session; output metadata and retained host buffers are asserted. |
| 4 | Roadmap SC4 | Bounded execution reports guest-time units, actual progress, stop reason, and overshoot without implying a wall-time deadline. | ✓ VERIFIED | Profile and result records, tracer output, literal assertions, limit tests, and explicit wall-time disclaimer agree. |
| 5 | Roadmap SC5; Plan 05 hosted criterion | The canonical local route exercises success and representative invalid/boundary controls, and the approved selected-profile hosted job passes on the reviewed source commit. | ✓ VERIFIED | Current retained local evidence records 20/20 CTests, 22/22 required route rows, and 10 instrumentation controls on the selected macOS arm64 profile (`build/check/*`; dirty worktree at base `c4d908401ba4b89471812c8edb9e80dff44fd3ff`). Hosted run 41255584562 passed the required checks on the exact reviewed source commit `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`, as Plan 05 specifies. No hosted claim is made for later local source. |
| 6 | Plan 01-01 | Spec-less and unclassified assumptions remain flagged instead of being described as SPEC-resolved. | ✓ VERIFIED | 01-ASSUMPTIONS.md still records 12 unresolved rows, including four unclassified rows; the profile/docs retain the stated limits. |
| 7 | Plan 01-02 | The exact public Nesturbator pin builds, links, creates, and destroys without content loading or frame execution. | ✓ VERIFIED | NesturbatorProbe.cmake verifies public origin/full SHA; nesturbator_probe prints the exact revision and create/destroy marker in the retained local run. |
| 8 | Plan 01-02 | The real-core feasibility probe remains distinct from synthetic acceptance. | ✓ VERIFIED | Separate nesturbator_probe target and required CTest; the code invokes only create/destroy. Synthetic checks cannot satisfy that CTest. |
| 9 | Plan 01-02 | Input, timing, output-extent, and mutable-media seams are documented as source observations with later boundaries. | ✓ VERIFIED | docs/nesturbator-seams.md separates source observations from runtime evidence and assigns frame/session and durable-save work to later acceptance. |
| 10 | Plan 01-02 | The probe introduces no sibling-checkout dependency, upstream test/campaign execution, or broader support claim. | ✓ VERIFIED | CMake probe fetches the exact public pin in the build tree, selects the library target, and the local probe calls only create/destroy. No sibling path or upstream test is in the route. |
| 11 | Plan 01-03 | Invalid or undersized requests reject before progress and preserve state and caller buffers. | ✓ VERIFIED | synthetic_boundaries compares rejected results/media/output canaries and a subsequent valid call against a clean reference instance. The named test passed in this verification. |
| 12 | Plan 01-03 | Work, lifetime, input, record, arithmetic, stride, and output capacities have public-boundary coverage at and around limits. | ✓ VERIFIED | synthetic_boundaries covers work 0/1/4/5, lifetime 8/9, masks, undersized/oversized records, SIZE_MAX stride, exact/adjacent capacities, padding/tail canaries, and media-copy bounds. |
| 13 | Plan 01-03 | The same session assertion rejects a deliberately wrong expected video value, and its wrapper rejects unrelated failures. | ✓ VERIFIED | oracle_negative_control requires normal success, then exact exit 1 and the named expected=13 actual=12 mismatch; it passed in the retained full check. |
| 14 | Plan 01-03 | The unresolved concurrency, idempotency, boundary, and precision assumptions remain labeled unresolved. | ✓ VERIFIED | 01-ASSUMPTIONS.md retains 12 unresolved rows and explicitly limits concurrency, interruption, and general precision claims. |
| 15 | Plan 01-04 | The prepared workflow selects one macOS arm64 runner, invokes the canonical script, and records actual runner/toolchain identity when available. | ✓ VERIFIED | Current workflow and local checker select only macos-15 and ./scripts/check.sh; the historical job records its actual image/toolchain, while the current local check records macOS 26.6.2 arm64, Clang 21, CMake/CTest 4.4.3, and SDK 26.5. |
| 16 | Plans 01-04/01-05 | Account, cost, destination, and authorization gates preceded publication and activation; local preparation alone did not trigger remote changes. | ✓ VERIFIED | 01-04-SUMMARY.md and 01-USER-SETUP.md preserve the pending state before the separate Plan 05 decision; the final account/approval record documents the later authorized action. |
| 17 | Plan 01-04 | The local checker rejects route/trigger changes and the canonical script requires named successful checks. | ✓ VERIFIED | `refresh-check.log` records rejection of unquoted, quoted, escaped, and merge-key trigger controls. The exact-source `required-results.tsv` records the current 20 CTests and both required consumer rows passing locally. |
| 18 | Plan 01-05 | Only the approved source-only package was published to the intended public destination after destination and rights review. | ✓ VERIFIED | 01-05-PUBLIC-CANDIDATE.md records the approved 20-file tree and exclusions; docs/ci-activation.md records the public destination and exact initial commit. |
| 19 | Plan 01-05 | The single approved hosted run passed the required checks on the exact reviewed initial source commit. | ✓ VERIFIED (historical scope) | docs/ci-activation.md binds run 41255584562 to c11145bb5b4197c5a65ef8cc570f1eededdd7ea4 and records all five required CTests passing. This does not cover later local review-fix content. |
| 20 | Plan 01-05 | Missing, skipped, cancelled, or failed hosted evidence cannot count as acceptance; hosted verification is agent-owned and publication/account authorization is maintainer-owned. | ✓ VERIFIED | Workflow remains manual and activation-gated; the canonical script rejects missing/skipped/failed required tests; Plan 05 record separates approval from agent-run verification and records the one-run limit. |

**Score:** 20/20 distinct truths verified (0 present, behavior-unverified).

### Plan Must-Have Crosswalk

All 23 plan-level truth declarations were checked; overlapping statements are mapped to the roadmap or distinct truth above.

| Plan | Declared truths | Evidence mapping | Result |
|---|---:|---|---|
| 01-01 | 5 | Rows 1–4 cover public consumer, profile, output, and timing; row 6 covers unresolved assumptions. | ✓ |
| 01-02 | 4 | Rows 7–10. | ✓ |
| 01-03 | 5 | Rows 2, 5, 11–14 cover lifecycle, approved hosted route, boundary controls, oracle sensitivity, and assumptions. | ✓ |
| 01-04 | 5 | Rows 1, 5, 15–17 cover adopter docs, approved hosted route, account gating, and configuration controls. | ✓ |
| 01-05 | 4 | Rows 5, 16, 18–20 cover the exact reviewed-source hosted requirement, approved publication, authorization, and acceptance controls. | 4 verified |

### Required Artifacts

verify.artifacts reported 16/16 declared plan artifacts present and substantive. Manual wiring checks follow.

| Artifact | Expected | Status | Details |
|---|---|---|---|
| include/libfuturo/libfuturo.h | Public opaque C API | ✓ VERIFIED | C17-compatible public records/functions; consumers include this header. |
| src/synthetic.c | Synthetic state and bounded operations | ✓ VERIFIED | Implements profile/capability queries, owned lifecycle, input, bounded advance, media copy/import, and preflight checks; linked into both library targets. |
| examples/synthetic/main.c | Runnable public C host | ✓ VERIFIED | Calls profile/capability queries, create, input, advance, media copy, destroy; prints returned values. |
| tests/synthetic_oracle.h | Independent literal results | ✓ VERIFIED | Fixed rows live outside the production implementation; only the public consumer test includes them. |
| tests/synthetic_session.c | Public consumer/value assertions | ✓ VERIFIED | Compares metadata and result bytes to independent literals and checks retention after calls and destruction. |
| tests/synthetic_boundaries.c | Failure and limit controls | ✓ VERIFIED | Covers controlled allocation failure, lifecycle, record/mask/work/stride/capacity boundaries, no-progress and canaries. |
| cmake/ExpectOracleFailure.cmake | Calibrated negative control | ✓ VERIFIED | Runs normal mode and the deliberate wrong-video mode with bounded execution and exact diagnostic checks. |
| cmake/NesturbatorProbe.cmake | Exact public source pin | ✓ VERIFIED | Validates origin/revision before adding only the selected static target. |
| tests/nesturbator_probe.c | Public lifecycle probe | ✓ VERIFIED | Confirms source SHA and invokes create/destroy only. |
| CMakeLists.txt | Target, interface, and CTest wiring | ✓ VERIFIED | Builds libfuturo and an instrumented libfuturo_test; only public include/ reaches consumer targets. |
| scripts/check.sh | Canonical local route | ✓ VERIFIED | Checks profile, target/test manifests, required result rows, and current workflow controls. |
| cmake/CheckWorkflow.cmake | Local workflow contract checker | ✓ VERIFIED | Accepts the authored manual-only workflow; fails on noncanonical trigger and top-level syntax. |
| .github/workflows/native.yml | Gated arm64 workflow | ✓ VERIFIED | One manual, read-only macOS 15 job invokes ./scripts/check.sh. |
| docs/synthetic-profile.md | Normative synthetic rules | ✓ VERIFIED | Defines ownership, input, time, buffers, errors, compatibility axes, and in-memory media only. |
| docs/nesturbator-seams.md | Source/evidence boundary map | ✓ VERIFIED | Keeps source observations distinct from runtime qualification and later-phase work. |
| docs/development.md, README.md, docs/ci-activation.md | Adopter and CI evidence | ✓ VERIFIED | Link the example, commands, support boundaries, activation gate, and historical run record. |
| docs/contract.md, LICENSE | Shared contract and reviewed publication material | ✓ VERIFIED | Shared ownership obligations include disjoint output spans; Apache-2.0 license is in the approved source tree. |

The synthetic host and tests link to libfuturo_test, a sanitizer-instrumented build from the same implementation translation units as libfuturo. Their generated include flags contain only include/. The normal libfuturo target is built/exported separately. This is checkout-source verification; it does not reclassify Phase 4's installed real-core consumer as a Phase 1 synthetic-package test.

### Key Link Verification

The mechanical verify.key-links query returned 5/14 because it searches for literal target names in source and cannot follow CMake relationships or external approval/run records. Manual tracing confirmed the links below.

| From | To | Via | Status | Details |
|---|---|---|---|---|
| examples/synthetic/main.c | Public header and library | CMake public include and static target | ✓ WIRED | synthetic_host receives only include/; it links the source-equivalent instrumented target. |
| tests/synthetic_session.c | tests/synthetic_oracle.h | Direct include and value assertions | ✓ WIRED | The test compares all session fields/bytes against literal rows. |
| scripts/check.sh | CMakeLists.txt | Configure, generated required-test/target manifests, CTest | ✓ WIRED | The script consumes the manifests and rejects missing, skipped, or failed checks. |
| cmake/NesturbatorProbe.cmake | nesturbator::nesturbator | Full-SHA FetchContent and static link | ✓ WIRED | The pin is verified before the library target is added. |
| scripts/check.sh | tests/nesturbator_probe.c | Required CTest and exact marker | ✓ WIRED | The current local route ran the probe and logged the exact revision/lifecycle marker. |
| tests/synthetic_boundaries.c | Public SDK | Direct calls | ✓ WIRED | It includes only the public header and uses test-owned allocations/buffers. |
| cmake/ExpectOracleFailure.cmake | tests/synthetic_session.c | Normal run and deliberate wrong literal | ✓ WIRED | The wrapper requires a successful baseline and the named mismatch. |
| scripts/check.sh | Boundary/oracle tests | Required CTest manifest | ✓ WIRED | All synthetic boundary/oracle tests are required and passed in the retained check. |
| .github/workflows/native.yml | scripts/check.sh | Sole workflow run step | ✓ WIRED | The workflow calls the canonical script directly; historical run exercised it. |
| scripts/check.sh | cmake/CheckWorkflow.cmake | Pre-build config checks | ✓ WIRED | Positive workflow plus five trigger-syntax controls ran before configure/build. |
| README.md | docs/development.md | Adopter link | ✓ WIRED | README links the checkout-local instructions and profile limits. |
| Approval record | Public GitHub destination | Recorded review and authorization | ✓ WIRED | Candidate, account and publication records identify the approved content and destination. |
| .github/workflows/native.yml | Hosted route | Manual dispatch | ✓ WIRED | The only recorded dispatch used this route on the original public candidate. |
| Hosted run record | Plan 05 acceptance | Source SHA and test logs | ✓ WIRED | Run 41255584562 binds the successful required job to the exact reviewed source commit c11145bb5b4197c5a65ef8cc570f1eededdd7ea4. The later local source revision remains hosted-unqualified. |

### Data-Flow Trace (Level 4)

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| synthetic_host | Profile/result records, video/audio buffers, media copy | Public API calls into src/synthetic.c | Yes — implementation updates guest state and writes caller buffers; tracer output matches separate literals | ✓ FLOWING |

There is no dynamic UI or database in this headless phase. No rendered value ends in a hardcoded empty result or mock.

### Behavioral Spot-Checks

| Behavior | Command / Evidence | Result | Status |
|---|---|---|---|
| Current canonical local route | `./scripts/check.sh`; retained `build/check/ctest-output.log`, `ctest-results.junit.xml`, `required-results.tsv`, and `verification-identity.txt` | Exit 0; 20/20 CTests and 22/22 required rows passed on Darwin/arm64, macOS 26.6.2, Apple Clang 21.0.0, CMake/CTest 4.4.3, and SDK 26.5. The evidence records a dirty worktree at base commit `c4d908401ba4b89471812c8edb9e80dff44fd3ff`. | ✓ PASS (current local evidence) |
| Prescribed synthetic output | CTest `synthetic_tracer` output in `build/check/ctest-output.log` | All three rows print inputs `0,1,2`, requested/actual work `1,2,1`, cumulative steps `1,3,4`, zero overshoot, expected Gray8 bytes, S16 samples, and media bytes/generation. `synthetic_session` independently checks those values against literals. | ✓ PASS |
| Session, ownership, and invariant behavior | CTests `synthetic_session`, `synthetic_boundaries`, and `oracle_negative_control` in the current JUnit/log evidence | All passed. They exercise host-buffer retention after later calls and destruction, partial-allocation cleanup, state/buffer-preserving rejection, capacity/extent boundaries, and exact wrong-literal failure detection. | ✓ PASS |
| Instrumentation checker controls | CTest `instrumentation_scope`; `build/check/instrumentation-scope.txt` and `ctest-output.log` | The reviewed checker reported `controls=10`, `actual_units=22`, clean normal archives, and assertion-complete status; its CTest passed. | ✓ PASS |
| Approved hosted checkpoint on reviewed source | docs/ci-activation.md | Run 41255584562 passed the required hosted checks on reviewed commit c11145bb5b4197c5a65ef8cc570f1eededdd7ea4; the one-run approval was preserved. | ✓ PASS (historical scope) |

### Probe Execution

| Probe | Command | Result | Status |
|---|---|---|---|
| nesturbator_probe | CTest `nesturbator_probe` in retained `build/check/ctest-output.log` | Passed as a distinct process, reporting exact public pin `2338608ab184f040620a30d17756f5e06a42d4e3` and `lifecycle=create,destroy`; the probe did not load content or execute a frame. | PASS |

The probe does not load content, execute a frame, or replace Phase 2's real-session acceptance.

### Requirements Coverage

| Requirement | Source plan | Description | Status | Evidence |
|---|---|---|---|---|
| SPEC-02 | 01-01, 01-02, 01-04, 01-05 | Identify experimental source API and distinguish ABI, behavior, persistent media, and snapshots. | ✓ SATISFIED | Public compatibility tables and seam notes; hosted/source claims remain SHA-scoped. |
| SDK-01 | 01-01, 01-04, 01-05 | Compile a C consumer from public declarations without private implementation/UI/device types. | ✓ SATISFIED | Public include flags and runnable host/session tests. |
| CORE-01 | 01-01 | Query identity, baseline capabilities, limits, and explicit unsupported results. | ✓ SATISFIED | Profile/capability assertions and tracer output. |
| CORE-02 | 01-01, 01-03 | Create/use/destroy an owned instance with serialized-call rules and partial-init cleanup. | ✓ SATISFIED | Lifecycle and fail-second allocator cases in synthetic_boundaries. |
| CORE-04 | 01-01, 01-03 | Supply input with declared sampling/ordering semantics. | ✓ SATISFIED | Literal multi-step input rows and rejection-state comparisons. |
| CORE-05 | 01-01, 01-03 | Request bounded guest work and report unit, actual progress, stop, and overshoot. | ✓ SATISFIED | Result assertions, bounds, and no-wall-time documentation. |
| CORE-06 | 01-01, 01-03 | Consume interpretable bounded software video with format, dimensions, extent, and ownership. | ✓ SATISFIED | Gray8 metadata/literals, stride/capacity tests, canaries, and retained host buffers. |
| CORE-07 | 01-01, 01-03 | Consume bounded audio with encoding, rate, layout, count, and lifetime. | ✓ SATISFIED | Native S16 mono/interleaved assertions and exact/short sample capacities. |
| CONF-01 | 01-01, 01-03, 01-04, 01-05 | Run the synthetic core through the public host boundary for prescribed input, execution, A/V, and in-memory persistent-media results. | ✓ SATISFIED | Independent literal session and media results. D-10 limits this to in-memory guest media; it is not durable-save proof. |

No requirement mapped to Phase 1 is orphaned. CORE-03 maps to Phase 2 and is outside this phase's acceptance.

### Decision Coverage

All trackable decisions from 01-CONTEXT.md were checked against phase plans, summaries, implementation, and current workflow records. The GSD gate reported: “All trackable CONTEXT.md decisions are honored by shipped artifacts.”

**Decision coverage:** 12/12 honored; non-blocking.

### Test Quality Audit

| Test file | Linked requirement | Active | Circular expected values | Assertion strength | Verdict |
|---|---|---:|---|---|---|
| tests/synthetic_session.c + tests/synthetic_oracle.h | SDK-01, CORE-01, CORE-04–07, CONF-01 | Yes | No — literal rows are separate from src/synthetic.c | Behavioral/value assertions over all three calls and bytes | PASS |
| tests/synthetic_boundaries.c | CORE-02, CORE-04–07, CONF-01 | Yes | No — uses literal expected buffers and a clean reference instance | Behavioral assertions on failures, state, lifetimes, and bounds | PASS |
| tests/nesturbator_probe.c | SPEC-02 feasibility evidence | Yes | No | Status and exact source/lifecycle marker | PASS |

**Disabled tests on these requirements:** 0. No skipped-test markers were found in linked Phase 1 tests.
**Circular patterns detected:** 0. No expected session values are generated from the implementation.
**Insufficient assertions:** 0. Selected-profile behavior has value-level and multi-call checks.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---:|---|---|---|
| — | — | None in Phase 1 implementation, consumer, build, or documentation files | — | No debt markers, placeholders, empty implementations, or console-log-only paths found. Test allocator NULL branches and mktemp template are intentional control behavior. |

### Other Phase Gates

- **Validation:** validated; no Wave 0 was invented (`wave_0_complete: false`). The retained current-source route passed 20 CTests, 22/22 required rows, and all 10 instrumentation controls on the selected local profile.
- **Security:** current Phase 01 register/recheck reports no open high-threshold threats; accepted trusted in-process risk remains explicit.
- **Code review:** the current focused re-review is clean and confirms the instrumentation-checker fix; it used supplied route evidence and did not rerun tests.
- **UI:** not applicable; this is a native headless C SDK with no visual interface to audit.
- **Prohibitions:** no must_haves.prohibitions block appears in the five plans; no bespoke unresolved prohibition item is recorded in 01-ASSUMPTIONS.md.

### Human Verification Required

None. The headless consumer's output and behavior were exercised by agent-run checks, and the historical hosted checkpoint is bound to the reviewed source commit. No manual UAT is being assigned.

### Gaps Summary

The synthetic session, public C boundary, ownership/time/output rules, boundary failures, exact-pin lifecycle probe, documentation, canonical local route, and approved hosted checkpoint all meet the Phase 1 acceptance as scoped. The hosted run is valid for the exact reviewed public source commit c11145bb5b4197c5a65ef8cc570f1eededdd7ea4. The current local route passed from a dirty checkout at base commit c4d908401ba4b89471812c8edb9e80dff44fd3ff; this report does not claim hosted qualification for that later local source state.

**Current profile limitation:** hosted execution after the original Phase 1 checkpoint is unqualified. This refresh reused the approved historical checkpoint and current local evidence; no publication or dispatch occurred, and the one-run allowance remains spent. macOS arm64 is the only current local qualification; other targets, hardware, and browser behavior remain unqualified.

---

_Verified: 2026-11-02T01:50:02Z_
_Verifier: the agent (gsd-verifier)_
