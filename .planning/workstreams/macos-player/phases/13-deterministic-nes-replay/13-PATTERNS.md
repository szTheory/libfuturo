# Phase 13: Deterministic NES Replay — Pattern Map

**Mapped:** 2026-12-07  
**Files analyzed:** 10 existing files plus the proposed scenario/report contract and focused tests  
**Analogs found:** 5 strong implementation patterns

## File Classification

The context locks reuse of the generated NROM consumer and installed-player smoke routes. Report/test filenames below are still the planner's choice; they are not existing or frozen API paths.

| Candidate new/modified file | Role | Data flow | Closest analog | Match quality |
|---|---|---|---|---|
| tests/installed-consumer/nesturbator-package/session.c | test / fixture oracle | build fixture → public API → compare output | Same file's build_fixture and advance_until_color | exact |
| tests/installed-macos-host/LFHostInputTests.m | test / event-driven scenario | input transition → sampled input → guest advance → observed frame | run_two_button_guest_session | role + flow match |
| tests/installed-macos-host/LFHostSessionTesting.h and src/macos-host/LFHostSession.m | test seam / event-driven observer | sampled input and completed core output events | LFHostSessionObserver and advanceOneWithResult: | exact seam |
| tests/installed-macos-host/run-native-smoke.sh | test harness / process + file I/O | generate fixture → launch exact app → collect result → cleanup | Existing nes-playback / nes-interaction branches | exact |
| scripts/check-nesturbator-package.sh | verifier / file I/O | relocated consumer → validate → atomically publish JSON evidence | write_evidence / write_verified_evidence | exact |
| scripts/check-macos-player.sh and tests/installed-macos-host/CMakeLists.txt | command/config / build and test orchestration | configure/build → register and run CTest → invoke smoke | Experimental NES build route and native test registrations | exact |
| New replay scenario/report helper and focused contract test (filename TBD) | utility + test / transform | definition → bounded validation → versioned report | Existing consumer evidence writer and required-field refusal checks | partial; preserve current patterns |

## Pattern Assignments

### tests/installed-consumer/nesturbator-package/session.c (test, transform)

**Analog:** Existing generated NROM consumer in this file.

**Identity and oracle pattern** (tests/installed-consumer/nesturbator-package/session.c:29-33,63-83):

~~~c
static const char k_profile_id[] = "nesturbator-ntsc-v1";
static const char k_core_build_id[] =
    "nesturbator-939bfbed1c72586fa101959794b60039f31754e8";
static const uint8_t k_neutral_rgb[3] = {0xBAU, 0x31U, 0x00U};
static const uint8_t k_pressed_rgb[3] = {0x69U, 0x0AU, 0x00U};
~~~

build_fixture fills a bounded buffer with the iNES header and project-authored PRG program (lines 63-83). Keep fixture identity and expected output owned by this consumer's oracle; do not derive expected app results from the app result marker.

**Public call and output-validation pattern** (lines 179-239):

~~~c
lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
if (lf_set_input(instance, &input) != LF_OK) {
  return 0;
}
for (attempt = 0U; attempt < (uint32_t)k_max_frames; ++attempt) {
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = k_video,
      .video_capacity_bytes = sizeof(k_video),
      .video_stride_bytes = (size_t)k_stride,
      .audio_data = k_audio,
      .audio_capacity_samples = (size_t)k_audio_capacity,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
~~~

Replace “keep advancing until the color appears” semantics with prescribed step/advance checkpoints while retaining validation of sampled buttons, cumulative units, media shape, and fixture-owned output. The current loop's 120-frame bound is at lines 25-26 and 189; the polling bound alone does not prove a deterministic script.

### tests/installed-macos-host/LFHostInputTests.m (test, event-driven)

**Analog:** run_two_button_guest_session (lines 360-555). It creates a fixture in task-owned temporary space, observes sampled inputs and completed advances, checks frame sequence and expected pixels, then requests stop and removes the fixture.

**Input and frame observation pattern** (lines 387-430):

~~~objc
LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                   LFHostFrame *frame,
                                   NSData *audioSamples,
                                   NSUInteger audioCapacitySamples,
                                   uint32_t inputButtons) {
  if (event == LFHostSessionEventInputSampled) {
    @synchronized(session) {
      const NSUInteger expectedIndex = inputSampleCount / 2U;
      if (expectedIndex >= case_count ||
          inputButtons !=
              lf_muhtari_two_button_oracle_cases[expectedIndex].buttons) {
        callbackFailed = YES;
      }
      ++inputSampleCount;
    }
    return;
  }
  if (event != LFHostSessionEventAdvanceFinished) return;
  @synchronized(session) {
    const NSUInteger caseIndex = advanceCount / 2U;
    const BOOL frameValid = frame != nil && audioSamples != nil &&
        frame.sequence == advanceCount + 1U;
    // Validate the prescribed checkpoint against the fixture oracle here.
    ++advanceCount;
  }
};
~~~

The test also validates frame size and samples before comparing its oracle (lines 409-429), waits for bounded run-loop completion, and checks exact final counts (lines 515-536). Copy that event/counter structure, but use the NES fixture/oracle and do not import assumptions from the Muhtari scenario.

**Test-only observer contract:** tests/installed-macos-host/LFHostSessionTesting.h:28-50,55-70 defines the event enum and observer callback under LF_HOST_SESSION_TESTING; src/macos-host/LFHostSession.m:807-848,1005-1013 emits sampled-input, core-advance, and completed-frame events around the actual lf_set_input / lf_advance calls. Keep any new scripted replay observer behind the existing testing compile definition; do not expand the production host API.

### tests/installed-macos-host/run-native-smoke.sh (test harness, process/file I/O)

**Analog:** Existing nes-playback and nes-interaction paths (lines 187-231,297-306,332-352). They use the build-only fixture emitter, pass explicit mode arguments to the test-built app, validate exact result/progress markers, and check the private-path sentinel.

**Run-owned scratch and cleanup pattern** (lines 50-56,145-169):

~~~sh
SCRATCH=$(/usr/bin/mktemp -d "$TEMP_ROOT/libfuturo-host-smoke.XXXXXX")
RESULT_FILE=$SCRATCH/result.txt
PROGRESS_FILE=$RESULT_FILE.progress
SUPERVISOR_CONTROL=$SCRATCH/supervisor-control
SUPERVISOR_STATUS=$SCRATCH/supervisor-status
trap cleanup EXIT
~~~

**App launch and result pattern** (lines 205-230,353-384):

~~~sh
launch_app() {
  "$SUPERVISOR" "$SUPERVISOR_STATUS" "$APP_BUNDLE" -- "$@" <&3 &
  SUPERVISOR_PID=$!
}
case "$PROFILE" in
  nes-playback)
    launch_app --test-nes-playback "$NES_VALID_FIXTURE" \
      --test-close-after-presentations 2 --test-result-file "$RESULT_FILE"
~~~

Keep scripted inputs and checkpoint assertions inside this existing app-test route. Preserve the bounded result wait and exact app-termination check before cleanup (lines 268-295,353-368). Failures retain diagnostic scratch; success removes only the run's scratch after the owned app and supervisor have stopped (lines 145-167,382-390). Existing native-smoke-cleanup.sh and native-smoke-supervisor.m own exact-instance shutdown; do not introduce a broad process killer.

### scripts/check-nesturbator-package.sh (relocated consumer verifier, evidence file I/O)

**Analog:** write_evidence and write_verified_evidence (lines 817-875,1003-1090). It rejects an existing or out-of-root evidence destination, creates a sibling temporary file, validates the relocated consumer's run facts and refusal controls, then writes JSON with schema_version, status, exact package identity, and artifact metadata. Lines 1020-1027 reject private paths, malformed build identity, and fixture digest/size mismatch before publication.

**Atomic destination setup** (lines 817-833):

~~~bash
if ! evidence_destination_real=$(resolve_evidence_path "$EVIDENCE_PATH"); then
  printf 'nesturbator exact package: evidence destination escapes this repository\n' >&2
  return 1
fi
[[ ! -e "$EVIDENCE_PATH" && ! -L "$EVIDENCE_PATH" ]] || {
  printf 'nesturbator exact package: evidence destination already exists result=refused\n' >&2
  return 1
}
mkdir -p "$evidence_parent_real"
EVIDENCE_TEMP=$(mktemp "$evidence_parent_real/.exact-package-consumer.XXXXXX")
~~~

write_verified_evidence begins with "schema_version": 1 and a consumer-only status (lines 1074-1083). A new replay-level report should explicitly link or contain this independent consumer result and the app result rather than relabel the existing schema as the complete replay.

### scripts/check-macos-player.sh + tests/installed-macos-host/CMakeLists.txt (canonical test orchestration)

**Analog:** check-macos-player.sh:726-765,823-862 configures the pinned public consumer and test app, builds them, runs CTest, and exposes --tests REGEX against the selected NES host build. tests/installed-macos-host/CMakeLists.txt:951-975 registers native_nes_playback and native_nes_interaction with run-native-smoke.sh, bounded timeouts, and RESOURCE_LOCK native_app; lines 780-814 register focused host session/input checks.

Extend this route in place. Keep the relocated public consumer verifier and installed-app check as distinct results, and preserve native_app serialization and focused test names so parallel CI cannot launch conflicting windows.

## Shared Patterns

### Preserve the independent correctness boundaries

**Sources:** tests/installed-consumer/nesturbator-package/session.c:138-176,179-239; tests/installed-macos-host/run-native-smoke.sh:219-231,332-350; scripts/check-nesturbator-package.sh:1074-1083.

Keep the consumer's expected fixture output as the correctness oracle. The app run proves the same scripted inputs reach the installed app and expected checkpoints are observed. Store separate consumer/app outcome fields, then compute overall replay success only if both pass and identify the same scenario.

### Use the existing test-only event seam

**Sources:** tests/installed-macos-host/LFHostSessionTesting.h:28-50; src/macos-host/LFHostSession.m:807-848,1005-1013.

Input is sampled and masked before the public core input call, then each guest advance is one work unit. Tests already observe those events and the completed frame. Add scenario coordination at that seam rather than adding a production remote-control protocol or public SDK surface.

### Bound evidence and cleanup to the owned run

**Sources:** tests/installed-macos-host/run-native-smoke.sh:50-56,145-169,353-390; tests/installed-macos-host/native-smoke-cleanup.sh:11-56,121-175,208-240.

Use a unique task-owned scratch directory; validate report destinations and identities; never place raw ROM/save bytes or raw local paths in the report. Wait for the exact app instance to terminate before removing successful-run scratch, and preserve failure scratch only through the existing cleanup contract.

## No Analog Found

| New capability | Role | Data flow | Reason |
|---|---|---|---|
| Reusable input-script / expected-checkpoint descriptor and replay-level result schema | test utility / transform | validate definition → run two proof boundaries → versioned result | Existing evidence is consumer-only and existing input tests are core/profile-specific. Reuse their bounds and refusal structure, but define the small replay-level contract explicitly in the plan; keep it internal and versioned. |

## Metadata

**Analog search scope:** tests/installed-consumer/nesturbator-package/, tests/installed-macos-host/, scripts/, src/macos-host/  
**Files scanned:** 10 existing source/config files; all named analogs verified with git ls-files  
**Pattern extraction date:** 2026-12-07
