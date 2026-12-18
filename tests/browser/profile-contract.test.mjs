import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import test from "node:test";

const root = process.cwd();
const html = readFileSync(path.join(root, "tests/web-consumer/consumer.html"), "utf8");
const consumer = readFileSync(path.join(root, "tests/web-consumer/consumer.c"), "utf8");
const consumerHost = readFileSync(path.join(root, "tests/web-consumer/consumer-host.js"), "utf8");
const consumerCmake = readFileSync(path.join(root, "tests/web-consumer/CMakeLists.txt"), "utf8");
const packageCmake = readFileSync(path.join(root, "tests/web-package/CMakeLists.txt"), "utf8");
const packageScript = readFileSync(path.join(root, "scripts/check-browser-package.sh"), "utf8");
const api7ConsumerRunner = readFileSync(path.join(root, "scripts/check-browser-api7-consumer.sh"), "utf8");
const worktreeScript = readFileSync(path.join(root, "scripts/check-browser-host-worktree.sh"), "utf8");
const rootCmake = readFileSync(path.join(root, "CMakeLists.txt"), "utf8");
const webConfigTemplate = readFileSync(path.join(root, "cmake/libfuturoWebConfig.cmake.in"), "utf8");
const api7Consumer = readFileSync(path.join(root, "tests/installed-consumer/muhtari_api7_web_consumer.c"), "utf8");
const api7ConsumerCmake = readFileSync(path.join(root, "tests/installed-consumer/api7-web-consumer/CMakeLists.txt"), "utf8");
const api7Fixture = readFileSync(path.join(root, "tests/installed-consumer/muhtari_web_fixture.h"), "utf8");
const api7ResetFixture = readFileSync(path.join(root, "tests/installed-consumer/muhtari_reset_fixture.h"), "utf8");
const paletteNotice = readFileSync(path.join(root, "src/macos-host/MUHTARI-PALETTE-NOTICES.md"), "utf8");
const paletteOracle = JSON.parse(readFileSync(
  path.join(root, "tests/browser/fixtures/muhtari-pal-v0.12.0-palette.json"), "utf8"));

function section(startMarker, endMarker) {
  const start = consumer.indexOf(startMarker);
  assert.notEqual(start, -1, `missing consumer section: ${startMarker}`);
  const end = consumer.indexOf(endMarker, start + startMarker.length);
  assert.notEqual(end, -1, `missing consumer section boundary: ${endMarker}`);
  return consumer.slice(start, end);
}

function assertContains(source, pattern, message) {
  assert.ok(pattern.test(source), message);
}

test("browser page presents a visible NTSC-default profile selector and PAL save notice", () => {
  assertContains(html, /<label for="profile-select">[^<]*profile[^<]*<\/label>/i,
    "the native profile selector must have an associated visible label");
  const selector = html.match(/<select\b[^>]*id="profile-select"[^>]*>([\s\S]*?)<\/select>/i);
  assert.ok(selector, "the profile choice must use a native select control");
  assertContains(selector[1], /<option value="0"[^>]*selected[^>]*>NTSC<\/option>/,
    "NTSC must be selected by default");
  assertContains(selector[1], /<option value="1"[^>]*>PAL<\/option>/,
    "PAL must be an explicit profile choice");
  assertContains(html, /id="pal-save-unavailable"[^>]*>[\s\S]*?battery saves are unavailable for PAL/i,
    "PAL save unavailability must be visible in the page");
});

test("PAL palette oracle pins the full released source table independently", () => {
  assert.equal(paletteOracle.release, "Muhtari v0.18.1");
  assert.equal(paletteOracle.source_revision, "a051a3b3e3da1464c92d1e8084465411cb1f228d");
  assert.equal(paletteOracle.source_path, "host/palette.c");
  assert.equal(paletteOracle.source_sha256,
    "d48f699211ee046cd3921894036686fe7f741b0c56e169d6ac4c97e3476b419b");
  assert.equal(paletteOracle.table, "palette_warm_pal");
  assert.equal(paletteOracle.rgb.length, 256);
  assert.ok(paletteOracle.rgb.every(value => Number.isInteger(value) && value >= 0 && value <= 0xffffff));
});

test("PAL palette attribution and both license notices ship with relocated artifacts", () => {
  assertContains(paletteNotice, /palette_warm_pal/,
    "the notice identifies the copied PAL table");
  assertContains(paletteNotice, /a051a3b3e3da1464c92d1e8084465411cb1f228d/,
    "the notice pins the released Muhtari source revision");
  assertContains(paletteNotice, /d48f699211ee046cd3921894036686fe7f741b0c56e169d6ac4c97e3476b419b/,
    "the notice records the exact source-file digest");
  assertContains(paletteNotice, /7800-devtools\/a7800/,
    "the notice retains the palette source attribution");
  assertContains(paletteNotice, /## MIT License[\s\S]*## BSD 3-Clause License/,
    "both complete license texts remain present");
  assertContains(paletteNotice, /not calibrated Atari hardware or CRT output/,
    "the notice keeps the color approximation limit");
  assertContains(consumerCmake, /MUHTARI-PALETTE-NOTICES\.md/,
    "the existing relocation path includes the expanded notice");
});

test("selected profile query rejects unsupported selectors and exposes the validated descriptor", () => {
  assertContains(consumer,
    /EMSCRIPTEN_KEEPALIVE\s+int\s+lfweb_select_profile\s*\(\s*uint32_t\s+\w+\s*\)/,
    "the installed consumer must export numeric NTSC/PAL selection");
  assertContains(consumer, /muhtari-ntsc-v2/, "NTSC profile must remain selectable");
  assertContains(consumer, /muhtari-ntsc-battery-diagnostic/, "NTSC battery configuration must remain selectable");
  assertContains(consumer, /muhtari-pal-v1/, "PAL profile must be selectable");
  assertContains(consumer, /muhtari-pal-joystick-default/, "PAL configuration must be selectable");
  assertContains(consumer, /lf_get_profile\s*\(/, "the selected descriptor must come from the public profile API");
  assertContains(consumer, /lf_get_capability\s*\(/, "selected capabilities must come from the public API");
  assertContains(consumer, /LF_CAP_IN_MEMORY_MEDIA_COPY/, "media availability must be queried");
  assertContains(consumer, /LF_CAP_SNAPSHOT/, "snapshot availability must be checked");
  assertContains(consumer, /lfweb_profile_id\s*\(/, "validated profile identity must be exposed");
  assertContains(consumer, /lfweb_configuration_id\s*\(/, "validated configuration identity must be exposed");
});

test("NTSC core snapshot capability stays distinct from browser snapshot support", () => {
  const descriptor = section("static int selected_descriptor_matches(",
    "static int query_profile_descriptor(");
  assertContains(descriptor,
    /return \*media_supported != 0 && \*snapshot_supported != 0;/,
    "the exact NTSC core descriptor must retain its advertised snapshot capability");
  assertContains(descriptor,
    /return \*media_supported == 0 && \*snapshot_supported == 0;/,
    "the PAL core descriptor must not advertise media or snapshot capability");
  assertContains(consumerHost, /coreSnapshotSupported:\s*true/,
    "the browser host's internal NTSC contract must match the selected core descriptor");
  assertContains(consumerHost, /coreSnapshotSupported:\s*false/,
    "the browser host's internal PAL contract must match the selected core descriptor");
  assertContains(consumerHost,
    /coreSnapshotSupported:\s*Module\._lfweb_profile_snapshot_supported\(\) === 1/,
    "the host must compare the core capability without implementing browser snapshots");
});

test("active profile bounds drive storage, result validation, and controller input", () => {
  assertContains(consumer, /LFWEB_MAX_VIDEO_HEIGHT\s+292U/, "video storage must fit the PAL raster");
  assertContains(consumer, /LFWEB_MAX_AUDIO_SAMPLES\s+962U/, "audio storage must fit the PAL maximum");
  assertContains(consumer, /g_video\s*\[\s*LFWEB_MAX_VIDEO_BYTES\s*\]/, "video storage must use maximum capacity");
  assertContains(consumer, /lf_muhtari_pal_oracle_pcm_matches\s*\(/, "fixture PAL PCM must use the release-bound oracle");
  const advance = section("EMSCRIPTEN_KEEPALIVE int lfweb_advance_once",
    "EMSCRIPTEN_KEEPALIVE int lfweb_set_input");
  assertContains(advance, /g_selected_profile\.video_height/, "video height must follow the selected descriptor");
  assertContains(advance, /g_selected_profile\.max_audio_samples_per_call/, "audio bounds must follow the selected descriptor");
  assertContains(advance, /g_selected_profile\.min_video_stride_bytes/, "video stride must follow the selected descriptor");
  assertContains(advance, /buttons\s*&\s*~g_selected_profile\.input_mask/,
    "advance input must stay within the public selected mask");
  const input = section("EMSCRIPTEN_KEEPALIVE int lfweb_set_input",
    "EMSCRIPTEN_KEEPALIVE int lfweb_output_valid");
  assertContains(input, /g_selected_profile\.input_mask/, "input validation must use the public selected mask");
});

test("PAL media refusal precedes public calls and exposes sanitized API counters", () => {
  const copy = section("EMSCRIPTEN_KEEPALIVE int lfweb_copy_media",
    "EMSCRIPTEN_KEEPALIVE int lfweb_import_media");
  const copyGate = copy.indexOf("g_selected_media_supported");
  const copyCall = copy.indexOf("lf_copy_media(");
  assert.ok(copyGate >= 0 && copyGate < copyCall,
    "unsupported media must be refused before lf_copy_media");
  assertContains(copy, /g_media_copy_api_calls\s*\+=\s*1U/, "public media copy calls need an observable count");

  const importAndBuffer = section("EMSCRIPTEN_KEEPALIVE int lfweb_import_media",
    "EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_media_buffer");
  const importGate = importAndBuffer.indexOf("g_selected_media_supported");
  const importCall = importAndBuffer.indexOf("lf_import_media(");
  assert.ok(importGate >= 0 && importGate < importCall,
    "unsupported media must be refused before lf_import_media");
  assertContains(importAndBuffer, /g_media_import_api_calls\s*\+=\s*1U/, "public media import calls need an observable count");
  assertContains(consumer, /lfweb_media_copy_api_call_count\s*\(/, "copy API count must be exposed");
  assertContains(consumer, /lfweb_media_import_api_call_count\s*\(/, "import API count must be exposed");
});

test("installed identity names both ordered pairs and stages the PAL oracle", () => {
  assertContains(packageCmake,
    /set\(_expected_profiles "muhtari-ntsc-v2;muhtari-pal-v1"\)/,
    "API8 export validation must retain both ordered profile IDs");
  assertContains(packageCmake,
    /set\(_expected_configurations[\s\S]*?muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default/,
    "API8 export validation must retain both ordered configurations");
  assertContains(consumerCmake,
    /libfuturo_web_PROFILE_IDS[\s\S]*?muhtari-ntsc-v2;muhtari-pal-v1/,
    "consumer must verify both ordered profile IDs");
  assertContains(consumerCmake,
    /libfuturo_web_CONFIGURATION_IDS[\s\S]*?muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default/,
    "consumer must verify both ordered configurations");
  assertContains(consumer,
    /profile_configurations/,
    "positive installed identity must report both exact pairs");
  assertContains(consumer,
    /profile\.profile_id,\s*profile\.effective_configuration_id,\s*pal_profile\.profile_id,\s*pal_profile\.effective_configuration_id/,
    "the positive report must use both successfully queried public descriptors");
  assertContains(packageScript,
    /cp \/src\/tests\/installed-consumer\/muhtari_pal_oracle\.h/,
    "installed consumer build must stage the PAL oracle header");
});

test("API7 Web package has its own exact identity while API8 keeps both profiles", () => {
  assertContains(rootCmake,
    /The Muhtari browser core requires LIBFUTURO_ENABLE_MUHTARI=ON and API revision 7 or 8/,
    "the Web build must accept only the two pinned API revisions");
  assertContains(rootCmake,
    /set\(LIBFUTURO_WEB_PROFILE_IDS "muhtari-ntsc-v1"\)[\s\S]*?set\(LIBFUTURO_WEB_CONFIGURATION_IDS "muhtari-ntsc-joystick-default"\)/,
    "API7 must export only its joystick-default NTSC pair");
  assertContains(rootCmake,
    /set\(LIBFUTURO_WEB_PROFILE_IDS "muhtari-ntsc-v2;muhtari-pal-v1"\)[\s\S]*?muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default/,
    "API8 must retain its ordered NTSC/PAL profile set");
  assertContains(rootCmake,
    /profile=\$\{LIBFUTURO_WEB_DEFAULT_PROFILE_ID\}[\s\S]*?configuration=\$\{LIBFUTURO_WEB_DEFAULT_CONFIGURATION_ID\}/,
    "the package fingerprint must include the selected API profile and configuration");
  assertContains(webConfigTemplate,
    /set\(libfuturo_web_PROFILE_ID "@LIBFUTURO_WEB_PACKAGE_PROFILE_ID@"\)[\s\S]*?@LIBFUTURO_WEB_PACKAGE_CONFIGURATION_IDS@/,
    "installed metadata must be generated from the selected API contract");
  assertContains(packageCmake,
    /EXPECTED_WEB_API_REVISION STREQUAL "7"[\s\S]*?d5fd241e3f4d701d73867cc2e465c56a6fe6793d[\s\S]*?muhtari-ntsc-joystick-default/,
    "the export check must positively pin the API7 source and profile");
  assertContains(packageCmake,
    /EXPECTED_WEB_API_REVISION STREQUAL "8"[\s\S]*?a051a3b3e3da1464c92d1e8084465411cb1f228d[\s\S]*?muhtari-pal-joystick-default/,
    "the export check must preserve API8 source and PAL profile");
});

test("API7 relocated consumer verifies output, capabilities, inputs, and mismatches", () => {
  assertContains(api7Fixture,
    /generated-muhtari-a78-api7-v1[\s\S]*?783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256/,
    "API7 must use the exact generated A78 fixture digest");
  for (const [pattern, message] of [
    [/api_revision == 7U[\s\S]*?behavior_revision == 6U/, "API and behavior revisions must match"],
    [/input_mask == UINT32_C\(0x0003F3F3\)/, "the full supported input mask must match"],
    [/min_video_stride_bytes == 320U[\s\S]*?max_audio_samples_per_call == 801U[\s\S]*?max_content_bytes == 1048704U/, "profile-reported output and content bounds must be exact"],
    [/LF_CAP_IN_MEMORY_MEDIA_COPY/, "battery-media support must be queried through the public capability API"],
    [/LF_CAP_SNAPSHOT/, "snapshot support must be queried through the public capability API"],
    [/LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES[\s\S]*?LF_MUHTARI_ORACLE_STEADY_FRAME_SAMPLES/, "first and steady output intervals must use the exact oracle"],
    [/lf_muhtari_two_button_oracle_cases/, "the generated guest must cover all two-button input combinations"],
    [/run_reset_guest_diagnostic[\s\S]*?0x36[\s\S]*?0x72[\s\S]*?0x36/, "Reset must change guest-visible output and recover after release"],
    [/run_select_guest_diagnostic[\s\S]*?lf_muhtari_select_oracle_case_at/, "Select must use a guest-visible output oracle"],
    [/generated guest-visible Reset D0 output oracle failed/, "Reset failures must identify the Reset oracle"],
    [/generated guest-visible Select D1 output oracle failed/, "Select failures must identify the Select oracle"],
    [/live_session_continued=pass/, "configuration refusal must preserve the active guest session"],
  ]) assertContains(api7Consumer, pattern, message);
  assertContains(api7ResetFixture,
    /SWCHB D0[\s\S]*?AND #\$01[\s\S]*?0x72[\s\S]*?0x36/,
    "Reset fixture must read the guest switch pin and render distinct asserted/released states");
  assertContains(api7ConsumerCmake,
    /set\(libfuturo_web_DIR[\s\S]*?EXPECTED_INSTALL_PREFIX[\s\S]*?find_package\(libfuturo_web 0\.4\.0 EXACT CONFIG REQUIRED NO_DEFAULT_PATH/,
    "consumer must resolve only the relocated package prefix");
  assertContains(api7ConsumerCmake,
    /message\(FATAL_ERROR "installed browser package identity mismatch"\)/,
    "cross-version package metadata must fail configuration");
  assertContains(packageScript,
    /--api7-package-only[\s\S]*?WEB_API_REVISION=7[\s\S]*?LIBFUTURO_MUHTARI_API_REVISION=\$WEB_API_REVISION/,
    "the API7-only route must force the pinned API revision");
  assertContains(api7ConsumerRunner,
    /runner-observations\.json[\s\S]*?evidence_scope: runner\.kind \+ [\s\S]*?source snapshot; API7 package\/consumer only/,
    "API7 evidence must use the observed runner and source snapshot kind");
  assertContains(packageScript,
    /API7_PACKAGE_ONLY[\s\S]*?check-browser-api7-consumer\.sh/,
    "API7 consumer must run after package creation through its isolated runner");
  assertContains(api7ConsumerRunner,
    /target=\/relocated,readonly[\s\S]*?target=\/consumer-source,readonly[\s\S]*?target=\/consumer-build[\s\S]*?target=\/consumer-output/,
    "the isolated consumer receives only the relocated package, copied sources, its own build, and evidence");
  assert.doesNotMatch(api7ConsumerRunner,
    /target=\/(?:src|work)(?:[,/]|$)/,
    "the isolated consumer container must not mount checkout, package build, or staging paths");
  assert.ok(api7ConsumerRunner.includes("/src(/| )") &&
    api7ConsumerRunner.includes("/proc/self/mountinfo"),
  "the consumer run must verify that the checkout path is not mounted");
  assertContains(api7ConsumerRunner,
    /find \/src -mindepth 1 -maxdepth 1[\s\S]*?test ! -e \/work\/build[\s\S]*?test ! -e \/work\/stage/,
    "the consumer run must prove the checkout is not mounted or visible, and package-build/stage paths are absent");
  assertContains(api7ConsumerRunner,
    /checkout\/build\/staging denied; relocated headers only[\s\S]*?checkout_path:[\s\S]*?not-mounted[\s\S]*?package_build_path:[\s\S]*?not-mounted[\s\S]*?staging_path:[\s\S]*?not-mounted/,
    "the API7 report must encode the actual path-denial boundary");
  assert.ok(api7ConsumerRunner.includes('printf "%.0f\\n"') &&
    api7ConsumerRunner.includes('printf "%.6f\\n"') &&
    !api7ConsumerRunner.includes('printf "%.0f\\\\n"') &&
    !api7ConsumerRunner.includes('printf "%.6f\\\\n"'),
  "API7 timing commands must emit parseable newline-terminated numbers");
  assertContains(worktreeScript,
    /scripts\/check-browser-api7-consumer\.sh/,
    "the isolated snapshot route must include the dedicated API7 consumer runner");
  assertContains(worktreeScript,
    /api7-package[\s\S]*?muhtari_api7_web_consumer\.c[\s\S]*?muhtari_web_fixture\.h[\s\S]*?muhtari_reset_fixture\.h/,
    "the isolated snapshot route must include the new API7 consumer sources");
});
