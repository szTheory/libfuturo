import test from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { deflateSync } from "node:zlib";
import { mkdtemp, mkdir, realpath, rm, symlink } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import {
  assertUiCaptureEvidenceDirectorySafe, assertUiCaptureTargetsUnused, parseArgs, pngDimensions, UI_CAPTURE_VIEWPORTS,
  validateFinalizeUiCaptureRequest, validateFinalizableCaptureReports, validateUiCaptureReport,
  unavailableUiCaptureReport,
} from "./api7-headless-readiness.mjs";

const SDK_IMAGE = "emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894";
const CFT_SHA256 = "7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f";
const assets = ["index.html", "player.mjs", "player.css", "player-wasm.mjs", "player-wasm.wasm", "NOTICE-palette.md"];
const digest = value => createHash("sha256").update(value).digest("hex");

const pngCache = new Map();
function pngCrc32(data) {
  let crc = 0xffffffff;
  for (const byte of data) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit += 1) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  }
  return (crc ^ 0xffffffff) >>> 0;
}
function pngChunk(type, data) {
  const typeBytes = Buffer.from(type, "ascii");
  const chunk = Buffer.alloc(12 + data.length);
  chunk.writeUInt32BE(data.length, 0);
  typeBytes.copy(chunk, 4);
  data.copy(chunk, 8);
  chunk.writeUInt32BE(pngCrc32(chunk.subarray(4, 8 + data.length)), 8 + data.length);
  return chunk;
}
function fakePng(width, height) {
  const key = `${width}x${height}`;
  if (pngCache.has(key)) return pngCache.get(key);
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header[8] = 8;
  header[9] = 6;
  const raw = Buffer.alloc(height * (1 + width * 4));
  const bytes = Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    pngChunk("IHDR", header),
    pngChunk("IDAT", deflateSync(raw)),
    pngChunk("IEND", Buffer.alloc(0)),
  ]);
  pngCache.set(key, bytes);
  return bytes;
}

function successfulCaptureReport() {
  const assetDigests = Object.fromEntries(assets.map(name => [name, digest(name)]));
  const report = {
    schema_version: 2,
    status: "api7-headless-readiness-diagnostic",
    evidence_scope: "local Linux/amd64 headless API 7 readiness diagnostic",
    native_mac_qualification: "not-run",
    rendered_ui_signoff: "not-run",
    actual_browser_200_percent_zoom: "not-run",
    keyboard_journey: "not-run",
    hosted_status: "pending",
    runtime_outcome: "ready",
    first_stage: { name: "rendered-ui-capture", status: "pass", reason: "two empty-player Linux captures match CSS viewport and PNG dimensions" },
    historical_bundle: {
      source: { tree: "f".repeat(40) },
      build_report_sha256: digest("build-report"),
      player_source_bundle_sha256: digest("player-source"),
      assets: Object.fromEntries(assets.map(name => [name, { bytes: 100, sha256: assetDigests[name] }])),
    },
    browser: { status: "pass", version_observed: "HeadlessChrome/157.0.8103.50", archive_sha256: CFT_SHA256, launch_count: 1 },
    linux_tools: { resolved_platform: "linux/amd64" },
    server_preflight: { status: "pass" },
    readiness: { observed: true, status_text: "Emulator ready" },
    page: { file_input_empty: true, start_disabled: true },
    fixture_admission: { attempted: false, accepted: false },
    cleanup: { container_retired: true, container_name: "lf-api7-ready-test" },
    rendered_ui_capture: { mode: "empty-player-viewport-capture", disposition: "captured-local-only", reason: "empty player only", screenshots: [] },
  };
  report.rendered_ui_capture.screenshots = UI_CAPTURE_VIEWPORTS.map(viewport => {
    const png = fakePng(viewport.width, viewport.height);
    return {
      id: viewport.id,
      file: viewport.file,
      sha256: digest(png),
      bytes: png.length,
      width: viewport.width,
      height: viewport.height,
      viewport_css: { width: viewport.width, height: viewport.height },
      dpr: 1,
      visual_viewport_scale: 1,
      source_tree: report.historical_bundle.source.tree,
      build_report_sha256: report.historical_bundle.build_report_sha256,
      player_source_bundle_sha256: report.historical_bundle.player_source_bundle_sha256,
      served_asset_digests: assetDigests,
      browser_version: report.browser.version_observed,
      browser_archive_sha256: CFT_SHA256,
      container_name: report.cleanup.container_name,
      container_image: SDK_IMAGE,
      container_platform: "linux/amd64",
      readiness_status: "Emulator ready",
      readiness_observed: true,
      container_cleanup_confirmed: true,
      horizontal_scroll_width: viewport.width,
      horizontal_scroll_client_width: viewport.width,
    };
  });
  return report;
}

function actualPngs(report) {
  return Object.fromEntries(report.rendered_ui_capture.screenshots.map(shot => {
    const bytes = fakePng(shot.width, shot.height);
    return [shot.file, { sha256: digest(bytes), bytes: bytes.length, width: shot.width, height: shot.height }];
  }));
}

test("accepts only the explicit readiness and UI-capture CLI forms", () => {
  assert.deepEqual(parseArgs(["--capture-ui", "build/bundle", ".planning/evidence/report.json"]), {
    mode: "capture-ui", bundle: "build/bundle", report: ".planning/evidence/report.json",
  });
  assert.deepEqual(parseArgs(["--verify-ui-capture", ".planning/evidence/report.json"]), {
    mode: "verify-ui-capture", report: ".planning/evidence/report.json",
  });
  assert.deepEqual(parseArgs(["--finalize-ui-capture", "run-20261122T011837795Z-171862e5", ".planning/evidence/report.json"]), {
    mode: "finalize-ui-capture", runId: "run-20261122T011837795Z-171862e5", report: ".planning/evidence/report.json",
  });
  assert.throws(() => parseArgs(["--capture-ui", "build/bundle"]), /usage:/);
  assert.throws(() => parseArgs(["--capture-ui", "build/bundle", ".planning/evidence/report.json", "extra"]), /usage:/);
});

test("keeps the exact desktop and narrow CSS viewport inventory", () => {
  assert.deepEqual(UI_CAPTURE_VIEWPORTS, [
    { id: "desktop", width: 1200, height: 900, file: "11-06-linux-ui-1200x900.png" },
    { id: "narrow", width: 320, height: 900, file: "11-06-linux-ui-320x900.png" },
  ]);
});

test("reads PNG viewport dimensions and rejects a malformed header", () => {
  assert.deepEqual(pngDimensions(fakePng(320, 900)), { width: 320, height: 900 });
  assert.throws(() => pngDimensions(Buffer.from("not a png")), /valid PNG/);
  const truncated = fakePng(320, 900).subarray(0, 24);
  assert.throws(() => pngDimensions(truncated), /complete, valid PNG/);
  const corrupt = Buffer.from(fakePng(320, 900));
  corrupt[corrupt.length - 1] ^= 0xff;
  assert.throws(() => pngDimensions(corrupt), /complete, valid PNG/);
});

test("finalizer accepts only the exact report and run ID and refuses unsafe evidence state", () => {
  const runId = "run-20261122T011837795Z-171862e5";
  const reportPath = ".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-capture.json";
  assert.equal(validateFinalizeUiCaptureRequest(runId, reportPath).runId, runId);
  assert.throws(() => validateFinalizeUiCaptureRequest("run-wrong", reportPath), /exact run ID/);
  assert.throws(() => validateFinalizeUiCaptureRequest(runId, "build/other.json"), /exact Phase 11 evidence path/);

  const worker = successfulCaptureReport();
  const previous = {
    ...successfulCaptureReport(),
    first_stage: { name: "screenshot-publication", status: "failed", reason: "post-capture validator rejected key order" },
    diagnostic_source: { run_id: runId },
    cleanup: { ...successfulCaptureReport().cleanup, container_runs: [{ retired: true }] },
  };
  assert.equal(validateFinalizableCaptureReports(previous, worker, runId), true);
  assert.throws(() => validateFinalizableCaptureReports({ ...previous, first_stage: { name: "readiness" } }, worker, runId), /post-capture publication failure/);
  assert.throws(() => validateFinalizableCaptureReports({ ...previous, diagnostic_source: {} }, worker, runId), /post-capture publication failure/);
  assert.throws(() => validateFinalizableCaptureReports({ ...previous, first_stage: { name: "screenshot-publication", status: "pass" } }, worker, runId), /post-capture publication failure/);
  assert.throws(() => validateFinalizableCaptureReports(previous, worker, ""), /post-capture publication failure/);
  assert.throws(() => validateFinalizableCaptureReports({ ...previous, cleanup: { ...previous.cleanup, container_retired: false } }, worker, runId), /retirement/);
  assert.throws(() => validateFinalizableCaptureReports(previous, { ...worker, browser: { ...worker.browser, launch_count: 2 } }, runId), /one ready/);
  assert.throws(() => validateFinalizableCaptureReports(previous, { ...worker, page: { file_input_empty: false, start_disabled: false } }, runId), /one ready/);
  assert.throws(() => validateFinalizableCaptureReports(previous, { ...worker, readiness: { observed: false } }, runId), /one ready/);
  assert.throws(() => assertUiCaptureTargetsUnused("/phase-evidence", target => target.endsWith("11-06-linux-ui-320x900.png")), /overwrite/);
});

test("refuses symlinked Phase 11 evidence parents", async () => {
  const scratch = await mkdtemp(path.join(os.tmpdir(), "lf-ui-evidence-"));
  const root = await realpath(scratch);
  const evidenceRelative = path.dirname(".planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-06-linux-ui-capture.json");
  const evidence = path.join(root, evidenceRelative);
  const outside = path.join(root, "outside-evidence");
  try {
    await mkdir(evidence, { recursive: true });
    assert.equal(await assertUiCaptureEvidenceDirectorySafe(root), evidence);
    await mkdir(outside);
    await rm(evidence, { recursive: true });
    await symlink(outside, evidence, "dir");
    await assert.rejects(assertUiCaptureEvidenceDirectorySafe(root), /symlink is not allowed/);
  } finally {
    await rm(scratch, { recursive: true, force: true });
  }
});

test("accepts two digest-bound local screenshots while keeping all external claims open", () => {
  const report = successfulCaptureReport();
  for (const shot of report.rendered_ui_capture.screenshots) {
    shot.served_asset_digests = Object.fromEntries(Object.entries(shot.served_asset_digests).reverse());
  }
  assert.equal(validateUiCaptureReport(report, actualPngs(report)), true);
});

test("rejects an incomplete screenshot inventory or digest", () => {
  const missing = successfulCaptureReport();
  missing.rendered_ui_capture.screenshots.pop();
  assert.throws(() => validateUiCaptureReport(missing, actualPngs(missing)), /screenshot inventory/);

  const malformed = successfulCaptureReport();
  malformed.rendered_ui_capture.screenshots[0].sha256 = "not-a-digest";
  assert.throws(() => validateUiCaptureReport(malformed, actualPngs(malformed)), /schema\/viewport/);
});

test("rejects changed screenshot bytes and viewport dimensions", () => {
  const report = successfulCaptureReport();
  const actual = actualPngs(report);
  actual[report.rendered_ui_capture.screenshots[0].file].sha256 = digest("different image");
  assert.throws(() => validateUiCaptureReport(report, actual), /file digest\/dimensions/);

  const wrongViewport = successfulCaptureReport();
  wrongViewport.rendered_ui_capture.screenshots[1].viewport_css.width = 321;
  assert.throws(() => validateUiCaptureReport(wrongViewport, actualPngs(wrongViewport)), /schema\/viewport/);

  const horizontalOverflow = successfulCaptureReport();
  horizontalOverflow.rendered_ui_capture.screenshots[1].horizontal_scroll_width = 306;
  horizontalOverflow.rendered_ui_capture.screenshots[1].horizontal_scroll_client_width = 305;
  assert.throws(() => validateUiCaptureReport(horizontalOverflow, actualPngs(horizontalOverflow)), /horizontal overflow/);

  const missingContentWidth = successfulCaptureReport();
  delete missingContentWidth.rendered_ui_capture.screenshots[1].horizontal_scroll_client_width;
  assert.throws(() => validateUiCaptureReport(missingContentWidth, actualPngs(missingContentWidth)), /missing horizontal content-width/);
  missingContentWidth.schema_version = 1;
  assert.equal(validateUiCaptureReport(missingContentWidth, actualPngs(missingContentWidth)), true);
});

test("rejects native, actual-zoom, keyboard, or hosted qualification claims", () => {
  for (const [field, value] of [
    ["native_mac_qualification", "passed"],
    ["actual_browser_200_percent_zoom", "passed"],
    ["keyboard_journey", "passed"],
    ["hosted_status", "passed"],
  ]) {
    const report = successfulCaptureReport();
    report[field] = value;
    assert.throws(() => validateUiCaptureReport(report, actualPngs(report)), /boundary|boundaries/);
  }
});

test("accepts a truthful no-capture report and rejects screenshots attached to it", () => {
  const report = successfulCaptureReport();
  report.runtime_outcome = "failed";
  report.first_stage = { name: "readiness", status: "failed", reason: "Emulator ready was not observed" };
  report.rendered_ui_capture.disposition = "not-run";
  report.rendered_ui_capture.reason = "Emulator ready was not observed";
  report.rendered_ui_capture.screenshots = [];
  assert.equal(validateUiCaptureReport(report, {}), true);
  assert.throws(() => validateUiCaptureReport(report, { unexpected: { sha256: digest("x") } }), /unexpected screenshot/);
});

test("records source-bundle setup failures as explicit not-run capture evidence", () => {
  const report = unavailableUiCaptureReport("preserved build bundle is unavailable");
  assert.equal(report.runtime_outcome, "not-run");
  assert.equal(report.first_stage.name, "setup");
  assert.equal(report.first_stage.status, "failed");
  assert.equal(report.historical_bundle, null);
  assert.equal(validateUiCaptureReport(report, {}), true);
});
