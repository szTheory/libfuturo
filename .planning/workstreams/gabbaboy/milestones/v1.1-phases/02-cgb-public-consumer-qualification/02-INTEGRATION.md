# v1.1 Integration Audit

**Verdict: PASS for the selected local macOS arm64 qualification.** The CGB profile is wired from the opt-in pinned core through LibFuturo's public API into both source and relocated installed consumers, then into the existing required-result validation path. The existing DMG profile and API 7/API 8 regression routes remain connected. No cross-phase product flow is broken.

## Requirement integration map

| Requirement | Integration path | Status | Issue |
|---|---|---|---|
| PROFILE-04 | `lf_get_profile` / `lf_get_capability` dispatch to the GabbaBoy adapter; source and installed consumers query `gabbaboy-cgb-v1` and `gabbaboy-cgb-default`, including source/build identity and capabilities. | WIRED | — |
| PROFILE-05 | The profile reports RGB24 dimensions, stride, cadence, and input timing; the adapter converts RGB555 output and both public consumer routes check literal expected pixels and padding. | WIRED | — |
| PROFILE-06 | Public load reaches the adapter's header-mode checks; generated native-CGB and compatibility fixtures pass, while unsupported modes and cartridge features are rejected with the existing session preserved. | WIRED | — |
| OUTPUT-01 | Project-owned fixture builders and the independent literal oracle are consumed by the public source test and reused by the relocated installed consumer. | WIRED | — |
| OUTPUT-02 | The public consumer queries, creates, loads, sets logical input, advances, and checks progress, RGB24 pixels, and complete interleaved stereo samples in both routes. | WIRED | — |
| OUTPUT-03 | Source and installed refusal/boundary cases check status, preflight preservation, caller sentinels, capacity, stride, and overflow behavior. | WIRED | — |
| CONS-02 | `relocate-gabbaboy.sh` installs the selected static package, moves it, builds the downstream consumer against the moved prefix, and validates all nine installed cases and artifact identities. | WIRED | — |
| COMPAT-02 | The canonical checks retain the DMG consumer, package default-off controls, and existing API 7 behavior; the separate API 8 command exercises Muhtari NTSC/PAL regressions. | WIRED | — |
| CI-02 | `scripts/check.sh` requires the source/installed result routes and negative controls; `ValidateGabbaBoyResults.cmake` checks paired source/install identities and required rows. | WIRED | Hosted qualification is not claimed; its exact-source/ref gate remains external to this local requirement. |
| DOC-02 | The public support record links the pinned CGB-CPU-E software model, fixture behavior, local target, and explicit evidence exclusions to the implementation and fixture record. | WIRED | — |

## Verified wiring

1. **Optional core to public API.** CMake adds `src/gabbaboy_adapter.c` and links the pinned `GabbaBoy::core` only when `LIBFUTURO_ENABLE_GABBABOY` is enabled. The public dispatch in `src/synthetic.c` routes profile and capability queries plus instance creation to the adapter. The CGB and DMG profile identifiers share this adapter while keeping distinct profile/configuration identities and existing public types.
2. **Public API to behavior oracle.** `gabbaboy_session.c` calls the public query/create/load/input/advance/destroy APIs. It checks profile metadata, generated native-CGB and DMG-compatibility frames, independent RGB expectations, audio, input, refusal preservation, and output bounds. `CMakeLists.txt` registers these cases as required tests with exact result markers.
3. **Source consumer to relocated package.** The relocation script installs LibFuturo and GabbaBoy, moves the prefix, configures and links a separate consumer against that prefix with package registries disabled, and runs the same consumer cases. Its report includes exact source, fixture, package, executable, and test-result identities; the route requires all nine installed tests to pass.
4. **Route evidence to canonical acceptance.** `scripts/check.sh` requires the CGB source and installed checks, captures their reports, and invokes the GabbaBoy result validator. The validator pairs the CGB profile/configuration, fixture identity, source identity, and installed package evidence; negative controls reject missing, malformed, failed, stale, and substituted evidence.
5. **New profile to existing compatibility routes.** CGB was added without replacing the DMG profile or changing the public ABI. The canonical suite keeps GabbaBoy default-off/package controls and the existing API 7 baseline. The API 8 regression remains a separate, explicit `scripts/check-muhtari-api8.sh` route.

There are no HTTP routes, browser components, or authentication surfaces in this native SDK milestone. The relevant API is the public C consumer boundary described above.

## End-to-end flows

| Flow | Result | Evidence |
|---|---|---|
| Opt in, discover the CGB profile, create/load generated content, provide input, advance a frame, and receive RGB24 plus stereo PCM through the source consumer. | Complete | `02-01-SUMMARY.md`, `02-VALIDATION.md`; final recorded canonical result: 55/55 CTests and 68/68 required rows passed. |
| Load native CGB and header-selected compatibility content; reject unsupported mode/content and output requests without replacing the live session or modifying protected spans. | Complete | `02-02-SUMMARY.md`, `02-VALIDATION.md`; source refusal/boundary and wrong-oracle controls are part of the recorded final canonical pass. |
| Repeat the public CGB/DMG behavior from a relocated installation and accept only identity-matched source/install reports while preserving the API 8 regression. | Complete | `02-03-SUMMARY.md`, `02-VALIDATION.md`; nine installed cases and API 8's 17/17 CTests are recorded as passing. |

## Evidence boundary and audit note

The integration result is based on source tracing and the existing phase records; this checker did not rerun the long native suites. Evidence is local macOS arm64 for the pinned software model and generated fixtures. It does not qualify CGB games, hardware or perceptual accuracy, persistence, snapshots, browser or other platforms. No hosted run was dispatched because the tested source/ref binding is not established.

The phase has `02-VALIDATION.md` and three completed plan summaries, but no `02-VERIFICATION.md`. This integration report verifies the connections above and does not replace the milestone audit's separate phase-verification artifact check.
