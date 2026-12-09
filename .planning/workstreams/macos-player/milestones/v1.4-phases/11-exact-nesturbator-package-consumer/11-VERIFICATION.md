---
phase: 11-exact-nesturbator-package-consumer
verified: 2026-12-07T03:46:04Z
status: passed
score: 5/5 must-haves verified
covered_files:
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-01-PLAN.md
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-01-SUMMARY.md
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-REVIEW-FIX.md
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-REVIEW.md
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-SECURITY.md
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/11-VALIDATION.md
  - .planning/workstreams/macos-player/phases/11-exact-nesturbator-package-consumer/evidence/exact-package-consumer.json
  - CMakeLists.txt
  - cmake/NesturbatorReleasePackage.cmake
  - cmake/libfuturoConfig.cmake.in
  - docs/nesturbator-profile.md
  - scripts/check-nesturbator-archive-architecture.sh
  - scripts/check-nesturbator-package.sh
  - tests/installed-consumer/nesturbator-package/CMakeLists.txt
  - tests/installed-consumer/nesturbator-package/session.c
covered_digest: "v4:sha256:ede78ee09d9f33f31d5076b828001b84520696d0a7fb662fdb1ea9de4052a544"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 6
  total: 6
  not_honored: []
---

# Phase 11: Exact Nesturbator Package Consumer — Verification

**Phase goal:** A maintainer can build against the pinned macOS arm64 Nesturbator v0.1.15 release and run a fresh public LibFuturo consumer from a relocated install.

**Verified:** 2026-12-07T03:46:04Z  
**Status:** passed  
**Re-verification:** No

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Native macOS arm64 package mode builds against the exact v0.1.15 archive only after digest, package metadata and architecture checks. | VERIFIED | `cmake/NesturbatorReleasePackage.cmake` pins the asset name, 126,460-byte length and SHA-256 before extraction; checks package layout, provider metadata, header identity and arm64 architecture. The final run record confirms Darwin arm64, exact archive digest and successful route. |
| 2 | Wrong package input is refused without falling back to a source build, alternate archive or ambient provider. | VERIFIED | Package mode is opt-in, refuses package paths without the switch and source/provider overrides, and returns before the source-core path. The final driver records modified ZIP, wrong architecture, changed provider metadata/archive, foreign preloaded target, stale path and legacy config refusals; ambient/redirected providers were not selected. |
| 3 | A fresh public consumer runs from the moved install while the checkout, build tree and original stage are inaccessible; both imported archives resolve inside that prefix. | VERIFIED | The consumer CMake project uses `find_package(libfuturo CONFIG REQUIRED)` and links only `libfuturo::libfuturo`. The installed config directly loads and validates the colocated Nesturbator config/archive. The final run reports affirmative isolation and relative imported paths `lib/liblibfuturo.a` and `lib/libnesturbator.a` under the moved prefix. |
| 4 | The generated NROM runs through public LibFuturo calls and produces the asserted frame, input, RGB24 and PCM behavior with buffer boundaries preserved. | VERIFIED | `session.c` constructs the project-authored 24,592-byte fixture in memory; checks profile/load results, active input, monotonically increasing frame units and core ticks, full raster colors, silent 798/799-sample PCM, untouched row padding/audio tail, and destroy. The final consumer result records four frames, input-dependent colors and preserved buffers. |
| 5 | Sanitized evidence binds the actual package, imported archives, consumer, fixture and profile while preserving the attestation limit. | VERIFIED | The committed JSON records the exact ZIP digest/size and source tag separately, provider and LibFuturo archive digests, consumer binary and fixture hashes, relative import locations, output observations and refusal outcomes. Its source manifest hash was independently recomputed and matches; the referenced tested commit exists. The record states candidate-only, receipt unavailable and formal NES support false. |

**Score:** 5/5 truths verified (0 present, behavior-unverified)

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `cmake/NesturbatorReleasePackage.cmake` | Exact digest, layout, architecture and profile preflight; imported package | VERIFIED | Substantive checks run before CMake consumes the provider library; included only by explicit experimental package mode. |
| `cmake/libfuturoConfig.cmake.in` | Installed exact identity and colocated target enforcement | VERIFIED | Pins provider metadata/config/archive files by digest and checks imported target locations against the install prefix. |
| `scripts/check-nesturbator-package.sh` | Acquisition, relocation, refusal controls and evidence | VERIFIED | Final committed-source route passed; evidence publication requires successful cleanup and complete run. Escaped evidence paths are canonicalized and rejected before directory creation. |
| `tests/installed-consumer/nesturbator-package/session.c` | Public API fixture/profile/frame assertions | VERIFIED | Complete generated NROM lifecycle and output assertions; frame count must advance by one per successful call. |
| `evidence/exact-package-consumer.json` | Sanitized measured run record | VERIFIED | Matches the source manifest hash and binds the final run to code commit `2e23de023c70fc2dde1811e13545bfb1482c94e2`. |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `CMakeLists.txt` | `cmake/NesturbatorReleasePackage.cmake` | Explicit package switch includes exact release module and links `nesturbator::nesturbator` | WIRED | Direct include and target dependency are present in the package branch. |
| `tests/installed-consumer/nesturbator-package/CMakeLists.txt` | `cmake/libfuturoConfig.cmake.in` | Public `find_package` loads installed exported config and colocated dependency | WIRED | GSD's textual key-link probe did not recognize this generated/installed-config path. Manual trace confirmed `configure_package_config_file` renders and installs the template, the consumer calls `find_package`, and the template directly includes the colocated Nesturbator config and validates its archive. |
| `scripts/check-nesturbator-package.sh` | `tests/installed-consumer/nesturbator-package/session.c` | Copies fresh consumer sources, configures/builds/runs moved-prefix executable | WIRED | Driver sets the consumer source directory, requires the executable success marker and records the run output. |

### Data-Flow Trace

| Artifact | Data | Source | Produces real data | Status |
|---|---|---|---|---|
| Consumer executable | Profile, loaded content, frame result, pixels and PCM | Exact installed provider archive plus in-memory generated fixture through public `lf_*` calls | Yes | FLOWING |
| Evidence JSON | Artifact/source identities and observed consumer outputs | Current successful driver run, sanitized to digests/identifiers/results | Yes | FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|---|---|---|---|
| Exact archive build, moved-prefix public consumer, profile/audio/video checks, isolation and refusal controls | `bash scripts/check-nesturbator-package.sh --verify --evidence <fresh Phase 11 evidence path>` | Passed after the two code-review fixes. The final evidence record reports `exact-package-moved-consumer-pass`; its source manifest independently matches the tested source set. This verifier did not rerun the 22-second native gate. | PASS |
| Escaped evidence destination is refused before creating directories | Final-source invocation with an in-checkout lexical path escaping through `..` | Exit 2 with “evidence destination escapes this repository”; the outside directory was absent afterward. | PASS |

### Probe Execution

No separate `scripts/*/tests/probe-*.sh` probe is declared for Phase 11. The phase's executable acceptance route is the package consumer driver listed above; its final successful run is recorded in the canonical evidence.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|---|---|---|---|---|
| PKG-01 | 11-01 | Build only against exact v0.1.15 macOS arm64 package; reject mismatched package/architecture/identity before use. | SATISFIED | Exact digest/size/name and tag pin, package/profile preflight, arm64 check, no-fallback wiring, and negative controls in the final run record. |
| PKG-02 | 11-01 | Run generated NROM through the public API from a relocated install and bind evidence to actual identities. | SATISFIED | Moved-prefix consumer, both imported archives inside prefix, affirmative checkout/build/stage denial, frame/A/V assertions and sanitized run identity. |

No additional Phase 11 requirements are orphaned. PLAYER-01 through PLAYER-05 belong to Phase 12 and were not evaluated here.

### Prohibitions / Negative Checks

| Prohibition | Result | Evidence |
|---|---|---|
| No alternate archive, source fallback or vendored core is presented as the accepted experimental input. | VERIFIED | The package route uses one exact URL, name and digest; source/provider overrides are refused, and the package branch exits before the source-based route. The installed consumer checks the same identity. |
| No commercial ROM/BIOS bytes or ROM image is retained in source, logs, app or evidence. | VERIFIED | The fixture is project-authored and assembled in process from source constants; the test records only a hash and declares memory-only storage. The package route has no ROM file, and the run output/evidence contains no guest bytes. |
| The local result is not promoted to an upstream receipt, archive/source binding or formal NES support claim. | VERIFIED | Evidence records no receipt, `archive_to_source_binding: not established`, candidate-only status, and `formal_nes_support: false`; docs preserve the later immutable receipt plus independent qualification gate. |

### Decision Coverage

The decision-coverage check found all 6 trackable Phase 11 context decisions honored. This is advisory and does not affect the pass status.

### Security Review

The Phase 11 security review is verified: all 8 identified threats are closed, with 0 open. It records the accepted risk that the selected native core runs in-process and can affect the host; this phase does not claim crash isolation.

### Validation Record

The Phase 11 validation record is validated and Nyquist-compliant, with Wave 0 complete and all three planned tasks green. The package-consumer acceptance route remains the committed successful run described above; the source and evidence identities are unchanged since tested commit `2e23de023c70fc2dde1811e13545bfb1482c94e2`, so this report refresh did not rerun the native gate.

### Test Quality Audit

- No disabled tests were found in the dedicated consumer source directory.
- The public consumer uses explicit expected RGB values, frame progression, audio sample-count and buffer-preservation assertions; its expected values are not generated by calling the tested core.
- The synthetic x86_64 archive is a focused negative test of the architecture checker, not a substitute for checking the real release archive. The positive package route separately checks the actual downloaded archive and records `arm64`.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|

No unreferenced debt markers, placeholders, or empty implementation stubs were found in the Phase 11 implementation files.

### Human Verification Required

None. Phase 11's acceptance criteria are package and consumer behavior established by the native agent-run route. Phase 12 owns app/UI interaction.

### Remaining Limitation

Nesturbator v0.1.15 has no published release-bound provider receipt, and the verifier could not confirm an artifact attestation. The separate source tag and ZIP digest are recorded, but they do not establish an archive-to-source binding. This does not block the explicitly approved local experiment or PKG-01/PKG-02; it continues to prohibit a formal NES support claim.

The final run records `worktree: dirty`. Its tested-source manifest hash was recomputed from the exact listed source inputs and matches the record. The manifest covers the current `CMakeLists.txt` content used for that run, including the phase's pre-existing dirty CMake hunks; the evidence does not claim a clean-tree build.

---

_Verified: 2026-12-07T03:46:04Z_  
_Verifier: the agent (gsd-verifier)_
