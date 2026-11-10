import { createHash } from "node:crypto";
import { execFile, spawn } from "node:child_process";
import { createServer } from "node:http";
import { createReadStream, existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync, createWriteStream } from "node:fs";
import { once } from "node:events";
import path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);
const requiredEnv = [
  "LIBFUTURO_BROWSER_BINARY",
  "LIBFUTURO_BROWSER_VERSION",
  "LIBFUTURO_BROWSER_ARCHIVE",
  "LIBFUTURO_BROWSER_ARCHIVE_SHA256",
  "LIBFUTURO_CFT_REVISION",
  "LIBFUTURO_CFT_URL",
  "LIBFUTURO_CONSUMER_DIR",
  "LIBFUTURO_CONSUMER_REPORT",
  "LIBFUTURO_BROWSER_REPORT",
  "LIBFUTURO_BROWSER_RUNTIME_PACKAGES",
  "LIBFUTURO_SDK_IMAGE",
  "LIBFUTURO_SDK_PLATFORM",
  "LIBFUTURO_SOURCE_REVISION",
];

function requireEnvironment() {
  for (const name of requiredEnv) {
    if (!process.env[name]) throw new Error(`missing environment setting: ${name}`);
  }
  if (typeof WebSocket !== "function") {
    throw new Error("this pinned Node runtime does not provide its built-in WebSocket");
  }
}

function sha256(bytes) {
  return createHash("sha256").update(bytes).digest("hex");
}

async function hashFile(filePath) {
  const hash = createHash("sha256");
  for await (const chunk of createReadStream(filePath)) hash.update(chunk);
  return hash.digest("hex");
}

function delay(milliseconds) {
  return new Promise(resolve => setTimeout(resolve, milliseconds));
}

function cleanMessage(value) {
  return String(value ?? "").replace(/(?:https?|file):\/\/[^\s)]+/g, "[url]").slice(0, 320);
}

class CdpConnection {
  constructor(socket) {
    this.socket = socket;
    this.nextId = 0;
    this.pending = new Map();
    this.listeners = new Set();
    socket.addEventListener("message", event => {
      let message;
      try {
        message = JSON.parse(typeof event.data === "string" ? event.data : String(event.data));
      } catch {
        this.listeners.forEach(listener => listener({ method: "Harness.protocolError" }));
        return;
      }
      if (Number.isInteger(message.id)) {
        const pending = this.pending.get(message.id);
        if (!pending) return;
        clearTimeout(pending.timer);
        this.pending.delete(message.id);
        if (message.error) pending.reject(new Error(`CDP ${pending.method} failed: ${message.error.message}`));
        else pending.resolve(message.result ?? {});
      } else if (message.method) {
        this.listeners.forEach(listener => listener(message));
      }
    });
    socket.addEventListener("close", () => {
      for (const pending of this.pending.values()) {
        clearTimeout(pending.timer);
        pending.reject(new Error("CDP connection closed before a command completed"));
      }
      this.pending.clear();
    });
  }

  static async connect(url) {
    const socket = new WebSocket(url);
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("timed out connecting to the local CDP endpoint")), 10_000);
      socket.addEventListener("open", () => {
        clearTimeout(timer);
        resolve();
      }, { once: true });
      socket.addEventListener("error", () => {
        clearTimeout(timer);
        reject(new Error("could not connect to the local CDP endpoint"));
      }, { once: true });
    });
    return new CdpConnection(socket);
  }

  onEvent(listener) {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  send(method, params = {}) {
    const id = ++this.nextId;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error(`timed out waiting for CDP ${method}`));
      }, 10_000);
      this.pending.set(id, { method, resolve, reject, timer });
      this.socket.send(JSON.stringify({ id, method, params }));
    });
  }

  close() {
    if (this.socket.readyState === WebSocket.OPEN) this.socket.close();
  }
}

function expectedScenarioResults(packageInfo, browserPayload, scenario) {
  if (!browserPayload || !browserPayload.results || !browserPayload.failures) {
    throw new Error("browser page did not return the expected result envelope");
  }
  if (browserPayload.failures.length !== 0) {
    throw new Error("browser page reported a runtime failure");
  }

  if (scenario === "identity") {
    const positive = browserPayload.results.positive;
    const mismatch = browserPayload.results.mismatch;
    const expectedCoreBuild = `muhtari-${packageInfo.core_source_revision}`;
    if (!positive || positive.result !== "pass" ||
        positive.profile !== packageInfo.profile || positive.core !== packageInfo.core ||
        positive.core_build !== expectedCoreBuild || positive.api !== packageInfo.api_revision ||
        positive.abi !== packageInfo.abi_revision ||
        positive.behavior !== packageInfo.behavior_revision ||
        positive.configuration !== packageInfo.configuration ||
        positive.libfuturo_build !== packageInfo.libfuturo_build_id ||
        positive.instance_created !== true || positive.instance_destroyed !== true ||
        positive.load_called !== false) {
      throw new Error("positive browser identity result did not match the installed package report");
    }
    if (!mismatch || mismatch.result !== "pass" || !Number.isInteger(mismatch.status) ||
        mismatch.status === 0 || mismatch.load_called !== false ||
        mismatch.content_accessed !== false) {
      throw new Error("mismatched identity was not refused before content access");
    }
    return { positive, mismatch };
  }
  if (scenario === "host-tracer") {
    const tracer = browserPayload.results.tracer;
    if (!tracer || tracer.result !== "pass" || tracer.profile !== packageInfo.profile ||
        tracer.configuration !== packageInfo.configuration || tracer.api !== packageInfo.api_revision ||
        tracer.raw_index_oracle !== "pass" || tracer.canvas_oracle !== "pass" ||
        tracer.changed_pixel_control !== "rejected" || tracer.start_trusted !== true ||
        tracer.user_activation !== true || tracer.audio_rate !== 48000 ||
        !Number.isFinite(tracer.audio_graph_rms) || tracer.audio_graph_rms <= 0 ||
        tracer.instance_created !== true ||
        tracer.load_called !== 1 || tracer.progress !== 1) {
      throw new Error("installed browser host tracer failed its public-core boundary checks");
    }
    return { tracer };
  }
  if (scenario === "host-content") {
    const content = browserPayload.results.content;
    if (!content || content.result !== "pass" || content.profile_first !== true ||
        content.empty_read_delta !== 0 || content.empty_copy_delta !== 0 ||
        content.empty_load_delta !== 0 || content.oversized_read_delta !== 0 ||
        content.oversized_copy_delta !== 0 || content.oversized_load_delta !== 0 ||
        content.malformed_progress_delta !== 0 || content.truncated_progress_delta !== 0 ||
        content.valid_retry !== true || content.privacy_clean !== true ||
        content.minimized_hidden !== true || content.restored_visible !== true ||
        !Number.isFinite(content.audio_graph_rms) || content.audio_graph_rms <= 0) {
      throw new Error("installed browser content scenario failed refusal, retry, privacy, or lifecycle checks");
    }
    return { content };
  }
  throw new Error(`unsupported pinned browser scenario: ${scenario}`);
}

async function evaluate(cdp, expression) {
  const response = await cdp.send("Runtime.evaluate", {
    expression,
    returnByValue: true,
    awaitPromise: true,
  });
  if (response.exceptionDetails) {
    const description = response.exceptionDetails.exception?.description ??
      response.exceptionDetails.text ?? "JavaScript exception";
    const message = String(description).split("\n", 1)[0];
    throw new Error("browser host evaluation failed: " + cleanMessage(message));
  }
  return response.result?.value;
}

async function waitForValue(cdp, expression, predicate, label, timeout = 10_000) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    const value = await evaluate(cdp, expression);
    if (predicate(value)) return value;
    await delay(50);
  }
  throw new Error("timed out waiting for " + label);
}

async function setInputFile(cdp, filePath) {
  await cdp.send("DOM.enable");
  const document = await cdp.send("DOM.getDocument", { depth: -1 });
  const input = await cdp.send("DOM.querySelector", {
    nodeId: document.root.nodeId,
    selector: "#content-file",
  });
  if (!input.nodeId) throw new Error("browser file input is unavailable");
  await cdp.send("DOM.setFileInputFiles", { files: [filePath], nodeId: input.nodeId });
}

async function clickTrusted(cdp, selector) {
  const document = await cdp.send("DOM.getDocument", { depth: -1 });
  const button = await cdp.send("DOM.querySelector", {
    nodeId: document.root.nodeId,
    selector,
  });
  if (!button.nodeId) throw new Error("browser action control is unavailable");
  const box = await cdp.send("DOM.getBoxModel", { nodeId: button.nodeId });
  const points = box.model && box.model.content;
  if (!points || points.length !== 8) throw new Error("browser action control has no visible box");
  const x = (points[0] + points[2] + points[4] + points[6]) / 4;
  const y = (points[1] + points[3] + points[5] + points[7]) / 4;
  await cdp.send("Input.dispatchMouseEvent", { type: "mouseMoved", x, y });
  await cdp.send("Input.dispatchMouseEvent", {
    type: "mousePressed", x, y, button: "left", clickCount: 1,
  });
  await cdp.send("Input.dispatchMouseEvent", {
    type: "mouseReleased", x, y, button: "left", clickCount: 1,
  });
}

function sameArray(actual, expected) {
  return Array.isArray(actual) && Array.isArray(expected) &&
    actual.length === expected.length &&
    actual.every((value, index) => value === expected[index]);
}

function expectedFirstRawFrame() {
  const expected = new Array(320 * 242).fill(0);
  for (let x = 64; x < 320; x += 1) expected[224 * 320 + x] = 0x11;
  for (let y = 225; y < 242; y += 1) {
    expected.fill(0x11, y * 320, (y + 1) * 320);
  }
  return expected;
}

function expectedFirstCanvasFrame(raw) {
  const expected = new Array(raw.length * 4);
  for (let index = 0; index < raw.length; index += 1) {
    const color = raw[index] === 0 ? [0, 0, 0] :
      raw[index] === 0x11 ? [0x3a, 0x2b, 0] : null;
    if (!color) return null;
    const at = index * 4;
    expected[at] = color[0];
    expected[at + 1] = color[1];
    expected[at + 2] = color[2];
    expected[at + 3] = 0xff;
  }
  return expected;
}

async function runHostTracer(cdp, packageInfo, pagePayload, evidenceDir) {
  const inputDir = mkdtempSync(path.join(evidenceDir, "tracer-input-"));
  try {
    const bridgeTypes = await evaluate(cdp,
      "({fixture_size:typeof Module._lfweb_fixture_size,fixture_buffer:typeof Module._lfweb_fixture_buffer,profile:typeof Module._lfweb_profile_matches,heap:typeof Module.HEAPU8,subarray:typeof Module.HEAPU8?.subarray})");
    if (bridgeTypes.fixture_size !== "function" ||
        bridgeTypes.fixture_buffer !== "function" ||
        bridgeTypes.profile !== "function" || bridgeTypes.heap !== "object" ||
        bridgeTypes.subarray !== "function") {
      throw new Error("browser host bridge exports unavailable: " + JSON.stringify(bridgeTypes));
    }
    const fixtureValues = await evaluate(cdp, "window.LibFuturoHost.fixtureBytes()");
    if (!Array.isArray(fixtureValues) || fixtureValues.length !== 16512) {
      throw new Error("generated diagnostic fixture is unavailable");
    }
    const fixturePath = path.join(inputDir, "fixture.a78");
    writeFileSync(fixturePath, Buffer.from(fixtureValues), { mode: 0o600 });
    await setInputFile(cdp, fixturePath);
    const loaded = await waitForValue(
      cdp,
      "window.LibFuturoHost.report()",
      value => value.last_selection === "loaded",
      "valid local fixture load",
    );
    if (!loaded.profile_first || loaded.reads !== 1 || loaded.loads !== 1 ||
        loaded.copies !== 1 || loaded.progress !== 0) {
      throw new Error("valid fixture crossed an unexpected load boundary");
    }
    await clickTrusted(cdp, "#start-session");
    const started = await waitForValue(
      cdp,
      "window.LibFuturoHost.report()",
      value => value.started && value.progress === 1,
      "trusted Start and public audio graph",
    );
    const frame = await evaluate(cdp,
      "({raw:window.LibFuturoHost.rawFrame(),canvas:window.LibFuturoHost.canvasPixels()})");
    const expectedRaw = expectedFirstRawFrame();
    const rawPass = sameArray(frame.raw, expectedRaw);
    const canvasPass = sameArray(frame.canvas, expectedFirstCanvasFrame(expectedRaw));
    const changed = [...expectedRaw];
    changed[0] ^= 1;
    const changedPixelRejected = !sameArray(frame.raw, changed);
    pagePayload.results.tracer = {
      result: "pass",
      profile: packageInfo.profile,
      configuration: packageInfo.configuration,
      api: packageInfo.api_revision,
      raw_index_oracle: rawPass ? "pass" : "fail",
      canvas_oracle: canvasPass ? "pass" : "fail",
      changed_pixel_control: changedPixelRejected ? "rejected" : "accepted",
      start_trusted: started.trusted_start,
      user_activation: started.user_activation,
      audio_rate: started.audio_rate,
      audio_graph_rms: started.audio_graph_rms,
      instance_created: started.instance_created,
      load_called: started.loads,
      progress: started.progress,
    };
    if (!rawPass || !canvasPass || !changedPixelRejected) {
      throw new Error("browser output did not match the frozen fixture oracle");
    }
    return pagePayload;
  } finally {
    rmSync(inputDir, { recursive: true, force: true });
  }
}

async function stopBrowser(browser, logStream) {
  if (browser && browser.exitCode === null && browser.signalCode === null) {
    browser.kill("SIGTERM");
    try {
      await Promise.race([once(browser, "exit"), delay(5_000)]);
    } catch {
      // Browser teardown is best effort after the bounded run has completed.
    }
    if (browser.exitCode === null && browser.signalCode === null) browser.kill("SIGKILL");
  }
  if (logStream) {
    logStream.end();
    await Promise.race([once(logStream, "finish"), delay(2_000)]);
  }
}

async function runBrowser() {
  requireEnvironment();
  const started = Date.now();
  const consumerDir = process.env.LIBFUTURO_CONSUMER_DIR;
  const consumerReportPath = process.env.LIBFUTURO_CONSUMER_REPORT;
  const reportPath = process.env.LIBFUTURO_BROWSER_REPORT;
  const archivePath = process.env.LIBFUTURO_BROWSER_ARCHIVE;
  const browserBinary = process.env.LIBFUTURO_BROWSER_BINARY;
  const runtimePackagesPath = process.env.LIBFUTURO_BROWSER_RUNTIME_PACKAGES;
  const scenario = process.env.LIBFUTURO_BROWSER_SCENARIO || "all";
  const consumerReport = JSON.parse(readFileSync(consumerReportPath, "utf8"));
  const packageInfo = consumerReport.package;
  const expectedConsumerHashes = {
    javascript: consumerReport.consumer.javascript_sha256,
    wasm: consumerReport.consumer.wasm_sha256,
  };

  if (consumerReport.status !== "consumer-build-pass" ||
      consumerReport.source_commit !== process.env.LIBFUTURO_SOURCE_REVISION ||
      packageInfo?.profile !== "muhtari-ntsc-v2" ||
      packageInfo?.configuration !== "muhtari-ntsc-battery-diagnostic" ||
      packageInfo?.api_revision !== 8 || packageInfo?.abi_revision !== 1 ||
      packageInfo?.behavior_revision !== 6 ||
      consumerReport.fixture_metadata?.loaded_or_read !== false) {
    throw new Error("consumer report did not identify the expected moved package and non-loaded fixture");
  }

  const archiveSha256 = await hashFile(archivePath);
  if (archiveSha256 !== process.env.LIBFUTURO_BROWSER_ARCHIVE_SHA256) {
    throw new Error("downloaded official browser archive did not match its pinned SHA-256");
  }
  const artifactPaths = {
    html: path.join(consumerDir, "consumer.html"),
    host: path.join(consumerDir, "consumer-host.js"),
    javascript: path.join(consumerDir, "consumer.js"),
    wasm: path.join(consumerDir, "consumer.wasm"),
  };
  const hostControllerSha256 = await hashFile(artifactPaths.host);
  if (!existsSync(path.join(consumerDir, "MUHTARI-PALETTE-NOTICES.md"))) {
    throw new Error("relocated consumer palette license notice is missing");
  }
  const actualConsumerHashes = {
    javascript: await hashFile(artifactPaths.javascript),
    wasm: await hashFile(artifactPaths.wasm),
  };
  if (actualConsumerHashes.javascript !== expectedConsumerHashes.javascript ||
      actualConsumerHashes.wasm !== expectedConsumerHashes.wasm) {
    throw new Error("served consumer artifacts differ from the relocated build report");
  }

  const versionResult = await execFileAsync(browserBinary, ["--version"], {
    timeout: 10_000,
    maxBuffer: 1024 * 1024,
  });
  const browserVersionOutput = versionResult.stdout.trim();
  if (!browserVersionOutput.includes(process.env.LIBFUTURO_BROWSER_VERSION)) {
    throw new Error("extracted browser binary version did not match the pinned official release");
  }
  const runtimePackages = readFileSync(runtimePackagesPath, "utf8").trim().split("\n").filter(Boolean);
  const osRelease = readFileSync("/etc/os-release", "utf8");
  const osPrettyName = osRelease.match(/^PRETTY_NAME="?([^"\n]+)"?/m)?.[1] ?? "unknown Linux distribution";

  const expectedResponses = new Map([
    ["/", { mime: "text/html", sha256: null }],
    ["/consumer-host.js", { mime: "text/javascript", sha256: hostControllerSha256 }],
    ["/consumer.js", { mime: "text/javascript", sha256: expectedConsumerHashes.javascript }],
    ["/consumer.wasm", { mime: "application/wasm", sha256: expectedConsumerHashes.wasm }],
  ]);
  const requestLog = [];
  const browserNetworkErrors = [];
  const browserConsoleErrors = [];
  const protocolErrors = [];
  const responseMeta = new Map();
  const observedResponseHashes = new Map();
  const pendingBodyReads = new Set();
  let localOrigin = "";
  const servedFiles = new Map([
    ["/", { file: artifactPaths.html, mime: "text/html; charset=utf-8" }],
    ["/consumer-host.js", { file: artifactPaths.host, mime: "text/javascript; charset=utf-8" }],
    ["/consumer.js", { file: artifactPaths.javascript, mime: "text/javascript; charset=utf-8" }],
    ["/consumer.wasm", { file: artifactPaths.wasm, mime: "application/wasm" }],
  ]);
  const server = createServer((request, response) => {
    const pathname = new URL(request.url ?? "/", localOrigin).pathname;
    if (pathname === "/favicon.ico") {
      response.writeHead(204, { "cache-control": "no-store" });
      response.end();
      requestLog.push({ path: pathname, status: 204 });
      return;
    }
    const served = servedFiles.get(pathname);
    if (request.method !== "GET" || !served) {
      requestLog.push({ path: pathname, status: 404 });
      response.writeHead(404, { "cache-control": "no-store" });
      response.end();
      return;
    }
    const bytes = readFileSync(served.file);
    response.writeHead(200, {
      "content-type": served.mime,
      "content-length": String(bytes.length),
      "cache-control": "no-store",
      "content-security-policy": "default-src 'none'; script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval'; style-src 'unsafe-inline'; connect-src 'self'; object-src 'none'; base-uri 'none'; form-action 'none'",
      "x-content-type-options": "nosniff",
    });
    response.end(bytes);
    requestLog.push({ path: pathname, status: 200, mime: served.mime.split(";")[0], sha256: sha256(bytes) });
  });

  let cdp = null;
  let browser = null;
  let browserLog = null;
  let profileDir = "";
  const result = {
    schema_version: 1,
    status: "browser-failed",
    browser: {
      product: "Chrome for Testing Headless Shell",
      version_expected: process.env.LIBFUTURO_BROWSER_VERSION,
      archive_sha256: archiveSha256,
      archive_sha256_expected: process.env.LIBFUTURO_BROWSER_ARCHIVE_SHA256,
      binary_version: browserVersionOutput,
      operating_system: osPrettyName,
      requested_platform: process.env.LIBFUTURO_SDK_PLATFORM,
      container_architecture: consumerReport.sdk.container_architecture,
      node_architecture: process.arch,
      runtime_packages: runtimePackages,
      release_channel: "Stable",
      release_revision: process.env.LIBFUTURO_CFT_REVISION,
      artifact_url: process.env.LIBFUTURO_CFT_URL,
      metadata_url: "https://googlechromelabs.github.io/chrome-for-testing/",
      launch_flags: ["--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage"],
    },
    sdk: { image: process.env.LIBFUTURO_SDK_IMAGE, requested_platform: process.env.LIBFUTURO_SDK_PLATFORM },
    input: {
      source_snapshot_kind: process.env.LIBFUTURO_SOURCE_SNAPSHOT ?? "archived-head",
      source_commit: consumerReport.source_commit,
      package_build_id: packageInfo.libfuturo_build_id,
      package_archive_sha256: packageInfo.archive_sha256,
      core_archive_sha256: packageInfo.core_archive_sha256,
      profile: packageInfo.profile,
      configuration: packageInfo.configuration,
      api_revision: packageInfo.api_revision,
      behavior_revision: packageInfo.behavior_revision,
      fixture_metadata: consumerReport.fixture_metadata,
      javascript_sha256: actualConsumerHashes.javascript,
      host_controller_sha256: hostControllerSha256,
      wasm_sha256: actualConsumerHashes.wasm,
    },
    scenarios: null,
    requests: requestLog,
    console_errors: browserConsoleErrors,
    network_errors: browserNetworkErrors,
    protocol_errors: protocolErrors,
    elapsed_seconds: null,
  };

  try {
    const listening = new Promise((resolve, reject) => {
      server.once("error", reject);
      server.listen(0, "127.0.0.1", resolve);
    });
    await listening;
    const address = server.address();
    if (!address || typeof address === "string") throw new Error("loopback server did not provide a TCP port");
    localOrigin = `http://127.0.0.1:${address.port}`;
    profileDir = mkdtempSync("/work/browser-profile-");
    browserLog = createWriteStream("/work/evidence/browser-process.log", { flags: "wx", mode: 0o600 });
    const launchArgs = [
      "--no-sandbox",
      "--disable-gpu",
      "--disable-dev-shm-usage",
      "--disable-background-networking",
      "--disable-component-update",
      "--disable-default-apps",
      "--disable-extensions",
      "--disable-sync",
      "--metrics-recording-only",
      "--no-first-run",
      "--no-default-browser-check",
      "--remote-debugging-address=127.0.0.1",
      "--remote-debugging-port=0",
      "--remote-allow-origins=*",
      `--user-data-dir=${profileDir}`,
      "about:blank",
    ];
    browser = spawn(browserBinary, launchArgs, { stdio: ["ignore", "ignore", "pipe"] });
    browser.stderr.pipe(browserLog);
    const activePortFile = path.join(profileDir, "DevToolsActivePort");
    let browserPort = 0;
    const startupDeadline = Date.now() + 20_000;
    while (Date.now() < startupDeadline) {
      if (browser.exitCode !== null || browser.signalCode !== null) {
        throw new Error("pinned browser exited before its CDP endpoint became ready");
      }
      if (existsSync(activePortFile)) {
        const parsedPort = Number(readFileSync(activePortFile, "utf8").split("\n", 1)[0]);
        if (Number.isInteger(parsedPort) && parsedPort > 0 && parsedPort < 65536) {
          browserPort = parsedPort;
          break;
        }
      }
      await delay(100);
    }
    if (!browserPort) throw new Error("pinned browser did not expose its CDP endpoint within 20 seconds");
    const targetsResponse = await fetch(`http://127.0.0.1:${browserPort}/json/list`, { signal: AbortSignal.timeout(5_000) });
    if (!targetsResponse.ok) throw new Error("local browser CDP target list was unavailable");
    const targets = await targetsResponse.json();
    const pageTarget = targets.find(target => target.type === "page" && target.webSocketDebuggerUrl);
    if (!pageTarget) throw new Error("pinned browser did not create a page target");
    cdp = await CdpConnection.connect(pageTarget.webSocketDebuggerUrl);
    cdp.onEvent(message => {
      if (message.method === "Harness.protocolError") {
        protocolErrors.push({ kind: "invalid-cdp-message" });
      } else if (message.method === "Runtime.exceptionThrown") {
        browserConsoleErrors.push({ kind: "exception", message: cleanMessage(message.params?.exceptionDetails?.text) });
      } else if (message.method === "Runtime.consoleAPICalled" && message.params?.type === "error") {
        browserConsoleErrors.push({ kind: "console", message: cleanMessage(message.params?.args?.map(arg => arg.value ?? arg.description ?? "").join(" ")) });
      } else if (message.method === "Log.entryAdded" && message.params?.entry?.level === "error") {
        browserConsoleErrors.push({ kind: "log", message: cleanMessage(message.params.entry.text) });
      } else if (message.method === "Network.requestWillBeSent") {
        const requestId = message.params.requestId;
        const parsed = new URL(message.params.request.url);
        if (parsed.origin !== localOrigin) {
          browserNetworkErrors.push({ kind: "non-loopback-request", path: parsed.pathname });
        }
        responseMeta.set(requestId, { path: parsed.pathname });
      } else if (message.method === "Network.responseReceived") {
        const requestId = message.params.requestId;
        const parsed = new URL(message.params.response.url);
        const expected = expectedResponses.get(parsed.pathname);
        const meta = responseMeta.get(requestId) ?? { path: parsed.pathname };
        meta.status = message.params.response.status;
        meta.mime = message.params.response.mimeType;
        responseMeta.set(requestId, meta);
        const isEmptyFavicon = parsed.pathname === "/favicon.ico" && meta.status === 204;
        if (parsed.origin !== localOrigin || (!isEmptyFavicon && (!expected || meta.status !== 200 || meta.mime !== expected.mime))) {
          browserNetworkErrors.push({ kind: "invalid-response", path: parsed.pathname, status: meta.status, mime: meta.mime });
        }
      } else if (message.method === "Network.loadingFinished") {
        const requestId = message.params.requestId;
        const meta = responseMeta.get(requestId);
        if (meta && (meta.path === "/consumer-host.js" || meta.path === "/consumer.js" || meta.path === "/consumer.wasm")) {
          const read = cdp.send("Network.getResponseBody", { requestId }).then(body => {
            const bytes = body.base64Encoded ? Buffer.from(body.body, "base64") : Buffer.from(body.body, "utf8");
            observedResponseHashes.set(meta.path, sha256(bytes));
          }).catch(() => {
            browserNetworkErrors.push({ kind: "response-body-unavailable", path: meta.path });
          });
          pendingBodyReads.add(read);
          void read.finally(() => pendingBodyReads.delete(read));
        }
      } else if (message.method === "Network.loadingFailed") {
        const meta = responseMeta.get(message.params.requestId);
        if (!meta || meta.path !== "/favicon.ico") {
          browserNetworkErrors.push({ kind: "request-failed", path: meta?.path ?? "unknown" });
        }
      }
    });

    await cdp.send("Page.enable");
    await cdp.send("Runtime.enable");
    await cdp.send("Network.enable", { maxTotalBufferSize: 20_000_000, maxResourceBufferSize: 10_000_000 });
    await cdp.send("Log.enable");
    await cdp.send("Page.navigate", { url: `${localOrigin}/` });
    const pageDeadline = Date.now() + 45_000;
    let pageState = null;
    while (Date.now() < pageDeadline) {
      const evaluation = await cdp.send("Runtime.evaluate", {
        expression: "({complete: document.body?.dataset.complete, result: document.body?.dataset.result, output: document.querySelector('#result')?.textContent})",
        returnByValue: true,
        awaitPromise: true,
      });
      pageState = evaluation.result?.value ?? null;
      if (pageState?.complete === "true") break;
      if (pageState?.result === "fail") throw new Error("browser page marked an identity scenario as failed");
      await delay(100);
    }
    if (pageState?.complete !== "true" || pageState?.result !== "pass") {
      throw new Error("browser did not produce both required identity results within 45 seconds");
    }
    let pagePayload = JSON.parse(pageState.output);
    result.page_result_keys = Object.keys(pagePayload.results).sort();
    await Promise.all([...pendingBodyReads]);
    if (scenario === "host-tracer") {
      pagePayload = await runHostTracer(cdp, packageInfo, pagePayload, path.dirname(reportPath));
    }
    result.scenarios = expectedScenarioResults(packageInfo, pagePayload, scenario);
    await delay(200);
    for (const [route, expected] of expectedResponses) {
      if (route === "/favicon.ico") continue;
      const response = requestLog.find(entry => entry.path === route && entry.status === 200);
      if (!response) throw new Error(`browser did not fetch required loopback route ${route}`);
      if (expected.sha256 && response.sha256 !== expected.sha256) {
        throw new Error(`loopback server served bytes with an unexpected digest for ${route}`);
      }
    }
    for (const route of ["/consumer-host.js", "/consumer.js", "/consumer.wasm"]) {
      const expected = expectedResponses.get(route).sha256;
      if (observedResponseHashes.get(route) !== expected) {
        throw new Error(`browser response bytes did not match the relocated artifact digest for ${route}`);
      }
    }
    if (browserNetworkErrors.length || browserConsoleErrors.length || protocolErrors.length) {
      throw new Error("browser reported a console, network, or CDP protocol failure");
    }
    result.status = "browser-pass";
    result.elapsed_seconds = Math.round((Date.now() - started) / 100) / 10;
    return result;
  } catch (error) {
    result.failure = { kind: error?.name ?? "Error", message: cleanMessage(error?.message ?? error) };
    result.elapsed_seconds = Math.round((Date.now() - started) / 100) / 10;
    throw Object.assign(error instanceof Error ? error : new Error(String(error)), { browserReport: result });
  } finally {
    if (cdp) cdp.close();
    await stopBrowser(browser, browserLog);
    if (profileDir && existsSync(profileDir)) rmSync(profileDir, { recursive: true, force: true });
    if (server.listening) {
      server.closeAllConnections();
      server.close();
      await Promise.race([once(server, "close"), delay(2_000)]);
    }
  }
}

async function main() {
  let result;
  try {
    result = await runBrowser();
  } catch (error) {
    result = error?.browserReport ?? {
      schema_version: 1,
      status: "browser-failed",
      failure: { kind: error?.name ?? "Error", message: cleanMessage(error?.message ?? error) },
      browser: {
        product: "Chrome for Testing Headless Shell",
        version_expected: process.env.LIBFUTURO_BROWSER_VERSION ?? null,
        archive_sha256_expected: process.env.LIBFUTURO_BROWSER_ARCHIVE_SHA256 ?? null,
        requested_platform: process.env.LIBFUTURO_SDK_PLATFORM ?? null,
      },
    };
    result.status = "browser-failed";
    process.exitCode = 1;
  }
  const reportPath = process.env.LIBFUTURO_BROWSER_REPORT;
  if (reportPath) writeFileSync(reportPath, `${JSON.stringify(result, null, 2)}\n`, { mode: 0o600 });
  const consumerReportPath = process.env.LIBFUTURO_CONSUMER_REPORT;
  if (consumerReportPath && existsSync(consumerReportPath)) {
    try {
      const consumerReport = JSON.parse(readFileSync(consumerReportPath, "utf8"));
      consumerReport.browser = {
        status: result.status,
        product: result.browser?.product ?? "Chrome for Testing Headless Shell",
        version: result.browser?.binary_version ?? null,
        archive_sha256: result.browser?.archive_sha256 ?? null,
        requested_platform: result.browser?.requested_platform ?? process.env.LIBFUTURO_SDK_PLATFORM ?? null,
        scenarios: result.scenarios ?? null,
        elapsed_seconds: result.elapsed_seconds ?? null,
      };
      writeFileSync(consumerReportPath, `${JSON.stringify(consumerReport, null, 2)}\n`, { mode: 0o600 });
    } catch {
      process.exitCode = 1;
    }
  }
  if (result.status === "browser-pass") {
    process.stdout.write(`Pinned browser: ${result.browser.binary_version}; positive and mismatch identity scenarios passed; JS/Wasm digests verified.\n`);
  } else {
    process.stderr.write(`Pinned browser route failed: ${result.failure?.message ?? "unknown failure"}\n`);
  }
}

await main();
