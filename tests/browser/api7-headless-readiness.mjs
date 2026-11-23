#!/usr/bin/env node
import { createHash, randomBytes } from "node:crypto";
import { execFileSync, spawn, spawnSync } from "node:child_process";
import {
  copyFile, lstat, mkdir, readFile, readdir, realpath, rm, stat, writeFile,
} from "node:fs/promises";
import { createReadStream, existsSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { applyContainerCleanup, dockerCommandFailed, dockerExitDescription, dockerWorkerRuntimeOutcome, recordDockerChildLifecycle, retireContainerRun, trackContainer, waitForDockerChild } from "./docker-container-cleanup.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const SDK_IMAGE = "emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894";
const SDK_PLATFORM = "linux/amd64";
const SDK_DIGEST = SDK_IMAGE.split("@sha256:")[1];
const CFT_VERSION = "157.0.8103.50";
const CFT_REVISION = "1717349";
const CFT_ARCHIVE = `chrome-headless-shell-linux64-${CFT_VERSION}.zip`;
const CFT_SHA256 = "7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f";
const ASSETS = Object.freeze({
  "index.html": ["/", "text/html; charset=utf-8"],
  "player.mjs": ["/player.mjs", "text/javascript; charset=utf-8"],
  "player.css": ["/player.css", "text/css; charset=utf-8"],
  "player-wasm.mjs": ["/player-wasm.mjs", "text/javascript; charset=utf-8"],
  "player-wasm.wasm": ["/player-wasm.wasm", "application/wasm"],
  "NOTICE-palette.md": ["/NOTICE-palette.md", "text/markdown; charset=utf-8"],
});
const RUNTIME_PACKAGES = Object.freeze([
  "libglib2.0-0t64", "libatk1.0-0t64", "libatk-bridge2.0-0t64", "libatspi2.0-0t64",
  "libdbus-1-3", "libgbm1", "libx11-6", "libxcomposite1", "libxdamage1", "libxext6",
  "libxfixes3", "libxrandr2", "libxcb1", "libxkbcommon0", "libasound2t64", "fontconfig",
  "fonts-liberation",
]);
const API7_TUPLE = Object.freeze({
  target: "libfuturo::web", core: "muhtari", version: "0.10.0", source_revision: "d5fd241e3f4d701d73867cc2e465c56a6fe6793d",
  api_revision: 7, abi_revision: 1, behavior_revision: 6,
  profile_id: "muhtari-ntsc-v1", configuration_id: "muhtari-ntsc-joystick-default",
});
const FIXTURE_SHA256 = "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256";
const FIXTURE_BYTES = 16512;

function sha256(bytes) { return createHash("sha256").update(bytes).digest("hex"); }
async function hashFile(file) {
  const hash = createHash("sha256");
  for await (const chunk of createReadStream(file)) hash.update(chunk);
  return hash.digest("hex");
}
function inside(parent, child) { return child === parent || child.startsWith(`${parent}${path.sep}`); }
function safeMessage(value) {
  return String(value ?? "").replace(/(?:https?|file):\/\/[^\s)]+/g, "[url]")
    .replace(/\/(?:Users|home|private|tmp)\/[^\s:)]+/g, "[path]").slice(0, 360);
}
function git(...args) { return execFileSync("git", args, { cwd: ROOT, encoding: "utf8" }).trim(); }
function docker(...args) { return spawnSync("docker", args, { cwd: ROOT, encoding: "utf8", timeout: 45_000, maxBuffer: 4_000_000 }); }
async function requireRegular(file, label) {
  const metadata = await lstat(file);
  if (!metadata.isFile() || metadata.isSymbolicLink()) throw new Error(`${label} must be a regular, non-symlink file`);
  return metadata;
}
async function assertNoLinks(root, relativePath) {
  let current = root;
  for (const part of relativePath.split(path.sep).filter(Boolean)) {
    current = path.join(current, part);
    const info = await lstat(current);
    if (info.isSymbolicLink()) throw new Error(`symlink is not allowed in bundle path: ${part}`);
  }
}
function exactTuple(actual, expected, label) {
  for (const [key, value] of Object.entries(expected)) {
    if (actual?.[key] !== value) throw new Error(`${label} ${key} did not match the installed API 7 tuple`);
  }
}
function digestShape(value) { return typeof value === "string" && /^[a-f0-9]{64}$/.test(value); }
function isIgnored(relativePath) {
  const check = spawnSync("git", ["check-ignore", "-q", relativePath], { cwd: ROOT });
  return check.status === 0;
}
function parseZipEntries(archive) {
  const listing = execFileSync("unzip", ["-Z1", archive], { encoding: "utf8", timeout: 30_000 });
  const entries = listing.split(/\r?\n/).filter(Boolean);
  const top = "chrome-headless-shell-linux64/";
  for (const entry of entries) {
    if (entry.startsWith("/") || entry.split("/").some(part => part === "..") || !entry.startsWith(top)) {
      throw new Error("cached browser archive contains an unexpected extraction path");
    }
  }
  if (!entries.includes(`${top}chrome-headless-shell`)) throw new Error("cached browser archive lacks its pinned headless-shell entry");
  return entries.length;
}

async function resolvePlanInputs(bundleArg, reportArg) {
  const bundleLexical = path.resolve(ROOT, bundleArg);
  const reportPath = path.resolve(ROOT, reportArg);
  const buildRoot = path.join(ROOT, "build");
  if (!inside(buildRoot, bundleLexical) || !inside(buildRoot, reportPath)) {
    throw new Error("bundle and report must resolve within ignored build/");
  }
  const bundleRelative = path.relative(ROOT, bundleLexical);
  const reportRelative = path.relative(ROOT, reportPath);
  if (!isIgnored(reportRelative)) throw new Error("report destination is not gitignored");
  await assertNoLinks(ROOT, bundleRelative);
  const bundle = await realpath(bundleLexical);
  if (bundle !== bundleLexical) throw new Error("bundle path did not resolve to its lexical path");
  if (existsSync(reportPath)) throw new Error("refusing to overwrite an existing diagnostic report");
  const reportParent = path.dirname(reportPath);
  if (existsSync(reportParent)) await assertNoLinks(ROOT, path.relative(ROOT, reportParent));
  await mkdir(reportParent, { recursive: true, mode: 0o700 });

  const evidenceDir = path.join(bundle, "evidence");
  const assetDir = path.join(bundle, "assets");
  await assertNoLinks(bundle, "assets");
  await assertNoLinks(bundle, "evidence");
  const assetNames = await readdir(assetDir);
  const expectedNames = Object.keys(ASSETS).sort();
  if (JSON.stringify(assetNames.sort()) !== JSON.stringify(expectedNames)) throw new Error("bundle asset inventory is incomplete or unlisted");
  const buildReportPath = path.join(evidenceDir, "mac-player-build.json");
  const consumerReportPath = path.join(evidenceDir, "api7-consumer-report.json");
  await requireRegular(buildReportPath, "mac-player build report");
  await requireRegular(consumerReportPath, "API 7 consumer report");
  const buildReportBytes = await readFile(buildReportPath);
  const consumerReportBytes = await readFile(consumerReportPath);
  const buildReport = JSON.parse(buildReportBytes.toString("utf8"));
  const consumerReport = JSON.parse(consumerReportBytes.toString("utf8"));
  if (buildReport.status !== "mac-player-build-pass" || consumerReport.status !== "api7-relocated-consumer-pass") {
    throw new Error("preserved API 7 build or consumer report does not record a passing build");
  }
  exactTuple(buildReport.package, API7_TUPLE, "build report package");
  exactTuple(consumerReport.package, API7_TUPLE, "consumer report package");
  for (const key of ["revision", "tree", "snapshot_kind"]) {
    if (buildReport.source?.[key] !== consumerReport.source?.[key]) throw new Error("preserved reports disagree on source identity");
  }
  if (buildReport.sdk?.image !== SDK_IMAGE || buildReport.sdk?.requested_platform !== SDK_PLATFORM ||
      buildReport.sdk?.resolved_platform !== SDK_PLATFORM || consumerReport.sdk?.image !== SDK_IMAGE ||
      consumerReport.sdk?.requested_platform !== SDK_PLATFORM || consumerReport.sdk?.resolved_platform !== SDK_PLATFORM) {
    throw new Error("preserved reports do not identify the pinned API 7 SDK image and platform");
  }
  const measuredAssets = {};
  for (const name of expectedNames) {
    const file = path.join(assetDir, name);
    await requireRegular(file, `asset ${name}`);
    const bytes = await readFile(file);
    const measured = { bytes: bytes.length, sha256: sha256(bytes) };
    const recorded = buildReport.assets?.files?.[name];
    if (recorded?.bytes !== measured.bytes || recorded?.sha256 !== measured.sha256) {
      throw new Error(`asset ${name} differs from its preserved build report`);
    }
    measuredAssets[name] = measured;
  }
  const expectedConsumerReportDigest = buildReport.package?.consumer_report_sha256;
  if (!digestShape(expectedConsumerReportDigest)) throw new Error("preserved package report digest is missing or malformed");
  if (sha256(consumerReportBytes) !== expectedConsumerReportDigest) throw new Error("preserved API 7 consumer report differs from its package build digest");
  const fixture = consumerReport.fixture;
  if (fixture?.bytes !== FIXTURE_BYTES || fixture?.sha256 !== FIXTURE_SHA256) throw new Error("API 7 generated fixture identity differs from the required oracle");
  return {
    bundle, reportPath, reportRelative, assetDir, evidenceDir, buildReportPath, consumerReportPath,
    buildReportBytes, consumerReportBytes, buildReport, consumerReport, measuredAssets,
    provenance: {
      source: buildReport.source,
      installed_api7: Object.fromEntries(Object.keys(API7_TUPLE).map(key => [key, buildReport.package[key]])),
      sdk: { image: SDK_IMAGE, requested_platform: SDK_PLATFORM, resolved_platform: SDK_PLATFORM,
        daemon_platform: buildReport.sdk.docker_daemon_platform ?? consumerReport.sdk.docker_daemon_platform ?? "not-recorded" },
      build_report_sha256: sha256(buildReportBytes), consumer_report_sha256: sha256(consumerReportBytes),
      consumer_package_report_sha256: expectedConsumerReportDigest,
      assets: measuredAssets, fixture: { bytes: FIXTURE_BYTES, sha256: FIXTURE_SHA256 },
    },
  };
}

function baseReport(input, helperHash, serverHash, fixture, containerName) {
  return {
    schema_version: 1,
    status: "api7-headless-readiness-diagnostic",
    started_at: new Date().toISOString(),
    evidence_scope: "local Linux/amd64 headless API 7 readiness diagnostic",
    native_mac_qualification: "not-run",
    rendered_ui_signoff: "not-run",
    runtime_outcome: "not-run",
    first_stage: { name: "setup", status: "not-run", reason: "diagnostic has not started" },
    historical_bundle: input.provenance,
    diagnostic_source: {
      harness_sha256: helperHash, fixed_server_sha256: serverHash,
      historical_server_copy: "not-recoverable-from-preserved-bundle",
    },
    linux_tools: {
      sdk_image: SDK_IMAGE, requested_platform: SDK_PLATFORM, resolved_platform: "not-observed",
      daemon_platform: "not-observed", chrome_version_expected: CFT_VERSION,
      chrome_revision: CFT_REVISION, chrome_archive: CFT_ARCHIVE, chrome_archive_sha256: CFT_SHA256,
      runtime_packages_classification: "installed-unpinned", runtime_packages: [],
    },
    fixture: fixture ? { bytes: fixture.bytes, sha256: fixture.sha256, generated: true } : { bytes: null, sha256: null, generated: false },
    server_preflight: { status: "not-run", assets: {} },
    browser: { status: "not-run", product: "Chrome for Testing Headless Shell", version_expected: CFT_VERSION,
      version_observed: null, archive_sha256: CFT_SHA256, requested_platform: SDK_PLATFORM, headless: true,
      launch_count: 0, process_cleanup_confirmed: false, profile_cleanup_confirmed: false },
    page: { navigation: "not-run", document_ready_state: null, status_text: null, file_disabled: null,
      start_disabled: null, file_error_hidden: null, exceptions: [], console_errors: [], network_responses: [], network_failures: [] },
    fallback_module_probe: { status: "not-run", module_import: null, wasm_instantiated: null, bridge_create_result: null, reason: null },
    readiness: { observed: false, status_text: null, file_picker_enabled: false, start_enabled: false },
    fixture_admission: { attempted: false, accepted: false, status_text: null, start_enabled: false },
    cleanup: { page_closed: false, cdp_closed: false, server_closed: false, browser_processes_retired: false,
      container_name: containerName, container_retired: false },
    diagnostic: { reason: null },
    completed_at: null,
  };
}

function writeReport(reportPath, report) {
  report.completed_at = new Date().toISOString();
  const temporary = `${reportPath}.tmp-${process.pid}`;
  return writeFile(temporary, `${JSON.stringify(report, null, 2)}\n`, { flag: "wx", mode: 0o600 })
    .then(() => import("node:fs/promises").then(({ rename }) => rename(temporary, reportPath)));
}

async function generateFixture(root, outputDir) {
  const source = path.join(root, "tests/browser/mac-player-fixtures.c");
  const headerRoot = path.join(root, "tests/installed-consumer");
  const executable = path.join(outputDir, "mac-player-fixtures");
  const generated = path.join(outputDir, "fixtures");
  await mkdir(generated, { recursive: true, mode: 0o700 });
  const compiler = spawnSync("cc", ["-std=c17", "-Wall", "-Wextra", "-Wconversion", "-Wshadow", "-Werror",
    "-I", headerRoot, source, "-o", executable], { cwd: root, encoding: "utf8", timeout: 30_000, maxBuffer: 100_000 });
  if (compiler.status !== 0) throw new Error(`fixed C fixture generator failed: ${safeMessage(compiler.stderr || compiler.error?.message)}`);
  const run = spawnSync(executable, [generated], { cwd: root, encoding: "utf8", timeout: 10_000, maxBuffer: 20_000 });
  if (run.status !== 0) throw new Error(`fixed C fixture generator failed: ${safeMessage(run.stderr || run.error?.message)}`);
  const file = path.join(generated, "controls.a78");
  await requireRegular(file, "generated controls.a78 fixture");
  const info = await stat(file);
  const digest = await hashFile(file);
  if (info.size !== FIXTURE_BYTES || digest !== FIXTURE_SHA256) throw new Error("generated controls.a78 fixture does not match the API 7 consumer oracle");
  return { path: file, bytes: info.size, sha256: digest };
}

async function copyAptCache(cacheRoot, inputRoot) {
  const cache = path.join(cacheRoot, "apt-cache-v1", "linux-amd64", SDK_DIGEST);
  const sourceArchives = path.join(cache, "archives");
  const sourceLists = path.join(cache, "lists");
  const target = path.join(inputRoot, "apt");
  const archives = await readdir(sourceArchives);
  const lists = await readdir(sourceLists);
  if (!archives.some(name => name.endsWith(".deb")) || !lists.some(name => name.endsWith("Packages.lz4"))) {
    throw new Error("pinned runtime package cache is incomplete");
  }
  await mkdir(path.join(target, "archives"), { recursive: true, mode: 0o700 });
  await mkdir(path.join(target, "lists"), { recursive: true, mode: 0o700 });
  for (const name of archives) {
    if (!name.endsWith(".deb")) continue;
    await requireRegular(path.join(sourceArchives, name), "cached runtime package");
    await copyFile(path.join(sourceArchives, name), path.join(target, "archives", name));
  }
  for (const name of lists) {
    if (!name.endsWith(".lz4") && !name.endsWith("InRelease")) continue;
    await requireRegular(path.join(sourceLists, name), "cached apt package index");
    await copyFile(path.join(sourceLists, name), path.join(target, "lists", name));
  }
  return { path: target, deb_count: archives.filter(name => name.endsWith(".deb")).length,
    package_index_count: lists.filter(name => name.endsWith(".lz4")).length };
}

async function prepareInput(input, runDir, fixture, archivePath) {
  const inputRoot = path.join(runDir, "input");
  const resultRoot = path.join(runDir, "result");
  await mkdir(inputRoot, { recursive: true, mode: 0o700 });
  await mkdir(resultRoot, { recursive: true, mode: 0o700 });
  const assetRoot = path.join(inputRoot, "bundle/assets");
  const evidenceRoot = path.join(inputRoot, "bundle/evidence");
  const sourceRoot = path.join(inputRoot, "source");
  await mkdir(assetRoot, { recursive: true, mode: 0o700 });
  await mkdir(evidenceRoot, { recursive: true, mode: 0o700 });
  await mkdir(sourceRoot, { recursive: true, mode: 0o700 });
  for (const name of Object.keys(ASSETS)) await copyFile(path.join(input.assetDir, name), path.join(assetRoot, name));
  await copyFile(input.buildReportPath, path.join(evidenceRoot, "mac-player-build.json"));
  await copyFile(input.consumerReportPath, path.join(evidenceRoot, "api7-consumer-report.json"));
  await copyFile(fileURLToPath(import.meta.url), path.join(inputRoot, "api7-headless-readiness.mjs"));
  await copyFile(path.join(ROOT, "tests/browser/docker-container-cleanup.mjs"), path.join(inputRoot, "docker-container-cleanup.mjs"));
  await copyFile(path.join(ROOT, "examples/web-player/serve.mjs"), path.join(sourceRoot, "serve.mjs"));
  await copyFile(path.join(ROOT, "tests/browser/mac-player-fixtures.c"), path.join(sourceRoot, "mac-player-fixtures.c"));
  const fixtureHeaders = ["muhtari_fixture.h", "muhtari_reset_fixture.h", "muhtari_select_fixture.h", "muhtari_two_button_fixture.h", "muhtari_web_fixture.h"];
  await mkdir(path.join(sourceRoot, "include"), { recursive: true, mode: 0o700 });
  for (const name of fixtureHeaders) await copyFile(path.join(ROOT, "tests/installed-consumer", name), path.join(sourceRoot, "include", name));
  await copyFile(fixture.path, path.join(inputRoot, "controls.a78"));
  await mkdir(path.join(inputRoot, "cache"), { recursive: true, mode: 0o700 });
  await copyFile(archivePath, path.join(inputRoot, CFT_ARCHIVE));
  return { inputRoot, resultRoot };
}

function dockerRunOwnershipArgs(runDir, stage) {
  return ["--label", "org.libfuturo.project=libfuturo",
    "--label", "org.libfuturo.task=browser-host-phase-13",
    "--label", "org.libfuturo.stage=" + stage,
    "--label", "org.libfuturo.run=" + path.basename(runDir)];
}

async function runDockerProbe(inputRoot, runDir, report, name, script) {
  const inputReal = await realpath(inputRoot);
  const cidFilePath = path.join(runDir, name + ".cid");
  if (existsSync(cidFilePath)) throw new Error("refusing to replace an existing Docker cidfile");
  const record = trackContainer(report, name, cidFilePath);
  const args = ["run", "--rm", "--init", "--pull=never", "--network", "none", "--platform", SDK_PLATFORM,
    ...dockerRunOwnershipArgs(runDir, name.includes("-preflight-") ? "preflight" : "readiness"), "--name", name, "--cidfile", cidFilePath, "--shm-size=256m", "--pids-limit=256", "--memory=2g", "--cap-drop=ALL",
    "--security-opt=no-new-privileges", "--tmpfs", "/tmp:rw,nosuid,nodev,size=384m",
    "--mount", "type=bind,source=" + inputReal + ",target=/input,readonly",
    "--env", "HOME=/tmp/browser-home", "--env", "TMPDIR=/tmp", SDK_IMAGE, "bash", "-lc", script];
  const child = spawn("docker", args, { cwd: ROOT, stdio: ["ignore", "pipe", "pipe"] });
  let stdout = "";
  let stderr = "";
  child.stdout.on("data", chunk => { stdout = (stdout + chunk.toString()).slice(-250_000); });
  child.stderr.on("data", chunk => { stderr = (stderr + chunk.toString()).slice(-30_000); });
  record.attempted = true;
  const result = await waitForDockerChild(child, { onPreSpawnError: () => { record.attempted = false; } });
  recordDockerChildLifecycle(record, result);
  const retirement = await retireContainerRun(record, runDir, docker);
  return { ...result, stdout, stderr, retired: retirement.retired, retirement_reason: retirement.reason };
}

async function inspectContainerPrerequisites(inputRoot, runDir, base) {
  const name = "lf-api7-preflight-" + randomBytes(12).toString("hex");
  const script = [
    "set -eu",
    "printf '%s\\n' 'sdk_arch='\"$(dpkg --print-architecture)\"",
    "printf '%s\\n' 'node_version='\"$(node --version)\"",
    "echo '" + CFT_SHA256 + "  /input/" + CFT_ARCHIVE + "' | sha256sum -c - >/dev/null",
    "mkdir -p /opt/chrome && unzip -q /input/" + CFT_ARCHIVE + " -d /opt/chrome",
    "if /lib64/ld-linux-x86-64.so.2 --list /opt/chrome/chrome-headless-shell-linux64/chrome-headless-shell >/tmp/loader-list 2>&1; then loader_status=0; else loader_status=$?; fi",
    "cat /tmp/loader-list",
    "printf 'loader_status=%s\\n' \"$loader_status\"",
  ].join("; ");
  const result = await runDockerProbe(inputRoot, runDir, base, name, script);
  const lines = (result.stdout + "\n" + result.stderr).split(/\r?\n/);
  const arch = lines.find(line => line.startsWith("sdk_arch="))?.slice("sdk_arch=".length) ?? null;
  const missing = lines.filter(line => /=> not found/.test(line)).map(line => line.trim().slice(0, 180));
  for (const line of lines) {
    const unresolved = line.match(/error while loading shared libraries: ([^:]+): cannot open shared object file/);
    if (unresolved && !missing.includes(unresolved[1])) missing.push(unresolved[1]);
  }
  const nodeVersion = lines.find(line => line.startsWith("node_version="))?.slice("node_version=".length) ?? null;
  const loaderStatus = Number(lines.find(line => line.startsWith("loader_status="))?.slice("loader_status=".length));
  const processFailure = dockerCommandFailed(result);
  const preflightFailure = !result.retired
    ? "preflight container could not be confirmed removed (" + dockerExitDescription(result) + ")"
    : processFailure || arch !== "amd64" || !Number.isInteger(loaderStatus)
      ? "pinned Linux SDK container preflight failed (" + dockerExitDescription(result) + "): " +
        safeMessage(result.error?.message || lines.slice(-8).join(" "))
      : null;
  if (preflightFailure) {
    base.runtime_outcome = result.started ? "failed" : "not-run";
    base.first_stage = { name: "linux-sdk-preflight", status: result.started ? "failed" : "not-run", reason: preflightFailure };
    base.diagnostic.reason = preflightFailure;
    throw new Error(preflightFailure);
  }
  base.linux_tools.resolved_platform = "linux/amd64";
  base.linux_tools.daemon_platform = base.historical_bundle.sdk.daemon_platform;
  base.linux_tools.node_version = nodeVersion;
  return { missing, node_version: nodeVersion, resolved_platform: "linux/amd64", retired: result.retired };
}

function validateReport(report, { requireContainerRetired = true } = {}) {
  const fail = message => { throw new Error(`diagnostic report invalid: ${message}`); };
  if (report?.schema_version !== 1 || report.status !== "api7-headless-readiness-diagnostic") fail("schema/status");
  if (report.evidence_scope !== "local Linux/amd64 headless API 7 readiness diagnostic") fail("evidence_scope");
  if (report.native_mac_qualification !== "not-run" || report.rendered_ui_signoff !== "not-run") fail("native/UI boundary");
  if (!["ready", "failed", "not-run"].includes(report.runtime_outcome)) fail("runtime outcome");
  if (!report.first_stage?.name || !report.first_stage?.reason) fail("first observed stage and reason");
  if (report.runtime_outcome === "ready") {
    if (report.server_preflight?.status !== "pass" || Object.keys(report.historical_bundle?.assets ?? {}).length !== 6) fail("measured asset identity");
    if (report.browser?.status !== "pass" || report.browser.version_observed !== `HeadlessChrome/${CFT_VERSION}`) fail("running CDP browser identity");
    if (!report.readiness?.observed || !report.fixture_admission?.accepted || report.fixture?.sha256 !== FIXTURE_SHA256) fail("ready and generated-fixture evidence");
  }
  if (requireContainerRetired && !report.cleanup?.container_retired) fail("container cleanup");
  if (report.browser?.launch_count > 1) fail("more than one browser launch");
  for (const [name, asset] of Object.entries(report.historical_bundle?.assets ?? {})) {
    if (!Object.hasOwn(ASSETS, name) || !Number.isInteger(asset.bytes) || !digestShape(asset.sha256)) fail("asset digest inventory");
  }
  return true;
}

async function runOuter(bundleArg, reportArg) {
  let input;
  let report;
  let runDir;
  let outerContainerName = null;
  let resultRoot = null;
  let pendingWorker = null;
  let fixture = null;
  try {
    input = await resolvePlanInputs(bundleArg, reportArg);
    const helperHash = await hashFile(fileURLToPath(import.meta.url));
    const serverHash = await hashFile(path.join(ROOT, "examples/web-player/serve.mjs"));
    runDir = path.join(ROOT, "build/browser-api7-readiness", `run-${new Date().toISOString().replace(/[-:.]/g, "")}-${randomBytes(4).toString("hex")}`);
    await mkdir(runDir, { recursive: true, mode: 0o700 });
    fixture = await generateFixture(ROOT, runDir);
    report = baseReport(input, helperHash, serverHash, fixture, null);
    report.diagnostic_source.worktree_source = {
      checkout_head: git("rev-parse", "HEAD"),
      checkout_head_tree: git("rev-parse", "HEAD^{tree}"),
      snapshot_kind: "current worktree source; helper and server identified by measured SHA-256",
    };
    const cacheRoot = path.join(ROOT, "build/browser-host-cache");
    const archivePath = path.join(cacheRoot, CFT_ARCHIVE);
    await requireRegular(archivePath, "cached pinned Linux browser archive");
    const actualArchiveHash = await hashFile(archivePath);
    if (actualArchiveHash !== CFT_SHA256) throw new Error("cached pinned Linux browser archive SHA-256 mismatch");
    const entryCount = parseZipEntries(archivePath);
    report.linux_tools.chrome_archive_sha256_observed = actualArchiveHash;
    report.linux_tools.chrome_archive_entries = entryCount;
    const prepared = await prepareInput(input, runDir, fixture, archivePath);
    report.cleanup.container_name = "lf-api7-ready-" + randomBytes(12).toString("hex");
    const image = docker("image", "inspect", "--format", "{{.Os}}/{{.Architecture}}", SDK_IMAGE);
    if (image.status !== 0 || image.stdout.trim() !== SDK_PLATFORM) throw new Error("pinned Emscripten image is unavailable locally at linux/amd64");
    const preflight = await inspectContainerPrerequisites(prepared.inputRoot, runDir, report);
    report.linux_tools.preflight = { ...preflight, missing_runtime_libraries: preflight.missing };
    let aptCache = null;
    if (preflight.missing.length > 0) {
      aptCache = await copyAptCache(cacheRoot, prepared.inputRoot);
      report.linux_tools.cached_runtime_inputs = { deb_count: aptCache.deb_count, package_index_count: aptCache.package_index_count };
    }
    const inputReal = await realpath(prepared.inputRoot);
    const resultReal = await realpath(prepared.resultRoot);
    const containerCidFile = path.join(runDir, report.cleanup.container_name + ".cid");
    const script = [
      "set -eu",
      "mkdir -p /tmp/browser-home",
      ...(aptCache ? [
        "mkdir -p /tmp/apt-lists/partial /tmp/apt-archives/partial",
        "cp -R /input/apt/lists/. /tmp/apt-lists/",
        "cp -R /input/apt/archives/. /tmp/apt-archives/",
        `DEBIAN_FRONTEND=noninteractive timeout 240s apt-get install -y --no-download --no-install-recommends -o Acquire::Retries=0 -o Dir::State::lists=/tmp/apt-lists -o Dir::Cache::archives=/tmp/apt-archives ${RUNTIME_PACKAGES.join(" ")}`,
      ] : []),
      "dpkg-query -W --showformat='${binary:Package}=${Version}\\n' | LC_ALL=C sort > /output/runtime-packages.txt",
      "node /input/api7-headless-readiness.mjs --inside /input /output",
    ].join("; ");
    const dockerArgs = ["run", "--rm", "--init", "--pull=never", "--network", "none", "--platform", SDK_PLATFORM,
      ...dockerRunOwnershipArgs(runDir, "readiness"), "--name", report.cleanup.container_name, "--cidfile", containerCidFile, "--shm-size=256m", "--pids-limit=256", "--memory=2g", "--cap-drop=ALL",
      "--cap-add=CHOWN", "--cap-add=SETUID", "--cap-add=SETGID",
      "--security-opt=no-new-privileges", "--tmpfs", "/tmp:rw,nosuid,nodev,size=384m",
      "--mount", `type=bind,source=${inputReal},target=/input,readonly`,
      "--mount", `type=bind,source=${resultReal},target=/output`,
      "--env", "HOME=/tmp/browser-home", "--env", "TMPDIR=/tmp", "--env", `LF_CONTAINER_NAME=${report.cleanup.container_name}`,
      SDK_IMAGE, "bash", "-lc", script];
    const containerRecord = trackContainer(report, report.cleanup.container_name, containerCidFile, { primary: true });
    const child = spawn("docker", dockerArgs, { cwd: ROOT, stdio: ["ignore", "pipe", "pipe"] });
    let stdout = ""; let stderr = "";
    child.stdout.on("data", chunk => { stdout = (stdout + chunk.toString()).slice(-250_000); process.stdout.write(chunk); });
    child.stderr.on("data", chunk => { stderr = (stderr + chunk.toString()).slice(-30_000); process.stderr.write(chunk); });
    containerRecord.attempted = true;
    const exit = await waitForDockerChild(child, { onPreSpawnError: () => { containerRecord.attempted = false; } });
    recordDockerChildLifecycle(containerRecord, exit);
    const retirement = await retireContainerRun(containerRecord, runDir, docker);
    pendingWorker = { result_root: prepared.resultRoot, exit, stdout, stderr, retirement };
    resultRoot = prepared.resultRoot;
  } catch (error) {
    if (!input) throw error;
    if (!report) {
      report = baseReport(input, await hashFile(fileURLToPath(import.meta.url)),
        await hashFile(path.join(ROOT, "examples/web-player/serve.mjs")), fixture, outerContainerName);
      report.diagnostic_source.worktree_source = {
        checkout_head: git("rev-parse", "HEAD"),
        checkout_head_tree: git("rev-parse", "HEAD^{tree}"),
        snapshot_kind: "current worktree source; helper and server identified by measured SHA-256",
      };
    }
    if (report.first_stage?.name !== "linux-sdk-preflight") {
      report.runtime_outcome = "not-run";
      report.first_stage = { name: "setup", status: "not-run", reason: safeMessage(error.message) };
      report.diagnostic.reason = safeMessage(error.message);
    }
    report.started_at ??= new Date().toISOString();
  }
  if (!input || !report) throw new Error("diagnostic input validation failed before report construction");
  const cleanupResults = [];
  for (const record of report.cleanup.container_runs ?? []) {
    cleanupResults.push(record.retired
      ? { name: record.name, retired: true, reason: record.reason }
      : { name: record.name, ...await retireContainerRun(record, runDir, docker) });
  }
  applyContainerCleanup(report, cleanupResults);
  if (pendingWorker) {
    const { result_root: workerResultRoot, exit, stdout, stderr } = pendingWorker;
    const workerCommandFailed = dockerCommandFailed(exit);
    const workerReportPath = path.join(workerResultRoot, "diagnostic.json");
    if (!report.cleanup.container_retired) {
      report.runtime_outcome = exit.started ? "failed" : "not-run";
      report.first_stage = { name: "cleanup", status: "failed",
        reason: "container retirement is unconfirmed; worker report was withheld (" + dockerExitDescription(exit) + ")" };
      report.diagnostic.reason = "worker report was not read because container retirement is unconfirmed";
    } else if (existsSync(workerReportPath)) {
      try {
        const workerReport = JSON.parse(await readFile(workerReportPath, "utf8"));
        report = { ...workerReport, diagnostic_source: report.diagnostic_source, historical_bundle: report.historical_bundle,
          linux_tools: { ...report.linux_tools, ...workerReport.linux_tools }, fixture: workerReport.fixture,
          cleanup: { ...workerReport.cleanup, page_closed: true, cdp_closed: true, server_closed: true,
            browser_processes_retired: true, container_name: report.cleanup.container_name,
            container_runs: report.cleanup.container_runs.map(record => ({ ...record })), container_retired: report.cleanup.container_retired },
          browser: { ...workerReport.browser, process_cleanup_confirmed: true, profile_cleanup_confirmed: true, home_cleanup_confirmed: true },
          started_at: report.started_at, completed_at: new Date().toISOString() };
      } catch (error) {
        report.runtime_outcome = "failed";
        report.first_stage = { name: "worker-report", status: "failed", reason: safeMessage(error.message) };
        report.diagnostic.reason = "container worker report could not be read or parsed";
      }
    } else {
      report.runtime_outcome = exit.started ? "failed" : "not-run";
      const packagesFile = path.join(workerResultRoot, "runtime-packages.txt");
      if (existsSync(packagesFile)) report.linux_tools.runtime_packages = (await readFile(packagesFile, "utf8")).trim().split(/\r?\n/).filter(Boolean);
      const workerError = safeMessage(stderr.split(/\r?\n/).filter(Boolean).slice(-1)[0] ||
        stdout.split(/\r?\n/).filter(Boolean).slice(-1)[0] || exit.error?.message || "container worker failed before writing evidence");
      report.first_stage = { name: "setup", status: exit.started ? "failed" : "not-run",
        reason: "container worker produced no diagnostic report (" + dockerExitDescription(exit) + "): " + workerError };
      report.diagnostic.reason = workerError;
    }
    if (workerCommandFailed) {
      const workerReportedReady = report.runtime_outcome === "ready";
      report.runtime_outcome = dockerWorkerRuntimeOutcome(exit, report.runtime_outcome);
      if (workerReportedReady && exit.started) {
        const reason = exit.timed_out
          ? "container worker timed out after reporting readiness (" + dockerExitDescription(exit) + ")"
          : "container worker failed after reporting readiness (" + dockerExitDescription(exit) + ")";
        report.first_stage = { name: "cleanup", status: "failed", reason };
      } else if (workerReportedReady) {
        const reason = "container worker did not start (" + dockerExitDescription(exit) + ")";
        report.first_stage = { name: "setup", status: "not-run", reason };
        report.diagnostic.reason = reason;
      }
    }
  }
  report.diagnostic ??= { reason: null };
  report.completed_at = new Date().toISOString();
  validateReport(report, { requireContainerRetired: false });
  await writeReport(input.reportPath, report);
  process.stdout.write(`api7_headless_readiness: outcome=${report.runtime_outcome} stage=${report.first_stage.name} report=${input.reportRelative}\n`);
  return 0;
}

class CdpConnection {
  constructor(socket) {
    this.socket = socket; this.nextId = 0; this.pending = new Map(); this.listeners = new Set();
    socket.addEventListener("message", event => {
      let message;
      try { message = JSON.parse(typeof event.data === "string" ? event.data : String(event.data)); }
      catch { this.listeners.forEach(listener => listener({ method: "Harness.protocolError" })); return; }
      if (Number.isInteger(message.id)) {
        const pending = this.pending.get(message.id); if (!pending) return;
        clearTimeout(pending.timer); this.pending.delete(message.id);
        if (message.error) pending.reject(new Error(`CDP ${pending.method} failed`)); else pending.resolve(message.result ?? {});
      } else if (message.method) this.listeners.forEach(listener => listener(message));
    });
    socket.addEventListener("close", () => {
      for (const pending of this.pending.values()) { clearTimeout(pending.timer); pending.reject(new Error("CDP closed")); }
      this.pending.clear();
    });
  }
  static async connect(url) {
    const socket = new WebSocket(url);
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("CDP connection timeout")), 10_000);
      socket.addEventListener("open", () => { clearTimeout(timer); resolve(); }, { once: true });
      socket.addEventListener("error", () => { clearTimeout(timer); reject(new Error("CDP connection failed")); }, { once: true });
    });
    return new CdpConnection(socket);
  }
  onEvent(listener) { this.listeners.add(listener); return () => this.listeners.delete(listener); }
  send(method, params = {}, timeout = 10_000) {
    const id = ++this.nextId;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => { this.pending.delete(id); reject(new Error(`CDP ${method} timeout`)); }, timeout);
      this.pending.set(id, { method, resolve, reject, timer }); this.socket.send(JSON.stringify({ id, method, params }));
    });
  }
  close() { if (this.socket.readyState === WebSocket.OPEN) this.socket.close(); }
}

async function waitFor(predicate, timeout, description) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    const result = await predicate();
    if (result) return result;
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  throw new Error(`${description} timed out`);
}
async function cdpEvaluate(cdp, expression, awaitPromise = false) {
  const result = await cdp.send("Runtime.evaluate", { expression, awaitPromise, returnByValue: true, userGesture: false }, 30_000);
  if (result.exceptionDetails) throw new Error(safeMessage(result.exceptionDetails.text));
  return result.result?.value;
}
async function closeBrowser(browser, profile, pageCdp, browserCdp, server, report) {
  try { if (pageCdp) { await pageCdp.send("Page.close", {}, 3_000).catch(() => {}); pageCdp.close(); report.cleanup.page_closed = true; } } catch {}
  try { if (browserCdp) { browserCdp.close(); report.cleanup.cdp_closed = true; } } catch {}
  try { if (server) { await new Promise(resolve => server.close(() => resolve())); report.cleanup.server_closed = true; } } catch {}
  if (browser) {
    try { browser.kill("SIGTERM"); } catch {}
    const stopped = await Promise.race([
      new Promise(resolve => browser.once("close", () => resolve(true))),
      new Promise(resolve => setTimeout(() => resolve(false), 4_000)),
    ]);
    if (!stopped) { try { browser.kill("SIGKILL"); } catch {} }
    report.cleanup.browser_processes_retired = browser.exitCode !== null || browser.signalCode !== null;
  }
  if (profile) await rm(profile, { recursive: true, force: true }).catch(() => {});
  report.browser.profile_cleanup_confirmed = !profile || !existsSync(profile);
}

async function runInside(inputRoot, outputRoot) {
  const reportBytes = await readFile(path.join(inputRoot, "bundle/evidence/mac-player-build.json"));
  const reportConsumerBytes = await readFile(path.join(inputRoot, "bundle/evidence/api7-consumer-report.json"));
  const buildReport = JSON.parse(reportBytes.toString("utf8"));
  const consumerReport = JSON.parse(reportConsumerBytes.toString("utf8"));
  const helperHash = await hashFile(fileURLToPath(import.meta.url));
  const serverHash = await hashFile(path.join(inputRoot, "source/serve.mjs"));
  const assets = {};
  for (const [name, [route, mime]] of Object.entries(ASSETS)) {
    const bytes = await readFile(path.join(inputRoot, "bundle/assets", name));
    const recorded = buildReport.assets.files[name];
    if (bytes.length !== recorded.bytes || sha256(bytes) !== recorded.sha256) throw new Error(`input asset changed after staging: ${name}`);
    assets[name] = { bytes: bytes.length, sha256: sha256(bytes), route, mime };
  }
  const fixtureBytes = await readFile(path.join(inputRoot, "controls.a78"));
  if (fixtureBytes.length !== FIXTURE_BYTES || sha256(fixtureBytes) !== FIXTURE_SHA256) throw new Error("staged fixture identity mismatch");
  const report = baseReport({ provenance: {
    source: buildReport.source,
    installed_api7: Object.fromEntries(Object.keys(API7_TUPLE).map(key => [key, buildReport.package[key]])),
    sdk: { image: SDK_IMAGE, requested_platform: SDK_PLATFORM, resolved_platform: SDK_PLATFORM,
      daemon_platform: buildReport.sdk.docker_daemon_platform ?? "not-recorded" },
    build_report_sha256: sha256(reportBytes), consumer_report_sha256: sha256(reportConsumerBytes),
    consumer_package_report_sha256: consumerReport.package.consumer_report_sha256, assets: Object.fromEntries(Object.entries(assets).map(([name, value]) => [name, { bytes: value.bytes, sha256: value.sha256 }])),
    fixture: { bytes: FIXTURE_BYTES, sha256: FIXTURE_SHA256 },
  } }, helperHash, serverHash, { bytes: FIXTURE_BYTES, sha256: FIXTURE_SHA256 }, process.env.LF_CONTAINER_NAME ?? null);
  report.linux_tools.resolved_platform = "linux/amd64";
  report.linux_tools.daemon_platform = buildReport.sdk.docker_daemon_platform ?? "not-recorded";
  const packagesPath = path.join(outputRoot, "runtime-packages.txt");
  if (existsSync(packagesPath)) report.linux_tools.runtime_packages = (await readFile(packagesPath, "utf8")).trim().split(/\r?\n/).filter(Boolean);
  const archive = path.join(inputRoot, CFT_ARCHIVE);
  if (await hashFile(archive) !== CFT_SHA256) throw new Error("pinned browser archive SHA-256 mismatch inside the isolated container");
  const extraction = "/opt/chrome";
  const extracted = spawnSync("unzip", ["-q", archive, "-d", extraction], { encoding: "utf8", timeout: 60_000, maxBuffer: 100_000 });
  if (extracted.status !== 0) throw new Error("pinned browser archive extraction failed inside isolated container");
  const browserPath = path.join(extraction, "chrome-headless-shell-linux64/chrome-headless-shell");
  await requireRegular(browserPath, "pinned Linux headless-shell executable");
  const loader = spawnSync("/lib64/ld-linux-x86-64.so.2", ["--list", browserPath], { encoding: "utf8", timeout: 10_000, maxBuffer: 100_000 });
  if (loader.status !== 0 || /=> not found|error while loading shared libraries/.test(loader.stdout + loader.stderr)) {
    const missing = (loader.stdout + loader.stderr).match(/error while loading shared libraries: ([^:]+)/)?.[1] ?? "unknown library";
    throw new Error(`pinned browser runtime library remains unresolved after offline setup: ${missing}`);
  }
  const { createPlayerServer } = await import(pathToFileURL(path.join(inputRoot, "source/serve.mjs")));
  const profile = await import("node:fs/promises").then(({ mkdtemp }) => mkdtemp("/tmp/libfuturo-api7-profile-"));
  const home = await import("node:fs/promises").then(({ mkdtemp }) => mkdtemp("/tmp/libfuturo-api7-home-"));
  let server; let browser; let browserCdp; let pageCdp; let pageClosed = false;
  const networkEvents = [];
  const runtimeExceptions = [];
  const consoleErrors = [];
  const requestFailures = [];
  const requestUrls = new Map();
  let navigationLoaded = false;
  let documentReady = false;
  try {
    server = await createPlayerServer({ root: path.join(inputRoot, "bundle/assets") });
    const port = server.address().port;
    const origin = `http://127.0.0.1:${port}`;
    const serverMeasurements = {};
    for (const [name, [route, mime]] of Object.entries(ASSETS)) {
      const response = await fetch(`${origin}${route}`);
      const bytes = Buffer.from(await response.arrayBuffer());
      const measured = { status: response.status, mime: response.headers.get("content-type"), bytes: bytes.length, sha256: sha256(bytes) };
      serverMeasurements[name] = measured;
      if (response.status !== 200 || measured.mime !== mime || measured.bytes !== assets[name].bytes || measured.sha256 !== assets[name].sha256) {
        report.server_preflight = { status: "failed", assets: serverMeasurements };
        report.runtime_outcome = "failed";
        report.first_stage = { name: "served-asset", status: "failed", reason: `fixed server response did not match measured asset ${name}` };
        return await writeWorkerReport(outputRoot, report);
      }
    }
    report.server_preflight = { status: "pass", assets: serverMeasurements };
    const args = ["--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage", "--disable-background-networking",
      "--disable-component-update", "--disable-default-apps", "--disable-extensions", "--disable-sync",
      "--metrics-recording-only", "--no-first-run", "--no-default-browser-check", "--remote-debugging-address=127.0.0.1",
      "--remote-debugging-port=0", "--remote-allow-origins=*", `--user-data-dir=${profile}`, "about:blank"];
    browser = spawn(browserPath, args, { env: { HOME: home, TMPDIR: "/tmp", PATH: "/usr/bin:/bin" }, stdio: ["ignore", "ignore", "ignore"] });
    report.browser.launch_count = 1;
    const activePort = path.join(profile, "DevToolsActivePort");
    try {
      await waitFor(async () => existsSync(activePort), 20_000, "headless browser CDP endpoint");
    } catch {
      report.runtime_outcome = "failed";
      report.first_stage = { name: "browser-startup", status: "failed", reason: "pinned headless-shell did not expose a CDP endpoint within 20 seconds" };
      return await writeWorkerReport(outputRoot, report);
    }
    const portText = (await readFile(activePort, "utf8")).split("\n", 1)[0];
    const cdpPort = Number(portText);
    if (!Number.isInteger(cdpPort) || cdpPort < 1 || cdpPort > 65535) throw new Error("headless browser CDP port was invalid");
    const version = await fetch(`http://127.0.0.1:${cdpPort}/json/version`).then(response => response.json());
    report.browser.version_observed = version.Browser ?? null;
    if (version.Browser !== `HeadlessChrome/${CFT_VERSION}`) {
      report.runtime_outcome = "failed";
      report.first_stage = { name: "browser-identity", status: "failed", reason: "running CDP browser version differed from the pinned headless-shell release" };
      return await writeWorkerReport(outputRoot, report);
    }
    report.browser.status = "pass";
    browserCdp = await CdpConnection.connect(version.webSocketDebuggerUrl);
    const targets = await fetch(`http://127.0.0.1:${cdpPort}/json/list`).then(response => response.json());
    const target = targets.find(item => item.type === "page");
    if (!target?.webSocketDebuggerUrl) throw new Error("headless browser page target was missing");
    pageCdp = await CdpConnection.connect(target.webSocketDebuggerUrl);
    pageCdp.onEvent(message => {
      if (message.method === "Page.domContentEventFired") documentReady = true;
      if (message.method === "Page.loadEventFired") navigationLoaded = true;
      if (message.method === "Runtime.exceptionThrown") runtimeExceptions.push(safeMessage(message.params?.exceptionDetails?.text));
      if (message.method === "Runtime.consoleAPICalled" && message.params?.type === "error") {
        consoleErrors.push(safeMessage(message.params.args?.map(argument => argument.value ?? argument.description ?? "").join(" ")));
      }
      if (message.method === "Log.entryAdded" && message.params?.entry?.level === "error") consoleErrors.push(safeMessage(message.params.entry.text));
      if (message.method === "Network.requestWillBeSent") {
        try { requestUrls.set(message.params.requestId, new URL(message.params.request.url).pathname); }
        catch { requestUrls.set(message.params.requestId, "unknown"); }
      }
      if (message.method === "Network.loadingFailed") requestFailures.push({ path: requestUrls.get(message.params.requestId) ?? "unknown",
        type: message.params.type ?? "unknown", blocked: Boolean(message.params.blockedReason) });
      if (message.method === "Network.responseReceived") {
        let route = "unknown";
        try { route = new URL(message.params.response?.url).pathname; } catch {}
        networkEvents.push({ path: route, status: message.params.response?.status ?? null,
          mime: message.params.response?.mimeType ?? null, type: message.params.type ?? "unknown" });
      }
    });
    await pageCdp.send("Page.enable");
    await pageCdp.send("Runtime.enable");
    await pageCdp.send("Network.enable", { maxTotalBufferSize: 20_000_000, maxResourceBufferSize: 10_000_000 });
    await pageCdp.send("Log.enable");
    await pageCdp.send("Page.navigate", { url: `${origin}/` });
    report.page.navigation = "started";
    const deadline = Date.now() + 30_000;
    let current = null;
    while (Date.now() < deadline) {
      current = await cdpEvaluate(pageCdp, `(() => ({ready:document.readyState,status:document.querySelector('#player-status')?.textContent?.trim() ?? null,fileDisabled:document.querySelector('#content-file')?.disabled ?? null,startDisabled:document.querySelector('#start-session')?.disabled ?? null,fileErrorHidden:document.querySelector('#file-error')?.hidden ?? null}))()`);
      if (current.ready === "complete") navigationLoaded = true;
      if (current.status?.includes("Emulator ready") || current.status?.includes("startup failed")) break;
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    report.page.navigation = navigationLoaded || documentReady ? "pass" : "failed";
    report.page.document_ready_state = current?.ready ?? null;
    report.page.status_text = safeMessage(current?.status);
    report.page.file_disabled = current?.fileDisabled ?? null;
    report.page.start_disabled = current?.startDisabled ?? null;
    report.page.file_error_hidden = current?.fileErrorHidden ?? null;
    report.page.exceptions = runtimeExceptions.slice(0, 12);
    report.page.console_errors = consoleErrors.slice(0, 12);
    report.page.network_responses = networkEvents.slice(0, 32);
    report.page.network_failures = requestFailures.slice(0, 12);
    const ready = typeof current?.status === "string" && current.status.includes("Emulator ready") && current.fileDisabled === false;
    if (!ready) {
      report.fallback_module_probe.status = "attempted";
      const moduleResult = await cdpEvaluate(pageCdp, `(async () => {
        try {
          const loaded = await import('/player-wasm.mjs');
          if (typeof loaded.createLibFuturoWebPlayer !== 'function') return {module_import:true,wasm_instantiated:false,bridge_create_result:null,reason:'player factory export absent'};
          const module = await loaded.createLibFuturoWebPlayer({noInitialRun:false});
          const result = typeof module._lfweb_player_create === 'function' ? module._lfweb_player_create() : null;
          return {module_import:true,wasm_instantiated:true,bridge_create_result:result,reason:null};
        } catch (error) { return {module_import:false,wasm_instantiated:false,bridge_create_result:null,reason:String(error?.message ?? error).slice(0,300)}; }
      })()`, true).catch(error => ({ module_import: false, wasm_instantiated: false, bridge_create_result: null, reason: safeMessage(error.message) }));
      report.fallback_module_probe = { status: "complete", module_import: Boolean(moduleResult.module_import),
        wasm_instantiated: Boolean(moduleResult.wasm_instantiated), bridge_create_result: moduleResult.bridge_create_result,
        reason: safeMessage(moduleResult.reason) };
      const moduleAssetFailed = requestFailures.some(item => item.path === "/player-wasm.mjs");
      const wasmAssetFailed = requestFailures.some(item => item.path === "/player-wasm.wasm");
      const wasmInstantiationFailed = consoleErrors.some(text => /wasm|webassembly/i.test(text)) ||
        /wasm|webassembly/i.test(moduleResult.reason ?? "");
      const stage = !navigationLoaded ? "navigation" : moduleAssetFailed ? "module-import" : wasmAssetFailed
        ? "wasm-loading" : wasmInstantiationFailed ? "wasm-instantiation" :
          moduleResult.module_import && moduleResult.wasm_instantiated && moduleResult.bridge_create_result !== 0
            ? "public-bridge-initialization" : "readiness";
      report.runtime_outcome = "failed";
      report.first_stage = { name: stage, status: "failed", reason: safeMessage(current?.status || moduleResult.reason || "page did not report runtime readiness") };
      report.diagnostic.reason = report.first_stage.reason;
      return await writeWorkerReport(outputRoot, report);
    }
    report.readiness = { observed: true, status_text: safeMessage(current.status), file_picker_enabled: true, start_enabled: current.startDisabled === false };
    const dom = await pageCdp.send("DOM.getDocument", { depth: -1, pierce: true });
    const inputNode = await pageCdp.send("DOM.querySelector", { nodeId: dom.root.nodeId, selector: "#content-file" });
    if (!inputNode.nodeId) throw new Error("product file input was not found after readiness");
    await pageCdp.send("DOM.setFileInputFiles", { files: [path.join(inputRoot, "controls.a78")], nodeId: inputNode.nodeId });
    report.fixture_admission.attempted = true;
    await waitFor(async () => {
      const state = await cdpEvaluate(pageCdp, `(() => ({status:document.querySelector('#player-status')?.textContent?.trim() ?? null,startDisabled:document.querySelector('#start-session')?.disabled ?? null}))()`);
      report.fixture_admission.status_text = safeMessage(state.status);
      report.fixture_admission.start_enabled = state.startDisabled === false;
      return state.status?.includes("A78 selected") && state.startDisabled === false;
    }, 12_000, "generated fixture admission");
    report.fixture_admission.accepted = true;
    report.runtime_outcome = "ready";
    report.first_stage = { name: "ready-and-picker-admission", status: "pass", reason: "running pinned headless browser reached readiness and admitted the generated API 7 fixture" };
    report.diagnostic.reason = "diagnostic stopped after fixture admission; Start was not clicked";
    return await writeWorkerReport(outputRoot, report);
  } catch (error) {
    report.runtime_outcome = report.browser.launch_count > 0 ? "failed" : "not-run";
    report.first_stage = { name: report.browser.launch_count > 0 ? "runtime-diagnostic" : "setup", status: report.runtime_outcome,
      reason: safeMessage(error.message) };
    report.diagnostic.reason = safeMessage(error.message);
    report.page.exceptions = runtimeExceptions.slice(0, 12);
    report.page.console_errors = consoleErrors.slice(0, 12);
    report.page.network_responses = networkEvents.slice(0, 32);
    report.page.network_failures = requestFailures.slice(0, 12);
    return await writeWorkerReport(outputRoot, report);
  } finally {
    await closeBrowser(browser, profile, pageCdp, browserCdp, server, report);
    await rm(home, { recursive: true, force: true }).catch(() => {});
    report.browser.home_cleanup_confirmed = !existsSync(home);
    if (!report.cleanup.browser_processes_retired && report.browser.launch_count === 0) report.cleanup.browser_processes_retired = true;
    if (report.runtime_outcome === "ready") report.first_stage.reason = "pinned browser reached readiness and accepted the generated API 7 fixture; Start was not clicked";
  }
}

async function writeWorkerReport(root, report) {
  const temporary = path.join(root, "diagnostic.json.tmp");
  const destination = path.join(root, "diagnostic.json");
  await writeFile(temporary, `${JSON.stringify(report, null, 2)}\n`, { flag: "wx", mode: 0o600 });
  const { rename } = await import("node:fs/promises");
  await rename(temporary, destination);
}

async function verifyReport(file) {
  const absolute = path.resolve(ROOT, file);
  if (!inside(path.join(ROOT, "build"), absolute)) throw new Error("report must be under ignored build/");
  await requireRegular(absolute, "diagnostic report");
  const report = JSON.parse(await readFile(absolute, "utf8"));
  validateReport(report);
  process.stdout.write(`api7_headless_readiness_report: outcome=${report.runtime_outcome} stage=${report.first_stage.name} cleanup=pass\n`);
}

async function main() {
  const args = process.argv.slice(2);
  if (args[0] === "--run" && args.length === 3) return runOuter(args[1], args[2]);
  if (args[0] === "--verify-report" && args.length === 2) return verifyReport(args[1]);
  if (args[0] === "--inside" && args.length === 3) return runInside(args[1], args[2]);
  throw new Error("usage: api7-headless-readiness.mjs --run <bundle> <report> | --verify-report <report> | --inside <input> <output>");
}

main().then(code => { process.exitCode = code; }).catch(error => {
  process.stderr.write(`api7_headless_readiness: ${safeMessage(error.message)}\n`);
  process.exitCode = 1;
});
