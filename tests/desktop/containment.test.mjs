// SPDX-License-Identifier: Apache-2.0
// Predicate table for the app:// handler. No Electron: createHandler is plain
// Node code, so this exercises the same predicates the protocol handler runs.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  createHandler,
  requestPathIsRejected,
  hostIsAllowed,
  isContained,
  typeFor,
} = require("../../electron/protocol.cjs");
const { SECURITY_HEADERS } = require("../../electron/security.cjs");

const root = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-containment-"));
const outside = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-outside-"));
process.on("exit", () => {
  fs.rmSync(root, { recursive: true, force: true });
  fs.rmSync(outside, { recursive: true, force: true });
});

fs.writeFileSync(path.join(root, "hello.mjs"), "export const x = 1;\n");
fs.writeFileSync(path.join(root, "index.html"), "<!doctype html>\n");
fs.writeFileSync(path.join(root, "data.json"), "{}\n");
fs.writeFileSync(path.join(root, "core.wasm"), Buffer.from([0x00, 0x61, 0x73, 0x6d]));
fs.writeFileSync(path.join(root, "blob.xyz"), "x");
fs.mkdirSync(path.join(root, "sub"));
fs.writeFileSync(path.join(outside, "secret.txt"), "secret");
fs.symlinkSync(path.join(outside, "secret.txt"), path.join(root, "escape.mjs"));
fs.symlinkSync("hello.mjs", path.join(root, "inroot.mjs"));

const handler = createHandler({ root });
const get = (url, method = "GET") => handler({ url, method });

test("the host pin refuses a different host", async () => {
  assert.equal(hostIsAllowed("libfuturo"), true);
  assert.equal(hostIsAllowed("other"), false);
  assert.equal(hostIsAllowed(null), false);

  assert.equal((await get("app://libfuturo/hello.mjs")).status, 200);
  assert.equal((await get("app://other/hello.mjs")).status, 404);
  // Chromium lowercases standard-scheme hosts before protocol.handle, so a case
  // variant is the same host in the shipped runtime, not a bypass. The
  // different-host control above is the security boundary.
});

test("encoded separators and NUL are refused before decoding", async () => {
  for (const raw of ["/%2fetc/passwd", "/a%2fb", "/a%5cb", "/a%00b", "/%2F"]) {
    assert.equal(requestPathIsRejected(raw), true, raw);
    assert.equal((await get(`app://libfuturo${raw}`)).status, 404, raw);
  }
});

test("double-encoded separators do not decode twice into traversal", () => {
  assert.equal(requestPathIsRejected("/%252e%252e%252fetc"), true);
});

test("dot segments, backslash, UNC and drive letters are refused", () => {
  for (const raw of [
    "/a/../b",
    "/..",
    "/a\\b",
    "//server/share",
    "/C:/Windows/win.ini",
    "/c:",
    "/%2e%2e%2fetc",
    "/..%2fetc",
  ]) {
    assert.equal(requestPathIsRejected(raw), true, raw);
  }
});

test("a path outside root is refused after resolve and after realpath", async () => {
  assert.equal(isContained("/root", "/root/a"), true);
  assert.equal(isContained("/root", "/rootish/a"), false);
  assert.equal(isContained("/root", "/root"), true);
  assert.equal((await get("app://libfuturo/%2e%2e%2fsecret.txt")).status, 404);
});

test("an escaping symlink and an in-root symlink are both refused", async () => {
  assert.equal((await get("app://libfuturo/escape.mjs")).status, 404);
  assert.equal((await get("app://libfuturo/inroot.mjs")).status, 404);
});

test("a directory is refused and a regular file is accepted", async () => {
  assert.equal((await get("app://libfuturo/sub")).status, 404);
  assert.equal((await get("app://libfuturo/sub/")).status, 404);
  const response = await get("app://libfuturo/hello.mjs");
  assert.equal(response.status, 200);
  assert.equal(await response.text(), "export const x = 1;\n");
});

test("a missing file returns the 404 Response shape with headers", async () => {
  const response = await get("app://libfuturo/missing.mjs");
  assert.equal(response.status, 404);
  assert.equal(response.headers.get("content-security-policy"), SECURITY_HEADERS["Content-Security-Policy"]);
  assert.equal(response.headers.get("x-content-type-options"), "nosniff");
  assert.equal(response.headers.get("x-frame-options"), "DENY");
});

test("a missing file returns no body for HEAD", async () => {
  const response = await get("app://libfuturo/missing.mjs", "HEAD");
  assert.equal(response.status, 404);
  assert.equal(await response.text(), "");
  assert.equal(response.headers.get("content-security-policy"), SECURITY_HEADERS["Content-Security-Policy"]);
});

test("every refusal carries the shared security headers", async () => {
  for (const url of [
    "app://other/index.html",
    "app://libfuturo/missing.mjs",
    "app://libfuturo/escape.mjs",
    "app://libfuturo/%2e%2e%2fetc",
  ]) {
    const response = await get(url);
    assert.equal(response.status, 404, url);
    assert.equal(response.headers.get("content-security-policy"), SECURITY_HEADERS["Content-Security-Policy"]);
    assert.equal(response.headers.get("cache-control"), "no-store");
    assert.equal(response.headers.get("referrer-policy"), "no-referrer");
  }
});

test("only GET and HEAD are allowed", async () => {
  assert.equal((await get("app://libfuturo/hello.mjs", "POST")).status, 404);
  const head = await get("app://libfuturo/hello.mjs", "HEAD");
  assert.equal(head.status, 200);
  assert.equal(await head.text(), "");
});

test("/ maps to index.html and empty input is the root path", async () => {
  const slash = await get("app://libfuturo/");
  assert.equal(slash.status, 200);
  assert.equal(slash.headers.get("content-type"), "text/html; charset=utf-8");
  assert.equal(requestPathIsRejected(""), false);
  const bare = await get("app://libfuturo");
  assert.equal(bare.status, 200);
});

test("typeFor maps the shipped extensions and defaults safely", () => {
  assert.equal(typeFor("x.mjs"), "text/javascript; charset=utf-8");
  assert.equal(typeFor("x.wasm"), "application/wasm");
  assert.equal(typeFor("x.json"), "application/json; charset=utf-8");
  assert.equal(typeFor("x.svg"), "image/svg+xml");
  assert.equal(typeFor("x.html"), "text/html; charset=utf-8");
  assert.equal(typeFor("x.css"), "text/css; charset=utf-8");
  assert.equal(typeFor("x.md"), "text/markdown; charset=utf-8");
  assert.equal(typeFor("x.txt"), "text/plain; charset=utf-8");
  assert.equal(typeFor("x.unknown"), "application/octet-stream");
  assert.equal(typeFor("x.MJS"), "text/javascript; charset=utf-8");
});
