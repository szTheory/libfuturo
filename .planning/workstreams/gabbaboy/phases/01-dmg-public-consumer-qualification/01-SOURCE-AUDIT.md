# Phase 1 source coverage and execution map

Prepared 2026-11-12. This records planned coverage, not completed implementation or runtime qualification. All seven requirements and eleven locked decisions are covered; no deferred feature is implemented.

## Source audit

| Source | ID | Required outcome or constraint | Plan/task | Status |
|---|---|---|---|---|
| GOAL | Phase 1 | Explicit exact-source DMG public source and installed consumption with predictable behavior and truthful local limits | 01-01 through 01-06 | COVERED |
| REQ | PROFILE-01 | Explicit profile/configuration, identity, input/time/output/content limits and capabilities | 01-01.2, 01-02.1/2, 01-06.1 | COVERED |
| REQ | PROFILE-02 | Owned ROM, advance-start input, exact completed work and caller-owned output | 01-01.1/2, 01-02.1, 01-03.1 | COVERED |
| REQ | PROFILE-03 | Distinct refusal/bounds and live continuation/output preservation | 01-03.1/2, 01-04.2 | COVERED |
| REQ | CONS-01 | Independent source and relocated installed public consumers at exact source pin | 01-02.1, 01-03.1/2, 01-04.1, 01-05.1/2 | COVERED |
| REQ | COMPAT-01 | Optional/default-off, static, ABI and existing profile preservation, excluded capabilities absent | 01-02.1/2, 01-03.2, 01-04.2, 01-06.2 | COVERED |
| REQ | CI-01 | Mandatory fail-closed checks and unchanged workflow/job topology | 01-05.1/2, 01-06.2 | COVERED |
| REQ | DOC-01 | Accurate profile/stereo/provenance/notices and local evidence limits | 01-01.2, 01-02.2, 01-04.1, 01-06.1/2 | COVERED |
| CONTEXT | D-01 | LIBFUTURO_ENABLE_GABBABOY default OFF; canonical explicit ON | 01-02.1, 01-04.2, 01-05.1 | COVERED |
| CONTEXT | D-02 | Exact released pin/origin/clean source; static dependency and MIT/third-party notices | 01-01.1, 01-04.1/2, 01-06.1 | COVERED |
| CONTEXT | D-03 | Only DMG profile/default config, no inferred unsupported capabilities | 01-02.1/2, 01-03.2, 01-06.1 | COVERED |
| CONTEXT | D-04 | 140448 budget, LF_TIME_FRAME, private ticks, confirmed cadence and 131328 startup | 01-01.2, 01-02.1/2, 01-06.1 | COVERED |
| CONTEXT | D-05 | Explicit eight-bit enum translation, current-time edges, press-before-STOP_WAKE, resumable STOP | 01-01.2, 01-03.1 | COVERED |
| CONTEXT | D-06 | Complete intervals only, no partial caller A/V, resumable stopped core, no invented rollback | 01-01.2, 01-02.1/2, 01-03.1/2 | COVERED |
| CONTEXT | D-07 | 160x144 raw shade INDEX8, palette owned by host | 01-02.1, 01-06.1 | COVERED |
| CONTEXT | D-08 | Native stereo, scalar counts/complete pairs, explicit frame conversion, 804/1608 bound and capacity no-progress | 01-01.2, 01-02.1/2, 01-03.2 | COVERED |
| CONTEXT | D-09 | Lawful generated 32 KiB ROM source/provenance/digest, independent literals, public-only consumers | 01-01.1/2, 01-02.1, 01-03.1/2, 01-04.1 | COVERED |
| CONTEXT | D-10 | Existing canonical path, fail-closed inventory, old profiles including API 8 NTSC/PAL, no new hosted topology/caches/time limits | 01-05.1/2, 01-06.2 | COVERED |
| CONTEXT | D-11 | Local macOS arm64 only, sibling/upstream/hardware/hosted/release operations excluded | 01-01.1, 01-04.1, 01-05.1/2, 01-06.1/2 | COVERED |
| RESEARCH | R-01 | Exact v0.3.0 source rather than unstable binary ABI | 01-01.1, 01-02.1, 01-04.1 | COVERED |
| RESEARCH | R-02 | Existing LF_TIME_FRAME; no NES tick reuse | 01-01.2, 01-02.1/2 | COVERED |
| RESEARCH | R-03 | Input-at-advance-start with translated event admission | 01-01.2, 01-03.1 | COVERED |
| RESEARCH | R-04 | Raw indexed shades, host palette policy | 01-02.1/2, 01-06.1 | COVERED |
| RESEARCH | R-05 | Native 48 kHz stereo and scalar count clarification | 01-01.2, 01-02.1/2, 01-03.2 | COVERED |
| RESEARCH | R-06 | Exact cadence/startup/audio bound/instruction consumption/early stop must be executable before declarations | 01-01.1/2; explicit stop before 01-02 on contrary evidence | COVERED |
| RESEARCH | R-07 | Independent owned ROM instead of commercial/upstream fixtures | 01-01.1/2, 01-06.1 | COVERED |
| RESEARCH | R-08 | Source and relocated public consumers | 01-02.1, 01-04.1 | COVERED |
| RESEARCH | R-09 | Existing Nesturbator, Muhtari API 7/default-off and API 8 NTSC/PAL regressions | 01-04.2, 01-06.2 | COVERED |
| RESEARCH | R-10 | MIT plus required notices installed | 01-04.1, 01-06.1 | COVERED |
| RESEARCH | R-11 | No runtime/helper dependency, extra CI job/cache/sharding/release; local-only mapping boundary | 01-01.1, 01-05.1, 01-06.1/2 | COVERED |
| RESEARCH | R-12 | Snapshot/media APIs do not require GabbaBoy persistence support | 01-02.1/2, 01-03.2 | COVERED |

Research source is workstream research/v1.0-SUMMARY.md. Its comparison candidates (Muhtari refresh, Nesturbator gate, Firefox retry), CGB and other excluded capabilities are deliberate exclusions, not coverage gaps.

## Independent plan check

The goal-backward plan checker passed the six plans against all seven phase requirements and decisions D-01 through D-11. It confirmed a valid sequential dependency chain and executable coverage for the generated fixture, frame/input/STOP behavior, stereo counts, refusal preservation, default-off package, fail-closed evidence, installed consumer, compatibility, notices, and scope exclusions. Structure checks passed; estimate calibration confidence remains low until execution timings are measured. No builds or runtime tests were run during planning.

## Dependencies, files and waves

| Plan | Needs | Creates or expands | Wave |
|---|---|---|---|
| 01-01 | Existing public acquisition patterns and pinned upstream header/source | Verified direct-source probe, owned fixture, literal oracle and feasibility gate | 1 |
| 01-02 | Passing feasibility findings and fixture/oracle | Opt-in public adapter/dispatch, source consumer and scalar contract | 2 |
| 01-03 | Working public adapter and independent fixture | Visible input/STOP, refusal/boundary preservation and wrong-oracle controls | 3 |
| 01-04 | Completed shared public behavior checks | Relocated static package, notices, default-off and substitution controls | 4 |
| 01-05 | Actual source and installed report schemas/artifacts | Canonical required proof and fail-closed result controls | 5 |
| 01-06 | Final implementation, package and validators | Integrator guidance, complete final compatibility evidence and review | 6 |

Plans are sequential because both real dependencies and shared CMake/consumer/adapter ownership require it; parallel execution would introduce overlapping file edits or publish declarations before feasibility. Every task touches at most five files and every plan has two tasks. Estimates use measured project calibration factor 0.5, sample_count 5, confidence med. No new service setup or package-manager install is needed. Root snapshot for final diff hygiene is 6a3ab80a57c8d1962d228b51b1153df9576e9105; the existing dirty/untracked tree is not assumed clean and is not to be reverted.

## Discovery and grounded commands

Discovery is source-backed: existing C17, conditional CMake, public adapter, installed isolation, fingerprint and required-result patterns were inspected; the exact pinned upstream public header, CMake core target/install rules and support ledger were read from public GitHub source. No library choice remains. The executable feasibility work is mandatory because source inspection alone does not establish runtime frame/audio behavior. Upstream exposes GabbaBoy::core / gabbaboy_core, gbb_get_input_clock, gbb_run_audio and gbb_copy_frame; counts differ across the core/LF boundary. Whole-instruction preflight can leave a residual budget, and STOP can consume timeline ticks without generating a frame. These are explicitly tested rather than smoothed into reported completion.

build/gabbaboy-probe is created by 01-01; build/gabbaboy by 01-02. The named new targets/tests are created before their verify commands. Existing final canonical commands are reused verbatim from the established route: ./scripts/check.sh and ./scripts/check-muhtari-api8.sh. Individual public/probe/result checks have 30-second timeouts; installation/package and full canonical checks retain existing larger process bounds. No text-count/negative-grep acceptance gate was authored. All verification commands assume checkout root and background execution.

No builds or product tests were run during planning. Planning-only schema/structure validation is distinct from runtime evidence. Git commits are not retried after the orchestrator's OS denial writing .git/index; artifacts are preserved in the working tree for the orchestrator to review and commit when permitted.
