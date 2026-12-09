import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import test from "node:test";
import { validateMacPlayerEvidence, REQUIRED_SCENARIOS } from "./mac-player-evidence.mjs";

const ASSETS = ["index.html", "player.mjs", "player.css", "player-wasm.mjs", "player-wasm.wasm", "NOTICE-palette.md"];
const SDK_IMAGE = "emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894";
const sha = value => createHash("sha256").update(value).digest("hex");
const clone = value => structuredClone(value);

function evidence() {
  const files = Object.fromEntries(ASSETS.map(name => [name, { bytes: name.length + 1, sha256: sha(name) }]));
  const build = {
    schema_version: 1, status: "mac-player-build-pass", run_id: "20261121T120000Z-1234",
    source: { revision: "a".repeat(40), tree: "b".repeat(40), snapshot_kind: "worktree-snapshot", checkout_head: "c".repeat(40) },
    host: { os: "macOS", architecture: "arm64", browser: "not-run", hardware: "not-run" },
    sdk: { image: SDK_IMAGE, requested_platform: "linux/amd64", resolved_platform: "linux/amd64", docker_daemon_platform: "linux/aarch64" },
    package: { core: "muhtari", version: "0.10.0", source_revision: "d5fd241e3f4d701d73867cc2e465c56a6fe6793d",
      api_revision: 7, abi_revision: 1, behavior_revision: 6, profile_id: "muhtari-ntsc-v1",
      configuration_id: "muhtari-ntsc-joystick-default", config_sha256: sha("config"),
      web_archive_sha256: sha("web"), core_archive_sha256: sha("core"), consumer_report_sha256: sha("consumer") },
    assets: { files },
  };
  const origin = "http://127.0.0.1:42917/";
  const assetMap = Object.fromEntries(ASSETS.map(name => [name, { ...files[name] }]));
  const browserAssetNames = ASSETS.filter(name => name !== "NOTICE-palette.md");
  const mimeFor = name => name.endsWith(".wasm") ? "application/wasm" : name.endsWith(".css") ? "text/css" :
    name.endsWith(".html") ? "text/html" : "text/javascript";
  const network = browserAssetNames.map(name => ({ url: new URL(name === "index.html" ? "/" : `/${name}`, origin).href,
    method: "GET", status: 200, mime: mimeFor(name) }));
  const servedBodyHashes = Object.fromEntries(ASSETS.map(name => [new URL(name === "index.html" ? "/" : `/${name}`, origin).href, files[name]]));
  const details = {
    server_assets_identity: { only_fixed_assets: true },
    runtime_ready: { audio_before_gesture: "inactive" },
    picker_admission_retry: { valid_retry: true, rejected: ["wrong.bin", "empty.a78", "malformed.a78", "oversized.a78"] },
    frame_audio_oracle: { dimensions: "320x242", first_partial_pcm_samples: 54, sample_rate: 48000, channels: 1,
      pcm_sha256: ["fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b",
        "2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e"] },
    keyboard_console_input: { focused_key_events: 8, shift_tab_unhandled: true,
      shift_tab_target: "select-console", forward_tab_unhandled: true },
    pause_visibility_resume_stop: { stop: { pending: 0 } },
    privacy_network_storage: { storage_calls: 0 },
    accessibility_layout: { at_320_css_pixels: { width: 320, scroll: 320 } },
    browser_zoom_200: { observed: true, ratio: 2, css_width: 320 },
    cleanup: { browser_processes_retired: true, browser_profile_removed: true, browser_home_removed: true,
      generated_fixtures_removed: true, browser_extraction_removed: true, prior_foreground_process_restored: true },
  };
  const browser = {
    schema_version: 1, status: "qualified", mode: "qualify", run_id: "20261121T120020Z-acde1234",
    build_run_id: build.run_id, build_report_sha256: sha(`${JSON.stringify(build, null, 2)}\n`), source: clone(build.source),
    package: clone(build.package),
    browser: { product: "Chrome for Testing", version_expected: "158.0.8127.36", revision: "1727472",
      binary_version: "Chrome/158.0.8127.36", archive_sha256: "b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2",
      requested_platform: "mac-arm64", visible: true, headless: false, launch_method: "pinned_binary_direct",
      keychain_mode: "mock" },
    origin, assets: assetMap,
    fixtures: { "controls.a78": { bytes: 16512, sha256: "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256" },
      "buttons.a78": { bytes: 1, sha256: sha("buttons") }, "reset.a78": { bytes: 1, sha256: sha("reset") },
      "select.a78": { bytes: 1, sha256: sha("select") }, "wrong.bin": { bytes: 1, sha256: sha("wrong") },
      "empty.a78": { bytes: 0, sha256: sha("empty") }, "malformed.a78": { bytes: 3, sha256: sha("bad") },
      "oversized.a78": { bytes: 1048705, sha256: sha("large") } },
    scenarios: REQUIRED_SCENARIOS.map(name => ({ name, status: "pass", details: clone(details[name]) })),
    observations: { network, served_body_hashes: servedBodyHashes, network_clean: true,
      audio: { physical_speaker_output: "not-observed" } },
    cleanup: clone(details.cleanup), hosted_ci: "not-claimed", hardware: "not-run", release: "not-run",
  };
  return { build, browser };
}

test("accepts the exact local API 7 native qualification row", () => {
  const { build, browser } = evidence();
  assert.deepEqual(validateMacPlayerEvidence("qualify", build, browser), { status: "qualified", scenarios: 10 });
});

test("accepts focused smoke as diagnostic evidence only", () => {
  const { build, browser } = evidence();
  browser.mode = "smoke";
  browser.status = "smoke-pass";
  browser.scenarios = ["server_assets_identity", "runtime_ready", "picker_admission_retry", "frame_audio_oracle", "smoke_cleanup"]
    .map(name => ({ name, status: "pass", details: {} }));
  assert.deepEqual(validateMacPlayerEvidence("smoke", build, browser), { status: "smoke-pass", scenarios: 5 });
  browser.mode = "qualify";
  assert.throws(() => validateMacPlayerEvidence("qualify", build, browser), /focused or incomplete/);
});

const mutations = [
  ["missing scenario", report => { report.scenarios.pop(); }],
  ["extra scenario", report => { report.scenarios.push({ name: "unplanned", status: "pass", details: {} }); }],
  ["duplicate scenario", report => { report.scenarios[1].name = report.scenarios[0].name; }],
  ["failed scenario", report => { report.scenarios[3].status = "fail"; }],
  ["stale source", report => { report.source.tree = "f".repeat(40); }],
  ["wrong API revision", report => { report.package.api_revision = 8; }],
  ["wrong browser digest", report => { report.browser.archive_sha256 = "0".repeat(64); }],
  ["system keychain mode", report => { report.browser.keychain_mode = "system"; }],
  ["wrong Wasm MIME", report => { report.observations.network.find(row => row.url.endsWith(".wasm")).mime = "application/octet-stream"; }],
  ["missing response MIME", report => { delete report.observations.network.find(row => row.url.endsWith(".wasm")).mime; }],
  ["missing cleanup", report => { report.cleanup.generated_fixtures_removed = false; }],
  ["missing prior foreground restoration", report => { report.cleanup.prior_foreground_process_restored = false; }],
  ["browser home remains", report => { report.cleanup.browser_home_removed = false; }],
  ["extra built asset", report => { report.assets.extra = { bytes: 1, sha256: sha("extra") }; }],
  ["unapproved network URL", report => { report.observations.network[0].url = "https://example.invalid/content.a78"; }],
  ["mismatched served bytes", report => { report.observations.served_body_hashes[report.observations.network[0].url].sha256 = "0".repeat(64); }],
  ["zoom was not observed", report => { report.scenarios.find(row => row.name === "browser_zoom_200").details.observed = false; }],
  ["missing Shift+Tab observation", report => {
    delete report.scenarios.find(row => row.name === "keyboard_console_input").details.shift_tab_unhandled;
  }],
  ["stale build fingerprint", report => { report.build_report_sha256 = "0".repeat(64); }],
];

for (const [name, mutate] of mutations) {
  test(`rejects ${name}`, () => {
    const { build, browser } = evidence();
    mutate(browser, build);
    assert.throws(() => validateMacPlayerEvidence("qualify", build, browser), /Mac player evidence rejected/);
  });
}

const buildMutations = [
  ["missing native host identity", build => { delete build.host; }],
  ["non-native host architecture", build => { build.host.architecture = "x86_64"; }],
  ["wrong pinned SDK image", build => { build.sdk.image = "emscripten/emsdk:latest"; }],
  ["wrong resolved SDK platform", build => { build.sdk.resolved_platform = "linux/arm64"; }],
];

for (const [name, mutate] of buildMutations) {
  test(`rejects ${name}`, () => {
    const { build, browser } = evidence();
    mutate(build);
    browser.build_report_sha256 = sha(`${JSON.stringify(build, null, 2)}\n`);
    assert.throws(() => validateMacPlayerEvidence("qualify", build, browser), /Mac player evidence rejected/);
  });
}
