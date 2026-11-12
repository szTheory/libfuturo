/* SPDX-License-Identifier: MIT AND BSD-3-Clause
 * Warm NTSC palette copied from muhtari/host/palette.c at
 * d5fd241e3f4d701d73867cc2e465c56a6fe6793d. Warm PAL palette copied from
 * the released Muhtari v0.12.0 host/palette.c at
 * 363b2e338f69ad7a71c4c7df93f76eea6e6fed0a (source SHA-256
 * d48f699211ee046cd3921894036686fe7f741b0c56e169d6ac4c97e3476b419b).
 * The upstream table is derived from a7800 src/mame/drivers/a7800.cpp at
 * 7a2afdc1ea08fc331b16b750d8c1f02d4ef62fc8. Keep
 * MUHTARI-PALETTE-NOTICES.md with relocated host artifacts.
 */
(() => {
  "use strict";

  const MAX_WIDTH = 320;
  const MAX_HEIGHT = 292;
  const NTSC_HEIGHT = 242;
  const MAX_PIXELS = MAX_WIDTH * MAX_HEIGHT;
  const MAX_CONTENT_BYTES = 1048704;
  const INDEX8_FORMAT = 3;
  const S16_NATIVE_ENCODING = 1;
  const INTERLEAVED_AUDIO_LAYOUT = 1;
  const PROFILE_CONTRACTS = [
    {
      index: 0,
      profileId: "muhtari-ntsc-v2",
      configurationId: "muhtari-ntsc-battery-diagnostic",
      coreId: "muhtari",
      coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
      apiRevision: 8,
      behaviorRevision: 6,
      videoFormat: INDEX8_FORMAT,
      width: MAX_WIDTH,
      height: NTSC_HEIGHT,
      videoBytesPerPixel: 1,
      minVideoStrideBytes: MAX_WIDTH,
      frameRateNumerator: 39375000,
      frameRateDenominator: 656711,
      audioEncoding: S16_NATIVE_ENCODING,
      audioLayout: INTERLEAVED_AUDIO_LAYOUT,
      audioRateNumerator: 48000,
      audioRateDenominator: 1,
      audioChannels: 1,
      inputMask: 0x000000f1,
      maxAudioSamples: 801,
      maxContentBytes: MAX_CONTENT_BYTES,
      mediaSupported: true,
      coreSnapshotSupported: true,
    },
    {
      index: 1,
      profileId: "muhtari-pal-v1",
      configurationId: "muhtari-pal-joystick-default",
      coreId: "muhtari",
      coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
      apiRevision: 8,
      behaviorRevision: 6,
      videoFormat: INDEX8_FORMAT,
      width: MAX_WIDTH,
      height: MAX_HEIGHT,
      videoBytesPerPixel: 1,
      minVideoStrideBytes: MAX_WIDTH,
      frameRateNumerator: 3546894,
      frameRateDenominator: 71051,
      audioEncoding: S16_NATIVE_ENCODING,
      audioLayout: INTERLEAVED_AUDIO_LAYOUT,
      audioRateNumerator: 48000,
      audioRateDenominator: 1,
      audioChannels: 1,
      inputMask: 0x0000f1f1,
      maxAudioSamples: 962,
      maxContentBytes: MAX_CONTENT_BYTES,
      mediaSupported: false,
      coreSnapshotSupported: false,
    },
  ];
  const BROWSER_INPUT_MASK_NTSC = 0x000000f1;
  const BROWSER_INPUT_MASK_PAL = 0x00000010;
  const ORACLE_AUDIO_SAMPLE_COUNTS_NTSC = [54, 801, 801, 800, 801, 800, 801, 800,
    801, 800, 801, 801, 800, 801, 800];
  const ORACLE_AUDIO_SAMPLE_COUNTS_PAL = [960, 962, 961, 962, 961, 962];
  const KEY_BUTTONS = new Map([
    ["ArrowUp", 0x10], ["ArrowDown", 0x20], ["ArrowLeft", 0x40],
    ["ArrowRight", 0x80], [" ", 0x01],
  ]);
  const palette = new Uint32Array([0,1973790,3355443,4539717,5723991,6776679,7763574,8750469,9671571,10592673,11513775,12369084,13224393,14079702,14935011,15724527,2561280,3812096,4996608,6115328,7168256,8155136,9142016,10063360,10984471,11840045,12760896,13616210,14405986,15261298,16050817,16775055,4521984,5640192,6694912,7748352,8736000,9657856,10579456,11500817,12356648,13212220,14067790,14923103,15712878,16502654,16768140,16771226,5570560,6619136,7671552,8660736,9583360,10505238,11427116,12283199,13139025,13994849,14850417,15640448,16430479,16761501,16764842,16767928,5701632,6750208,7798808,8722222,9710913,10633298,11489635,12411507,13267586,14123408,14913438,15703468,16559033,16758982,16762579,16765664,4849717,5963847,7012441,7999849,8988792,9911431,10833557,11755171,12611249,13467070,14322891,15112920,15902948,16758513,16761853,16765183,3080295,4325495,5439622,6560148,7548834,8536752,9524157,10446026,11367383,12223203,13079024,13934588,14724351,15579903,16369663,16766207,131,1900690,3282080,4533165,5652155,6705352,7758037,8745185,9666542,10587898,11508991,12364543,13219839,14075135,14864895,15720191,136,5783,404901,2179250,3494335,4743884,5861849,6914534,7901170,8887806,9808895,10729727,11650559,12505855,13361151,14216191,6775,12422,17300,21666,1533104,2979005,4228042,5345751,6463459,7515632,8502012,9422847,10343679,11264511,12119551,13040127,12111,16992,21616,25727,29837,1933980,3314089,4562871,5680580,6732497,7784414,8770794,9691638,10612223,11532799,12386303,15117,19749,23865,27979,359516,2132844,3512699,4695946,5813656,6865574,7917492,8838081,9824462,10745051,11599847,12517363,15360,19968,24064,224770,2063646,3443763,4627014,5810263,6862439,7848823,8835205,9755796,10676642,11597231,12451773,13303754,13056,17920,1464064,2909952,4159232,5342464,6394893,7447078,8433466,9420108,10340956,11196012,12116859,12971914,13827224,14614438,1188096,2700544,4016128,5200128,6252800,7305216,8292096,9278720,10199835,11120944,11976259,12831573,13686885,14541940,15331715,16186770,3735552,4922880,6042368,7030016,8082944,9004800,9991680,10913024,11768604,12624178,13479748,14335061,15190374,15980149,16769924,16773011]);

  const palettePal = new Uint32Array([0,1973790,3355443,4539717,5723991,6776679,7763574,8750469,9671571,10592673,11513775,12369084,13224393,14079702,14935011,15724527,991744,2569728,3885312,5069312,6187520,7174400,8226816,9147904,10069020,10990129,11910980,12766293,13621606,14476661,15266180,16055954,3605504,4792064,5911552,6964736,7952384,8939520,9860864,10782208,11703323,12558897,13414467,14269781,15059557,15914869,16704643,16773266,5111808,6225920,7281664,8270080,9257984,10179840,11101710,11957542,12813370,13668940,14524509,15314541,16169852,16763018,16766361,16769703,5767168,6815744,7799040,8789507,9777951,10700340,11556678,12412759,13268584,14124407,14980230,15770260,16560034,16760240,16763581,16766666,5439502,6488102,7536698,8524364,9447773,10370413,11292540,12148618,13004697,13860519,14716340,15506369,16296398,16758491,16761831,16765172,4128848,5308512,6357104,7410559,8399502,9322140,10309546,11165879,12087492,12943313,13798878,14589162,15444471,16234495,16762111,16765439,1900663,3276934,4523668,5644706,6698416,7751869,8739274,9660887,10582244,11503600,12359164,13214719,14070271,14860031,15715327,16505087,137,263575,2039973,3421618,4671424,5789900,6842585,7829734,8816370,9737726,10658815,11579647,12435199,13290495,14145535,15000831,2691,9105,14495,936621,2513850,3828680,5012180,6130145,7182317,8168954,9155327,10076415,10997247,11852287,12707583,13562623,9575,14710,19333,23700,683170,2325423,3705533,4888778,6006486,7058659,8045039,9031419,9952255,10872831,11727871,12648447,13877,18503,22872,26984,31096,1869702,3249813,4498595,5616048,6668222,7720139,8706263,9627108,10547696,11468284,12320767,15360,19968,24343,28461,1080896,2657362,3971938,5089394,6207105,7259024,8245406,9231787,10152377,11072966,11927507,12779487,14592,19200,23552,1600512,3046144,4295189,5478443,6530623,7582544,8569185,9490033,10410624,11331470,12186524,13041578,13893560,11264,1261312,2707456,4022528,5206272,6258688,7310848,8297489,9284136,10205244,11126094,11981406,12836462,13691773,14546828,15335322,2561024,3877632,5062144,6115328,7168000,8155136,9142016,10063360,10984471,11905581,12760896,13616210,14405986,15261298,16050817,16775055]);

  const profileSelect = document.querySelector("#profile-select");
  const palSaveUnavailable = document.querySelector("#pal-save-unavailable");
  const fileInput = document.querySelector("#content-file");
  const startButton = document.querySelector("#start-session");
  const startWithoutSavingButton = document.querySelector("#start-without-saving");
  const pauseButton = document.querySelector("#pause-session");
  const stopButton = document.querySelector("#stop-session");
  const deleteSaveButton = document.querySelector("#delete-save");
  const stopWarning = document.querySelector("#stop-warning");
  const emptyState = document.querySelector("#empty-state");
  const statusNode = document.querySelector("#status");
  const canvas = document.querySelector("#playfield");
  const context = canvas.getContext("2d", { alpha: false, colorSpace: "srgb" });
  if (!profileSelect || !palSaveUnavailable || !fileInput || !startButton || !startWithoutSavingButton || !pauseButton || !stopButton || !deleteSaveButton || !stopWarning ||
      !emptyState || !statusNode || !canvas || !context) {
    throw new Error("required browser host element unavailable");
  }

  const state = {
    ready: false,
    profileValidated: false,
    profile: null,
    guestAlive: false,
    reads: 0,
    wasmCopies: 0,
    initializeProfileQueries: 0,
    firstReadProfileQueriesBefore: null,
    firstReadCountBefore: null,
    firstReadProfileGateBefore: false,
    profileQueriesBeforeReads: [],
    profileGateBeforeReads: [],
    profileQueriesAfterSelectionGate: [],
    selections: 0,
    lastSelection: "none",
    loadStatus: -1,
    started: false,
    paused: false,
    stopped: false,
    runningWithoutSaving: false,
    activeAudio: false,
    inputButtons: 0,
    inputSamples: [],
    frameGate: null,
    frameHandle: null,
    pendingFrameCallback: null,
    capturedStaleFrameCallback: null,
    staleCallbackCaptured: false,
    staleCallbackInvoked: false,
    generation: 0,
    frameAdvancing: false,
    trustedStart: false,
    userActivation: false,
    startAttempts: 0,
    audioContext: null,
    audioResumePending: false,
    audioContextsCreated: 0,
    audioAnalyser: null,
    audioQueue: [],
    audioFramesProduced: 0,
    audioOracleFramesVerified: 0,
    audioOracleLastValid: false,
    audioBufferHistory: [],
    audioQueuePeakFrames: 0,
    audioQueuePeakSamples: 0,
    audioSourcesStopped: 0,
    mediaCopyCalls: 0,
    mediaCopyFailures: 0,
    mediaCopyBytes: 0,
    mediaCopyDurationTotalMs: 0,
    mediaCopyDurationMaxMs: 0,
    mediaGeneration: null,
    mediaGenerationChanges: 0,
    mediaExtentBytes: 0,
    mediaIdentityValid: false,
    nextAudioStartFailure: false,
    nextAudioTime: 0,
    audioRate: 0,
    audioRms: 0,
    visibilityEvents: [],
    lifecycle: [],
    lastLoadAccepted: false,
    fileReadPending: false,
    runtimeError: false,
    profileValidationFailure: null,
    nextFileReadGate: null,
    activeFileReadRelease: null,
    nextRuntimeError: false,
    nextAudioResumeFailure: false,
    persistenceBlocked: false,
    save: {
      store: null,
      identity: null,
      status: "unavailable",
      expectedRevision: 0,
      acknowledgedRevision: 0,
      deleteToken: null,
      recordPresent: false,
      writeInFlight: false,
      deleteInFlight: false,
      queuedPayload: null,
      copyBuffer: null,
    }
  };
  const heldKeys = new Set();

  let image = context.createImageData(canvas.width, canvas.height, { colorSpace: "srgb" });
  let pixels = image.data;

  function setStatus(value) {
    statusNode.textContent = value;
  }

  const FILE_ERROR = "This A78 file could not be loaded. Choose a non-empty .a78 file within the 1,048,704-byte limit that the selected profile supports, then try again.";
  const START_ERROR = "This session could not start. Select Start session to try again.";
  const RESUME_ERROR = "This session could not resume. Select Resume session to try again.";
  const RUNTIME_ERROR = "This session could not continue. Select Stop session to end it, then choose the A78 file again to start a new session. Stopping discards in-memory battery changes.";

  function updateControls() {
    const active = state.started && !state.stopped;
    const hasContent = state.lastLoadAccepted && !state.stopped;
    const checking = state.fileReadPending;
    const mediaAvailable = state.profile?.mediaSupported === true;
    profileSelect.disabled = active;
    palSaveUnavailable.hidden = !state.profile || mediaAvailable;
    if (state.profile && !mediaAvailable) {
      palSaveUnavailable.textContent = "Battery saves are unavailable for PAL.";
    }
    const canResumeWithoutSaving = state.runningWithoutSaving && active && state.paused;
    const refusedSaveSelected = state.persistenceBlocked && hasContent;
    fileInput.disabled = checking || active || state.runtimeError || state.save.writeInFlight || state.save.deleteInFlight;
    startButton.disabled = checking || state.save.deleteInFlight || !hasContent ||
      (state.persistenceBlocked && !canResumeWithoutSaving) || state.runtimeError ||
      (active && !state.paused);
    startButton.textContent = active && state.paused ? "Resume session" : "Start session";
    startWithoutSavingButton.hidden = !refusedSaveSelected || active;
    startWithoutSavingButton.disabled = checking || state.save.deleteInFlight || state.save.writeInFlight ||
      !refusedSaveSelected || active || state.runtimeError;
    pauseButton.disabled = checking || !active || state.paused || state.runtimeError;
    stopButton.disabled = checking || !hasContent;
    deleteSaveButton.disabled = checking || !hasContent || state.save.deleteInFlight || state.save.writeInFlight ||
      active || state.runtimeError || !mediaAvailable || !state.save.recordPresent;
    stopWarning.hidden = stopButton.disabled;
    emptyState.hidden = hasContent || state.stopped;
  }

  function resetSessionMetrics() {
    state.inputSamples = [];
    state.mediaCopyCalls = 0;
    state.mediaCopyFailures = 0;
    state.mediaCopyBytes = 0;
    state.mediaCopyDurationTotalMs = 0;
    state.mediaCopyDurationMaxMs = 0;
    state.mediaGeneration = null;
    state.mediaGenerationChanges = 0;
    state.mediaExtentBytes = 0;
    state.mediaIdentityValid = false;
    state.audioFramesProduced = 0;
    state.audioOracleFramesVerified = 0;
    state.audioOracleLastValid = false;
    state.audioBufferHistory = [];
    state.audioQueuePeakFrames = 0;
    state.audioQueuePeakSamples = 0;
    state.audioSourcesStopped = 0;
    state.audioRate = 0;
    state.audioRms = 0;
  }

  function matchesBatteryMediaIdentity(pointer) {
    const identity = "muhtari-battery-v1";
    const heap = Module.HEAPU8;
    if (!Number.isSafeInteger(pointer) || pointer <= 0 ||
        pointer > heap.length - identity.length - 1) return false;
    for (let index = 0; index < identity.length; index += 1) {
      if (heap[pointer + index] !== identity.charCodeAt(index)) return false;
    }
    return heap[pointer + identity.length] === 0;
  }

  function clearCanvas() {
    context.clearRect(0, 0, canvas.width, canvas.height);
  }

  function profileMatches() {
    state.profileValidated = false;
    state.profile = null;
    state.profileValidationFailure = null;
    try {
      if (Module._lfweb_profile_matches() !== 1) {
        state.profileValidationFailure = "core-profile";
        return false;
      }
      const index = Module._lfweb_selected_profile_index();
      const expected = PROFILE_CONTRACTS[index];
      if (!expected || Number(profileSelect.value) !== index) {
        state.profileValidationFailure = "selected-profile-index";
        return false;
      }
      const readString = accessor => {
        const pointer = Module[accessor]();
        return Number.isSafeInteger(pointer) && pointer > 0
          ? Module.UTF8ToString(pointer)
          : "";
      };
      const profile = {
        ...expected,
        index,
        profileId: readString("_lfweb_profile_id"),
        configurationId: readString("_lfweb_configuration_id"),
        coreId: readString("_lfweb_core_id"),
        coreBuildId: readString("_lfweb_core_build_id"),
        apiRevision: Module._lfweb_profile_api_revision(),
        behaviorRevision: Module._lfweb_profile_behavior_revision(),
        videoFormat: Module._lfweb_profile_video_format(),
        width: Module._lfweb_profile_video_width(),
        height: Module._lfweb_profile_video_height(),
        videoBytesPerPixel: Module._lfweb_profile_video_bytes_per_pixel(),
        minVideoStrideBytes: Module._lfweb_profile_min_video_stride_bytes(),
        frameRateNumerator: Module._lfweb_profile_frame_rate_numerator(),
        frameRateDenominator: Module._lfweb_profile_frame_rate_denominator(),
        audioEncoding: Module._lfweb_profile_audio_encoding(),
        audioLayout: Module._lfweb_profile_audio_layout(),
        audioRateNumerator: Module._lfweb_profile_audio_rate_numerator(),
        audioRateDenominator: Module._lfweb_profile_audio_rate_denominator(),
        audioChannels: Module._lfweb_profile_audio_channels(),
        inputMask: Module._lfweb_profile_input_mask(),
        maxAudioSamples: Module._lfweb_profile_max_audio_samples(),
        maxContentBytes: Module._lfweb_max_content_bytes(),
        mediaSupported: Module._lfweb_profile_media_supported() === 1,
        coreSnapshotSupported: Module._lfweb_profile_snapshot_supported() === 1,
      };
      const fields = [
        "profileId", "configurationId", "coreId", "coreBuildId", "apiRevision",
        "behaviorRevision", "videoFormat", "width", "height", "videoBytesPerPixel",
        "minVideoStrideBytes", "frameRateNumerator", "frameRateDenominator",
        "audioEncoding", "audioLayout", "audioRateNumerator", "audioRateDenominator",
        "audioChannels", "inputMask", "maxAudioSamples", "maxContentBytes",
        "mediaSupported", "coreSnapshotSupported",
      ];
      const mismatchedField = fields.find(field => profile[field] !== expected[field]);
      if (mismatchedField) {
        state.profileValidationFailure = `descriptor:${mismatchedField}`;
        return false;
      }
      state.profile = profile;
      state.profileValidated = true;
      return true;
    } catch {
      state.profile = null;
      state.profileValidationFailure = "profile-accessor-exception";
      return false;
    }
  }

  function copyAndRenderFrame() {
    const profile = state.profile;
    if (!state.profileValidated || !profile) throw new Error("selected profile is unavailable");
    const pixelCount = profile.width * profile.height;
    if (!Number.isSafeInteger(pixelCount) || pixelCount <= 0 || pixelCount > MAX_PIXELS) {
      throw new Error("selected profile exceeds the host raster capacity");
    }
    const videoPointer = Module._lfweb_video_buffer();
    const raw = Module.HEAPU8.subarray(videoPointer, videoPointer + pixelCount);
    if (raw.length !== pixelCount || image.width !== profile.width || image.height !== profile.height) {
      throw new Error("invalid public video extent");
    }
    const colors = profile.index === 1 ? palettePal : palette;
    for (let index = 0; index < pixelCount; index += 1) {
      const rgb = colors[raw[index]];
      const at = index * 4;
      pixels[at] = (rgb >>> 16) & 255;
      pixels[at + 1] = (rgb >>> 8) & 255;
      pixels[at + 2] = rgb & 255;
      pixels[at + 3] = 255;
    }
    context.putImageData(image, 0, 0);
  }

  function resetRejectedSelection(message) {
    state.lastLoadAccepted = false;
    state.persistenceBlocked = false;
    state.save.identity = null;
    state.save.status = "unavailable";
    state.save.recordPresent = false;
    state.loadStatus = Module._lfweb_last_load_status();
    state.started = false;
    state.paused = false;
    state.stopped = false;
    state.runtimeError = false;
    clearCanvas();
    setStatus(message);
    updateControls();
  }

  function mediaGeneration() {
    return (BigInt(Module._lfweb_media_generation_high()) << 32n) |
      BigInt(Module._lfweb_media_generation_low());
  }

  async function batteryIdentity(bytes, generation) {
    const profile = state.profile;
    const positive = window.__libfuturoPageResults?.results?.positive;
    if (!profile?.mediaSupported || profile.index !== 0 ||
        !positive || positive.profile !== profile.profileId || positive.core !== profile.coreId ||
        positive.api !== 8 || positive.behavior !== 6 ||
        positive.configuration !== profile.configurationId ||
        positive.core_build !== profile.coreBuildId || typeof positive.libfuturo_build !== "string") {
      return null;
    }
    const contentDigest = await window.LibFuturoBatterySaves.digestContent(bytes);
    if (generation !== state.generation) return null;
    return {
      contentDigest,
      coreId: profile.coreId,
      coreBuildId: profile.coreBuildId,
      libfuturoBuildId: positive.libfuturo_build,
      apiRevision: profile.apiRevision,
      behaviorRevision: profile.behaviorRevision,
      profileId: profile.profileId,
      configurationId: profile.configurationId,
      mediaIdentity: "muhtari-battery-v1",
      mediaExtentBytes: 34816,
      envelopeVersion: window.LibFuturoBatterySaves.envelopeVersion,
    };
  }

  function setSaveStatus(status, message) {
    state.save.status = status;
    if (message) setStatus(message);
  }

  async function prepareBatteryRestore(bytes, generation) {
    state.persistenceBlocked = false;
    state.runningWithoutSaving = false;
    state.save.identity = null;
    state.save.store = null;
    state.save.expectedRevision = 0;
    state.save.acknowledgedRevision = 0;
    state.save.deleteToken = null;
    state.save.recordPresent = false;
    state.save.writeInFlight = false;
    state.save.deleteInFlight = false;
    state.save.queuedPayload = null;
    state.save.copyBuffer = null;
    if (!state.profile?.mediaSupported) {
      state.mediaGeneration = null;
      setSaveStatus("unavailable", "Battery saves are unavailable for PAL.");
      updateControls();
      return;
    }
    state.save.copyBuffer = new Uint8Array(34816);
    // Seed the core's media identity/extent before any stored-row import. The
    // bridge import validates against the currently loaded media descriptor.
    if (Module._lfweb_copy_media() !== 0) {
      throw new Error("public battery media copy failed before save lookup");
    }
    state.mediaGeneration = mediaGeneration();
    const identity = await batteryIdentity(bytes, generation);
    if (generation !== state.generation) return;
    if (!identity) {
      setSaveStatus("unavailable", "File ready. Battery saves are unavailable for this profile.");
      return;
    }
    state.save.identity = identity;
    const store = window.LibFuturoBatterySaves.createStore(window.indexedDB);
    state.save.store = store;
    setSaveStatus("checking");
    let row;
    try {
      row = await store.lookup(identity);
    } catch {
      if (generation !== state.generation) return;
      state.save.store = null;
      setSaveStatus("unavailable", "File ready. Battery saves are unavailable; this session will not persist.");
      return;
    }
    if (generation !== state.generation) return;
    if (row !== null) {
      const hasRevision = row !== undefined && row !== null &&
        Object.prototype.hasOwnProperty.call(Object(row), "hostRevision");
      const revision = hasRevision ? row.hostRevision : undefined;
      state.save.deleteToken = { hasRevision, revision };
      state.save.recordPresent = true;
      let valid = false;
      try { valid = await store.validate(row, identity); } catch {}
      if (generation !== state.generation) return;
      if (!valid) {
        state.persistenceBlocked = true;
        setSaveStatus("refused", "Saved battery data could not be verified. Start without saving, delete it for this game, or choose another game.");
        return;
      }
      const importPointer = Module._lfweb_media_buffer();
      const payload = row.payload instanceof Uint8Array
        ? row.payload
        : new Uint8Array(row.payload);
      Module.HEAPU8.set(payload, importPointer);
      if (Module._lfweb_import_media(importPointer, payload.length) !== 0) {
        state.persistenceBlocked = true;
        setSaveStatus("refused", "Saved battery data could not be restored. Start without saving, delete it for this game, or choose another game.");
        return;
      }
      state.save.expectedRevision = row.hostRevision;
      state.save.acknowledgedRevision = row.hostRevision;
      state.save.recordPresent = true;
      setSaveStatus("restored", "File ready. Saved battery data restored. Select Start session.");
      state.mediaGeneration = mediaGeneration();
      return;
    }
    state.save.expectedRevision = 0;
    state.save.acknowledgedRevision = 0;
    setSaveStatus("ready", "File ready. No saved battery data found. Select Start session.");
    state.mediaGeneration = mediaGeneration();
  }

  function persistBatterySnapshot(payload) {
    if (!state.profile?.mediaSupported) return;
    if (state.save.writeInFlight) {
      state.save.queuedPayload = payload;
      return;
    }
    if (!state.save.store || !state.save.identity || state.save.status === "refused") return;
    const store = state.save.store;
    const identity = state.save.identity;
    const isCurrentSave = () => state.save.store === store && state.save.identity === identity;
    state.save.writeInFlight = true;
    setSaveStatus("saving");
    updateControls();
    void store.replace(identity, payload, state.save.expectedRevision).then(result => {
      if (!isCurrentSave()) return;
      state.save.expectedRevision = result.revision;
      state.save.acknowledgedRevision = result.revision;
      state.save.recordPresent = true;
      setSaveStatus("saved", `Battery save revision ${result.revision} saved.`);
    }).catch(error => {
      if (!isCurrentSave()) return;
      const status = error?.code === "conflict" || error?.code === "uncertain"
        ? error.code
        : error?.code === "unavailable" ? "unavailable" : "failed";
      setSaveStatus(status, status === "uncertain"
        ? "Battery save status is uncertain; no revision was acknowledged."
        : status === "conflict"
          ? "Battery save changed in another session; this revision was not saved."
          : status === "unavailable"
            ? "Battery saves are unavailable; guest play continues without persistence."
            : "Battery save failed; guest play continues and the previous save remains acknowledged.");
    }).finally(() => {
      if (!isCurrentSave()) return;
      state.save.writeInFlight = false;
      const queued = state.save.queuedPayload;
      state.save.queuedPayload = null;
      if (queued && (state.save.status === "saved" || state.save.status === "ready")) {
        persistBatterySnapshot(queued);
      }
      updateControls();
    });
  }

  function queueBatterySnapshot(mediaPointer, extent) {
    if (!state.profile?.mediaSupported || !state.save.store || !state.save.identity || state.persistenceBlocked ||
        state.save.status === "unavailable" || extent !== state.save.copyBuffer.length) return;
    state.save.copyBuffer.set(Module.HEAPU8.subarray(mediaPointer, mediaPointer + extent));
    persistBatterySnapshot(Uint8Array.from(state.save.copyBuffer));
  }

  async function deleteSelectedSave() {
    if (!state.profile?.mediaSupported || deleteSaveButton.disabled || !state.save.recordPresent || !state.save.deleteToken ||
        !state.save.store || !state.save.identity || state.save.deleteInFlight) return false;
    if (!window.confirm("Delete the saved battery data for this selected game? This cannot be undone.")) {
      return false;
    }
    const generation = state.generation;
    state.save.deleteInFlight = true;
    updateControls();
    try {
      await state.save.store.delete(state.save.identity, state.save.deleteToken);
      if (generation !== state.generation) return false;
      state.save.recordPresent = false;
      state.save.expectedRevision = 0;
      state.save.acknowledgedRevision = 0;
      state.save.deleteToken = null;
      const mediaCopyStatus = Module._lfweb_copy_media();
      state.mediaGeneration = mediaCopyStatus === 0 ? mediaGeneration() : null;
      state.persistenceBlocked = mediaCopyStatus !== 0;
      state.runningWithoutSaving = false;
      setSaveStatus("deleted", "Saved battery data for this game was deleted. Start a fresh session when ready.");
      return true;
    } catch (error) {
      if (generation !== state.generation) return false;
      const status = error?.code === "conflict" || error?.code === "refused"
        ? error.code
        : error?.code === "unavailable" ? "unavailable" : "failed";
      setSaveStatus(status, status === "conflict"
        ? "A newer battery save exists; this save was not deleted."
        : status === "refused"
          ? "The stored save does not match this game; it was not deleted."
          : status === "unavailable"
            ? "Battery saves are unavailable; this save was not deleted."
            : "Battery save deletion failed; the saved data remains available.");
      return false;
    } finally {
      if (generation !== state.generation) return;
      state.save.deleteInFlight = false;
      updateControls();
    }
  }

  function resetSaveStateForProfileChange() {
    state.persistenceBlocked = false;
    state.runningWithoutSaving = false;
    state.save.identity = null;
    state.save.store = null;
    state.save.status = "unavailable";
    state.save.expectedRevision = 0;
    state.save.acknowledgedRevision = 0;
    state.save.deleteToken = null;
    state.save.recordPresent = false;
    state.save.writeInFlight = false;
    state.save.deleteInFlight = false;
    state.save.queuedPayload = null;
    state.save.copyBuffer = null;
  }

  function switchProfile(nextIndex) {
    const previousIndex = state.profile?.index ?? Module._lfweb_selected_profile_index();
    if (!Number.isSafeInteger(nextIndex) || !PROFILE_CONTRACTS[nextIndex] ||
        (state.started && !state.stopped)) {
      profileSelect.value = String(previousIndex);
      updateControls();
      return false;
    }
    if (nextIndex === previousIndex) {
      profileSelect.value = String(nextIndex);
      updateControls();
      return true;
    }

    // Old callbacks become inert before any guest, file, or audio resource is released.
    state.generation += 1;
    if (state.frameHandle !== null) cancelAnimationFrame(state.frameHandle);
    state.frameHandle = null;
    state.pendingFrameCallback = null;
    state.frameGate = null;
    const releaseRead = state.activeFileReadRelease;
    state.activeFileReadRelease = null;
    state.nextFileReadGate = null;
    if (releaseRead) releaseRead();
    state.fileReadPending = false;
    clearHeldInput();
    state.inputButtons = 0;
    retireAllAudio();
    if (state.audioAnalyser) {
      try { state.audioAnalyser.disconnect(); } catch {}
      state.audioAnalyser = null;
    }
    const retiredAudioContext = state.audioContext;
    state.audioContext = null;
    state.audioResumePending = false;
    state.nextAudioTime = 0;
    if (retiredAudioContext && retiredAudioContext.state === "running") {
      void retiredAudioContext.suspend();
    }
    if (state.guestAlive) {
      if (Module._lfweb_destroy() !== 1) {
        state.runtimeError = true;
        setStatus(RUNTIME_ERROR);
        updateControls();
        return false;
      }
      state.guestAlive = false;
    }

    state.started = false;
    state.paused = false;
    state.stopped = false;
    state.runtimeError = false;
    state.frameAdvancing = false;
    state.lastLoadAccepted = false;
    state.loadStatus = -1;
    state.lastSelection = "profile-changed";
    state.mediaGeneration = null;
    state.mediaGenerationChanges = 0;
    state.mediaExtentBytes = 0;
    state.mediaIdentityValid = false;
    resetSaveStateForProfileChange();
    resetSessionMetrics();
    fileInput.value = "";
    clearCanvas();

    const selectStatus = Module._lfweb_select_profile(nextIndex);
    if (selectStatus !== 0 || !profileMatches() || state.profile?.index !== nextIndex) {
      const restoreIndex = PROFILE_CONTRACTS[previousIndex] ? previousIndex : 0;
      profileSelect.value = String(restoreIndex);
      Module._lfweb_select_profile(restoreIndex);
      profileMatches();
      setStatus("The selected profile is unavailable. Choose NTSC or PAL and try again.");
      updateControls();
      return false;
    }

    profileSelect.value = String(nextIndex);
    canvas.width = state.profile.width;
    canvas.height = state.profile.height;
    image = context.createImageData(state.profile.width, state.profile.height, { colorSpace: "srgb" });
    pixels = image.data;
    clearCanvas();
    setStatus(state.profile.mediaSupported
      ? "NTSC selected. Choose a local .a78 file to begin."
      : "PAL selected. Battery saves are unavailable for PAL. Choose a local .a78 file to begin.");
    updateControls();
    fileInput.focus();
    return true;
  }

  function onProfileChange() {
    const requestedIndex = Number(profileSelect.value);
    const currentIndex = state.profile?.index ?? Module._lfweb_selected_profile_index();
    if (state.started && !state.stopped) {
      profileSelect.value = String(currentIndex);
      updateControls();
      return false;
    }
    return switchProfile(requestedIndex);
  }

  async function onFileChange() {
    const generation = state.generation;
    state.selections += 1;
    const selected = fileInput.files && fileInput.files.length === 1
      ? fileInput.files[0]
      : null;
    state.lastSelection = "pending";
    state.profileValidated = false;
    state.fileReadPending = true;
    setStatus("Checking file…");
    updateControls();

    const finishRead = () => {
      if (generation !== state.generation) return;
      state.fileReadPending = false;
      updateControls();
    };

    // The profile gate intentionally precedes even reading File.size.
    if (!profileMatches()) {
      state.lastSelection = "profile-refused";
      resetRejectedSelection(FILE_ERROR);
      finishRead();
      return;
    }
    const profileQueriesAfterSelectionGate = Module._lfweb_profile_query_count();
    state.profileQueriesAfterSelectionGate.push(profileQueriesAfterSelectionGate);
    if (!selected) {
      state.lastSelection = "empty";
      resetRejectedSelection(FILE_ERROR);
      finishRead();
      return;
    }
    if (selected.size === 0) {
      state.lastSelection = "empty";
      resetRejectedSelection(FILE_ERROR);
      finishRead();
      return;
    }
    const maxContentBytes = state.profile?.maxContentBytes;
    if (!Number.isSafeInteger(maxContentBytes) || selected.size > maxContentBytes) {
      state.lastSelection = "oversized";
      resetRejectedSelection(FILE_ERROR);
      finishRead();
      return;
    }

    try {
      const readGate = state.nextFileReadGate;
      state.nextFileReadGate = null;
      if (readGate) await new Promise(resolve => {
        state.activeFileReadRelease = resolve;
      });
      if (generation !== state.generation) return;
      state.activeFileReadRelease = null;
      const profileQueriesBeforeRead = Module._lfweb_profile_query_count();
      if (state.reads === 0) {
        state.firstReadProfileQueriesBefore = profileQueriesBeforeRead;
        state.firstReadCountBefore = state.reads;
        state.firstReadProfileGateBefore =
          profileQueriesBeforeRead === profileQueriesAfterSelectionGate;
      }
      state.profileQueriesBeforeReads.push(profileQueriesBeforeRead);
      state.profileGateBeforeReads.push(
        profileQueriesBeforeRead === profileQueriesAfterSelectionGate,
      );
      state.reads += 1;
      const bytes = new Uint8Array(await selected.arrayBuffer());
      if (generation !== state.generation) return;
      if (!profileMatches() || !state.profile ||
          bytes.length === 0 || bytes.length > state.profile.maxContentBytes) {
        state.lastSelection = "size-changed";
        resetRejectedSelection(FILE_ERROR);
        finishRead();
        return;
      }
      if (Module.HEAPU8.buffer.byteLength === 0) {
        state.lastSelection = "consumer-unavailable";
        resetRejectedSelection(FILE_ERROR);
        finishRead();
        return;
      }
      Module.HEAPU8.set(bytes, Module._lfweb_content_buffer());
      state.wasmCopies += 1;
      state.loadStatus = Module._lfweb_load_buffer(bytes.length);
      state.lastLoadAccepted = Module._lfweb_content_loaded() === 1;
      if (!state.lastLoadAccepted || state.loadStatus !== 0) {
        state.lastSelection = "load-refused";
        resetRejectedSelection(FILE_ERROR);
        finishRead();
        return;
      }
      state.guestAlive = true;
      state.lastSelection = "loaded";
      resetSessionMetrics();
      state.started = false;
      state.paused = false;
      state.stopped = false;
      state.runtimeError = false;
      try {
        await prepareBatteryRestore(bytes, generation);
      } catch {
        if (generation !== state.generation) return;
        state.save.store = null;
        state.persistenceBlocked = false;
        if (state.profile?.mediaSupported) {
          setSaveStatus("unavailable", "File ready. Battery saves are unavailable; this session will not persist.");
          if (Module._lfweb_copy_media() === 0) state.mediaGeneration = mediaGeneration();
        } else {
          state.mediaGeneration = null;
          setSaveStatus("unavailable", "Battery saves are unavailable for PAL.");
        }
      }
      if (generation !== state.generation) return;
      clearCanvas();
      if (state.save.status === "ready") {
        setStatus("File ready. No saved battery data found. Select Start session.");
      }
      finishRead();
    } catch {
      if (generation !== state.generation) return;
      state.lastSelection = "read-failed";
      resetRejectedSelection(FILE_ERROR);
      finishRead();
    }
  }

  function report() {
    return {
      ready: state.ready,
      profile_first: state.profileValidated,
      active_profile_id: state.profile?.profileId ?? null,
      active_configuration_id: state.profile?.configurationId ?? null,
      active_video_width: state.profile?.width ?? null,
      active_video_height: state.profile?.height ?? null,
      active_frame_rate_numerator: state.profile?.frameRateNumerator ?? null,
      active_frame_rate_denominator: state.profile?.frameRateDenominator ?? null,
      active_audio_rate: state.profile
        ? state.profile.audioRateNumerator / state.profile.audioRateDenominator
        : null,
      active_audio_max_samples: state.profile?.maxAudioSamples ?? null,
      active_input_mask: state.profile?.inputMask ?? null,
      active_media_supported: state.profile?.mediaSupported ?? false,
      selections: state.selections,
      last_selection: state.lastSelection,
      reads: state.reads,
      wasm_copy_count: state.wasmCopies,
      media_copy_calls: state.mediaCopyCalls,
      media_copy_failures: state.mediaCopyFailures,
      media_copy_bytes: state.mediaCopyBytes,
      media_copy_duration_total_ms: state.mediaCopyDurationTotalMs,
      media_copy_duration_max_ms: state.mediaCopyDurationMaxMs,
      battery_save_status: state.save.status,
      battery_save_acknowledged_revision: state.save.acknowledgedRevision,
      battery_save_present: state.save.recordPresent,
      battery_save_write_in_flight: state.save.writeInFlight,
      battery_save_delete_in_flight: state.save.deleteInFlight,
      battery_save_queued: state.save.queuedPayload !== null,
      media_extent_bytes: state.mediaExtentBytes,
      media_identity_valid: state.mediaIdentityValid,
      first_read_profile_queries_before: state.firstReadProfileQueriesBefore,
      first_read_count_before: state.firstReadCountBefore,
      first_read_profile_gate_before: state.firstReadProfileGateBefore,
      profile_queries_before_reads: [...state.profileQueriesBeforeReads],
      profile_gate_before_reads: [...state.profileGateBeforeReads],
      profile_queries_after_selection_gate: [...state.profileQueriesAfterSelectionGate],
      initialize_profile_queries: state.initializeProfileQueries,
      profile_validation_failure: state.profileValidationFailure,
      profile_queries: Module._lfweb_profile_query_count(),
      copies: Module._lfweb_content_copy_count(),
      loads: Module._lfweb_load_call_count(),
      advances: Module._lfweb_advance_call_count(),
      progress: Module._lfweb_progress(),
      input_buttons: state.inputButtons,
      input_samples: [...state.inputSamples],
      input_transition_calls: Module._lfweb_input_transition_count(),
      audio_frames_produced: state.audioFramesProduced,
      audio_oracle_frames_verified: state.audioOracleFramesVerified,
      audio_oracle_frames_expected: state.profile?.index === 1
        ? ORACLE_AUDIO_SAMPLE_COUNTS_PAL.length
        : ORACLE_AUDIO_SAMPLE_COUNTS_NTSC.length,
      audio_oracle_last_valid: state.audioOracleLastValid,
      audio_buffer_history: [...state.audioBufferHistory],
      audio_queue_frames: state.audioQueue.length,
      audio_queue_samples: audioQueueSamples(),
      audio_queue_peak_frames: state.audioQueuePeakFrames,
      audio_queue_peak_samples: state.audioQueuePeakSamples,
      audio_sources_stopped: state.audioSourcesStopped,
      last_load_status: state.loadStatus,
      last_load_accepted: state.lastLoadAccepted,
      content_loaded: Module._lfweb_content_loaded() === 1,
      instance_created: Module._lfweb_instance_create_count() > 0,
      destroy_calls: Module._lfweb_destroy_call_count(),
      trusted_start: state.trustedStart,
      user_activation: state.userActivation,
      start_attempts: state.startAttempts,
      audio_rate: state.audioRate,
      audio_graph_rms: state.audioRms,
      audio_context_state: state.audioContext ? state.audioContext.state : "none",
      audio_resume_pending: state.audioResumePending,
      audio_context_creations: state.audioContextsCreated,
      audio_active: state.activeAudio,
      stale_callback_captured: state.staleCallbackCaptured,
      stale_callback_invoked: state.staleCallbackInvoked,
      frame_callback_pending: state.pendingFrameCallback !== null,
      started: state.started,
      paused: state.paused,
      stopped: state.stopped,
      file_read_pending: state.fileReadPending,
      runtime_error: state.runtimeError,
      visibility_state: document.visibilityState,
      document_hidden: document.hidden,
      visibility_events: [...state.visibilityEvents],
      lifecycle: [...state.lifecycle]
    };
  }

  function rawFrame() {
    const pixelCount = state.profile ? state.profile.width * state.profile.height : 0;
    const pointer = Module._lfweb_video_buffer();
    return Array.from(Module.HEAPU8.subarray(pointer, pointer + pixelCount));
  }

  function canvasPixels() {
    return Array.from(context.getImageData(0, 0, canvas.width, canvas.height).data);
  }

  function canvasBlank() {
    const rgba = context.getImageData(0, 0, canvas.width, canvas.height).data;
    const backgroundAlpha = rgba[3];
    if (backgroundAlpha !== 0 && backgroundAlpha !== 255) return false;
    for (let at = 0; at < rgba.length; at += 4) {
      if (rgba[at] !== 0 || rgba[at + 1] !== 0 || rgba[at + 2] !== 0 ||
          rgba[at + 3] !== backgroundAlpha) {
        return false;
      }
    }
    return true;
  }

  function fixtureBytes() {
    const length = Module._lfweb_fixture_size();
    const pointer = Module._lfweb_fixture_buffer();
    return Array.from(Module.HEAPU8.subarray(pointer, pointer + length));
  }

  function applyInput(buttons) {
    if (!state.started || state.stopped || (state.paused && buttons !== 0) ||
        state.inputButtons === buttons) return;
    const status = Module._lfweb_set_input(buttons);
    if (status !== 0) throw new Error("public input transition failed");
    state.inputButtons = buttons;
  }

  function clearHeldInput() {
    heldKeys.clear();
    if (state.inputButtons !== 0) applyInput(0);
  }

  function heldButtonMask() {
    let buttons = 0;
    for (const key of heldKeys) buttons |= KEY_BUTTONS.get(key) ?? 0;
    const offeredMask = state.profile?.index === 1
      ? BROWSER_INPUT_MASK_PAL
      : BROWSER_INPUT_MASK_NTSC;
    return buttons & offeredMask & (state.profile?.inputMask ?? 0);
  }

  function createRationalFrameGate(profile = state.profile) {
    let nextDeadline = null;
    return {
      due(timestampMs) {
        if (!profile || !Number.isFinite(timestampMs) || timestampMs < 0) return false;
        const rateNumerator = BigInt(profile.frameRateNumerator);
        const frameStepScaledMicroseconds = BigInt(profile.frameRateDenominator) * 1000000n;
        const now = BigInt(Math.round(timestampMs * 1000)) * rateNumerator;
        if (nextDeadline === null) nextDeadline = now;
        if (now < nextDeadline) return false;
        // Carry the rational phase forward. If we missed deadlines, resume one interval
        // after this callback instead of running catch-up work.
        const followingDeadline = nextDeadline + frameStepScaledMicroseconds;
        nextDeadline = followingDeadline <= now
          ? now + frameStepScaledMicroseconds
          : followingDeadline;
        return true;
      },
    };
  }

  function schedulerProbe() {
    const gate = createRationalFrameGate();
    const timestamps = [0, 10, 17, 20, 34];
    const due = timestamps.map(timestamp => gate.due(timestamp));
    const displayGate = createRationalFrameGate(state.profile);
    let displayAdvances = 0;
    for (let index = 0; index <= 60; index += 1) {
      if (displayGate.due(index * 1000 / 60)) displayAdvances += 1;
    }
    const delayedGate = createRationalFrameGate(state.profile);
    const delayedOnce = delayedGate.due(0) && delayedGate.due(100);
    const delayedNext = delayedGate.due(100.01);
    let busy = false;
    let advances = 0;
    let active = 0;
    let maxConcurrent = 0;
    let reentrantRejected = false;
    const advance = () => {
      if (busy) {
        reentrantRejected = true;
        return;
      }
      busy = true;
      active += 1;
      maxConcurrent = Math.max(maxConcurrent, active);
      advances += 1;
      if (advances === 1) advance();
      active -= 1;
      busy = false;
    };
    for (const isDue of due) {
      if (isDue) advance();
    }
    return {
      due,
      sixty_hz_advances: displayAdvances,
      advances,
      maxConcurrent,
      delayed_once: delayedOnce,
      delayed_next_due: delayedNext,
      reentrant_rejected: reentrantRejected,
    };
  }

  function audioQueueSamples() {
    return state.audioQueue.reduce((total, entry) => total + entry.samples, 0);
  }

  function audioSampleCountMatches(frameIndex, sampleCount, generatedFixture = true) {
    const profile = state.profile;
    if (!profile || !Number.isInteger(sampleCount) || sampleCount <= 0 ||
        sampleCount > profile.maxAudioSamples) return false;
    const oracleCounts = profile.index === 1
      ? ORACLE_AUDIO_SAMPLE_COUNTS_PAL
      : ORACLE_AUDIO_SAMPLE_COUNTS_NTSC;
    if (generatedFixture && frameIndex < oracleCounts.length) {
      return sampleCount === oracleCounts[frameIndex];
    }
    return true;
  }

  function audioOracleRequired(frameIndex, generatedFixture = true) {
    const oracleCounts = state.profile?.index === 1
      ? ORACLE_AUDIO_SAMPLE_COUNTS_PAL
      : ORACLE_AUDIO_SAMPLE_COUNTS_NTSC;
    return generatedFixture && Number.isInteger(frameIndex) && frameIndex >= 0 &&
      frameIndex < oracleCounts.length;
  }

  function audioOracleProbe() {
    const oracleCounts = state.profile?.index === 1
      ? ORACLE_AUDIO_SAMPLE_COUNTS_PAL
      : ORACLE_AUDIO_SAMPLE_COUNTS_NTSC;
    const startupSamples = state.profile?.index === 1 ? 960 : 54;
    const maxSamples = state.profile?.maxAudioSamples ?? 801;
    return {
      oracle_frames_expected: oracleCounts.length,
      generated_first_frame_requires_oracle: audioOracleRequired(0),
      generated_last_frame_requires_oracle: audioOracleRequired(oracleCounts.length - 1),
      generated_following_frame_skips_oracle: !audioOracleRequired(oracleCounts.length),
      generic_first_frame_skips_oracle: !audioOracleRequired(0, false),
      startup_count_valid: audioSampleCountMatches(0, startupSamples),
      changed_startup_count_rejected: !audioSampleCountMatches(0, startupSamples + 1),
      steady_800_valid: audioSampleCountMatches(15, 800),
      steady_801_valid: audioSampleCountMatches(15, 801),
      changed_steady_count_rejected: !audioSampleCountMatches(15, maxSamples + 1),
      generic_first_54_valid: audioSampleCountMatches(0, 54, false),
      generic_first_800_valid: audioSampleCountMatches(0, 800, false),
      generic_first_801_valid: audioSampleCountMatches(0, maxSamples, false),
      generic_first_zero_rejected: !audioSampleCountMatches(0, 0, false),
      generic_first_overflow_rejected: !audioSampleCountMatches(0, maxSamples + 1, false),
    };
  }

  function refreshAudioQueueState() {
    const samples = audioQueueSamples();
    state.activeAudio = state.audioQueue.length > 0 &&
      state.audioContext?.state === "running";
    state.audioQueuePeakFrames = Math.max(state.audioQueuePeakFrames, state.audioQueue.length);
    state.audioQueuePeakSamples = Math.max(state.audioQueuePeakSamples, samples);
  }

  function retireAudioEntry(entry) {
    const index = state.audioQueue.indexOf(entry);
    if (index === -1) return;
    state.audioQueue.splice(index, 1);
    entry.retired = true;
    entry.source.onended = null;
    try { entry.source.stop(); } catch {}
    try { entry.source.disconnect(); } catch {}
    entry.source.buffer = null;
    state.audioSourcesStopped += 1;
    refreshAudioQueueState();
  }

  function retireAllAudio() {
    for (const entry of [...state.audioQueue]) retireAudioEntry(entry);
    state.nextAudioTime = state.audioContext?.currentTime ?? 0;
    state.activeAudio = false;
  }

  function captureAudioGraphActivity(audio) {
    if (!state.audioAnalyser || audio.state !== "running") return;
    const values = new Float32Array(state.audioAnalyser.fftSize);
    state.audioAnalyser.getFloatTimeDomainData(values);
    let sumSquares = 0;
    for (const value of values) sumSquares += value * value;
    state.audioRms = Math.max(state.audioRms, Math.sqrt(sumSquares / values.length));
  }

  function queuePublicAudio(audio) {
    const profile = state.profile;
    const sampleRate = profile
      ? profile.audioRateNumerator / profile.audioRateDenominator
      : 0;
    if (!profile || !audio || audio.state !== "running" || audio.sampleRate !== sampleRate) {
      throw new Error("audio context is not running at the profile rate");
    }
    const frameIndex = state.audioFramesProduced;
    const sampleCount = Module._lfweb_audio_sample_count();
    const generatedFixture = Module._lfweb_loaded_generated_fixture() === 1;
    if (!audioSampleCountMatches(frameIndex, sampleCount, generatedFixture)) {
      throw new Error("public PCM sample count violates the frozen oracle or profile bounds");
    }
    const oracleRequired = audioOracleRequired(frameIndex, generatedFixture);
    const oracleValid = Module._lfweb_audio_oracle_valid() === 1;
    if (oracleRequired && !oracleValid) {
      throw new Error("public PCM failed the independent Muhtari oracle");
    }
    if (!oracleRequired && oracleValid) {
      throw new Error("public PCM claimed oracle verification outside the frozen fixture frames");
    }
    state.audioOracleLastValid = oracleRequired && oracleValid;
    if (state.audioOracleLastValid) state.audioOracleFramesVerified += 1;
    state.audioFramesProduced += 1;

    const pointer = Module._lfweb_audio_buffer();
    const samples = Module.HEAP16.slice(pointer >>> 1, (pointer >>> 1) + sampleCount);
    const buffer = audio.createBuffer(profile.audioChannels, samples.length, sampleRate);
    if (buffer.sampleRate !== sampleRate || buffer.numberOfChannels !== profile.audioChannels ||
        buffer.length !== sampleCount) {
      throw new Error("browser created an AudioBuffer outside the profile format");
    }
    const channel = buffer.getChannelData(0);
    for (let index = 0; index < samples.length; index += 1) {
      channel[index] = samples[index] / 32768;
    }

    while (state.audioQueue.length >= 4 ||
        audioQueueSamples() + sampleCount > 4 * profile.maxAudioSamples) {
      retireAudioEntry(state.audioQueue[0]);
    }
    const source = audio.createBufferSource();
    source.buffer = buffer;
    source.loop = false;
    source.connect(state.audioAnalyser);
    const when = Math.max(audio.currentTime, state.nextAudioTime);
    const entry = { source, samples: sampleCount, when, retired: false };
    source.onended = () => {
      if (entry.retired) return;
      const index = state.audioQueue.indexOf(entry);
      if (index !== -1) state.audioQueue.splice(index, 1);
      entry.retired = true;
      source.onended = null;
      try { source.disconnect(); } catch {}
      source.buffer = null;
      refreshAudioQueueState();
    };
    state.audioQueue.push(entry);
    state.nextAudioTime = when + buffer.duration;
    state.audioRate = buffer.sampleRate;
    state.audioBufferHistory.push({
      sample_rate: buffer.sampleRate,
      channels: buffer.numberOfChannels,
      length: buffer.length,
    });
    if (state.audioBufferHistory.length > 64) state.audioBufferHistory.shift();
    if (state.nextAudioStartFailure) {
      state.nextAudioStartFailure = false;
      throw new Error("injected AudioBufferSource.start failure");
    }
    source.start(when);
    refreshAudioQueueState();
    captureAudioGraphActivity(audio);
  }

  function connectAudioGraph(audio) {
    if (state.audioAnalyser) return;
    const analyser = audio.createAnalyser();
    analyser.fftSize = 256;
    analyser.connect(audio.destination);
    state.audioAnalyser = analyser;
  }

  function advanceGuestFrame() {
    if (state.frameAdvancing || !state.started || state.paused || state.stopped ||
        !state.audioContext || state.audioContext.state !== "running") return false;
    if (!profileMatches() || !state.profile) throw new Error("selected profile is unavailable before guest advance");
    const profile = state.profile;
    if ((state.inputButtons & ~profile.inputMask) !== 0) {
      throw new Error("browser input exceeded the selected profile mask");
    }
    state.frameAdvancing = true;
    try {
      const before = Module._lfweb_progress();
      const status = Module._lfweb_advance_once(state.inputButtons);
      if (status !== 0 || Module._lfweb_output_valid() !== 1 ||
          Module._lfweb_progress() !== before + 1 ||
          Module._lfweb_last_sampled_buttons() !== state.inputButtons) {
        throw new Error("public guest frame failed validation");
      }
      if (profile.mediaSupported) {
        const mediaCopyStart = performance.now();
        const mediaStatus = Module._lfweb_copy_media();
        const mediaCopyDuration = performance.now() - mediaCopyStart;
        state.mediaCopyCalls += 1;
        state.mediaCopyDurationTotalMs += mediaCopyDuration;
        state.mediaCopyDurationMaxMs = Math.max(
          state.mediaCopyDurationMaxMs, mediaCopyDuration,
        );
        if (mediaStatus !== 0) {
          state.mediaCopyFailures += 1;
          throw new Error("public battery media copy failed");
        }
        const mediaExtent = Module._lfweb_media_extent();
        const mediaIdentityPointer = Module._lfweb_media_identity_buffer();
        const mediaIdentityValid = matchesBatteryMediaIdentity(mediaIdentityPointer);
        const nextMediaGeneration = mediaGeneration();
        const mediaChanged = state.mediaGeneration !== null &&
          state.mediaGeneration !== nextMediaGeneration;
        state.mediaCopyBytes += mediaExtent;
        state.mediaExtentBytes = mediaExtent;
        if (mediaChanged) state.mediaGenerationChanges += 1;
        state.mediaGeneration = nextMediaGeneration;
        state.mediaIdentityValid = mediaIdentityValid;
        if (mediaExtent !== 34816 || !mediaIdentityValid) {
          throw new Error("public battery media identity or extent failed validation");
        }
        if (mediaChanged) queueBatterySnapshot(Module._lfweb_media_buffer(), mediaExtent);
      }
      copyAndRenderFrame();
      queuePublicAudio(state.audioContext);
      state.inputSamples.push(Module._lfweb_last_sampled_buttons());
      if (state.inputSamples.length > 64) state.inputSamples.shift();
      return true;
    } finally {
      state.frameAdvancing = false;
    }
  }

  function scheduleGuestFrame(generation) {
    if (generation !== state.generation || state.paused || state.stopped || !state.started) return;
    const callback = timestamp => {
      if (generation !== state.generation || state.paused || state.stopped || !state.started) return;
      if (state.pendingFrameCallback === callback) state.pendingFrameCallback = null;
      try {
        if (state.nextRuntimeError) {
          state.nextRuntimeError = false;
          throw new Error("injected runtime failure");
        }
        if (state.frameGate.due(timestamp)) advanceGuestFrame();
        captureAudioGraphActivity(state.audioContext);
        scheduleGuestFrame(generation);
      } catch {
        state.runtimeError = true;
        pauseGuestLoop();
        clearHeldInput();
        retireAllAudio();
        if (!document.hidden) setStatus(RUNTIME_ERROR);
        updateControls();
      }
    };
    state.pendingFrameCallback = callback;
    state.frameHandle = requestAnimationFrame(callback);
  }

  function beginGuestLoop() {
    state.frameGate = createRationalFrameGate(state.profile);
    state.paused = false;
    state.generation += 1;
    scheduleGuestFrame(state.generation);
  }

  function pauseGuestLoop() {
    state.generation += 1;
    if (state.frameHandle !== null) cancelAnimationFrame(state.frameHandle);
    state.frameHandle = null;
    state.pendingFrameCallback = null;
    state.paused = true;
  }

  function captureNextFrameCallback() {
    if (!state.started || state.paused || state.stopped ||
        typeof state.pendingFrameCallback !== "function") {
      return false;
    }
    state.capturedStaleFrameCallback = state.pendingFrameCallback;
    state.staleCallbackCaptured = true;
    return true;
  }

  function invokeCapturedStaleFrameCallback() {
    const callback = state.capturedStaleFrameCallback;
    state.capturedStaleFrameCallback = null;
    state.staleCallbackInvoked = callback !== null;
    if (callback) callback(performance.now());
  }

  function stopSession() {
    if (state.stopped) return false;

    // Invalidate callbacks before cancelling them or releasing anything they could use.
    state.generation += 1;
    if (state.frameHandle !== null) cancelAnimationFrame(state.frameHandle);
    state.frameHandle = null;
    state.pendingFrameCallback = null;
    state.paused = true;

    clearHeldInput();
    retireAllAudio();
    if (state.audioAnalyser) {
      try { state.audioAnalyser.disconnect(); } catch {}
      state.audioAnalyser = null;
    }

    state.started = false;
    state.frameGate = null;
    state.runtimeError = false;
    if (state.audioContext && state.audioContext.state === "running") {
      void state.audioContext.suspend();
    }

    if (Module._lfweb_destroy() !== 1) {
      state.runtimeError = true;
      setStatus(RUNTIME_ERROR);
      updateControls();
      return false;
    }

    state.guestAlive = false;
    state.stopped = true;
    state.lastLoadAccepted = false;
    clearCanvas();
    fileInput.value = "";
    setStatus("Session stopped. In-memory battery changes were discarded. Choose the A78 file again to start a new session.");
    updateControls();
    fileInput.focus();
    return true;
  }

  function observeAudioState(audio) {
    audio.addEventListener("statechange", () => {
      if (state.audioContext !== audio) return;
      if (audio.state === "running") {
        state.audioResumePending = false;
        return;
      }
      if (!state.started || state.paused || state.stopped || state.audioResumePending) return;
      const wasAdvancing = !state.paused;
      pauseGuestLoop();
      clearHeldInput();
      retireAllAudio();
      if (wasAdvancing) state.lifecycle.push("audio-interrupted");
      if (!document.hidden) {
        setStatus("Audio was interrupted. Select Resume session to restart audio and continue.");
        updateControls();
      }
    });
  }

  async function onStart(event, allowNonPersistentStart = false) {
    let generation = state.generation;
    let attemptAudio = null;
    state.startAttempts += 1;
    const startingWithoutSaving = allowNonPersistentStart && state.persistenceBlocked;
    const resumingWithoutSaving = state.runningWithoutSaving && state.started && state.paused;
    if (!profileMatches() || !state.profile || !event.isTrusted || !navigator.userActivation?.isActive ||
        !state.lastLoadAccepted || (state.persistenceBlocked && !startingWithoutSaving && !resumingWithoutSaving) || state.stopped) {
      setStatus("Select a valid game before starting a session.");
      return;
    }
    const wasStarted = state.started;
    if (!wasStarted) state.runningWithoutSaving = startingWithoutSaving;
    state.trustedStart = event.isTrusted;
    state.userActivation = navigator.userActivation.isActive;
    startButton.disabled = true;
    startButton.textContent = "Start session";
    try {
      let audio = state.audioContext;
      if (!audio || audio.state === "closed") {
        audio = new AudioContext({ sampleRate: 48000 });
        state.audioContext = audio;
        state.audioContextsCreated += 1;
        observeAudioState(audio);
      }
      attemptAudio = audio;
      state.audioResumePending = true;
      let resume;
      if (state.nextAudioResumeFailure) {
        state.nextAudioResumeFailure = false;
        resume = Promise.reject(new Error("injected AudioContext.resume failure"));
      } else {
        resume = audio.resume();
      }
      const sampleRate = state.profile.audioRateNumerator / state.profile.audioRateDenominator;
      if (audio.sampleRate !== sampleRate) throw new Error("audio context rate differs from the profile");
      await resume;
      if (generation !== state.generation) {
        try { await audio.suspend(); } catch {}
        return;
      }
      if (state.audioContext !== audio) {
        try { await audio.suspend(); } catch {}
        return;
      }
      state.audioResumePending = false;
      if (audio.state !== "running") throw new Error("audio context did not enter running state");
      connectAudioGraph(audio);
      if (!state.started) {
        state.started = true;
        state.paused = false;
        state.stopped = false;
        beginGuestLoop();
        generation = state.generation;
        if (!advanceGuestFrame()) throw new Error("public guest advance failed");
        state.lifecycle.push("started");
      } else if (state.paused) {
        beginGuestLoop();
        generation = state.generation;
        state.lifecycle.push("resumed");
      }
      updateControls();
      canvas.focus();
      if (state.runningWithoutSaving) setStatus("Running without battery saving.");
      else if (state.save.writeInFlight) setStatus("Running. Battery save is in progress.");
      else setStatus("Running.");
    } catch {
      if (generation !== state.generation) {
        if (attemptAudio && attemptAudio.state === "running") {
          try { await attemptAudio.suspend(); } catch {}
        }
        return;
      }
      state.audioResumePending = false;
      pauseGuestLoop();
      generation = state.generation;
      clearHeldInput();
      state.started = wasStarted;
      state.paused = wasStarted;
      retireAllAudio();
      if (state.audioContext && state.audioContext.state === "running") {
        try { await state.audioContext.suspend(); } catch {}
        if (generation !== state.generation) return;
      }
      state.lifecycle.push(wasStarted ? "resume-failed" : "start-failed");
      setStatus(wasStarted ? RESUME_ERROR : START_ERROR);
      updateControls();
    }
  }

  function onPause() {
    if (!state.started || state.paused || state.stopped || state.runtimeError) return;
    pauseGuestLoop();
    clearHeldInput();
    retireAllAudio();
    if (state.audioContext && state.audioContext.state === "running") {
      void state.audioContext.suspend();
    }
    setStatus("Paused. Select Resume session to continue.");
    updateControls();
  }

  function onVisibilityChange() {
    state.visibilityEvents.push(document.visibilityState);
    state.lifecycle.push(document.hidden ? "hidden" : "visible");
    if (document.hidden && state.started) {
      pauseGuestLoop();
      clearHeldInput();
      retireAllAudio();
      if (state.audioContext && state.audioContext.state === "running") {
        void state.audioContext.suspend();
      }
      setStatus("Session paused because this page was hidden. Return and select Resume session to continue.");
      updateControls();
    } else if (!document.hidden && state.started && state.paused) {
      setStatus("Paused. Select Resume session to continue.");
      updateControls();
    }
  }

  function onPageHide(event) {
    state.lifecycle.push(event.persisted ? "pagehide-persisted" : "pagehide");
    pauseGuestLoop();
    clearHeldInput();
    retireAllAudio();
    if (state.audioContext && state.audioContext.state === "running") {
      void state.audioContext.suspend();
    }
  }

  function onPageShow(event) {
    state.lifecycle.push(event.persisted ? "pageshow-persisted" : "pageshow");
    if (event.persisted && state.started) {
      state.paused = true;
      setStatus("Paused. Select Resume session to continue.");
      updateControls();
    }
  }

  document.addEventListener("visibilitychange", onVisibilityChange);
  window.addEventListener("pagehide", onPageHide);
  window.addEventListener("pageshow", onPageShow);
  fileInput.addEventListener("change", () => { void onFileChange(); });
  profileSelect.addEventListener("change", onProfileChange);
  startButton.addEventListener("click", event => { void onStart(event); });
  startWithoutSavingButton.addEventListener("click", event => { void onStart(event, true); });
  pauseButton.addEventListener("click", onPause);
  stopButton.addEventListener("click", stopSession);
  deleteSaveButton.addEventListener("click", () => { void deleteSelectedSave(); });
  canvas.addEventListener("blur", clearHeldInput);
  window.addEventListener("blur", clearHeldInput);
  canvas.addEventListener("keydown", event => {
    if (!KEY_BUTTONS.has(event.key)) return;
    event.preventDefault();
    if (event.repeat || heldKeys.has(event.key)) return;
    heldKeys.add(event.key);
    applyInput(heldButtonMask());
  });
  canvas.addEventListener("keyup", event => {
    if (KEY_BUTTONS.has(event.key)) {
      event.preventDefault();
      heldKeys.delete(event.key);
      applyInput(heldButtonMask());
    }
  });

  window.LibFuturoHost = {
    initialize() {
      if (!profileMatches()) throw new Error("the exact profile is unavailable");
      state.initializeProfileQueries = Module._lfweb_profile_query_count();
      state.ready = true;
      profileSelect.value = String(state.profile.index);
      state.profileValidated = false;
      updateControls();
    },
    report,
    holdNextFileRead() {
      if (state.nextFileReadGate || state.fileReadPending) return false;
      state.nextFileReadGate = { release: null };
      return true;
    },
    releaseFileRead() {
      const gate = state.nextFileReadGate;
      state.nextFileReadGate = null;
      const release = state.activeFileReadRelease;
      state.activeFileReadRelease = null;
      if (release) release();
      return gate !== null || release !== null;
    },
    failNextFrameForTest() {
      if (!state.started || state.paused || state.stopped) return false;
      state.nextRuntimeError = true;
      return true;
    },
    failNextAudioStartForTest() {
      state.nextAudioStartFailure = true;
      return true;
    },
    failNextAudioResumeForTest() {
      if (!state.started || !state.paused || !state.audioContext) return false;
      state.nextAudioResumeFailure = true;
      return true;
    },
    schedulerProbe,
    audioOracleProbe,
    audioContext: () => state.audioContext,
    rawFrame,
    canvasPixels,
    canvasBlank,
    fixtureBytes,
    captureNextFrameCallback,
    invokeCapturedStaleFrameCallback,
    stopSession
  };
})();
