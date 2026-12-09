import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtemp, readFile, rm, symlink, writeFile } from "node:fs/promises";
import { request as httpRequest } from "node:http";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { createPlayerServer } from "../../examples/web-player/serve.mjs";

const PROJECT_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

test("Mac player preflight verifies pinned metadata without launching Chrome", async () => {
  const shell = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-macos-player.sh"), "utf8");
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const shellCode = shell.split(/\r?\n/).filter(line => !/^\s*#/.test(line)).join("\n");
  const runnerCall = shellCode.indexOf('node "$ROOT_DIR/tests/browser/mac-player.mjs"');
  assert.ok(runnerCall >= 0, "the build route must invoke the native browser runner");
  assert.match(shellCode, /readonly CFT_VERSION='158\.0\.8127\.36'/,
    "the native CFT version pin must remain literal and exact");

  const preflight = shellCode.slice(0, runnerCall);
  assert.doesNotMatch(preflight, /\$CHROME_BINARY[^\n]*--version|\$\(\s*["']?\$CHROME_BINARY["']?\s+--version/,
    "preflight must not execute Chrome, including inside command substitution");
  assert.match(preflight, /if \[\[ "\$CFT_ACTUAL_SHA256" != "\$CFT_SHA256" \]\]/,
    "the exact archive digest check must remain before extraction");
  assert.match(preflight, /chrome-mac-arm64\/Google Chrome for Testing\.app\/Contents\/MacOS\/Google Chrome for Testing/,
    "the expected executable path must remain checked in the archive");
  assert.match(preflight, /chrome-mac-arm64\/Google Chrome for Testing\.app\/Contents\/Info\.plist/,
    "the expected bundle metadata path must be checked in the archive");
  assert.match(preflight, /case "\$CHROME_REAL_BINARY" in\s+"\$CHROME_EXTRACT_DIR"\/\*\)/,
    "the executable must remain confined to the run-owned extraction directory");
  assert.match(preflight, /(?:readonly\s+)?CHROME_INFO_PLIST="\$CHROME_APP\/Contents\/Info\.plist"/,
    "the extracted Info.plist must be bound to the pinned bundle");
  assert.match(preflight, /-L "\$CHROME_INFO_PLIST" \|\| ! -f "\$CHROME_INFO_PLIST"/,
    "metadata must be a regular non-symlink file");
  assert.match(preflight, /CHROME_REAL_INFO_PLIST/);
  assert.match(preflight, /CHROME_REAL_CONTENTS/);
  assert.match(preflight, /\/usr\/bin\/plutil -extract CFBundleShortVersionString raw -expect string -o - "\$CHROME_INFO_PLIST"/,
    "the bundle version must be read as a string by the system plist parser");
  assert.match(preflight, /if ! CHROME_BUNDLE_VERSION="\$\(/,
    "plist parser failure must stop the route before the runner");
  assert.match(preflight, /"\$CHROME_BUNDLE_VERSION" != "\$CFT_VERSION"/,
    "the extracted version must match the pinned version by exact equality");

  assert.equal((route.match(/\bspawn\(BINARY,/g) ?? []).length, 1,
    "the visible runner must contain exactly one pinned Chrome launch");
  const launch = route.match(/browserProcess = spawn\(BINARY, \[([\s\S]*?)\], \{([\s\S]*?)\}\);/);
  assert.ok(launch, "the sole launch must use the validated binary path");
  assert.match(launch[1], /--use-mock-keychain/);
  assert.match(launch[1], /--user-data-dir=\$\{profile\}/);
  assert.match(launch[2], /HOME:\s*browserHome/);
  assert.match(route, /browserInfo\.Browser === `Chrome\/\$\{EXPECTED_VERSION\}`/,
    "CDP must keep checking the running browser identity");
});

test("dirty Mac player routes check foreground access before Docker work", async () => {
  const wrapper = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-host-worktree.sh"), "utf8");
  const foregroundQuery = wrapper.indexOf("/usr/bin/osascript -e");
  const cacheCreation = wrapper.indexOf('mkdir -p "$BROWSER_CACHE_DIR"');
  const snapshotCreation = wrapper.indexOf('mktemp -d "${TMPDIR:-/tmp}/libfuturo-browser-host.XXXXXX"');
  const packageRoute = wrapper.indexOf("scripts/check-browser-package.sh --api7-package-only");

  assert.ok(foregroundQuery >= 0, "the dirty-source native route must query foreground access");
  assert.ok(cacheCreation > foregroundQuery && snapshotCreation > foregroundQuery && packageRoute > foregroundQuery,
    "the host-access query must run before cache, snapshot, and Docker package work");
  assert.match(wrapper, /\[\[ "\$SCENARIO" == mac-player \|\| "\$SCENARIO" == mac-player-smoke \]\]/,
    "only native browser routes that need visible app automation should require foreground access");
  assert.match(wrapper, /FRONTMOST_PROCESS_ID="\$\(\/usr\/bin\/osascript/);
  assert.match(wrapper, /FRONTMOST_PROCESS_ID" =~ \^\[1-9\]\[0-9\]\*\$/);
  assert.match(wrapper, /refusing before Docker work/);
});

test("native browser entry points require a real macOS GUI before Chrome launch", async () => {
  const shellSource = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-macos-player.sh"), "utf8");
  const runnerSource = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const shellModeValidation = shellSource.indexOf("--build-only|--smoke|--qualify");
  const shellMacCheck = shellSource.indexOf('"$(uname -s)"');
  const runnerFrontmostCheck = runnerSource.indexOf("preLaunchFrontmostIdentity = processIdentity(frontmostProcessId());");
  const runnerEnvironmentCheck = runnerSource.indexOf('assert(required.every(Boolean), "browser route environment is incomplete")');
  const runnerLaunch = runnerSource.indexOf("browserProcess = spawn(BINARY");
  assert.ok(shellModeValidation >= 0 && shellModeValidation < shellMacCheck,
    "the supported native modes must be validated before platform preflight");
  assert.doesNotMatch(shellSource, /native browser launch is disabled/,
    "the obsolete unconditional native launch stop must be removed");
  assert.ok(runnerEnvironmentCheck >= 0 && runnerFrontmostCheck > runnerEnvironmentCheck && runnerLaunch > runnerFrontmostCheck,
    "the direct runner must verify GUI access before the pinned Chrome process is spawned");
  assert.match(runnerSource, /function frontmostProcessId\(\)/,
    "the direct runner must check the actual frontmost macOS process");
  assert.match(runnerSource, /function processIdentity\(pid\)/,
    "foreground restoration must retain a stable identity beyond the process ID");
  assert.match(runnerSource, /function matchesProcessIdentity\(identity\)/,
    "the runner must revalidate the same process before activating it");
  assert.match(runnerSource, /processStartTime\(identity\.pid\) === identity\.startTime/,
    "a reused PID must not be treated as the original foreground process");
  assert.match(runnerSource, /activateExistingProcess\(preLaunchFrontmostIdentity,/,
    "restoration must activate the identity captured before Chrome launch");
  assert.match(runnerSource, /--use-mock-keychain/,
    "the native run must keep Chromium's mock Keychain mode");
  assert.match(runnerSource, /HOME:\s*browserHome/,
    "the native run must isolate Chrome from the maintainer's home directory");

  const direct = spawnSync(process.execPath, [path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs")],
    { cwd: PROJECT_ROOT, encoding: "utf8", timeout: 5_000, env: {} });
  assert.equal(direct.status, 1);
  assert.match(direct.stdout, /status=qualification-incomplete/);
});

test("API 7 diagnostic cleanup requires direct exit, drained stdio, and exact retirement", async () => {
  const caller = await readFile(path.join(PROJECT_ROOT, "tests/browser/api7-headless-readiness.mjs"), "utf8");
  const cleanup = await readFile(path.join(PROJECT_ROOT, "tests/browser/docker-container-cleanup.mjs"), "utf8");
  assert.match(caller, /docker-container-cleanup\.mjs/);
  assert.match(caller, /await copyFile\(path\.join\(ROOT, "tests\/browser\/docker-container-cleanup\.mjs"/,
    "the copied worker receives the same lifecycle helper as the host process");
  assert.match(caller, /recordDockerChildLifecycle\(record, result\)/);
  assert.match(caller, /recordDockerChildLifecycle\(containerRecord, exit\)/);
  assert.match(caller, /"--cidfile", cidFilePath/);
  assert.match(caller, /org\.libfuturo\.project=libfuturo/);
  assert.match(caller, /org\.libfuturo\.task=browser-host-phase-13/);
  assert.match(caller, /org\.libfuturo\.stage=/);
  assert.match(caller, /org\.libfuturo\.run=/);
  assert.match(cleanup, /container", "ls", "--all", "--no-trunc"/);
  assert.match(cleanup, /"rm", "-f", id/);
  assert.match(cleanup, /child\.once\("spawn", \(\) => \{\s*if \(settled\) return;\s*started = true;/);
  assert.match(cleanup, /child\.once\("exit"/);
  assert.match(cleanup, /child\.once\("close"/);
  assert.match(cleanup, /code: exitObserved \? exitCode : null/);
  assert.match(cleanup, /close_wait_expired: closeWaitExpired/);
  assert.equal((caller.match(/waitForDockerChild\(child/g) ?? []).length, 2,
    "both Docker invocations use the shared bounded child supervisor");
  assert.match(caller, /const processFailure = dockerCommandFailed\(result\)/);
  assert.match(caller, /base\.runtime_outcome = result\.started \? "failed" : "not-run"/);
  assert.match(caller, /report\.first_stage\?\.name !== "linux-sdk-preflight"/,
    "the setup catch does not erase a failed preflight lifecycle");
  assert.match(caller, /const workerCommandFailed = dockerCommandFailed\(exit\)/);
  assert.match(caller, /report\.runtime_outcome = dockerWorkerRuntimeOutcome\(exit, report\.runtime_outcome\)/,
    "every started worker lifecycle failure downgrades the worker's reported outcome");
  assert.match(caller, /report\.runtime_outcome = exit\.started \? "failed" : "not-run"/,
    "a launched worker without required evidence remains failed after a clean exit");
  assert.match(caller, /report\.first_stage = \{ name: "setup", status: exit\.started \? "failed" : "not-run"/);
  assert.match(caller, /worker report was withheld/);
  assert.ok(caller.indexOf("applyContainerCleanup(report, cleanupResults)") < caller.indexOf("existsSync(workerReportPath)"),
    "worker evidence is read only after exact-ID retirement has been confirmed");
  assert.match(caller, /validateReport\(report, \{ requireContainerRetired: false \}\)/,
    "a failed diagnostic can still be published when retirement cannot be confirmed");
  assert.match(caller, /return 0;/, "the diagnostic publisher retains its established exit status");
});
test("headless readiness diagnostic fallback uses the exact fixed-server route", async () => {
  const helper = await readFile(path.join(PROJECT_ROOT, "tests/browser/api7-headless-readiness.mjs"), "utf8");
  assert.match(helper, /await import\('\/player-wasm\.mjs'\)/,
    "the fresh module instance must use the fixed server's allowlisted route");
  assert.doesNotMatch(helper, /player-wasm\.mjs\?libfuturo-diagnostic=/,
    "the fixed route rejects query strings, so diagnostics must not add one");
});

test("native Mac Emscripten containers are run-named, task-labeled, and auto-removed", async () => {
  const packageScript = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-package.sh"), "utf8");
  const consumerScript = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-api7-consumer.sh"), "utf8");
  const playerScript = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-macos-player.sh"), "utf8");
  assert.match(packageScript, /docker run --rm --name "\$DOCKER_CONTAINER_NAME"/);
  assert.match(packageScript, /readonly DOCKER_CONTAINER_NAME="\$\{DOCKER_NAME_PREFIX\}-\$\{DOCKER_STAGE_LABEL\}-\$\{RUN_ID\}"/);
  assert.match(packageScript, /--label 'com\.libfuturo\.project=libfuturo'/);
  assert.match(packageScript, /--label "com\.libfuturo\.task=\$DOCKER_TASK_LABEL"/);
  assert.match(packageScript, /--label "com\.libfuturo\.stage=\$DOCKER_STAGE_LABEL"/);
  assert.match(packageScript, /--label "com\.libfuturo\.run-id=\$RUN_ID"/);
  assert.match(packageScript, /--label "com\.libfuturo\.parent-run=\$DOCKER_PARENT_RUN_ID"/);
  assert.match(consumerScript, /docker run --rm --name "\$DOCKER_CONTAINER_NAME"/);
  assert.match(consumerScript, /readonly DOCKER_CONTAINER_NAME="\$\{DOCKER_NAME_PREFIX\}-api7-consumer-\$\{DOCKER_RUN_ID\}"/);
  assert.match(consumerScript, /--label 'com\.libfuturo\.project=libfuturo'/);
  assert.match(consumerScript, /--label "com\.libfuturo\.task=\$DOCKER_TASK_LABEL"/);
  assert.match(consumerScript, /--label 'com\.libfuturo\.stage=api7-consumer'/);
  assert.match(consumerScript, /--label "com\.libfuturo\.run-id=\$DOCKER_RUN_ID"/);
  assert.match(consumerScript, /--label "com\.libfuturo\.parent-run=\$DOCKER_PARENT_RUN_ID"/);
  assert.match(playerScript, /docker run --rm --name "libfuturo-browser-host-mac-player-build-\$\{RUN_ID\}"/);
  assert.match(playerScript, /LIBFUTURO_DOCKER_NAME_PREFIX=libfuturo-browser-host-mac-player/);
  assert.match(playerScript, /LIBFUTURO_DOCKER_TASK_LABEL=browser-host-mac-player/);
  assert.match(playerScript, /LIBFUTURO_DOCKER_STAGE_LABEL=api7-package/);
  assert.match(playerScript, /--label 'com\.libfuturo\.project=libfuturo'/);
  assert.match(playerScript, /--label 'com\.libfuturo\.task=browser-host-mac-player'/);
  assert.match(playerScript, /--label 'com\.libfuturo\.stage=player-build'/);
  assert.match(playerScript, /--label "com\.libfuturo\.run-id=\$RUN_ID"/);
  assert.match(playerScript, /--label "com\.libfuturo\.parent-run=\$DOCKER_PARENT_RUN_ID"/);
  const assertNoNamedVolumes = (source, label) => {
    assert.doesNotMatch(source, /docker\s+volume\s+create|--mount(?:\s+|=)["']?type=volume(?:,|\s)|--volume(?:=|\s)/,
      `${label} must not create or mount a Docker volume`);
    const legacyVolumeArguments = [...source.matchAll(/(?:^|\n)\s*-v\s+["']?([^"\s]+)/gm)]
      .map(([, volumeArgument]) => volumeArgument);
    const isProjectBind = volumeArgument => {
      const [volumeSource, volumeTarget] = volumeArgument.split(":");
      const knownSource = volumeSource?.startsWith("/") ||
        /^\$(?:SOURCE_DIR|RUN_DIR|BROWSER_CACHE_DIR|APT_CACHE_DIR|APT_CACHE_CONFIG)(?:\/|$)/.test(volumeSource ?? "");
      return Boolean(knownSource && volumeTarget?.startsWith("/"));
    };
    assert.ok(legacyVolumeArguments.every(isProjectBind),
      `${label} may use only source-to-target bind mounts; named and anonymous volumes are forbidden`);
  };
  assertNoNamedVolumes(packageScript, "the API 7 package container");
  assertNoNamedVolumes(consumerScript, "the API 7 consumer container");
  assertNoNamedVolumes(playerScript, "the player build container");
});

async function makeAssetRoot(t) {
  const root = await mkdtemp(path.join(os.tmpdir(), "libfuturo-web-player-"));
  t.after(() => rm(root, { recursive: true, force: true }));
  const assets = {
    "index.html": "<!doctype html><title>Player</title>\n",
    "player.mjs": "export const player = true;\n",
    "player.css": "body { color: black; }\n",
    "player-wasm.mjs": "export default async function load() {}\n",
    "player-wasm.wasm": Buffer.from([0, 97, 115, 109, 1, 0, 0, 0]),
    "NOTICE-palette.md": "Palette notice\n",
  };
  await Promise.all(Object.entries(assets).map(([name, contents]) =>
    writeFile(path.join(root, name), contents)));
  const server = await createPlayerServer({ root });
  t.after(() => new Promise(resolve => server.close(resolve)));
  return { root, server, assets };
}

function get(server, route, { method = "GET", host } = {}) {
  return new Promise((resolve, reject) => {
    const port = server.address().port;
    const request = httpRequest({
      host: "127.0.0.1",
      port,
      method,
      path: route,
      headers: { Host: host ?? `127.0.0.1:${port}` },
    }, response => {
      const chunks = [];
      response.on("data", chunk => chunks.push(chunk));
      response.on("end", () => resolve({
        status: response.statusCode,
        headers: response.headers,
        body: Buffer.concat(chunks),
      }));
    });
    request.on("error", reject);
    request.end();
  });
}

test("serves only the named player assets with safe headers and correct wasm MIME", async t => {
  const { server, assets } = await makeAssetRoot(t);
  const routes = [
    ["/", "index.html", "text/html; charset=utf-8"],
    ["/index.html", "index.html", "text/html; charset=utf-8"],
    ["/player.mjs", "player.mjs", "text/javascript; charset=utf-8"],
    ["/player.css", "player.css", "text/css; charset=utf-8"],
    ["/player-wasm.mjs", "player-wasm.mjs", "text/javascript; charset=utf-8"],
    ["/player-wasm.wasm", "player-wasm.wasm", "application/wasm"],
    ["/NOTICE-palette.md", "NOTICE-palette.md", "text/markdown; charset=utf-8"],
  ];

  for (const [route, name, mime] of routes) {
    const response = await get(server, route);
    assert.equal(response.status, 200, route);
    assert.equal(response.headers["content-type"], mime, route);
    assert.deepEqual(response.body, Buffer.from(assets[name]), route);
    assert.equal(response.headers["cache-control"], "no-store");
    assert.equal(response.headers["x-content-type-options"], "nosniff");
    assert.equal(response.headers["referrer-policy"], "no-referrer");
    assert.match(response.headers["content-security-policy"], /default-src 'self'/);
    assert.match(response.headers["content-security-policy"], /'wasm-unsafe-eval'/);
  }
});

test("serves HEAD metadata without a body", async t => {
  const { server, assets } = await makeAssetRoot(t);
  const response = await get(server, "/player-wasm.wasm", { method: "HEAD" });
  assert.equal(response.status, 200);
  assert.equal(response.headers["content-type"], "application/wasm");
  assert.equal(response.headers["content-length"], String(assets["player-wasm.wasm"].length));
  assert.equal(response.body.length, 0);
});

test("rejects an unexpected Host header", async t => {
  const { server } = await makeAssetRoot(t);
  const response = await get(server, "/", { host: "localhost" });
  assert.equal(response.status, 403);
  assert.match(response.body.toString(), /^Forbidden\n$/);
});

test("rejects methods other than GET and HEAD", async t => {
  const { server } = await makeAssetRoot(t);
  const response = await get(server, "/", { method: "POST" });
  assert.equal(response.status, 405);
  assert.equal(response.headers.allow, "GET, HEAD");
  assert.match(response.body.toString(), /^Method not allowed\n$/);
});

test("rejects unknown, traversal, and query-string routes without disclosing paths", async t => {
  const { server } = await makeAssetRoot(t);
  for (const route of ["/missing", "/../secret", "/%2e%2e/secret", "/player.mjs?download=1"]) {
    const response = await get(server, route);
    assert.equal(response.status, 404, route);
    assert.match(response.body.toString(), /^Not found\n$/, route);
    assert.equal(response.body.toString().includes("secret"), false, route);
    assert.equal(response.body.toString().includes(process.cwd()), false, route);
  }
});

test("refuses symlinked assets", async t => {
  const { root, server } = await makeAssetRoot(t);
  const outside = await mkdtemp(path.join(os.tmpdir(), "libfuturo-web-player-outside-"));
  t.after(() => rm(outside, { recursive: true, force: true }));
  await writeFile(path.join(outside, "secret.mjs"), "private data");
  await rm(path.join(root, "player.mjs"));
  await symlink(path.join(outside, "secret.mjs"), path.join(root, "player.mjs"));

  const response = await get(server, "/player.mjs");
  assert.equal(response.status, 404);
  assert.equal(response.body.toString(), "Not found\n");
  assert.equal(response.body.toString().includes("private data"), false);
});

test("validates the configured port range", async t => {
  const root = await mkdtemp(path.join(os.tmpdir(), "libfuturo-web-player-port-"));
  t.after(() => rm(root, { recursive: true, force: true }));
  await assert.rejects(createPlayerServer({ root, port: 65536 }), /port must be an integer/);
});

test("production CMake contract pins the relocated API 7 player tuple", async () => {
  const cmake = await readFile(path.join(PROJECT_ROOT, "examples/web-player/CMakeLists.txt"), "utf8");
  const bridge = await readFile(path.join(PROJECT_ROOT, "examples/web-player/player.c"), "utf8");
  for (const exact of [
    "EXPECTED_MUHTARI_API_REVISION STREQUAL \"7\"",
    "libfuturo_web_CORE_VERSION STREQUAL \"0.10.0\"",
    "libfuturo_web_CORE_SOURCE_REVISION STREQUAL",
    "d5fd241e3f4d701d73867cc2e465c56a6fe6793d",
    "muhtari-ntsc-v1",
    "muhtari-ntsc-joystick-default",
    "player.css",
    "NOTICE-palette.md",
  ]) assert.ok(cmake.includes(exact), `missing build contract: ${exact}`);
  assert.ok(bridge.includes("LF_CAP_IN_MEMORY_MEDIA_COPY"));
  assert.ok(bridge.includes("LF_CAP_SNAPSHOT"));
  assert.ok(bridge.includes("LFWEB_MAX_CONTENT_BYTES 1048704U"));
  assert.ok(bridge.includes("LFWEB_SUPPORTED_INPUT UINT32_C(0x0003F3F3)"));
});

test("native qualification checks accessible names used by the product page", async () => {
  const html = await readFile(path.join(PROJECT_ROOT, "examples/web-player/index.html"), "utf8");
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  for (const name of ["No cartridge selected", "Game controls", "Game screen"]) {
    assert.ok(html.includes(name), `product page is missing accessible name: ${name}`);
    assert.ok(route.includes(`axNames.includes("${name}")`), `native qualification is missing accessible name: ${name}`);
  }
});

test("native qualification proves Shift+Tab leaves the playfield to the preceding control", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  assert.match(route, /addEventListener\('keydown',[\s\S]*?shiftKey: event\.shiftKey/,
    "keyboard observations must retain the Shift modifier");
  assert.match(route, /await key\(pageCdp, "keyDown", "Tab", "Tab", 8\)/,
    "CDP Shift+Tab must send the Shift modifier bit");
  assert.match(route, /reverseTab\.active === "select-console"/,
    "reverse tab order from the playfield must reach the preceding native control");
  assert.match(route, /reverseTab\.keys\.some\(k => k\.code === "Tab" && k\.shiftKey && !k\.prevented(?: && k\.target === "playfield")?\)/,
    "Shift+Tab must reach the playfield without being prevented");
  assert.match(route, /focusAndEscape\.activeHref\.endsWith\("\/NOTICE-palette\.md"\)/,
    "forward Tab must continue from the playfield to the next native link");
});

test("console actions preserve the hidden attribute despite their flex layout", async () => {
  const css = await readFile(path.join(PROJECT_ROOT, "examples/web-player/player.css"), "utf8");
  assert.match(css, /\.console-actions\[hidden\]\s*\{\s*display:\s*none\s*;/);
});

test("native qualification activates and restores the same already-running process", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  assert.match(route, /get unix id of first process whose frontmost is true/);
  assert.match(route, /set frontmost of \(first process whose unix id is \$\{identity\.pid\}\) to true/);
  assert.match(route, /bundle identifier of first process whose unix id is/);
  assert.match(route, /function processIdentity\(pid\)/);
  assert.match(route, /function matchesProcessIdentity\(identity\)/);
  assert.match(route, /processStartTime\(identity\.pid\) === identity\.startTime/);
  assert.match(route, /activateExistingProcess\(preLaunchFrontmostIdentity,/);
  assert.match(route, /browserProcess\.pid/);
  assert.doesNotMatch(route, /tell application id/);
});

test("each native zoom shortcut activates, checks, and sends keys to the pinned process in one System Events script", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const helper = route.match(/function activateAndPressZoomShortcutForProcess\(identity\) \{([\s\S]*?)\n\}/)?.[1];
  assert.ok(helper, "missing process-identity guarded zoom helper");
  assert.match(helper, /set frontmost of \(first process whose unix id is \$\{identity\.pid\}\) to true/);
  assert.match(helper, /frontmost of \(first process whose unix id is \$\{identity\.pid\}\)/);
  assert.match(helper, /bundle identifier of \(first process whose unix id is \$\{identity\.pid\}\)/);
  assert.match(helper, /return \(\(unix id of \(first process whose frontmost is true\)\) as string\)/);
  assert.match(helper, /error "pinned browser process identity is no longer frontmost"/);
  assert.doesNotMatch(helper, /matchesProcessIdentity\(identity\)/,
    "the activation and keypress must remain one System Events operation");
  assert.match(helper, /keystroke "\+" using \{command down\}/);
  assert.equal((route.match(/activateAndPressZoomShortcutForProcess\(browserProcessIdentity\)/g) ?? []).length, 2,
    "the initial and repeated zoom keys must each activate and guard the same process");
});

test("default browser screenshot is captured before changing zoom", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const defaultCapture = route.indexOf("report.screenshots.default =");
  const zoomShortcut = route.indexOf("activateAndPressZoomShortcutForProcess(browserProcessIdentity)");
  assert.ok(defaultCapture >= 0 && zoomShortcut >= 0 && defaultCapture < zoomShortcut,
    "the default screenshot must be captured before the real browser zoom shortcut");
});

test("each native viewport screenshot first resets browser scroll to the page top", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const captures = [...route.matchAll(/Page\.captureScreenshot/g)].map(match => match.index);
  assert.equal(captures.length, 4, "the native route captures running actions, narrow, default, and actual-zoom views");
  const viewportCaptures = [
    route.indexOf('const narrowShot = await pageCdp.send("Page.captureScreenshot"'),
    route.indexOf('const defaultShot = await pageCdp.send("Page.captureScreenshot"'),
    route.indexOf('const zoomShot = await pageCdp.send("Page.captureScreenshot"'),
  ];
  assert.ok(viewportCaptures.every(position => position >= 0), "all three viewport captures must remain explicit");
  assert.deepEqual(viewportCaptures, [...viewportCaptures].sort((left, right) => left - right),
    "the viewport captures remain ordered 320px, default, actual zoom");
  let previousCapture = -1;
  for (const capture of viewportCaptures) {
    const topReset = route.lastIndexOf("await scrollPageToTop(pageCdp);", capture);
    assert.ok(topReset > previousCapture,
      "each viewport image must reset scroll after the preceding screenshot and before capture");
    previousCapture = capture;
  }
  assert.match(route, /async function scrollPageToTop\(cdp\)[\s\S]*?window\.scrollTo\(0, 0\)[\s\S]*?assert\(atTop/);
});

test("running actions are checked and cropped below the full picker row before Pause", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const guard = route.indexOf("assert(geometry && geometry.pass === true");
  const clipCapture = route.indexOf('cdp.send("Page.captureScreenshot", {\n    format: "png", captureBeyondViewport: false, fromSurface: true, clip: geometry.clip');
  const runningCheck = route.indexOf("const runningActions = await evaluate(pageCdp,");
  const runningCapture = route.indexOf("const runningActionCapture = await captureRunningActions(pageCdp)");
  const firstPause = route.indexOf('await click(pageCdp, "#pause-session");');
  assert.ok(guard >= 0 && clipCapture > guard && runningCheck > 0 && runningCapture > runningCheck &&
    firstPause > runningCapture, "the live action checks and crop guard must complete before Pause");
  assert.match(route, /pickerParts = \[[\s\S]*?#content-file[\s\S]*?#file-profile-hint[\s\S]*?#file-replacement-help/);
  assert.match(route, /const pickerExcluded = clip\.y >= pickerBottom \+ 8/);
  assert.match(route, /withinVisibleSurface = clip\.x >= viewport\.left[\s\S]*?clip\.y \+ clip\.height <= viewport\.bottom/);
  assert.match(route, /report\.screenshots\.running_actions = runningActionCapture\.screenshot/);
  assert.match(route, /mac-player-running-actions\.png/);
  const viewportCaptureStart = route.indexOf("const narrowShot = await pageCdp.send");
  const stop = route.indexOf('await click(pageCdp, "#stop-session");');
  assert.ok(viewportCaptureStart > stop,
    "the post-Stop full-page viewport captures must not run while selected content is active");
});

test("native browser launch restores the process that was frontmost before launch", async () => {
  const route = await readFile(path.join(PROJECT_ROOT, "tests/browser/mac-player.mjs"), "utf8");
  const capture = route.indexOf("preLaunchFrontmostIdentity = processIdentity(frontmostProcessId());");
  const launch = route.indexOf("browserProcess = spawn(BINARY");
  assert.ok(capture >= 0 && launch >= 0 && capture < launch,
    "capture the existing frontmost process before spawning Chrome for Testing");
  assert.match(route, /prior_foreground_process_restored/);
  assert.match(route, /activateExistingProcess\(preLaunchFrontmostIdentity,/);
});

test("worktree preservation leaves the browser-bound build report byte-identical", async () => {
  const wrapper = await readFile(path.join(PROJECT_ROOT, "scripts/check-browser-host-worktree.sh"), "utf8");
  assert.match(wrapper, /cp -pR? \"\$player_evidence\/\$report\" \"\$destination\/evidence\/\$report\"/);
  assert.match(wrapper, /mac-player-running-actions\.png/);
  assert.match(wrapper, /mac-player-assets-path\.txt/);
  assert.doesNotMatch(wrapper, /preserved_assets_directory/);
  assert.doesNotMatch(wrapper, /writeFileSync\(reportPath/);
});
