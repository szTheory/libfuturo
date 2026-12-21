// SPDX-License-Identifier: Apache-2.0
// Loopback-only static server for the worker spike. It mirrors the release
// serving contract: fixed entry files, SHA-256 digest-renamed modules, MIME by
// extension, and no CSP header (the page's meta CSP is the control).
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { createServer } from "node:http";
import { basename, extname, isAbsolute, join, resolve } from "node:path";

import { digestedName } from "./spike-helpers.mjs";

const TYPES = new Map([
  [".html", "text/html; charset=utf-8"],
  [".mjs", "text/javascript; charset=utf-8"],
  [".js", "text/javascript; charset=utf-8"],
  [".json", "application/json; charset=utf-8"],
  [".wasm", "application/wasm"],
]);

// Served under their fixed source names; every other module is digest-renamed.
// A caller may pass `sources` to retarget the gate at the shipped modules; the
// defaults reproduce the Phase 18 spike folder exactly.
const DEFAULT_SOURCES = {
  fixed: ["index.html", "spike-main.mjs", "probes.html", "probes-main.mjs"],
  digested: {
    worker: "spike-worker.mjs",
    worklet: "spike-worklet.mjs",
    syntheticCore: "synthetic-core.mjs",
  },
  index: "index.html",
};

function sha256Of(file) {
  return createHash("sha256").update(readFileSync(file)).digest("hex");
}

function typeOf(name) {
  return TYPES.get(extname(name).toLowerCase()) ?? "application/octet-stream";
}

function sendText(response, status, body, extraHeaders = {}) {
  response.writeHead(status, {
    "Content-Type": "text/plain; charset=utf-8",
    "Content-Length": Buffer.byteLength(body),
    "Cache-Control": "no-store",
    ...extraHeaders,
  });
  response.end(body);
}

function sendJson(request, response, value) {
  const body = `${JSON.stringify(value)}\n`;
  response.writeHead(200, {
    "Content-Type": "application/json; charset=utf-8",
    "Content-Length": Buffer.byteLength(body),
    "Cache-Control": "no-store",
  });
  if (request.method === "HEAD") {
    response.end();
    return;
  }
  response.end(body);
}

function loopbackAndHostAreValid(request, server) {
  if (request.socket.remoteAddress !== "127.0.0.1") return false;
  const address = server.address();
  if (!address || typeof address === "string" || address.address !== "127.0.0.1") return false;
  return request.headers.host === `127.0.0.1:${address.port}`;
}

async function listenOnLoopback(server, port) {
  await new Promise((resolveListen, rejectListen) => {
    const onError = error => {
      server.off("listening", onListening);
      rejectListen(error);
    };
    const onListening = () => {
      server.off("error", onError);
      resolveListen();
    };
    server.once("error", onError);
    server.once("listening", onListening);
    server.listen({ host: "127.0.0.1", port, exclusive: true });
  });
}

/**
 * Create and start the spike's static server on IPv4 loopback. The route map is
 * built once from the fixed sources and the digested modules; `extraAssets`
 * maps a manifest role to an absolute file path (for the built glue and wasm).
 * `sources` retargets the fixed/digested/index names at another folder (the
 * Phase 24 shipped-module gate); a relative name resolves against `root`, an
 * absolute path is used as-is. The returned `files` map carries the digested
 * names the page learns from `/manifest.json`; `setSchedule` replaces the body
 * of `/schedule.json`.
 */
export async function createSpikeServer({ root, port = 0, extraAssets = {}, sources } = {}) {
  if (typeof root !== "string" || root.length === 0) {
    throw new TypeError("root must be a non-empty directory path");
  }
  if (!Number.isInteger(port) || port < 0 || port > 65535) {
    throw new RangeError("port must be an integer from 0 through 65535");
  }

  const rootPath = resolve(root);
  const config = sources ?? DEFAULT_SOURCES;
  const fixedSources = config.fixed ?? DEFAULT_SOURCES.fixed;
  const digestedSources = config.digested ?? DEFAULT_SOURCES.digested;
  const indexName = config.index ?? DEFAULT_SOURCES.index;
  const resolveSource = name => (isAbsolute(name) ? name : join(rootPath, name));

  const routes = new Map();
  for (const name of fixedSources) {
    const file = resolveSource(name);
    routes.set(`/${basename(file)}`, { file, type: typeOf(file) });
  }
  const indexFile = resolveSource(indexName);
  routes.set("/", { file: indexFile, type: typeOf(indexFile) });

  const files = {};
  for (const [role, name] of Object.entries(digestedSources)) {
    const file = resolveSource(name);
    const digested = digestedName(basename(file), sha256Of(file));
    files[role] = digested;
    routes.set(`/${digested}`, { file, type: typeOf(file) });
  }
  for (const [role, absolute] of Object.entries(extraAssets)) {
    const file = resolve(absolute);
    const name = basename(file);
    const digested = digestedName(name, sha256Of(file));
    files[role] = digested;
    routes.set(`/${digested}`, { file, type: typeOf(name) });
  }

  const manifest = { files };
  let schedule = { rate: 60, seed: 7, seconds: 0, times: [] };
  const setSchedule = value => {
    schedule = value;
  };

  const server = createServer((request, response) => {
    if (!loopbackAndHostAreValid(request, server)) {
      sendText(response, 403, "Forbidden\n");
      return;
    }
    if (request.method !== "GET" && request.method !== "HEAD") {
      request.resume();
      sendText(response, 405, "Method not allowed\n", { Allow: "GET, HEAD" });
      return;
    }
    const raw = request.url ?? "";
    // Reject encoded separators and null bytes before decoding, then a query
    // string or a backslash. Exact route lookup below rejects everything else.
    if (!raw.startsWith("/") || raw.includes("?") || raw.includes("\\") ||
        /%2f|%5c|%00/i.test(raw)) {
      sendText(response, 400, "Bad request\n");
      return;
    }
    if (raw === "/manifest.json") {
      sendJson(request, response, manifest);
      return;
    }
    if (raw === "/schedule.json") {
      sendJson(request, response, schedule);
      return;
    }
    const route = routes.get(raw);
    if (!route) {
      sendText(response, 404, "Not found\n");
      return;
    }
    let body;
    try {
      body = readFileSync(route.file);
    } catch {
      sendText(response, 404, "Not found\n");
      return;
    }
    response.writeHead(200, {
      "Content-Type": route.type,
      "Content-Length": body.length,
      "Cache-Control": "no-store",
    });
    if (request.method === "HEAD") {
      response.end();
      return;
    }
    response.end(body);
  });

  await listenOnLoopback(server, port);
  return { server, port: server.address().port, files, setSchedule };
}
