import assert from "node:assert/strict";
import { mkdtemp, readFile, rm, symlink, writeFile } from "node:fs/promises";
import { request as httpRequest } from "node:http";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { createPlayerServer } from "../../examples/web-player/serve.mjs";

const PROJECT_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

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
