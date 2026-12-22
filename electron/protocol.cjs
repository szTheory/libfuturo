// SPDX-License-Identifier: Apache-2.0
"use strict";

const fs = require("node:fs");
const fsp = require("node:fs/promises");
const path = require("node:path");
const { SECURITY_HEADERS, typeFor } = require("./security.cjs");

const SCHEME = "app";
const HOST = "libfuturo";
// Single source for the app origin prefix used by the window and fullscreen
// guards. Keep the trailing slash so `app://libfuturo.evil/` cannot match.
const APP_ORIGIN_PREFIX = `${SCHEME}://${HOST}/`;

const ENCODED_SEPARATOR = /%2f|%5c|%00/i;
const DRIVE_LETTER = /^\/?[A-Za-z]:/;

// Exact host pin. Chromium canonicalizes standard-scheme hosts to lowercase
// before protocol.handle, so app://LIBFUTURO reaches the handler as
// app://libfuturo (the same host, not a bypass); any genuinely different host
// is refused.
function hostIsAllowed(host) {
  return host === HOST;
}

// Reject before decoding (encoded separators and NUL), decode exactly once, then
// reject the forms that survive normalisation: NUL, backslash, dot segments,
// UNC prefixes, drive letters, and any separator that was double-encoded.
function requestPathIsRejected(raw) {
  if (raw === "") return false;
  if (typeof raw !== "string" || !raw.startsWith("/")) return true;
  if (ENCODED_SEPARATOR.test(raw)) return true;
  let decoded;
  try {
    decoded = decodeURIComponent(raw);
  } catch {
    return true;
  }
  if (ENCODED_SEPARATOR.test(decoded)) return true;
  if (decoded.includes("\0") || decoded.includes("\\")) return true;
  if (decoded.split("/").some(part => part === "..")) return true;
  if (decoded.startsWith("//")) return true;
  if (DRIVE_LETTER.test(decoded)) return true;
  return false;
}

// Prefix containment. The caller passes a resolved (and, for the second check,
// realpath-resolved) path; equality with the root itself is allowed.
function isContained(root, resolved) {
  return resolved === root || resolved.startsWith(root + path.sep);
}

// Mirror serve.mjs: every component under the root must be a real file or
// directory, so an in-root symlink is refused as well as an escaping one.
async function hasNoSymlink(root, relative) {
  const parts = relative.split("/").filter(part => part !== "" && part !== ".");
  let current = root;
  for (const part of parts) {
    current = path.join(current, part);
    let entry;
    try {
      entry = await fsp.lstat(current);
    } catch {
      return false;
    }
    if (entry.isSymbolicLink()) return false;
  }
  return true;
}

function notFound(request) {
  // HEAD responses carry no body, matching the 200 path.
  const body = request?.method === "HEAD" ? null : "Not found\n";
  return new Response(body, {
    status: 404,
    headers: { ...SECURITY_HEADERS, "Content-Type": "text/plain; charset=utf-8" },
  });
}

// Residual TOCTOU: the lstat walk, realpath and isContained checks run before
// the open, and O_NOFOLLOW below protects only the final component. An
// intermediate directory swapped to a symlink between the realpath check and
// the open could redirect the read. Exploitability is low: it requires write
// access to the app payload tree, the same trust level as the app itself.
// serve.mjs documents the same residual race and no further mitigation is
// attempted here.
async function readRegularFile(filePath, request) {
  const real = await fsp.realpath(filePath);
  const entry = await fsp.lstat(real);
  if (!entry.isFile() || entry.isSymbolicLink()) return null;
  const handle = await fsp.open(real, fs.constants.O_RDONLY | fs.constants.O_NOFOLLOW);
  try {
    const opened = await handle.stat();
    if (!opened.isFile()) return null;
    const headers = { ...SECURITY_HEADERS, "Content-Type": typeFor(real) };
    if (request.method === "HEAD") return new Response(null, { status: 200, headers });
    const body = await handle.readFile();
    return new Response(body, { status: 200, headers });
  } finally {
    await handle.close();
  }
}

// Register the one privileged scheme. Must run before app ready.
function registerScheme() {
  const { protocol } = require("electron");
  protocol.registerSchemesAsPrivileged([
    {
      scheme: SCHEME,
      privileges: { standard: true, secure: true, supportFetchAPI: true },
    },
  ]);
}

/**
 * Build the protocol handler. `reserved` optionally maps an absolute URL path
 * (e.g. "/__gate/worker.mjs") to a gate-owned source file served through the
 * same header table; production never passes it.
 */
function createHandler({ root, reserved } = {}) {
  if (typeof root !== "string" || root.length === 0) {
    throw new TypeError("root must be a non-empty directory path");
  }
  let rootPath;
  try {
    rootPath = fs.realpathSync(path.resolve(root));
  } catch {
    rootPath = path.resolve(root);
  }
  const reservedMap =
    reserved instanceof Map ? reserved : new Map(Object.entries(reserved ?? {}));

  return async function handle(request) {
    try {
      const url = new URL(request.url);
      if (!hostIsAllowed(url.host)) return notFound(request);
      if (request.method !== "GET" && request.method !== "HEAD") return notFound(request);
      const raw = url.pathname;
      if (requestPathIsRejected(raw)) return notFound(request);

      const decoded = decodeURIComponent(raw);
      if (reservedMap.has(decoded)) {
        const response = await readRegularFile(reservedMap.get(decoded), request);
        return response ?? notFound(request);
      }

      const relative = decoded === "/" || decoded === "" ? "/index.html" : decoded;
      const filePath = path.resolve(rootPath, `.${relative}`);
      if (!isContained(rootPath, filePath)) return notFound(request);
      if (!(await hasNoSymlink(rootPath, relative))) return notFound(request);
      const real = await fsp.realpath(filePath);
      if (!isContained(rootPath, real)) return notFound(request);
      const response = await readRegularFile(real, request);
      return response ?? notFound(request);
    } catch {
      return notFound(request);
    }
  };
}

module.exports = {
  SCHEME,
  HOST,
  APP_ORIGIN_PREFIX,
  hostIsAllowed,
  requestPathIsRejected,
  isContained,
  typeFor,
  registerScheme,
  createHandler,
};
