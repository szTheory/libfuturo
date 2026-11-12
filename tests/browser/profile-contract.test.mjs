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
const paletteNotice = readFileSync(path.join(root, "tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md"), "utf8");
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
  assert.equal(paletteOracle.release, "Muhtari v0.12.0");
  assert.equal(paletteOracle.source_revision, "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a");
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
  assertContains(paletteNotice, /363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/,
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
    /libfuturo_web_PROFILE_IDS[\s\S]*?muhtari-ntsc-v2;muhtari-pal-v1/,
    "installed package must export both ordered profile IDs");
  assertContains(packageCmake,
    /libfuturo_web_CONFIGURATION_IDS[\s\S]*?muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default/,
    "installed package must export both ordered configurations");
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
