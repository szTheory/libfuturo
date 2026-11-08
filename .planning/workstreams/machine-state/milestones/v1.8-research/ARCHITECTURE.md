# Architecture Research: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof

**Project:** libfuturo v1.8 machine-state workstream
**Researched:** 2026-11-08
**Confidence:** MEDIUM overall; HIGH for local seams, MEDIUM for upstream API behavior (exact release/source checked)

## Recommended Architecture

Keep the API 7 `muhtari-ntsc-v1` build and its current default-off packaging behavior intact. Add the API 8 proof as a separately identified LibFuturo profile/build/package route. The actual public profile ID and exported target/package names remain open for requirements selection; this document does not assign them.

The API 8 header adds snapshot state APIs and `state_format` to `muhtari_versions`, while the API 7 header used by the current pin has neither. Both APIs use the same Muhtari C symbols, so one consumer binary should link one Muhtari API generation. A separate API 8 target/configuration makes source and relocated installed evidence attributable to API 8 without silently changing the API 7 profile's `api_revision`, capability result, or core identity. The cost is an additional opt-in build/package route and regression coverage. Keep the API 8 route default-off as well; never fetch either Muhtari source in the ordinary default build.

The lower-cost alternative is to repin the existing optional Muhtari target to API 8 and preserve the old profile's input, A/V, load, and battery behavior. That can be a valid later choice if the maintainer explicitly accepts that the existing profile now reports API revision 8 and gains snapshot capability. It is less suitable for this proof because `lf_profile.api_revision`, core build identity, and capability results all describe the selected runtime; retaining the same profile ID would hide that observable contract change from consumers. API 8 is available at release v0.11.1, whose tag resolves to source commit `d58f125297c4d63a7a8108112a5eafff6f53a76a` ([release](https://github.com/szTheory/muhtari/releases/tag/v0.11.1), [tag ref](https://api.github.com/repos/szTheory/muhtari/git/ref/tags/v0.11.1)).

```text
source CMake configuration                   relocated installed consumer
  exact API 8 source pin                       installed LibFuturo + API 8 archive
          |                                               |
  API 8 adapter -> public lf_* calls             public lf_* calls only
          |                                               |
  Muhtari API 8 state + battery                  Muhtari API 8 state + battery
          |                                               |
  Process A --close/exit--> supervisor --start--> Process B
```

The API 8 adapter owns native Muhtari and the host-independent adapter continuation. The public host and test consumers own checkpoint/save file I/O, process boundaries, selected-save acknowledgment, and independent output oracles. The installed route must consume moved package artifacts, not the source-tree target or its build-tree package config.

### Component Boundaries and Exact Seams

| Component | Current seam | v1.8 responsibility |
|---|---|---|
| Dependency pin and fetch validation | [`cmake/MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake#L1-L87) pins the API 7 commit, fetches into the build tree, validates public origin, exact revision, and clean source before `add_subdirectory`. | Add an API 8 pin/probe path that keeps those validations, binds the exact commit and version into profile/build identity, and uses a separately named target/package identity. Do not edit or run the Muhtari repository. |
| Profile dispatch and capabilities | [`src/synthetic.c`](../../../../../src/synthetic.c#L22-L30) defines profile IDs; lines 256-266 query profiles; lines 270-338 answer capabilities; lines 340-417 create instances. Muhtari currently returns `LF_UNSUPPORTED` for `LF_CAP_SNAPSHOT` at lines 303-306. | Dispatch the API 8 ID to its own adapter state and advertise snapshots only there. Preserve the API 7 ID, its two configurations, and all existing capability answers. |
| Muhtari API adapter | [`src/muhtari_adapter.c`](../../../../../src/muhtari_adapter.c#L22-L68) defines the existing profile/configuration/media identities; lines 179-205 validate versions; lines 540-620 validate and copy/import the complete battery span. | Add API 8 state capture/restore seams. Reuse the strict `get_battery_span` layout checks and caller-owned copy/import behavior. State serialization must include the complete native battery state; hosts must still keep durable save files outside the machine snapshot. |
| Public SDK routing | [`src/libfuturo_internal.h`](../../../../../src/libfuturo_internal.h#L56-L79) declares Muhtari internals. [`src/synthetic.c`](../../../../../src/synthetic.c#L539-L631) routes media operations to Muhtari but routes all three snapshot calls only to Nesturbator. | Add API 8 internal declarations and owner dispatch for size, capture, and restore. Keep the public functions and opaque caller-owned span model unchanged in [`include/libfuturo/libfuturo.h`](../../../../../include/libfuturo/libfuturo.h#L199-L268). |
| Snapshot envelope and native restore | [`src/nesturbator_adapter.c`](../../../../../src/nesturbator_adapter.c#L628-L797) encodes `LFSNAP2` outer identity and continuation; lines 799-835 compute native/outer extents; lines 905-1019 preflight the outer header, identity, content, and continuation before native restore, then publish adapter fields on success. | Reuse the established opaque-envelope contract and exact-build identity fields where their layout is core-neutral; keep any profile-specific format change versioned. For API 8 include native state format, ABI/behavior, core and LibFuturo build IDs, profile/config/options, exact content size/digest, extent fields, and adapter continuation. Instance identity/load epoch remain same-instance stale-state guards, not cross-process identity. |
| Source consumer and supervisor | [`tests/nesturbator_session.c`](../../../../../tests/nesturbator_session.c) exercises public calls; [`tests/nesturbator_fresh_process_supervisor.sh`](../../../../../tests/nesturbator_fresh_process_supervisor.sh#L23-L57) owns scratch files and cleanup, lines 182-278 require A's orderly close/destroy/exit and bind checkpoint bytes/hash/runtime identity, and later lines enforce B/refusal/save event order. | Add a public Muhtari A/B consumer and a profile-aware supervisor path. The existing supervisor hard-codes Nesturbator envelope identity and fixture sizes, so use a distinct Muhtari supervisor or parameterize the identity contract without changing the Nesturbator route. |
| Installed consumer and package identity | [`CMakeLists.txt`](../../../../../CMakeLists.txt#L270-L332) installs/export targets and Muhtari archive/header/license when enabled. [`cmake/libfuturoConfig.cmake.in`](../../../../../cmake/libfuturoConfig.cmake.in#L3-L100) checks that dependency imports resolve to colocated archives, then lines 134-166 loads the colocated Muhtari package. `tests/installed-consumer/relocate-consumer.sh` already has Muhtari session/save routes (lines 935-960, 1331-1469). | Add a separately identified API 8 installed target/package route and relocation mode. Validate API 8 version, source commit, core/profile identity, package target and archive after relocation, then run the same A/B journey through installed public APIs. Record source and installed results separately. |

### Snapshot and Battery Data Flow

1. **A loads and advances** the exact generated Muhtari battery fixture through public `lf_create`, `lf_load`, `lf_set_input`, and `lf_advance` calls. It copies R2 using `lf_copy_media`, captures S2 with `lf_get_snapshot_size` and `lf_capture_snapshot`, then commits R3 through host-owned save-file operations. A emits a successful close marker only after the checkpoint bytes are closed and hashed, destroys the instance, and exits zero.
2. **The supervisor waits for A to exit**, validates its close/destroy/pass event order, checks actual checkpoint size/hash against the child's close marker, and preflights the outer envelope identity. It launches B only after all A gates pass. It should keep child output private until events have passed validation, use bounded child timeouts/process-tree cleanup, and fail closed on missing/duplicate markers, nonzero exit, timeout, cancellation, or identity mismatch.
3. **B loads the same content/configuration**, verifies its own initial media baseline, and imports selected R3 via `lf_import_media` before positive work. It restores S2, checks the complete battery span is R2 and the host file/acknowledgment are still R3, then verifies literal frame/tick/video/audio continuation. A controlled pre-rename save failure must preserve R3 and its acknowledgment; a later explicit R2 commit advances acknowledgment only after exact readback.
4. **Source and installed paths run independently.** Bind each result to the LibFuturo source/build identity, exact Muhtari release commit, profile/configuration, generated fixture digest, consumer executable, core archive, package config/targets, supervisor, process helper, checkpoint digest, and child statuses. A passing source route cannot qualify a moved installed route.

### Native Validation Versus Envelope Preflight

Keep the validation boundary in two ordered layers. LibFuturo must first validate the outer envelope's caller extent, maximum/encoded lengths, version/header structure, exact build and profile/configuration/options identity, content size/digest, native state extent, and adapter-continuation fields. Any failure here returns before calling a native Muhtari state function and before changing machine state, media, or adapter counters.

Only after outer preflight succeeds should the adapter call `muhtari_load_state` once with the exact native span. API 8 has no separate public validate-only function: its `muhtari_load_state` validates native magic, lengths, state format, behavior revision, CRC, native identity, and native payload fields, then applies the state on success. Its source places the full validation walk before the payload apply call. Therefore do not use `muhtari_load_state` as an envelope probe or invoke it speculatively and then repeat it. On native rejection, preserve and verify the receiver's literal continuation and full battery span. On native success only, publish the saved LibFuturo continuation fields. A private test-only call counter/link seam can demonstrate that outer-header negatives never reach the native loader; it must not enter the installed public API.

The API 8 native apply path compares battery bytes and advances Muhtari's battery generation once only if restored bytes differ; identical-media restore leaves generation unchanged ([state apply and generation](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c#L1210-L1238)). Keep this generation receiver-local and independent of the host-selected R3 save acknowledgment.

## Dependency-Aware Vertical Slice Order

1. **Freeze the API 8 source identity and build boundary.** Verify tag-to-commit, origin, exact revision, version/API/ABI/behavior/state-format fields, and clean fetched tree. Add the opt-in API 8 target/package without changing API 7's pin or default-off option. Explicitly bind Muhtari's commit into the API 8 core/build identity; the current fingerprint hashes CMake pin files and the adapter source, but explicitly records only the Nesturbator dependency revision in `CMakeLists.txt` lines 214-221.
2. **Implement the API 8 adapter slice.** Add profile query/creation, snapshot capability, native size/capture/restore, API 8 version/format metadata and envelope identity. Route through `src/synthetic.c`. Keep the existing battery configuration and `get_battery_span` checks. Limit battery-backed snapshot support to the selected exact profile/configuration/content/build route until broader layouts are evidenced.
3. **Prove local adapter boundaries.** Exercise exact size/capacity, no guest advance on capture/restore, malformed outer envelopes, wrong runtime/content identity, malformed/corrupt native state, continuation preservation, full-media preservation, and changed-versus-identical battery generation. Separate outer-reject/no-native-call controls from native-reject/loader-call controls. Keep any attempt counter private, like current Nesturbator testing seams.
4. **Build the source public A/B consumer and supervisor.** Implement the R2 capture, R3 selection, orderly A close/destroy/exit, B import-before-advance, R2 restore, replay, failure-preservation, and explicit commit/readback journey. Require the supervisor's lifecycle and identity checks and keep a deliberate wrong-oracle control so expected output is independently tested.
5. **Prove the moved installed package.** Build/install the API 8 package, relocate its prefix and consumer, verify only moved CMake config/archive targets resolve, then run the same distinct A/B processes and oracle through `libfuturo::` public APIs. Record separate source/installed artifact hashes and route results in the required evidence inventory.
6. **Close the contract and canonical check.** Document the selected API 8 identity, battery semantics, orderly-only process boundary, host file custody, and explicit non-claims. Register required tests/results and run the canonical verification after the final code/docs change.

## Patterns to Follow

### Reuse the public contract and keep files host-owned

**What:** Expose snapshots only through the existing `lf_*` operations; let each profile own its exact identity and native-format metadata. Preserve the distinction between machine state (includes guest battery bytes), host-selected save bytes, and durable host acknowledgment.
**When:** Any API 8 consumer, source or installed.
**Evidence:** [contract snapshot rules](../../../../../docs/contract.md#L154-L238) and current public API comments in [libfuturo.h](../../../../../include/libfuturo/libfuturo.h#L199-L265).

### Treat source and installed consumers as separate proof boundaries

**What:** Keep source executables linked to the current build targets and installed executables linked only to a relocated export package; compare artifact identity in both reports.
**When:** Qualification depends on installed package behavior, target resolution, or fresh-process restoration.
**Evidence:** Existing CMake required route inventory at [CMakeLists.txt](../../../../../CMakeLists.txt#L882-L899) and relocation modes/report binding in [relocate-consumer.sh](../../../../../tests/installed-consumer/relocate-consumer.sh#L1479-L1643).

## Anti-Patterns to Avoid

### Upgrade the existing profile silently

**What:** Change the fetched Muhtari revision to API 8 while retaining the old profile identity without recording the API/capability change.
**Why it is bad:** `lf_profile.api_revision` is sourced from Muhtari's reported version, the capability answer would change from unsupported to supported, and the linked core build identity would change. Consumers and saved checkpoints could then confuse distinct runtime contracts.
**Instead:** Keep API 7 unchanged and give API 8 a distinct selected profile/build/package identity, or obtain explicit acceptance to repoint the existing identity after complete backward-behavior regression evidence.

### Call native restore before checking the LibFuturo envelope

**What:** Pass native bytes to Muhtari to test whether a checkpoint “looks valid” before checking its outer length/build/content identity.
**Why it is bad:** `muhtari_load_state` both validates and applies a valid native payload.
**Instead:** Complete outer preflight first, then call the native loader once; rely on its own pre-apply native validation and verify state preservation on rejection.

### Generalize qualification from one fixture

**What:** Advertise snapshots for every battery layout just because the API 8 native serializer covers one exact HSC/SaveKey fixture.
**Why it is bad:** Media layouts, configuration, behavior revisions and state formats are profile/build-owned.
**Instead:** Gate the first proof to the exact selected API 8 profile, configuration, generated fixture digest, API/core build and local macOS arm64 source plus relocated installed consumers. Keep crash, power-loss, cross-build and other-target behavior unqualified.

## Scalability Considerations

| Concern | Initial API 8 proof | Later expansion |
|---|---|---|
| Core versions | One API 8 static core in a consumer binary; preserve the API 7 package independently. | Add versions only with distinct package/build identity and explicit compatibility tests; do not link same-symbol core generations together. |
| State compatibility | Exact same API 8 core, behavior/state format, LibFuturo build, profile/configuration and content across orderly close/reopen. | Cross-build or cross-format restore needs a separate compatibility policy and cannot be inferred from this proof. |
| Battery persistence | Whole loaded battery span and host-owned selected-save file are checked separately. | Other media layouts and host storage recovery require their own evidence. |
| Process supervision | Two sequential child processes, bounded timeouts, lifecycle markers and exact checkpoint bytes. | Crash, abrupt exit, power loss, fsync and uncertain rename/readback recovery remain separate work. |

## Primary Sources

- Muhtari release tag and exact commit: [v0.11.1 release](https://github.com/szTheory/muhtari/releases/tag/v0.11.1), [tag ref JSON](https://api.github.com/repos/szTheory/muhtari/git/ref/tags/v0.11.1).
- API 8 public header: [`include/muhtari.h` at d58f125](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h#L12-L58) and state/battery function declarations [lines 79-86, 218-241](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h#L79-L86).
- API 8 native load validation/apply sequence: [`src/state.c` lines 1295-1326](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c#L1295-L1326); battery-generation handling [lines 1210-1238](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c#L1210-L1238).
- Official CMake guidance for [FetchContent](https://cmake.org/cmake/help/v3.25/module/FetchContent.html) and [importing/exporting relocatable packages](https://cmake.org/cmake/help/v3.25/guide/importing-exporting/index.html).

## Evidence and Open Decisions

Local line references describe the current checked-out LibFuturo implementation. Upstream API and native-state claims were cross-checked against the exact tagged source and release ref; the research provider assigns MEDIUM confidence. The profile ID, API 8 target/package names, whether both API generations must be built in one configure, and any maintained API 7 regression expectation remain for milestone requirements/discussion. The current scope selects no sibling-repository edits or runs.
