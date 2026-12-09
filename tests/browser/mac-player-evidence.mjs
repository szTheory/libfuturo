import { createHash } from "node:crypto";
import { readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const EXPECTED_VERSION = "158.0.8127.36";
const EXPECTED_REVISION = "1727472";
const EXPECTED_ARCHIVE_SHA = "b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2";
const EXPECTED_SDK_IMAGE = "emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894";
const ASSET_NAMES = ["index.html", "player.mjs", "player.css", "player-wasm.mjs", "player-wasm.wasm", "NOTICE-palette.md"];
const FIXTURE_NAMES = ["controls.a78", "buttons.a78", "reset.a78", "select.a78", "wrong.bin", "empty.a78", "malformed.a78", "oversized.a78"];
export const REQUIRED_SCENARIOS = Object.freeze([
  "server_assets_identity", "runtime_ready", "picker_admission_retry", "frame_audio_oracle",
  "keyboard_console_input", "pause_visibility_resume_stop", "privacy_network_storage",
  "accessibility_layout", "browser_zoom_200", "cleanup",
]);

const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");
const fail = message => { throw new Error(`Mac player evidence rejected: ${message}`); };
const isObject = value => value !== null && typeof value === "object" && !Array.isArray(value);

export function validateMacPlayerEvidence(mode, build, browser) {
  if (mode !== "smoke" && mode !== "qualify") fail("mode must be smoke or qualify");
  if (!isObject(build) || build.status !== "mac-player-build-pass" || build.schema_version !== 1) fail("player build is missing or not a local pass");
  if (!isObject(browser) || browser.schema_version !== 1 || browser.mode !== mode) fail("browser report shape or mode is invalid");
  if (browser.status !== (mode === "smoke" ? "smoke-pass" : "qualified")) fail("focused or incomplete browser evidence cannot claim qualification");
  if (typeof browser.run_id !== "string" || browser.run_id.length < 12 || browser.run_id === build.run_id) fail("browser run identity is missing or reused");
  if (browser.build_run_id !== build.run_id || browser.build_report_sha256 !== sha256(Buffer.from(`${JSON.stringify(build, null, 2)}\n`))) {
    fail("browser report is not bound to the exact build report bytes");
  }
  if (!isObject(build.host) || build.host.os !== "macOS" || build.host.architecture !== "arm64") {
    fail("build host is not native macOS arm64");
  }
  if (!isObject(build.sdk) || build.sdk.image !== EXPECTED_SDK_IMAGE ||
      build.sdk.requested_platform !== "linux/amd64" || build.sdk.resolved_platform !== "linux/amd64" ||
      !/^linux\/[a-z0-9_]+$/.test(build.sdk.docker_daemon_platform ?? "")) {
    fail("build SDK image or resolved platform differs from the pinned tuple");
  }
  if (!isObject(build.source) || !isObject(browser.source) ||
      JSON.stringify(build.source) !== JSON.stringify(browser.source) ||
      !/^[0-9a-f]{40}$/.test(build.source.revision ?? "") ||
      !/^[0-9a-f]{40}$/.test(build.source.tree ?? "") ||
      !["committed-head", "worktree-snapshot"].includes(build.source.snapshot_kind)) {
    fail("source revision, tree or snapshot binding is invalid");
  }
  if (!isObject(build.package) || !isObject(browser.package) ||
      JSON.stringify(build.package) !== JSON.stringify(browser.package) ||
      build.package.core !== "muhtari" || build.package.version !== "0.10.0" ||
      build.package.source_revision !== "d5fd241e3f4d701d73867cc2e465c56a6fe6793d" ||
      build.package.api_revision !== 7 || build.package.abi_revision !== 1 ||
      build.package.behavior_revision !== 6 || build.package.profile_id !== "muhtari-ntsc-v1" ||
      build.package.configuration_id !== "muhtari-ntsc-joystick-default") {
    fail("installed package identity is not the selected API 7 tuple");
  }
  for (const key of ["config_sha256", "web_archive_sha256", "core_archive_sha256", "consumer_report_sha256"]) {
    if (!/^[0-9a-f]{64}$/.test(build.package[key] ?? "")) fail(`package ${key} is not digest-bound`);
  }
  const browserIdentity = browser.browser;
  if (!isObject(browserIdentity) || browserIdentity.product !== "Chrome for Testing" ||
      browserIdentity.binary_version !== `Chrome/${EXPECTED_VERSION}` ||
      browserIdentity.version_expected !== EXPECTED_VERSION || browserIdentity.revision !== EXPECTED_REVISION ||
      browserIdentity.archive_sha256 !== EXPECTED_ARCHIVE_SHA || browserIdentity.requested_platform !== "mac-arm64" ||
      browserIdentity.visible !== true || browserIdentity.headless !== false ||
      browserIdentity.launch_method !== "pinned_binary_direct" || browserIdentity.keychain_mode !== "mock") {
    fail("browser product, version, archive, architecture or visible mode differs from the pin");
  }
  const assetKeys = Object.keys(browser.assets ?? {}).sort();
  if (JSON.stringify(assetKeys) !== JSON.stringify([...ASSET_NAMES].sort())) fail("browser asset inventory is incomplete or contains extra files");
  for (const name of ASSET_NAMES) {
    const actual = browser.assets[name];
    const built = build.assets?.files?.[name];
    if (!isObject(actual) || !isObject(built) || actual.bytes !== built.bytes || actual.sha256 !== built.sha256 ||
        !Number.isInteger(actual.bytes) || !/^[0-9a-f]{64}$/.test(actual.sha256 ?? "")) {
      fail(`served asset identity differs from the built asset: ${name}`);
    }
  }
  let origin;
  try { origin = new URL(browser.origin); } catch { fail("browser origin is invalid"); }
  if (origin.protocol !== "http:" || origin.hostname !== "127.0.0.1" || !Number(origin.port) || origin.pathname !== "/") {
    fail("browser origin is not an ephemeral IPv4 loopback root");
  }
  const fixtureKeys = Object.keys(browser.fixtures ?? {}).sort();
  if (JSON.stringify(fixtureKeys) !== JSON.stringify([...FIXTURE_NAMES].sort())) fail("generated fixture inventory is incomplete or contains extra files");
  for (const [name, fixture] of Object.entries(browser.fixtures)) {
    if (!isObject(fixture) || !Number.isInteger(fixture.bytes) || fixture.bytes < 0 || !/^[0-9a-f]{64}$/.test(fixture.sha256 ?? "")) {
      fail(`fixture identity is malformed: ${name}`);
    }
  }
  if (browser.fixtures["controls.a78"].bytes !== 16_512 ||
      browser.fixtures["controls.a78"].sha256 !== "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256") {
    fail("controls fixture differs from the generated API 7 oracle input");
  }

  const scenarioRows = browser.scenarios;
  if (!Array.isArray(scenarioRows)) fail("scenario inventory is missing");
  const required = mode === "qualify" ? REQUIRED_SCENARIOS : [
    "server_assets_identity", "runtime_ready", "picker_admission_retry", "frame_audio_oracle", "smoke_cleanup",
  ];
  if (scenarioRows.length !== required.length ||
      scenarioRows.some((row, index) => !isObject(row) || row.name !== required[index] || row.status !== "pass" || !isObject(row.details))) {
    fail("scenario rows are missing, duplicated, reordered, failed, skipped, canceled or unexpected");
  }
  if (mode === "qualify") {
    const details = Object.fromEntries(scenarioRows.map(row => [row.name, row.details]));
    if (details.server_assets_identity.only_fixed_assets !== true || details.runtime_ready.audio_before_gesture !== "inactive" ||
        details.picker_admission_retry.valid_retry !== true ||
        JSON.stringify(details.picker_admission_retry.rejected) !== JSON.stringify(["wrong.bin", "empty.a78", "malformed.a78", "oversized.a78"]) ||
        details.frame_audio_oracle.dimensions !== "320x242" || details.frame_audio_oracle.first_partial_pcm_samples !== 54 ||
        JSON.stringify(details.frame_audio_oracle.pcm_sha256) !== JSON.stringify([
          "fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b",
          "2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e",
        ]) || details.keyboard_console_input.focused_key_events < 1 ||
        details.keyboard_console_input.shift_tab_unhandled !== true ||
        details.keyboard_console_input.shift_tab_target !== "select-console" ||
        details.keyboard_console_input.forward_tab_unhandled !== true ||
        details.pause_visibility_resume_stop.stop?.pending !== 0 ||
        details.privacy_network_storage.storage_calls !== 0 ||
        details.accessibility_layout.at_320_css_pixels?.scroll > details.accessibility_layout.at_320_css_pixels?.width ||
        details.browser_zoom_200.observed !== true || Math.abs(details.browser_zoom_200.ratio - 2) > 0.1 ||
        Math.abs(details.browser_zoom_200.css_width - 320) > 2) {
      fail("one or more independent acceptance observations do not match the required oracle");
    }
  }
  const network = browser.observations?.network;
  if (!Array.isArray(network) || network.length !== 5 || network.some(row => !isObject(row) || row.method !== "GET" || row.status !== 200)) {
    fail("browser network observation is missing or contains a non-asset request");
  }
  const allowedUrls = new Set(["/", ...ASSET_NAMES.filter(name => name !== "index.html" && name !== "NOTICE-palette.md").map(name => `/${name}`)]
    .map(route => new URL(route, browser.origin).href));
  if (network.some(row => !allowedUrls.has(row.url))) fail("content or an unapproved browser resource was requested");
  const expectedMimeByPath = new Map([
    ["/", "text/html"], ["/player.css", "text/css"], ["/player.mjs", "text/javascript"],
    ["/player-wasm.mjs", "text/javascript"], ["/player-wasm.wasm", "application/wasm"],
  ]);
  if (network.some(row => {
    let pathname;
    try { pathname = new URL(row.url).pathname; } catch { return true; }
    return row.mime !== expectedMimeByPath.get(pathname);
  })) fail("browser response MIME differs from the fixed asset contract");
  for (const name of ASSET_NAMES) {
    const url = new URL(name === "index.html" ? "/" : `/${name}`, browser.origin).href;
    const body = browser.observations.served_body_hashes?.[url];
    if (!isObject(body) || body.sha256 !== browser.assets[name].sha256 || body.bytes !== browser.assets[name].bytes) {
      fail(`actual served body was not digest-verified: ${name}`);
    }
  }
  if (browser.observations.network_clean !== true || browser.observations.audio?.physical_speaker_output !== "not-observed") {
    fail("privacy or audio evidence scope is inconsistent");
  }
  for (const key of ["browser_processes_retired", "browser_profile_removed", "browser_home_removed",
    "generated_fixtures_removed", "browser_extraction_removed"]) {
    if (browser.cleanup?.[key] !== true) fail(`required cleanup did not complete: ${key}`);
  }
  if (browser.cleanup?.prior_foreground_process_restored !== true) {
    fail("the process that was frontmost before native browser launch was not restored");
  }
  if (browser.hosted_ci !== "not-claimed" || browser.hardware !== "not-run" || browser.release !== "not-run") {
    fail("browser report extends local evidence to hosted, hardware or release claims");
  }
  return { status: mode === "smoke" ? "smoke-pass" : "qualified", scenarios: required.length };
}

async function main() {
  const [mode, buildPath, browserPath] = process.argv.slice(2);
  if (!mode || !buildPath || !browserPath) fail("expected MODE BUILD_REPORT BROWSER_REPORT");
  const [buildText, browserText] = await Promise.all([readFile(buildPath, "utf8"), readFile(browserPath, "utf8")]);
  const build = JSON.parse(buildText);
  const browser = JSON.parse(browserText);
  const actualBuildHash = sha256(Buffer.from(buildText));
  if (browser.build_report_sha256 !== actualBuildHash) fail("build report byte fingerprint changed after browser observation");
  const result = validateMacPlayerEvidence(mode, build, browser);
  process.stdout.write(`Mac player evidence: status=${result.status} scenarios=${result.scenarios}\n`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { await main(); } catch (error) {
    process.stderr.write(`${error.message}\n`);
    process.exitCode = 1;
  }
}
