// SPDX-License-Identifier: Apache-2.0
// The release folder: the manifest covers every shipped file, the core
// identities match the pins, and a clean copy with digested names still
// resolves every file.
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { existsSync } from "node:fs";
import { mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";

import { buildManifest, copyDigested, FORMAT } from "../../examples/browser-player/make-manifest.mjs";
import { createPlayerServer, createStaticServer } from "../../examples/browser-player/serve.mjs";
import { ROOT } from "./fixtures.mjs";

const DIST = join(ROOT, "build/browser-player/dist");
const MANIFEST = join(DIST, "manifest.json");
const MISSING = "build the release folder first: scripts/play-web.sh --build-only";

const digest = value => createHash("sha256").update(value).digest("hex");

async function readManifest() {
  return JSON.parse(await readFile(MANIFEST, "utf8"));
}

test("the shipped manifest covers every file with a matching digest", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  const manifest = await readManifest();
  assert.equal(manifest.format, FORMAT);
  assert.equal(manifest.entry, "index.html");
  const source = await readFile(join(DIST, "libfuturo-player.mjs"), "utf8");
  assert.equal(manifest.moduleVersion, /const MODULE_VERSION = "([^"]+)";/.exec(source)[1]);

  // Every shipped file is listed once, and nothing else is listed.
  const shipped = (await readdir(DIST, { withFileTypes: true }))
    .filter(entry => entry.isFile() && entry.name !== "manifest.json")
    .map(entry => entry.name)
    .sort();
  const listed = manifest.files.map(file => file.name).sort();
  assert.deepEqual(listed, shipped);
  for (const file of manifest.files) {
    const bytes = await readFile(join(DIST, file.name));
    assert.equal(file.sha256, digest(bytes), file.name);
    assert.equal(file.bytes, bytes.length, file.name);
  }

  // The pinned core identities, including the four play configurations.
  const [a78, nes, ngpc, gb, sms, pce, md, ws] = manifest.cores;
  assert.equal(a78.core, "muhtari");
  assert.equal(a78.version, "0.18.2");
  assert.equal(a78.sourceRevision, "9a16023de2c5445653d877c4af3ca4ed051c451b");
  assert.equal(a78.apiRevision, 8);
  assert.equal(a78.behaviorRevision, 9);
  assert.ok(a78.buildId.startsWith("sha256:"));
  assert.deepEqual(a78.profiles, ["muhtari-ntsc-v2", "muhtari-pal-v1"]);
  for (const id of [
    "muhtari-ntsc-play", "muhtari-pal-play",
    "muhtari-ntsc-play-savekey", "muhtari-pal-play-savekey",
  ]) {
    assert.ok(a78.configurations.includes(id), id);
  }
  assert.equal(nes.core, "nesturbator");
  assert.equal(nes.version, "0.1.55");
  assert.equal(nes.sourceRevision, "8e5eea24386821d6f9d64197fb11a2be4189f6ed");
  assert.equal(nes.apiRevision, 1);
  assert.equal(nes.behaviorRevision, 31);
  assert.deepEqual(nes.profiles, ["nesturbator-ntsc-v1", "nesturbator-pal-v1"]);
  assert.deepEqual(nes.configurations, ["nesturbator-default", "nesturbator-default"]);
  assert.equal(ngpc.core, "geosatchel");
  assert.equal(ngpc.version, "0.23.1");
  assert.equal(ngpc.sourceRevision, "4af406df89ce94f452360de1f8052b84606d5432");
  assert.equal(ngpc.behaviorRevision, 2);
  assert.deepEqual(ngpc.profiles, ["geosatchel-ngpc-diagnostic-v1"]);
  assert.deepEqual(ngpc.configurations, ["ngpc-package-boot"]);
  assert.equal(gb.core, "gabbaboy");
  assert.equal(gb.version, "0.7.1");
  assert.equal(gb.sourceRevision, "8125c53e39102f98e68c29974dbc8e8fb6bebae6");
  assert.equal(gb.behaviorRevision, 4);
  assert.equal(gb.buildId, "web-gb-0.7.1-v1");
  assert.deepEqual(gb.profiles, ["gb-dmg-v1", "gb-cgb-v1"]);
  assert.deepEqual(gb.configurations, ["gb-dmg-default", "gb-cgb-default"]);
  assert.equal(sms.core, "cogmaster");
  assert.equal(sms.version, "0.44.1");
  assert.equal(sms.sourceRevision, "ce0bbf73fff659c30f5f651fee43f42b46245302");
  assert.equal(sms.behaviorRevision, 1);
  assert.equal(sms.buildId, "web-sms-0.44.1-v1");
  assert.deepEqual(sms.profiles, ["sms-ntsc-v1", "gg-ntsc-v1"]);
  assert.deepEqual(sms.configurations, ["sms2-export-ntsc-fm-off", "gg-export-ntsc-native-fm-off"]);

  assert.equal(pce.core, "duospool");
  assert.equal(pce.version, "v1.24-preview.2");
  assert.equal(pce.sourceRevision, "19beeed9e7dda6fa48be9b0bbf682ccf59c95b4d");
  assert.deepEqual(pce.profiles, ["duospool-pce-hucard-2btn-v1"]);
  assert.deepEqual(pce.configurations, ["duospool-hucard-default", "duospool-hucard-pc-engine"]);

  assert.equal(md.core, "genewhip");
  assert.equal(md.version, "0.9.1");
  assert.equal(md.sourceRevision, "079aabf344f2ee8124144ca47478fea3ab577e04");
  assert.deepEqual(md.profiles, ["genewhip-ntsc-v1"]);
  assert.deepEqual(md.configurations, ["genewhip-va3-ntsc-u-linear", "genewhip-va3-ntsc-u-sram8k"]);

  assert.equal(ws.core, "awebird");
  assert.equal(ws.version, "1.13.0");
  assert.equal(ws.sourceRevision, "f21b44715eefa70d473332cb307a0a04d80ff63b");
  assert.deepEqual(ws.profiles, ["ws-v1", "wsc-v1"]);
  assert.deepEqual(ws.configurations, ["ws-default", "wsc-default"]);

  // Exactly one file carries the worker role; boot.mjs resolves it by role.
  const workers = manifest.files.filter(file => file.role === "worker");
  assert.equal(workers.length, 1, "the manifest must name exactly one worker role");
  assert.equal(workers[0].name, "core-worker.mjs");

  // The manifest is regenerable from the same folder.
  assert.deepEqual(buildManifest(DIST), manifest);
});

test("the release ships its notices and a meta CSP", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  const notice = await readFile(join(DIST, "NOTICE.md"), "utf8");
  for (const name of ["libfuturo", "Muhtari", "Nesturbator", "GeoSatchel", "GabbaBoy", "Cogmaster",
    "DuoSpool", "LLVM", "Genewhip", "ymfm", "AweBird", "Metis IPL", "emu2413", "TMS9918A", "Emscripten", "musl", "compiler-rt", "palette"]) {
    assert.match(notice, new RegExp(name, "i"), name);
  }
  const license = await readFile(join(DIST, "LICENSE"), "utf8");
  assert.match(license, /Apache License/);
  assert.match(license, /Version 2\.0, January 2004/);

  const html = await readFile(join(DIST, "index.html"), "utf8");
  const csp = html.indexOf('http-equiv="Content-Security-Policy"');
  const firstLink = html.indexOf("<link");
  const firstScript = html.indexOf("<script");
  assert.ok(csp >= 0, "the meta CSP is present");
  assert.ok(csp < firstLink, "the meta CSP precedes the first link");
  assert.ok(csp < firstScript, "the meta CSP precedes the first script");
  assert.match(html, /src="boot\.mjs"/);
  assert.match(html, /href="NOTICE\.md"/);
  // The meta CSP forbids inline script, inline style and style attributes.
  assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)/);
  assert.doesNotMatch(html, /<style/);
  assert.doesNotMatch(html, /style="/);
});

test("the release ships hosted mode: a page, its script and its stylesheet", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  const manifest = await readManifest();
  for (const [name, role] of [
    ["hosted.html", "entry"], ["hosted.mjs", "hosted"], ["hosted.css", "entry"],
  ]) {
    const file = manifest.files.find(entry => entry.name === name);
    assert.ok(file, `${name} is not in the manifest`);
    assert.equal(file.role, role, name);
    assert.equal(file.sha256, digest(await readFile(join(DIST, name))), name);
  }
  // boot.mjs takes the stylesheet by role, so hosted.css must not claim it.
  assert.deepEqual(manifest.files.filter(file => file.role === "css").map(file => file.name),
    ["player.css"]);

  // The hosted page carries the player page's policy, before anything it loads.
  const policy = html => /http-equiv="Content-Security-Policy" content="([^"]+)"/.exec(html)?.[1];
  const html = await readFile(join(DIST, "hosted.html"), "utf8");
  assert.equal(policy(html), policy(await readFile(join(DIST, "index.html"), "utf8")));
  assert.ok(html.indexOf("Content-Security-Policy") < html.indexOf("<link"));
  assert.ok(html.indexOf("Content-Security-Policy") < html.indexOf("<script"));
  assert.match(html, /<script type="module" src="hosted\.mjs"><\/script>/);
  assert.match(html, /<link rel="stylesheet" href="hosted\.css">/);
  assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)/);
  assert.doesNotMatch(html, /<style|style="/);

  // Hosted mode is NES only and says so to its host.
  const script = await readFile(join(DIST, "hosted.mjs"), "utf8");
  assert.match(script, /contractVersion: 2/);
  assert.match(script, /systems: \["nes"\]/);
});

test("both servers take the hosted query and no other", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  for (const [create, refused] of [[createStaticServer, 400], [createPlayerServer, 404]]) {
    const server = await create({ root: DIST, port: 0 });
    try {
      const base = `http://127.0.0.1:${server.address().port}`;
      for (const [route, status] of [
        ["/hosted.html?hosted=1", 200], ["/hosted.html", 200], ["/hosted.mjs", 200],
        ["/hosted.css", 200], ["/hosted.html?hosted=2", refused],
        ["/hosted.html?hosted=1&x=1", refused], ["/index.html?hosted=1", refused],
      ]) {
        const response = await fetch(`${base}${route}`);
        assert.equal(response.status, status, `${create.name} ${route}`);
        await response.arrayBuffer();
      }
    } finally {
      server.closeAllConnections?.();
      await new Promise(resolve => server.close(resolve));
    }
  }
});

test("every file the manifest names is served", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  // The server keeps its own route table for the release folder. A file the
  // manifest ships but the server cannot answer is a page that half-loads, so
  // the table must cover the manifest exactly.
  const manifest = await readManifest();
  const server = await createStaticServer({ root: DIST, port: 0, headers: false });
  try {
    const base = `http://127.0.0.1:${server.address().port}`;
    for (const file of manifest.files) {
      const response = await fetch(`${base}/${file.name}`);
      assert.equal(response.status, 200, `${file.name} (${file.role}) is not served`);
      await response.arrayBuffer();
    }
  } finally {
    server.closeAllConnections?.();
    await new Promise(resolve => server.close(resolve));
  }
});

test("the release page is served without cross-origin isolation headers", async () => {
  // crossOriginIsolated becomes true only when the document is served with both
  // Cross-Origin-Opener-Policy and Cross-Origin-Embedder-Policy. The release
  // server runs with headers: false and the dev server adds its own set; neither
  // may add an isolation header, and no shipped module may need one.
  const source = join(ROOT, "examples/browser-player");
  for (const headers of [false, true]) {
    const server = await createStaticServer({ root: source, port: 0, headers });
    try {
      const base = `http://127.0.0.1:${server.address().port}`;
      for (const route of [
        "/index.html", "/core-protocol.mjs", "/pacing.mjs", "/in-process-host.mjs",
        "/core-worker.mjs", "/worker-host.mjs",
      ]) {
        const response = await fetch(`${base}${route}`);
        assert.equal(response.status, 200, route);
        assert.equal(response.headers.get("cross-origin-opener-policy"), null, `${route} COOP`);
        assert.equal(response.headers.get("cross-origin-embedder-policy"), null, `${route} COEP`);
        if (!headers) {
          // The release copy must carry its CSP in the page, not as a header.
          assert.equal(response.headers.get("content-security-policy"), null, `${route} CSP`);
        }
      }
    } finally {
      server.closeAllConnections?.();
      await new Promise(resolve => server.close(resolve));
    }
  }

  // A meta CSP cannot set either isolation header, and no shipped module takes
  // the SharedArrayBuffer path that would require cross-origin isolation.
  const html = await readFile(join(source, "index.html"), "utf8");
  assert.doesNotMatch(html, /Cross-Origin-(Opener|Embedder)-Policy/i);
  for (const name of await readdir(source)) {
    if (!name.endsWith(".mjs")) continue;
    const text = await readFile(join(source, name), "utf8");
    assert.ok(!text.includes("SharedArrayBuffer"), `${name} uses SharedArrayBuffer`);
    assert.ok(!text.includes("Atomics"), `${name} uses Atomics`);
  }
});

test("a clean copy with digested names resolves every file", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  const directory = await mkdtemp(join(tmpdir(), "libfuturo-release-"));
  try {
    const original = await readManifest();
    const copied = await copyDigested(DIST, directory);

    // Files a page names directly keep their names; the rest are renamed by digest.
    assert.equal(copied.entry, "index.html");
    copied.files.forEach((file, index) => {
      const originalFile = original.files[index];
      assert.equal(file.role, originalFile.role);
      // The PC Engine module imports its two parts by name, so those stay too.
      if (["entry", "hosted", "pce-candidate", "pce-facade"].includes(file.role)) {
        assert.equal(file.name, originalFile.name);
      } else {
        assert.ok(file.name.includes(file.sha256.slice(0, 16)), file.name);
      }
    });

    // The worker role survives the rename as core-worker.<sha16>.mjs.
    const worker = copied.files.find(file => file.role === "worker");
    assert.ok(worker, "the digested copy has no worker");
    assert.match(worker.name, /^core-worker\.[0-9a-f]{16}\.mjs$/,
      "the digested worker name is not core-worker.<sha16>.mjs");

    // The rewritten manifest resolves every file and every digest still matches.
    const written = JSON.parse(await readFile(join(directory, "manifest.json"), "utf8"));
    assert.deepEqual(written.files, copied.files);
    for (const file of written.files) {
      const bytes = await readFile(join(directory, file.name));
      assert.equal(digest(bytes), file.sha256, file.name);
      assert.equal(bytes.length, file.bytes, file.name);
    }
    const present = (await readdir(directory)).sort();
    assert.deepEqual(present, ["index.html", "manifest.json", ...written.files
      .filter(file => file.name !== "index.html").map(file => file.name)].sort());
    assert.ok(!written.files.some(file => file.name === "manifest.json"));
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test("a digested module and wasm are served with the correct content type", async t => {
  if (!existsSync(MANIFEST)) return t.skip(MISSING);
  // The claim is about the digest-renamed files, so serve a digested copy from
  // a server that adds no headers: the release route has no MIME negotiation.
  const directory = await mkdtemp(join(tmpdir(), "libfuturo-mime-"));
  let server;
  try {
    const copied = await copyDigested(DIST, directory);
    const worker = copied.files.find(file => file.role === "worker");
    const wasm = copied.files.find(file => file.role === "a78-wasm" || file.role === "nes-wasm");
    assert.ok(worker, "the digested copy has no worker");
    assert.ok(wasm, "the digested copy has no core wasm");

    server = await createStaticServer({ root: directory, port: 0, headers: false });
    const base = `http://127.0.0.1:${server.address().port}`;
    for (const [file, type] of [
      [worker, "text/javascript; charset=utf-8"],
      [wasm, "application/wasm"],
    ]) {
      const response = await fetch(`${base}/${file.name}`);
      assert.equal(response.status, 200, file.name);
      assert.equal(response.headers.get("content-type"), type, file.name);
      assert.equal(response.headers.get("content-security-policy"), null, `${file.name} CSP`);
      await response.arrayBuffer();
    }
  } finally {
    if (server) {
      server.closeAllConnections?.();
      await new Promise(resolve => server.close(resolve));
    }
    await rm(directory, { recursive: true, force: true });
  }
});
