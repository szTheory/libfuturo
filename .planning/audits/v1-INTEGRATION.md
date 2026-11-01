# Initial milestone integration audit

Audited 2026-11-01 by the workflow's `gsd-integration-checker`, using the configured GPT-6 Luna/xhigh role. Read-only review of all 15 summary export lists, all four phase verifications, current source, and retained local evidence. No tests, hosted dispatches, publication, upstream campaigns, or sibling operations were performed.

**Result:** 18/18 expected connections wired; 7/7 end-to-end flows complete in retained local evidence; no demonstrated broken flow or unused operation. All nine public functions and eight private Nesturbator operations have callers. Web routes and authentication are not applicable to this native SDK. Integration does not establish complete requirement coverage or refresh phase verification fingerprints.

## Provides and consumes

| Phase | Provides | Consumes |
|---|---|---|
| 1 | Public opaque C SDK, synthetic implementation/host/oracle, pinned source acquisition and lifecycle probe | Foundation |
| 2 | Thin Nesturbator adapter, real public A/V session, named load/frame failure checks | Phase 1 SDK, profiles, exact pin |
| 3 | Media copy/import, generated MMC1 fixture and independent oracle, host save envelope, fresh-process recovery | Phase 1 public API and Phase 2 adapter |
| 4 | Relocatable packages and independent consumer, normative obligations, conformance controls, required-result aggregation and identity | All prior public operations, real-core flow, fixtures, and regression tests |

## Expected connections

All entries are **WIRED**, based on actual calls and data movement rather than declaration or include existence.

| # | Connection | Source evidence |
|---:|---|---|
| 1 | Public declarations → implemented dispatch | `include/libfuturo/libfuturo.h:178`, `src/synthetic.c:221` |
| 2 | Synthetic public host → implementation → independent literal assertions | `examples/synthetic/main.c:128`, `tests/synthetic_session.c:33` |
| 3 | Verified public pin → adapter static library | `cmake/NesturbatorProbe.cmake:3`, `CMakeLists.txt:53` |
| 4 | Public profile/lifecycle/load/input/work operations → real adapter | `src/synthetic.c:263`, `src/nesturbator_adapter.c:147` |
| 5 | Logical input and complete-frame progress/A/V → public consumer buffers and checks | `src/nesturbator_adapter.c:297`, `tests/installed-consumer/nesturbator_session.c:1118` |
| 6 | Load/frame refusals → same-history/buffer checks → required tests | `tests/nesturbator_session.c:1542`, `CMakeLists.txt:147` |
| 7 | Public media operations → loaded real save span | `src/synthetic.c:430`, `src/nesturbator_adapter.c:461` |
| 8 | Owned fixture plus independent oracle → pinned real-core load | `tests/installed-consumer/nesturbator_session.c:164`, `tests/installed-consumer/nesturbator_session.c:1112`, separate fixture/oracle headers |
| 9 | Game-written bytes and generation → copied host envelope and exact acknowledgment | `tests/installed-consumer/nesturbator_session.c:706` |
| 10 | Committed envelope → fresh process → validated import → literal continuation | `tests/installed-consumer/nesturbator_session.c:994`, `cmake/ExpectNesturbatorSaveRestart.cmake:87` |
| 11 | Failed staging → preserved old file/acknowledgment → fresh recovery | `tests/installed-consumer/nesturbator_session.c:895`, `cmake/ExpectNesturbatorSaveRestart.cmake:121` |
| 12 | Installed libfuturo package → colocated pinned dependency | `CMakeLists.txt:75`, `cmake/libfuturoConfig.cmake.in:3` |
| 13 | Moved downstream project → installed targets/header with path assertions | `tests/installed-consumer/CMakeLists.txt:19`, `:57`, `:95` |
| 14 | Relocated executable → complete A/V/save process journey with original paths unavailable | `tests/installed-consumer/relocate-consumer.sh:343`, `:419` |
| 15 | Normative obligations → declarations/profiles/example/assertions | `docs/contract.md:111`, `cmake/CheckContract.cmake:1`, `CMakeLists.txt:237` |
| 16 | CMake test/target/route manifests → canonical command | `CMakeLists.txt:13`, `scripts/check.sh:208` |
| 17 | CTest/process/consumer evidence → fail-closed result rows and identity | `scripts/check.sh:402`, `:417`, `cmake/ValidateRequiredResults.cmake:324` |
| 18 | Manual, activation-gated CI workflow → canonical command | `.github/workflows/native.yml:3`, `:23` |

## End-to-end flows

| Flow | Complete trace | Result |
|---|---|---|
| Synthetic session | Query → create → input/work → literal A/V/media → destroy | Complete |
| Pinned real session | Public pin → adapter → generated content → public input/frame/A/V → close | Complete |
| Named failure behavior | Refused load/frame/JAM → status and state effects → same-history/untouched-buffer checks → required result | Complete for named cases |
| Save/restart | Generated cartridge → game-written media → host envelope → fresh import → literal continued progress | Complete |
| Failed-write recovery | Previous commit/ack → pre-rename write failure → old file/ack retained → second fresh restorer | Complete |
| Installed adoption | Stage → moved prefix → original paths unavailable during consumer stages → public A/V/save journey | Complete |
| Evidence aggregation | Inventory/JUnit/log/process facts plus consumer report → required results → source/artifact identity | Complete locally |

## Findings and qualification limits

- **WARNING, CORE-03:** the load path is wired and named failures preserve the prior session. Broader parser-input coverage is unverified. This is an evidence gap, not a demonstrated runtime break. `02-VERIFICATION.md` explicitly marks it partial; no later summary completes it. It blocks milestone acceptance under the approved definition of done.
- **WARNING, phase records:** the checker identified stale Phase 1/2 snapshots. The orchestrator's subsequent supported `verification.status` queries establish that all four reports are stale: Phases 1–3 cover changed shared source/docs, and Phase 4 covers replaced evidence files. Current regression success does not restamp any fingerprint. See [evidence snapshot](v1-evidence.json) for exact moved-file lists.
- **WARNING, SPEC-01/CONF-03 calibration breadth:** two of eight shared obligations have deliberate implementation variants (load-state preservation and guest-time accounting). Other obligations have assertions. The approved Phase 4 plan required these two variants, so this is a nonblocking calibration limit, not a new acceptance criterion.
- **WARNING, AUTO-01/CONS-02 qualification:** CI invokes the same command, but the current route has no hosted execution evidence. `hosted_current_profile` remains unsupported. The single Phase 1 hosted allowance is spent; no retry is authorized.
- Save recovery covers serialized ordinary relaunch and controlled pre-rename failure. Power loss, OS crash, post-rename recovery, multiple writers, cross-core formats, and other platforms remain unqualified.
- Trusted in-process native integration does not provide crash containment. Broad board/title compatibility and hardware accuracy are not established.

## Requirements integration map

Every v1 requirement has an integration touchpoint. SPEC-02 is documentation-led; CONF-03 and AUTO-03 are local controls connected to the shared contract or canonical route. **WIRED describes a connection, not acceptance.** CORE-03's path is wired, but coverage is partial.

| Requirement | Integration path | Wiring | Coverage limit |
|---|---|---|---|
| SPEC-01 | Contract → declarations/profiles/example → traceability/assertions | WIRED | Two obligation mutation controls |
| SPEC-02 | Experimental compatibility docs → real-profile/save/adopter docs | WIRED | Documentation-led |
| SDK-01 | Public header → synthetic/real/installed C consumers | WIRED | — |
| CORE-01 | Queries → backend profiles → consumer assertions | WIRED | — |
| CORE-02 | Owned lifecycle → both backend implementations → cleanup/consumer tests | WIRED | — |
| CORE-03 | Public load → real loader → refusal/allocation/same-history checks | WIRED | Partial parser-input evidence |
| CORE-04 | Pending logical input → declared frame-start sampling → assertions | WIRED | — |
| CORE-05 | Work bound → frames and separate ticks → assertions | WIRED | — |
| CORE-06 | Core video → RGB conversion → host buffer → literal oracle | WIRED | — |
| CORE-07 | Core audio → bounded PCM/count/layout → consumer assertions | WIRED | — |
| CORE-08 | Status/incomplete-frame handling → failure tests → required result | WIRED | Named cases; lifetime maxima unqualified |
| SAVE-01 | Core media span → copied identity/extent/generation → host writer | WIRED | — |
| SAVE-02 | Envelope validation → pre-advance import → rejection checks | WIRED | — |
| SAVE-03 | Envelope → fresh process → imported progress → literal continuation | WIRED | — |
| SAVE-04 | Staging/ack → pre-rename failure → previous-save fresh recovery | WIRED | Narrow recovery profile |
| CONF-01 | Synthetic implementation → public consumer/literal oracle → regression | WIRED | — |
| CONF-02 | Synthetic failure/boundary controls → public assertions → regression | WIRED | — |
| CONF-03 | Shared obligations → normal public assertions and two defect variants | WIRED | Two obligation mutation controls |
| REAL-01 | Public exact pin → adapter → source and installed consumers | WIRED | Selected generated fixtures/profile |
| REAL-02 | Owned generator plus separate oracle → source/installed save proofs | WIRED | — |
| CONS-01 | Installed packages → moved-prefix downstream link → full journey | WIRED | Local macOS arm64 |
| CONS-02 | Reproduction docs → exact source/dependency/build/artifact/result identity | WIRED | Hosted current route unrun |
| AUTO-01 | Manifests → canonical script → tests/consumer; CI invokes script | WIRED | CI wiring verified, current hosted execution unrun |
| AUTO-02 | Actual result references → TSV and identity record | WIRED | — |
| AUTO-03 | Negative result controls → fail-closed validator → canonical route | WIRED | — |

Retained evidence names a clean source execution at `dcb12c36ab38794ddaf34a306f5be544d0332a18`, with 14 passing CTests and 15 passing required rows. Its matching relocation report is `build/check/relocation-reports/relocate-libfuturo-relocate.v19mmV.txt`. The [durable evidence snapshot](v1-evidence.json) preserves counts, identities, result rows, original references and report hashes without copying host identifiers, absolute local paths, raw saves, or log payloads. These are retained results; the integration audit did not execute the product.
