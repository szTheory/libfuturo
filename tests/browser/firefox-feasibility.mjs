import { createHash } from "node:crypto";
import { spawn } from "node:child_process";
import { createServer } from "node:http";
import { readFileSync, statSync, writeFileSync } from "node:fs";
import { once } from "node:events";
import path from "node:path";
import { pathToFileURL } from "node:url";

export const REQUIRED_CAPABILITIES = Object.freeze([
  "session-and-event-subscription",
  "script-evaluate-and-preload",
  "context-create-navigate-reload",
  "trusted-pointer-and-keyboard-actions",
  "trusted-file-selection",
  "network-request-response-failure-and-received-bytes",
  "browser-log-events",
  "same-origin-storage-across-contexts-and-reload",
  "viewport-media-and-forced-colors",
  "consumer-identity-and-profile-readiness",
  "real-hidden-visible-consumer-lifecycle",
]);
const SAFE_IDENTITY_FIELDS = new Set([
  "firefox_version", "firefox_build_id", "firefox_archive_sha256", "geckodriver_version",
  "geckodriver_archive_sha256", "geckodriver_verified_release_commit", "node_version",
  "node_platform", "node_architecture", "sdk_image", "sdk_platform", "source_revision",
  "source_tree", "consumer_js_sha256", "consumer_host_sha256", "consumer_wasm_sha256",
  "fixture_bytes", "fixture_sha256",
]);

export class ProbeFailure extends Error {
  constructor(capability, code = "unsupported") {
    super(`${capability}: ${code}`);
    this.name = "ProbeFailure";
    this.capability = capability;
    this.code = code;
  }
}

export async function performTrustedPointerThenKeyboard(send, context) {
  await send("input.performActions", { context, actions: [{
    type: "pointer", id: "probe-pointer", actions: [
      { type: "pointerMove", x: 24, y: 24, origin: "viewport" },
      { type: "pointerDown", button: 0 },
      { type: "pointerUp", button: 0 },
    ],
  }] });
  await send("input.performActions", { context, actions: [{
    type: "key", id: "probe-key", actions: [
      { type: "keyDown", value: "a" },
      { type: "keyUp", value: "a" },
    ],
  }] });
  await send("input.releaseActions", { context });
}

export function createCapabilityReport({
  status,
  checks,
  firstFailure = null,
  identity,
  runtimePackages,
  eventCounts,
  trustedActionObservations = {},
}) {
  const validIdentity = Object.fromEntries(Object.entries(identity).filter(([key, value]) => {
    if (!SAFE_IDENTITY_FIELDS.has(key)) return false;
    if (key.endsWith("sha256")) return typeof value === "string" && /^[a-f0-9]{64}$/.test(value);
    if (key === "source_revision" || key === "source_tree" || key === "geckodriver_verified_release_commit") {
      return typeof value === "string" && /^[a-f0-9]{40}$/.test(value);
    }
    if (key === "fixture_bytes") return Number.isSafeInteger(value) && value >= 0;
    return typeof value === "string" && /^[A-Za-z0-9_./:@+-]{1,180}$/.test(value);
  }));
  const safeRuntimePackages = runtimePackages.filter(value =>
    typeof value === "string" && /^[A-Za-z0-9:=+._-]{1,180}$/.test(value));
  const safeEventCounts = Object.fromEntries(Object.entries(eventCounts).filter(([name, count]) =>
    /^[A-Za-z][A-Za-z0-9.]{0,64}$/.test(name) && Number.isSafeInteger(count) && count >= 0));
  const safeTrustedActionObservations = Object.fromEntries(
    ["pointer_event_trusted", "keyboard_event_trusted", "user_activation"].map(name => [
      name, trustedActionObservations[name] === true,
    ]),
  );
  const report = {
    schema_version: 1,
    status,
    attempt: 1,
    retries: 0,
    required_capabilities: [...REQUIRED_CAPABILITIES],
    checks: Object.fromEntries(REQUIRED_CAPABILITIES.map(name => [name, checks[name] === true])),
    first_failure: firstFailure
      ? {
        capability: REQUIRED_CAPABILITIES.includes(firstFailure.capability)
          ? firstFailure.capability
          : REQUIRED_CAPABILITIES[0],
        code: typeof firstFailure.code === "string" && /^[A-Za-z0-9_-]{1,64}$/.test(firstFailure.code)
          ? firstFailure.code
          : "command-failed",
      }
      : null,
    identity: validIdentity,
    runtime_packages: safeRuntimePackages,
    event_counts: safeEventCounts,
    trusted_action_observations: safeTrustedActionObservations,
  };
  if (status === "pass" && Object.values(report.checks).some(passed => !passed)) {
    throw new Error("a passing feasibility report must pass every required capability");
  }
  if (status === "unsupported" && !report.first_failure) {
    throw new Error("an unsupported feasibility report must name its first failed capability");
  }
  return report;
}

function sha256(bytes) {
  return createHash("sha256").update(bytes).digest("hex");
}

function delay(milliseconds) {
  return new Promise(resolve => setTimeout(resolve, milliseconds));
}

function safeCode(error) {
  const code = error?.code ?? error?.name;
  if (typeof code === "string" && /^[a-zA-Z0-9_-]{1,64}$/.test(code)) return code;
  return "command-failed";
}

function requireCapability(condition, capability, code = "behavior-not-observed") {
  if (!condition) throw new ProbeFailure(capability, code);
}

class BiDiConnection {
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
        for (const listener of this.listeners) listener({ method: "harness.invalidMessage" });
        return;
      }
      if (Number.isInteger(message.id)) {
        const pending = this.pending.get(message.id);
        if (!pending) return;
        clearTimeout(pending.timer);
        this.pending.delete(message.id);
        if (message.type === "error" || message.error) {
          const code = message.error ?? message.message ?? "command-failed";
          const error = new Error("WebDriver BiDi command failed");
          error.code = typeof code === "string" && /^[a-zA-Z0-9_-]{1,64}$/.test(code)
            ? code
            : "command-failed";
          pending.reject(error);
        } else {
          pending.resolve(message.result ?? {});
        }
      } else if (message.method) {
        for (const listener of this.listeners) listener(message);
      }
    });
    socket.addEventListener("close", () => {
      for (const pending of this.pending.values()) {
        clearTimeout(pending.timer);
        const error = new Error("BiDi connection closed");
        error.code = "connection-closed";
        pending.reject(error);
      }
      this.pending.clear();
    });
  }

  static async connect(url) {
    if (typeof WebSocket !== "function") throw new ProbeFailure("session-and-event-subscription", "builtin-websocket-unavailable");
    const socket = new WebSocket(url);
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new ProbeFailure("session-and-event-subscription", "websocket-timeout")), 10_000);
      socket.addEventListener("open", () => {
        clearTimeout(timer);
        resolve();
      }, { once: true });
      socket.addEventListener("error", () => {
        clearTimeout(timer);
        reject(new ProbeFailure("session-and-event-subscription", "websocket-connect-failed"));
      }, { once: true });
    });
    return new BiDiConnection(socket);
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
        const error = new Error("BiDi command timed out");
        error.code = "command-timeout";
        reject(error);
      }, 10_000);
      this.pending.set(id, { resolve, reject, timer });
      this.socket.send(JSON.stringify({ id, method, params }));
    });
  }

  close() {
    if (this.socket.readyState === WebSocket.OPEN) this.socket.close();
  }
}

async function requestJson(url, { method = "GET", body } = {}) {
  const response = await fetch(url, {
    method,
    headers: body ? { "content-type": "application/json" } : undefined,
    body: body ? JSON.stringify(body) : undefined,
    signal: AbortSignal.timeout(10_000),
  });
  const payload = await response.json();
  if (!response.ok) {
    const error = new Error("WebDriver endpoint request failed");
    error.code = `http-${response.status}`;
    throw error;
  }
  return payload;
}

async function startLocalServer(consumerDir) {
  const allowed = new Map([
    ["/consumer.html", ["consumer.html", "text/html; charset=utf-8"]],
    ["/consumer.js", ["consumer.js", "text/javascript; charset=utf-8"]],
    ["/consumer.wasm", ["consumer.wasm", "application/wasm"]],
    ["/consumer-host.js", ["consumer-host.js", "text/javascript; charset=utf-8"]],
    ["/battery-saves.js", ["battery-saves.js", "text/javascript; charset=utf-8"]],
    ["/host-saves-fixture.a78", ["host-saves-fixture.a78", "application/octet-stream"]],
  ]);
  const body = Buffer.from("libfuturo-bidi-probe-response-v1");
  const server = createServer((request, response) => {
    const pathname = new URL(request.url ?? "/", "http://127.0.0.1").pathname;
    if (pathname === "/probe") {
      response.writeHead(200, { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" });
      response.end(`<!doctype html><meta charset="utf-8"><title>BiDi probe</title>
        <button id="trusted-action">Trusted action</button><input id="probe-file" type="file">
        <script>
          window.__probe = { pointerTrusted: false, keyTrusted: false, activation: false, fileTrusted: false,
            visibility: [], errors: [] };
          window.addEventListener("pointerdown", event => {
            if (event.target.id === "trusted-action") {
              window.__probe.pointerTrusted = event.isTrusted;
              window.__probe.activation = navigator.userActivation?.isActive === true;
            }
          });
          window.addEventListener("keydown", event => {
            if (event.target.id === "trusted-action") window.__probe.keyTrusted = event.isTrusted;
          });
          document.querySelector("#probe-file").addEventListener("change", event => {
            window.__probe.fileTrusted = event.isTrusted && event.target.files?.length === 1;
          });
          document.addEventListener("visibilitychange", () => {
            window.__probe.visibility.push({ hidden: document.hidden, state: document.visibilityState });
          });
          window.addEventListener("error", () => window.__probe.errors.push("error"));
        </script>`);
      return;
    }
    if (pathname === "/probe-bytes") {
      response.writeHead(200, { "content-type": "application/octet-stream", "cache-control": "no-store" });
      response.end(body);
      return;
    }
    if (pathname === "/probe-failure") {
      response.destroy();
      return;
    }
    if (pathname === "/probe-not-found") {
      response.writeHead(404, { "cache-control": "no-store" });
      response.end("not found");
      return;
    }
    const entry = allowed.get(pathname);
    if (!entry) {
      response.writeHead(404, { "cache-control": "no-store" });
      response.end();
      return;
    }
    try {
      const bytes = readFileSync(path.join(consumerDir, entry[0]));
      response.writeHead(200, { "content-type": entry[1], "cache-control": "no-store" });
      response.end(bytes);
    } catch {
      response.writeHead(404, { "cache-control": "no-store" });
      response.end();
    }
  });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const address = server.address();
  return { server, origin: `http://127.0.0.1:${address.port}` };
}

async function waitForValue(evaluate, predicate, timeout = 8_000) {
  const deadline = Date.now() + timeout;
  while (Date.now() < deadline) {
    const value = await evaluate();
    if (predicate(value)) return value;
    await delay(100);
  }
  return await evaluate();
}

async function runProbe() {
  const requiredEnv = [
    "LIBFUTURO_FIREFOX_BINARY", "LIBFUTURO_FIREFOX_BUILD_ID", "LIBFUTURO_FIREFOX_SHA256",
    "LIBFUTURO_GECKODRIVER", "LIBFUTURO_GECKODRIVER_SHA256", "LIBFUTURO_GECKODRIVER_COMMIT",
    "LIBFUTURO_GECKODRIVER_VERSION", "LIBFUTURO_FIREFOX_RUNTIME_PACKAGES", "LIBFUTURO_CONSUMER_DIR",
    "LIBFUTURO_HOST_SAVES_FIXTURE", "LIBFUTURO_FIREFOX_FEASIBILITY_REPORT", "LIBFUTURO_SOURCE_REVISION",
    "LIBFUTURO_SOURCE_TREE", "LIBFUTURO_SDK_IMAGE", "LIBFUTURO_SDK_PLATFORM",
  ];
  for (const name of requiredEnv) {
    if (!process.env[name]) throw new Error(`missing setting: ${name}`);
  }
  const checks = Object.create(null);
  const trustedActionObservations = Object.create(null);
  const finish = (name, value) => {
    checks[name] = value;
  };
  const identity = {
    firefox_version: "160.0",
    firefox_build_id: process.env.LIBFUTURO_FIREFOX_BUILD_ID,
    firefox_archive_sha256: process.env.LIBFUTURO_FIREFOX_SHA256,
    geckodriver_version: process.env.LIBFUTURO_GECKODRIVER_VERSION,
    geckodriver_archive_sha256: process.env.LIBFUTURO_GECKODRIVER_SHA256,
    geckodriver_verified_release_commit: process.env.LIBFUTURO_GECKODRIVER_COMMIT,
    node_version: process.version,
    node_platform: process.platform,
    node_architecture: process.arch,
    sdk_image: process.env.LIBFUTURO_SDK_IMAGE,
    sdk_platform: process.env.LIBFUTURO_SDK_PLATFORM,
    source_revision: process.env.LIBFUTURO_SOURCE_REVISION,
    source_tree: process.env.LIBFUTURO_SOURCE_TREE,
    consumer_js_sha256: sha256(readFileSync(`${process.env.LIBFUTURO_CONSUMER_DIR}/consumer.js`)),
    consumer_host_sha256: sha256(readFileSync(`${process.env.LIBFUTURO_CONSUMER_DIR}/consumer-host.js`)),
    consumer_wasm_sha256: sha256(readFileSync(`${process.env.LIBFUTURO_CONSUMER_DIR}/consumer.wasm`)),
    fixture_bytes: statSync(process.env.LIBFUTURO_HOST_SAVES_FIXTURE).size,
    fixture_sha256: sha256(readFileSync(process.env.LIBFUTURO_HOST_SAVES_FIXTURE)),
  };
  const runtimePackages = readFileSync(process.env.LIBFUTURO_FIREFOX_RUNTIME_PACKAGES, "utf8")
    .trimEnd().split("\n").filter(Boolean);

  let firstFailure = null;
  let driver;
  let driverOrigin;
  let server;
  let connection;
  let sessionId;
  let removeEventListener = () => {};
  const collectorRequests = new Set();
  const receivedBytes = new Set();
  const eventTasks = [];
  const eventCountsMutable = Object.create(null);
  const fail = (capability, code) => { throw new ProbeFailure(capability, code); };

  try {
    const { server: localServer, origin } = await startLocalServer(process.env.LIBFUTURO_CONSUMER_DIR);
    server = localServer;
    const probeUrl = new URL("/probe", origin).href;
    const portServer = createServer();
    portServer.listen(0, "127.0.0.1");
    await once(portServer, "listening");
    const geckoPort = portServer.address().port;
    await new Promise(resolve => portServer.close(resolve));

    driver = spawn("/usr/sbin/runuser", ["-u", "nobody", "--", "/usr/bin/env", "HOME=/tmp",
      process.env.LIBFUTURO_GECKODRIVER, "--host", "127.0.0.1", "--port", String(geckoPort), "--log", "warn"], {
      stdio: ["ignore", "ignore", "ignore"],
      detached: true,
    });
    driverOrigin = `http://127.0.0.1:${geckoPort}`;
    const driverReadyBy = Date.now() + 10_000;
    let ready = false;
    while (Date.now() < driverReadyBy && !ready) {
      if (driver.exitCode !== null) fail("session-and-event-subscription", "driver-exited");
      try {
        const response = await fetch(`${driverOrigin}/status`, { signal: AbortSignal.timeout(800) });
        ready = response.ok;
      } catch {
        await delay(100);
      }
    }
    requireCapability(ready, "session-and-event-subscription", "driver-start-timeout");

    const session = await requestJson(`${driverOrigin}/session`, {
      method: "POST",
      body: { capabilities: { alwaysMatch: {
        browserName: "firefox",
        webSocketUrl: true,
        "moz:firefoxOptions": {
          binary: process.env.LIBFUTURO_FIREFOX_BINARY,
          args: ["-headless"],
          prefs: { "dom.ipc.processCount": 1 },
        },
      } } },
    });
    sessionId = session.value?.sessionId;
    const capabilities = session.value?.capabilities;
    requireCapability(typeof sessionId === "string" && typeof capabilities?.webSocketUrl === "string",
      "session-and-event-subscription", "bidi-session-not-negotiated");
    requireCapability(capabilities.browserName === "firefox" && capabilities.browserVersion === "160.0",
      "consumer-identity-and-profile-readiness", "browser-version-mismatch");
    connection = await BiDiConnection.connect(capabilities.webSocketUrl);
    removeEventListener = connection.onEvent(message => {
      if (!message.method) return;
      eventCountsMutable[message.method] = (eventCountsMutable[message.method] ?? 0) + 1;
      if (message.method === "network.responseCompleted" && message.params?.request?.request) {
        collectorRequests.add(message.params.request.request);
      }
      if (message.method === "network.fetchError") eventCountsMutable.networkFetchError = (eventCountsMutable.networkFetchError ?? 0) + 1;
      if (message.method === "log.entryAdded" && message.params?.entry?.level === "error") {
        eventCountsMutable.logError = (eventCountsMutable.logError ?? 0) + 1;
      }
    });
    await connection.send("session.subscribe", { events: [
      "browsingContext.contextCreated", "browsingContext.domContentLoaded", "browsingContext.load",
      "browsingContext.navigationStarted", "input.fileDialogOpened", "log.entryAdded",
      "network.beforeRequestSent", "network.responseCompleted", "network.fetchError",
    ] });
    finish("session-and-event-subscription", true);

    const tree = await connection.send("browsingContext.getTree", { maxDepth: 0 });
    const context = tree.contexts?.[0]?.context;
    requireCapability(typeof context === "string", "context-create-navigate-reload", "top-level-context-unavailable");
    await connection.send("script.addPreloadScript", {
      functionDeclaration: "() => { globalThis.__firefoxPreloadMarker = true; }",
      contexts: [context],
    });
    const evaluate = async (contextId, expression) => {
      const result = await connection.send("script.evaluate", {
        expression: `JSON.stringify((${expression}))`,
        target: { context: contextId },
        awaitPromise: true,
        resultOwnership: "none",
      });
      if (result.type === "exception") throw new ProbeFailure("script-evaluate-and-preload", "script-exception");
      const value = result.result?.value;
      if (typeof value !== "string") return undefined;
      try {
        return JSON.parse(value);
      } catch {
        throw new ProbeFailure("script-evaluate-and-preload", "invalid-serialized-result");
      }
    };
    finish("script-evaluate-and-preload", true);

    const probeUrlWithSlash = new URL("/probe", origin).href;
    const collector = await connection.send("network.addDataCollector", {
      dataTypes: ["response"], maxEncodedDataSize: 2_000_000,
    });
    await connection.send("browsingContext.navigate", { context, url: probeUrlWithSlash, wait: "complete" });
    requireCapability(await evaluate(context, "globalThis.__firefoxPreloadMarker === true"),
      "script-evaluate-and-preload", "preload-not-observed");
    await connection.send("browsingContext.reload", { context, wait: "complete" });
    requireCapability(await evaluate(context, "globalThis.__firefoxPreloadMarker === true"),
      "script-evaluate-and-preload", "preload-missing-after-reload");

    const created = await connection.send("browsingContext.create", { type: "tab", background: true });
    const secondContext = created.context;
    requireCapability(typeof secondContext === "string", "context-create-navigate-reload", "context-create-failed");
    await connection.send("browsingContext.navigate", { context: secondContext, url: probeUrlWithSlash, wait: "complete" });
    requireCapability(await evaluate(context, "location.origin") === origin,
      "context-create-navigate-reload", "origin-mismatch");
    await evaluate(context, "localStorage.setItem('libfuturo-bidi-probe-v1', 'shared')");
    const shared = await evaluate(secondContext, "localStorage.getItem('libfuturo-bidi-probe-v1') === 'shared'");
    requireCapability(shared, "same-origin-storage-across-contexts-and-reload", "storage-not-shared-between-contexts");
    await connection.send("browsingContext.reload", { context: secondContext, wait: "complete" });
    requireCapability(await evaluate(secondContext, "localStorage.getItem('libfuturo-bidi-probe-v1') === 'shared'"),
      "same-origin-storage-across-contexts-and-reload", "storage-not-persistent-after-reload");
    finish("context-create-navigate-reload", true);
    finish("same-origin-storage-across-contexts-and-reload", true);

    await performTrustedPointerThenKeyboard(connection.send.bind(connection), context);
    const trustedActions = await evaluate(context,
      "({ pointerTrusted:__probe.pointerTrusted, keyTrusted:__probe.keyTrusted, activation:__probe.activation })");
    trustedActionObservations.pointer_event_trusted = trustedActions?.pointerTrusted === true;
    trustedActionObservations.keyboard_event_trusted = trustedActions?.keyTrusted === true;
    trustedActionObservations.user_activation = trustedActions?.activation === true;
    requireCapability(trustedActions?.pointerTrusted === true && trustedActions?.keyTrusted === true && trustedActions?.activation === true,
      "trusted-pointer-and-keyboard-actions", "trusted-event-or-user-activation-missing");
    const nodes = await connection.send("browsingContext.locateNodes", {
      context, locator: { type: "css", value: "#probe-file" }, maxNodeCount: 1,
    });
    const sharedId = nodes.nodes?.[0]?.sharedId;
    requireCapability(typeof sharedId === "string", "trusted-file-selection", "file-input-not-found");
    await connection.send("input.setFiles", {
      context,
      element: { sharedId },
      files: [process.env.LIBFUTURO_HOST_SAVES_FIXTURE],
    });
    const fileTrusted = await waitForValue(
      () => evaluate(context, "__probe.fileTrusted"), value => value === true,
    );
    requireCapability(fileTrusted === true, "trusted-file-selection", "trusted-file-change-not-observed");
    finish("trusted-pointer-and-keyboard-actions", true);
    finish("trusted-file-selection", true);

    await connection.send("browsingContext.setViewport", {
      context, viewport: { width: 640, height: 480 }, devicePixelRatio: 1,
    });
    const viewport = await evaluate(context, "innerWidth === 640 && innerHeight === 480");
    requireCapability(viewport, "viewport-media-and-forced-colors", "viewport-override-not-observed");
    await connection.send("emulation.setMediaFeaturesOverride", {
      contexts: [context], features: [{ name: "prefers-color-scheme", value: "dark" }],
    });
    const darkMode = await evaluate(context, "matchMedia('(prefers-color-scheme: dark)').matches");
    requireCapability(darkMode === true, "viewport-media-and-forced-colors", "media-override-not-observed");
    await connection.send("emulation.setForcedColorsModeThemeOverride", { contexts: [context], theme: "active" });
    const forcedColors = await evaluate(context, "matchMedia('(forced-colors: active)').matches");
    requireCapability(forcedColors === true, "viewport-media-and-forced-colors", "forced-colors-override-not-observed");
    finish("viewport-media-and-forced-colors", true);

    await connection.send("emulation.setForcedColorsModeThemeOverride", { contexts: [context], theme: null });
    await connection.send("emulation.setMediaFeaturesOverride", { contexts: [context], features: null });
    await connection.send("browsingContext.setViewport", {
      context, viewport: { width: 800, height: 600 }, devicePixelRatio: 1,
    });
    await connection.send("browsingContext.activate", { context });
    const networkProbe = await evaluate(context,
      "(async () => { const response = await fetch('/probe-bytes'); const bytes = await response.arrayBuffer(); try { await fetch('/probe-failure'); } catch {} console.error('firefox-bidi-probe-error-marker'); return { received:bytes.byteLength }; })()");
    requireCapability(networkProbe?.received > 0,
      "network-request-response-failure-and-received-bytes", "probe-response-not-received");
    const networkDeadline = Date.now() + 8_000;
    while (Date.now() < networkDeadline && (!collectorRequests.size || !eventCountsMutable.networkFetchError || !eventCountsMutable.logError)) {
      await delay(100);
    }
    requireCapability(eventCountsMutable["network.beforeRequestSent"] > 0 &&
      eventCountsMutable["network.responseCompleted"] > 0 && eventCountsMutable.networkFetchError > 0,
    "network-request-response-failure-and-received-bytes", "required-network-event-missing");
    for (const request of collectorRequests) {
      try {
        const data = await connection.send("network.getData", {
          request, dataType: "response", collector: collector.collector,
        });
        const bytes = data.bytes?.type === "base64"
          ? Buffer.from(data.bytes.value, "base64")
          : Buffer.from(data.bytes?.value ?? "", "utf8");
        if (bytes.equals(Buffer.from("libfuturo-bidi-probe-response-v1"))) receivedBytes.add(request);
      } catch {
        // A body that cannot be retrieved is a missing capability, classified below.
      }
    }
    requireCapability(receivedBytes.size > 0, "network-request-response-failure-and-received-bytes", "browser-response-bytes-unavailable");
    finish("network-request-response-failure-and-received-bytes", true);
    requireCapability(eventCountsMutable.logError > 0, "browser-log-events", "browser-error-log-event-missing");
    finish("browser-log-events", true);

    await connection.send("browsingContext.navigate", {
      context, url: new URL("/consumer.html", origin).href, wait: "complete",
    });
    const pageReady = await waitForValue(
      () => evaluate(context, "document.body.dataset.ready === 'true' && typeof LibFuturoHost?.report === 'function'"),
      value => value === true,
      20_000,
    );
    requireCapability(pageReady === true, "consumer-identity-and-profile-readiness", "consumer-not-ready");
    const profile = await evaluate(context, "({ profile:LibFuturoHost.report().active_profile_id, configuration:LibFuturoHost.report().active_configuration_id })");
    requireCapability(profile?.profile === "muhtari-ntsc-v2" && profile?.configuration === "muhtari-ntsc-battery-diagnostic",
      "consumer-identity-and-profile-readiness", "consumer-profile-mismatch");
    const consumerFile = await connection.send("browsingContext.locateNodes", {
      context, locator: { type: "css", value: "#content-file" }, maxNodeCount: 1,
    });
    const consumerFileId = consumerFile.nodes?.[0]?.sharedId;
    requireCapability(typeof consumerFileId === "string", "consumer-identity-and-profile-readiness", "consumer-file-input-missing");
    await connection.send("input.setFiles", {
      context,
      element: { sharedId: consumerFileId },
      files: [process.env.LIBFUTURO_HOST_SAVES_FIXTURE],
    });
    const fileSettled = await waitForValue(
      () => evaluate(context, "({ pending:LibFuturoHost.report().file_read_pending, status:LibFuturoHost.report().last_selection })"),
      value => value?.pending === false && value.status !== "pending",
      8_000,
    );
    requireCapability(fileSettled?.pending === false && fileSettled.status === "loaded",
      "consumer-identity-and-profile-readiness", "consumer-file-load-not-settled");
    const startRect = await evaluate(context,
      "(() => { const r=document.querySelector('#start-session').getBoundingClientRect(); return {x:r.x+r.width/2,y:r.y+r.height/2,disabled:document.querySelector('#start-session').disabled}; })()");
    requireCapability(startRect && !startRect.disabled, "consumer-identity-and-profile-readiness", "consumer-start-disabled");
    await connection.send("input.performActions", { context, actions: [{
      type: "pointer", id: "consumer-start-pointer", actions: [
        { type: "pointerMove", x: startRect.x, y: startRect.y, origin: "viewport" },
        { type: "pointerDown", button: 0 }, { type: "pointerUp", button: 0 },
      ],
    }] });
    await connection.send("input.releaseActions", { context });
    const started = await waitForValue(
      () => evaluate(context, "LibFuturoHost.report()"), value => value?.started === true,
      8_000,
    );
    requireCapability(started?.started === true && started.trusted_start === true && started.user_activation === true,
      "consumer-identity-and-profile-readiness", "trusted-consumer-start-or-activation-missing");
    requireCapability(started.audio_context_state === "running" && started.audio_active === true,
      "consumer-identity-and-profile-readiness", "audio-activation-not-running");
    finish("consumer-identity-and-profile-readiness", true);

    const minimized = await requestJson(`${driverOrigin}/session/${sessionId}/window/minimize`, { method: "POST", body: {} });
    requireCapability(minimized.value !== undefined, "real-hidden-visible-consumer-lifecycle", "window-minimize-failed");
    const hiddenState = await waitForValue(
      () => evaluate(context, "LibFuturoHost.report()"), value => value?.document_hidden === true,
      5_000,
    );
    requireCapability(hiddenState?.document_hidden === true && hiddenState.paused === true &&
      hiddenState.visibility_events?.includes("hidden") && hiddenState.lifecycle?.includes("hidden"),
    "real-hidden-visible-consumer-lifecycle", "real-hidden-transition-not-observed");
    await requestJson(`${driverOrigin}/session/${sessionId}/window/maximize`, { method: "POST", body: {} });
    const visibleState = await waitForValue(
      () => evaluate(context, "LibFuturoHost.report()"), value => value?.document_hidden === false,
      5_000,
    );
    requireCapability(visibleState?.document_hidden === false && visibleState.paused === true &&
      visibleState.visibility_events?.includes("visible") && visibleState.lifecycle?.includes("visible"),
    "real-hidden-visible-consumer-lifecycle", "real-visible-transition-or-explicit-resume-state-missing");
    finish("real-hidden-visible-consumer-lifecycle", true);

    await connection.send("browsingContext.close", { context: secondContext });
  } catch (error) {
    firstFailure = error instanceof ProbeFailure
      ? { capability: error.capability, code: error.code }
      : { capability: REQUIRED_CAPABILITIES.find(name => checks[name] !== true) ?? "session-and-event-subscription", code: safeCode(error) };
  } finally {
    removeEventListener();
    if (connection) connection.close();
    if (driver && sessionId) {
      try {
        await requestJson(`${driverOrigin}/session/${sessionId}`, { method: "DELETE" });
      } catch {
        // The geckodriver process is stopped below; session cleanup is best-effort.
      }
    }
    if (driver && driver.exitCode === null) {
      try { process.kill(-driver.pid, "SIGTERM"); } catch {}
      await Promise.race([once(driver, "exit"), delay(2_000)]);
      if (driver.exitCode === null) {
        try { process.kill(-driver.pid, "SIGKILL"); } catch {}
      }
    }
    if (server) await new Promise(resolve => server.close(resolve));
  }

  const status = firstFailure ? "unsupported" : "pass";
  const completeEventCounts = Object.fromEntries(Object.entries(eventCountsMutable)
    .filter(([name]) => /^[A-Za-z][A-Za-z0-9.]{0,64}$/.test(name)));
  const report = createCapabilityReport({
    status,
    checks,
    firstFailure,
    identity,
    runtimePackages,
    eventCounts: completeEventCounts,
    trustedActionObservations,
  });
  return report;
}

async function main() {
  const reportPath = process.env.LIBFUTURO_FIREFOX_FEASIBILITY_REPORT;
  if (!reportPath) throw new Error("missing report destination");
  const report = await runProbe();
  writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`, { mode: 0o600 });
  if (report.status !== "pass") {
    process.stderr.write(`Firefox feasibility unsupported: ${report.first_failure.capability} (${report.first_failure.code})\n`);
    process.exitCode = 1;
  } else {
    process.stdout.write("Firefox feasibility passed all required capabilities on attempt one.\n");
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch(error => {
    const reportPath = process.env.LIBFUTURO_FIREFOX_FEASIBILITY_REPORT;
    if (reportPath) {
      const identity = {
        firefox_version: "160.0",
        firefox_build_id: process.env.LIBFUTURO_FIREFOX_BUILD_ID ?? null,
        geckodriver_version: process.env.LIBFUTURO_GECKODRIVER_VERSION ?? null,
        node_version: process.version,
        sdk_image: process.env.LIBFUTURO_SDK_IMAGE ?? null,
        sdk_platform: process.env.LIBFUTURO_SDK_PLATFORM ?? null,
        source_revision: process.env.LIBFUTURO_SOURCE_REVISION ?? null,
        source_tree: process.env.LIBFUTURO_SOURCE_TREE ?? null,
      };
      const report = createCapabilityReport({
        status: "unsupported",
        checks: {},
        firstFailure: error instanceof ProbeFailure
          ? { capability: error.capability, code: error.code }
          : { capability: "session-and-event-subscription", code: safeCode(error) },
        identity,
        runtimePackages: [],
        eventCounts: {},
        trustedActionObservations: {},
      });
      writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`, { mode: 0o600 });
    }
    process.stderr.write(`Firefox feasibility unsupported: ${error instanceof ProbeFailure ? error.capability : "session-and-event-subscription"} (${safeCode(error)})\n`);
    process.exitCode = 1;
  });
}
