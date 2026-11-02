# Local development and verification

## Required local profile

The selected native evidence profile is macOS on Apple Silicon (`Darwin/arm64`).
The canonical command rejects other OS and architecture combinations; this
describes the profile that was exercised, not compatibility or qualification
for other targets.

Provide:

- C17 and Apple Clang from the macOS Command Line Tools or Xcode.
- The macOS SDK and Apple's `xcrun`, `sw_vers`, and `xcode-select` tools.
- CMake 3.25 or newer, including CTest.
- Git, for the source and exact dependency identities.
- Network access to the public `szTheory/nesturbator` Git repository on the
  first configure when the pinned source is not already in the build tree.

## Canonical command

From the checkout root, run:

```sh
./scripts/check.sh
```

The command configures a Debug arm64 build with the compiler and SDK selected
by `xcrun`, builds the required CMake targets, runs the required CTests, and
builds a separate public C consumer from the relocated installation. The
consumer exercises real Nesturbator input, audio/video, and the generated
save/restart journey. The source checkout, build tree, and original staging
path are made unavailable during the consumer's configure, build, and run
stages. The installed package resolves Nesturbator from its colocated package
directory, even when the consumer supplies a conflicting `nesturbator_DIR` or
CMake package redirect. The installed libfuturo archive has no sanitizer runtime
requirement; in-tree checks use a private instrumented build, and the relocated
consumer compiles its own C17 sources with AddressSanitizer and UBSan. No
upstream test suite or campaign is run.

The required CTest inventory is:

| Required CTest | Evidence |
| --- | --- |
| `synthetic_tracer` | Runs the public C example through `synthetic-v1`. |
| `synthetic_session` | Checks the prescribed session against independent literal input, progress, A/V, and in-memory media values. |
| `synthetic_boundaries` | Covers invalid and unsupported requests, limits, output extents, pressure, allocation failures, and unchanged continuation. |
| `oracle_negative_control` | Confirms the synthetic literal oracle rejects its deliberately wrong expected byte. |
| `nesturbator_probe` | Builds the exact pin and creates/destroys an instance through its public C API. |
| `nesturbator_session` | Loads a generated NROM, samples input, checks full-frame RGB24 and silent PCM against literals, and verifies ownership cleanup. |
| `nesturbator_load_corpus` | Executes all 307 literal load-matrix cases with an exact-size ASan boundary at each submitted content extent, plus unloaded/loaded-refusal preservation or classification-only destruction as assigned. |
| `nesturbator_load_allocations` | Sweeps every observed allocation ordinal in 21 valid layout classes over unloaded and loaded histories. |
| `nesturbator_load_positives` | Checks separate default/explicit-default, replacement/reset, and known trainer executable positives. |
| `nesturbator_ines_legacy_chr_ram` | Loads an iNES v1 MMC1 image with zero CHR-ROM banks through the public API and checks three continuation frames against the save-media oracle. |
| `nesturbator_load_oracle_controls` | Requires ordinary status-mismatch and subject-only media-divergence diagnostics after normal controls pass. |
| `instrumentation_scope` | Verifies actual sanitizer flags for the exact-pin test-only core/CPU, both libfuturo units, and load corpus, plus clean normal archives. |
| `nesturbator_save_restart` | Runs fixture generation, save writer, fresh committed restorer, controlled failed update, and fresh recovery restorer. |
| `nesturbator_load_failures` | Compares refused loads and the controlled allocation refusal against same-history session state. |
| `nesturbator_frame_failures` | Checks output bounds, terminal JAM reporting, and reload recovery. |
| `nesturbator_oracle_negative_control` | Requires the normal session to pass and an intentionally wrong video expectation to fail with the exact RGB mismatch. |
| `conformance` | Requires the normal public conformance consumer to pass and two isolated implementation defects to fail with their exact obligation diagnostics. |
| `required_result_controls` | Exercises required missing-registration, missing-report, disabled, failed, skipped, cancelled, and evidence-free cases, plus advisory and unsupported classifications. |
| `process_tree_cleanup` | Confirms process-group escalation stops a TERM-resistant child created during cleanup, even after the group leader exits. |
| `contract_traceability` | Checks that all shared obligation IDs still map to the public header, profile documentation, example, and conformance assertions. |

After CTest, the canonical command runs the required relocated installed
consumer save/restart and focused load-refusal checks and validates them with
the same result route as distinct required rows. The installed load consumer
uses only relocated public targets and copied project-owned fixtures; it
checks seven selected refusals and replacement/reset without rebuilding the
full corpus. The current route has 20 required CTests and two separately
proven installed-consumer rows (22 required rows total). A required result
passes only when it is registered, enabled, executed, and has its expected
evidence. Missing, failed, skipped, cancelled, or evidence-free required
results fail the command. Advisory and unsupported results are kept separate
and do not count as required passes; the hosted current-profile row remains
unsupported.

## Identity and result files

The canonical command writes these files under `build/check/`:

- `verification-identity.txt` — line-oriented identity record containing the
  full libfuturo source commit and clean/dirty worktree state; Nesturbator's
  public origin and exact commit; Debug, enforced consumer C17, test/consumer
  sanitizer and `Darwin/arm64` settings; compiler, CMake, CTest, SDK, and OS
  versions; generated fixture identity; sorted relative installed-file SHA-256
  digests; the installed consumer executable digest; and required-result
  references and outcomes.
- `required-results.tsv` — one applicability, outcome, and detail row per
  canonical route result, with registration, execution, proof, and
  result-reference fields.
- `ctest-inventory.json` — fresh CTest JSON-v1 registration inventory.
- `ctest-results.junit.xml`, `ctest-output.log`, and
  `ctest-process-facts.txt` — CTest results, human-readable output, and parent
  process exit/signal facts. JUnit is not used alone to classify cancellation.
- `relocation-reports/` — consumer-owned report with package-resolution paths,
  per-stage path-isolation results, generated fixture digest and provenance,
  exact installed package and consumer executable hashes, and the focused
  load-refusal child outcome and executable identity.
- `instrumentation-scope.txt` — actual per-translation-unit sanitizer and
  frame-pointer evidence, including the exact pinned core/CPU and consumer
  units; normal installed archives remain sanitizer-runtime-free.

All paths in the identity and consumer reports are relative. Digests identify
the exact bytes tested; they do not prove authenticity or bit-for-bit
reproducibility. The generated MMC1 fixture is project-authored test data, and
its save expectations are maintained separately as literal oracle data.

The identity records elapsed configure, required build, CTest, corpus,
allocation, control, instrumentation, relocation, and installed load-child
time for each run. Refer to its timing fields with the associated `run_id`;
these are local observed costs, not a performance guarantee. The final Phase
02-08 reconciliation records the exact successful run used for its results.

## Evidence limits

The current run establishes the selected local macOS arm64 profile and the
exact pinned Nesturbator source through the public relocated consumer. The
single previously approved hosted dispatch covered an earlier Phase 1 source
candidate; its allowance is spent, and this phase does not dispatch or retry
hosted CI.

This evidence does not qualify other operating systems or architectures,
browser play, hardware accuracy, a clean-machine sandbox, general title or
board compatibility, or crash isolation. Nesturbator remains a trusted
in-process core. `CORE-03` is verified for the accepted finite exact-pin parser
partition and load-preservation scope; exhaustive parser-input safety remains
unqualified.
