// SPDX-License-Identifier: Apache-2.0
"use strict";

// One security-header table for every desktop response. The CSP is the exact
// meta string shipped in examples/browser-player/index.html plus the
// frame-ancestors suffix that a meta element cannot carry. Keep the prefix
// relation intact: the shipped page must remain the first policy.
const SHIPPED_META_CSP =
  "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self'; img-src 'self' data:; media-src 'self' blob:; connect-src 'self'; object-src 'none'; base-uri 'none'; form-action 'none'";

const CSP = `${SHIPPED_META_CSP}; frame-ancestors 'none'`;

const SECURITY_HEADERS = Object.freeze({
  "Cache-Control": "no-store",
  "Content-Security-Policy": CSP,
  "Referrer-Policy": "no-referrer",
  "X-Content-Type-Options": "nosniff",
  "X-Frame-Options": "DENY",
});

// Explicit types: no MIME inference and no file-protocol privilege. Unknown
// extensions get a non-executable, non-sniffable default.
const MIME_TYPES = new Map([
  [".html", "text/html; charset=utf-8"],
  [".mjs", "text/javascript; charset=utf-8"],
  [".js", "text/javascript; charset=utf-8"],
  [".css", "text/css; charset=utf-8"],
  [".wasm", "application/wasm"],
  [".json", "application/json; charset=utf-8"],
  [".svg", "image/svg+xml"],
  [".md", "text/markdown; charset=utf-8"],
  [".txt", "text/plain; charset=utf-8"],
]);

function typeFor(filePath) {
  const ext = require("node:path").extname(String(filePath)).toLowerCase();
  return MIME_TYPES.get(ext) ?? "application/octet-stream";
}

module.exports = { SHIPPED_META_CSP, CSP, SECURITY_HEADERS, MIME_TYPES, typeFor };
