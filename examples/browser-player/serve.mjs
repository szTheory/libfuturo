// SPDX-License-Identifier: Apache-2.0
import { execFile } from "node:child_process";
import { constants } from "node:fs";
import { lstat, open, realpath, stat } from "node:fs/promises";
import { createServer } from "node:http";
import { extname, join, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

const ASSETS = new Map([
  ["/", ["index.html", "text/html; charset=utf-8"]],
  ["/index.html", ["index.html", "text/html; charset=utf-8"]],
  // Hosted mode is selected by this exact query; no other query is served.
  ["/hosted.html", ["hosted.html", "text/html; charset=utf-8"]],
  ["/hosted.html?hosted=1", ["hosted.html", "text/html; charset=utf-8"]],
  ["/hosted.mjs", ["hosted.mjs", "text/javascript; charset=utf-8"]],
  ["/hosted.css", ["hosted.css", "text/css; charset=utf-8"]],
  ["/boot.mjs", ["boot.mjs", "text/javascript; charset=utf-8"]],
  ["/page.mjs", ["page.mjs", "text/javascript; charset=utf-8"]],
  ["/recents.mjs", ["recents.mjs", "text/javascript; charset=utf-8"]],
  ["/home.mjs", ["home.mjs", "text/javascript; charset=utf-8"]],
  ["/locale.mjs", ["locale.mjs", "text/javascript; charset=utf-8"]],
  ["/icons.mjs", ["icons.mjs", "text/javascript; charset=utf-8"]],
  ["/player.css", ["player.css", "text/css; charset=utf-8"]],
  ["/libfuturo-player.mjs", ["libfuturo-player.mjs", "text/javascript; charset=utf-8"]],
  ["/saves.mjs", ["saves.mjs", "text/javascript; charset=utf-8"]],
  ["/states.mjs", ["states.mjs", "text/javascript; charset=utf-8"]],
  ["/futuroplayer-logo-one-color-white.svg", ["futuroplayer-logo-one-color-white.svg", "image/svg+xml"]],
  ["/futuroplayer-symbol-one-color-white.svg", ["futuroplayer-symbol-one-color-white.svg", "image/svg+xml"]],
  ["/audio-worklet.mjs", ["audio-worklet.mjs", "text/javascript; charset=utf-8"]],
  ["/core-protocol.mjs", ["core-protocol.mjs", "text/javascript; charset=utf-8"]],
  ["/pacing.mjs", ["pacing.mjs", "text/javascript; charset=utf-8"]],
  ["/in-process-host.mjs", ["in-process-host.mjs", "text/javascript; charset=utf-8"]],
  ["/core-worker.mjs", ["core-worker.mjs", "text/javascript; charset=utf-8"]],
  ["/worker-host.mjs", ["worker-host.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-a7800.mjs", ["libfuturo-a7800.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-a7800.wasm", ["libfuturo-a7800.wasm", "application/wasm"]],
  ["/libfuturo-nes.mjs", ["libfuturo-nes.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-nes.wasm", ["libfuturo-nes.wasm", "application/wasm"]],
  ["/libfuturo-sms.mjs", ["libfuturo-sms.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-sms.wasm", ["libfuturo-sms.wasm", "application/wasm"]],
  ["/libfuturo-gb.mjs", ["libfuturo-gb.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-gb.wasm", ["libfuturo-gb.wasm", "application/wasm"]],
  ["/libfuturo-md.mjs", ["libfuturo-md.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-md.wasm", ["libfuturo-md.wasm", "application/wasm"]],
  ["/libfuturo-ws.mjs", ["libfuturo-ws.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-ws.wasm", ["libfuturo-ws.wasm", "application/wasm"]],
  ["/libfuturo-pce.mjs", ["libfuturo-pce.mjs", "text/javascript; charset=utf-8"]],
  ["/libfuturo-pce.wasm", ["libfuturo-pce.wasm", "application/wasm"]],
  ["/candidate.mjs", ["candidate.mjs", "text/javascript; charset=utf-8"]],
  ["/facade.mjs", ["facade.mjs", "text/javascript; charset=utf-8"]],
  ["/manifest.json", ["manifest.json", "application/json; charset=utf-8"]],
  ["/NOTICE.md", ["NOTICE.md", "text/markdown; charset=utf-8"]],
  ["/LICENSE", ["LICENSE", "text/plain; charset=utf-8"]],
]);

const TYPES = new Map([
  [".html", "text/html; charset=utf-8"],
  [".mjs", "text/javascript; charset=utf-8"],
  [".js", "text/javascript; charset=utf-8"],
  [".css", "text/css; charset=utf-8"],
  [".wasm", "application/wasm"],
  [".json", "application/json; charset=utf-8"],
  [".md", "text/markdown; charset=utf-8"],
  [".txt", "text/plain; charset=utf-8"],
  [".svg", "image/svg+xml"],
]);

const SECURITY_HEADERS = {
  "Cache-Control": "no-store",
  "Content-Security-Policy": "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self'; img-src 'self' data:; media-src 'self' blob:; connect-src 'self'; object-src 'none'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'",
  "Referrer-Policy": "no-referrer",
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
};

function sendText(response, status, message, extraHeaders = {}, security = SECURITY_HEADERS) {
  response.writeHead(status, {
    ...security,
    "Content-Type": "text/plain; charset=utf-8",
    "Content-Length": Buffer.byteLength(message),
    ...extraHeaders,
  });
  response.end(message);
}

function loopbackAndHostAreValid(request, server) {
  if (request.socket.remoteAddress !== "127.0.0.1") return false;
  const address = server.address();
  if (!address || typeof address === "string" || address.address !== "127.0.0.1") return false;
  return request.headers.host === `127.0.0.1:${address.port}`;
}

// Every component under `root` must be a real directory or file. lstat on the
// final path only protects the last component, so a symlinked directory inside
// the served root could otherwise resolve to a path outside it. This walks each
// component and rejects any symlink; the final open below still uses O_NOFOLLOW
// so a final-component swap is also refused. The server is loopback-only and the
// release folder is project-generated, so a local writer is the only residual
// race.
async function pathIsContained(root, relative) {
  const parts = relative.split(sep).filter(part => part !== "" && part !== ".");
  let current = root;
  for (const part of parts) {
    current = join(current, part);
    if ((await lstat(current)).isSymbolicLink()) return false;
  }
  return true;
}

async function writeAsset(request, response, root, name, contentType, security = SECURITY_HEADERS) {
  const filePath = resolve(root, name);
  let handle;
  try {
    if (!(await pathIsContained(root, name))) {
      sendText(response, 404, "Not found\n", {}, security);
      return;
    }
    // Reject links explicitly and again at open time to prevent a final-component
    // symlink swap between the metadata check and opening the asset.
    const entry = await lstat(filePath);
    if (!entry.isFile() || entry.isSymbolicLink()) {
      sendText(response, 404, "Not found\n", {}, security);
      return;
    }
    handle = await open(filePath, constants.O_RDONLY | constants.O_NOFOLLOW);
    const opened = await handle.stat();
    if (!opened.isFile()) {
      await handle.close();
      sendText(response, 404, "Not found\n", {}, security);
      return;
    }

    response.writeHead(200, {
      ...security,
      "Content-Type": contentType,
      "Content-Length": opened.size,
    });
    if (request.method === "HEAD") {
      await handle.close();
      response.end();
      return;
    }

    const stream = handle.createReadStream({ autoClose: true });
    stream.on("error", () => response.destroy());
    // A client that aborts (a page reload or a closed tab) ends the response
    // without ending the source stream; destroy it so autoClose releases the
    // descriptor instead of leaving it for garbage collection.
    response.on("close", () => stream.destroy());
    stream.pipe(response);
  } catch {
    if (handle) {
      try { await handle.close(); } catch { /* The descriptor may already be closed. */ }
    }
    if (!response.headersSent) sendText(response, 404, "Not found\n", {}, security);
    else response.destroy();
  }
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
 * Create and start the static player server on IPv4 loopback. The returned
 * http.Server is already listening; close it with server.close() when finished.
 */
export async function createPlayerServer({ root, port = 0 } = {}) {
  if (typeof root !== "string" || root.length === 0) {
    throw new TypeError("root must be a non-empty directory path");
  }
  if (!Number.isInteger(port) || port < 0 || port > 65535) {
    throw new RangeError("port must be an integer from 0 through 65535");
  }

  const rootPath = await realpath(resolve(root));
  if (!(await stat(rootPath)).isDirectory()) {
    throw new TypeError("root must name a directory");
  }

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

    // Require the exact route string. This also rejects query strings, encoded
    // separators, dot segments, and alternate spellings before touching disk.
    const asset = ASSETS.get(request.url);
    if (!asset) {
      sendText(response, 404, "Not found\n");
      return;
    }
    void writeAsset(request, response, rootPath, asset[0], asset[1]);
  });

  await listenOnLoopback(server, port);
  return server;
}

/**
 * Serve a release folder by URL path. The release check passes `headers: false`
 * so the page must carry its own meta CSP. Only GET and HEAD are served, and a
 * path that escapes the root, names a directory or a symlink is refused.
 */
export async function createStaticServer({ root, port = 0, headers = true } = {}) {
  if (typeof root !== "string" || root.length === 0) {
    throw new TypeError("root must be a non-empty directory path");
  }
  if (!Number.isInteger(port) || port < 0 || port > 65535) {
    throw new RangeError("port must be an integer from 0 through 65535");
  }
  const rootPath = await realpath(resolve(root));
  if (!(await stat(rootPath)).isDirectory()) {
    throw new TypeError("root must name a directory");
  }
  const security = headers ? SECURITY_HEADERS : {};

  const server = createServer((request, response) => {
    if (!loopbackAndHostAreValid(request, server)) {
      sendText(response, 403, "Forbidden\n", {}, security);
      return;
    }
    if (request.method !== "GET" && request.method !== "HEAD") {
      request.resume();
      sendText(response, 405, "Method not allowed\n", { Allow: "GET, HEAD" }, security);
      return;
    }
    // Hosted mode is selected by this exact query; no other query is served.
    const raw = request.url === "/hosted.html?hosted=1" ? "/hosted.html" : request.url ?? "";
    // Reject encoded separators and null bytes before decoding, then reject
    // dot segments, backslashes and a query string.
    if (!raw.startsWith("/") || raw.includes("?") || raw.includes("\\") ||
        /%2f|%5c|%00/i.test(raw)) {
      sendText(response, 400, "Bad request\n", {}, security);
      return;
    }
    let pathname;
    try {
      pathname = decodeURIComponent(raw);
    } catch {
      sendText(response, 400, "Bad request\n", {}, security);
      return;
    }
    if (pathname.includes("\0") || pathname.includes("\\") ||
        pathname.split("/").some(part => part === "..")) {
      sendText(response, 400, "Bad request\n", {}, security);
      return;
    }
    const relative = pathname === "/" ? "index.html" : pathname.replace(/^\/+/, "");
    const filePath = resolve(rootPath, relative);
    if (filePath !== rootPath && !filePath.startsWith(`${rootPath}${sep}`)) {
      sendText(response, 403, "Forbidden\n", {}, security);
      return;
    }
    const type = TYPES.get(extname(filePath).toLowerCase()) ?? "application/octet-stream";
    void writeAsset(request, response, rootPath, relative, type, security);
  });

  await listenOnLoopback(server, port);
  return server;
}

const USAGE = "expected --dir <built-assets> --port <0-65535> [--open]";

function parseCliArguments(args) {
  const values = new Map();
  let openBrowser = false;
  for (let index = 0; index < args.length; index += 1) {
    const flag = args[index];
    if (flag === "--open" && !openBrowser) {
      openBrowser = true;
      continue;
    }
    if (flag !== "--dir" && flag !== "--port") throw new Error(USAGE);
    if (values.has(flag) || index + 1 >= args.length || args[index + 1].startsWith("--")) {
      throw new Error(USAGE);
    }
    values.set(flag, args[++index]);
  }
  if (!values.has("--dir") || !values.has("--port")) throw new Error(USAGE);
  const portText = values.get("--port");
  if (!/^[0-9]{1,5}$/.test(portText)) throw new RangeError("port must be from 0 through 65535");
  const port = Number(portText);
  if (port > 65535) throw new RangeError("port must be from 0 through 65535");
  return { root: values.get("--dir"), port, openBrowser };
}

async function runCli() {
  try {
    const { root, port, openBrowser } = parseCliArguments(process.argv.slice(2));
    const server = await createPlayerServer({ root, port });
    const url = `http://127.0.0.1:${server.address().port}`;
    process.stdout.write(`Player server listening at ${url}\n`);
    if (openBrowser) {
      // Argument array and PATH lookup; no shell.
      execFile("open", ["-a", "Google Chrome", url], error => {
        if (error) process.stderr.write(`Could not open Google Chrome. Open ${url} yourself.\n`);
      });
    }
    const close = () => server.close(() => process.exit(0));
    process.once("SIGINT", close);
    process.once("SIGTERM", close);
  } catch (error) {
    process.stderr.write(`${error instanceof RangeError ? error.message : "Unable to start player server"}\n`);
    process.exitCode = 1;
  }
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  void runCli();
}
