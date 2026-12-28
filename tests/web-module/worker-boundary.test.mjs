// SPDX-License-Identifier: Apache-2.0
// The static boundary (D-24, T-20-10, T-20-11): the two worker modules are
// import-free and learn every sibling from the init payload; the adapter is the
// only Worker construction site; no shipped module starts a Blob worker or a
// shared-memory path; the player reaches neither a core nor the in-process host;
// and the page CSP is unchanged with no worker-src directive.
import assert from "node:assert/strict";
import { readFile, readdir } from "node:fs/promises";
import test from "node:test";

const SHIPPED = new URL("../../examples/browser-player/", import.meta.url);
const read = name => readFile(new URL(name, SHIPPED), "utf8");

async function shippedModules() {
  return (await readdir(SHIPPED)).filter(name => name.endsWith(".mjs")).sort();
}

test("the worker modules are import-free with no module-relative URL primitive", async () => {
  for (const name of ["core-worker.mjs", "worker-host.mjs"]) {
    const text = await read(name);
    assert.doesNotMatch(text, /^\s*import\s/m, `${name} has a static import statement`);
    // import.meta.url is the module-relative base; every URL arrives in the init
    // payload instead, so a digest rename cannot 404 a sibling.
    assert.ok(!text.includes("import.meta"), `${name} uses import.meta`);
    assert.doesNotMatch(text, /import\s*\(\s*["'`]\.\.?\//, `${name} has a relative dynamic import`);
  }
});

test("the adapter is the only Worker construction site", async () => {
  for (const name of await shippedModules()) {
    const text = await read(name);
    const count = (text.match(/\bnew\s+Worker\s*\(/g) ?? []).length;
    if (name === "worker-host.mjs") {
      assert.equal(count, 1, "the adapter must construct exactly one Worker");
    } else {
      assert.equal(count, 0, `${name} constructs a Worker`);
    }
  }
  // The single site takes the manifest URL, never a Blob or object URL.
  const adapter = await read("worker-host.mjs");
  const line = adapter.split("\n").find(entry => /\bnew\s+Worker\s*\(/.test(entry));
  assert.ok(line && !/createObjectURL|\bBlob\b|blob:/.test(line),
    "the Worker is constructed from a Blob or object URL");
});

test("no shipped module starts a Blob worker or a shared-memory path", async () => {
  for (const name of await shippedModules()) {
    const text = await read(name);
    assert.ok(!text.includes("SharedArrayBuffer"), `${name} uses SharedArrayBuffer`);
    assert.ok(!text.includes("Atomics"), `${name} uses Atomics`);
    const code = name === "serve.mjs" ? text.replace("media-src 'self' blob:;", "") : text;
    assert.ok(!code.includes("blob:"), `${name} names a blob: URL`);
    if (name === "page.mjs") {
      // Only the save download, muted preview and capture viewer use object URLs. The worker
      // remains bound to the manifest URL above.
      assert.equal((text.match(/URL\.createObjectURL/g) ?? []).length, 3,
        "page.mjs creates an unexpected object URL");
      assert.match(text, /video\.src = URL\.createObjectURL\(new Blob\(\[clip\], \{ type \}\)\)/);
      assert.match(text, /URL\.revokeObjectURL\(video\.src\)/);
      assert.match(text, /URL\.createObjectURL\(blob\)/, "the save download object URL moved");
      assert.match(text, /URL\.revokeObjectURL\(url\)/, "the save download object URL is not revoked");
      assert.match(text, /captureUrl = URL\.createObjectURL\(media\)/);
      assert.match(text, /URL\.revokeObjectURL\(captureUrl\)/);
    } else {
      assert.ok(!text.includes("createObjectURL"), `${name} creates an object URL`);
    }
  }
});

test("the player reaches no core and imports only the protocol and the adapter", async () => {
  const text = await read("libfuturo-player.mjs");
  assert.ok(!text.includes("_lfweb_"), "the player references a core call");
  assert.doesNotMatch(text, /\bHEAP/, "the player references wasm heap memory");
  assert.ok(!text.includes("createInProcessHost"), "the player calls the in-process host factory");
  assert.match(text, /files\?\.workerHost/, "the player does not resolve the adapter through workerHost");
  assert.match(text, /files\?\.coreProtocol/, "the player does not import the protocol");
  // The worker URL is the manifest's role name passed through `files`, never a
  // module-relative primitive; boot.mjs forwards that role from the manifest.
  assert.match(text, /files\?\.worker/, "the player does not resolve the worker through files.worker");
  const boot = await read("boot.mjs");
  assert.match(boot, /worker:\s*name\("worker"\)/, "the release entry does not forward the worker role");
  // The only in-process-host reference is the URL string forwarded to the worker
  // in the init payload, never an import.
  const lines = text.split("\n").filter(entry => entry.includes("in-process-host"));
  assert.equal(lines.length, 1, "the player names the in-process host more than once");
  assert.match(lines[0], /hostUrl:/, "the in-process host reference is not the init payload URL");
});

test("the player keeps no audio sample and no transferred port on the main thread", async () => {
  const text = await read("libfuturo-player.mjs");
  // P5: the v2 audio event, the main-thread push and any direct port use are gone.
  assert.ok(!/case\s+"audio"/.test(text), "the player still handles the v2 audio event");
  assert.ok(!/\{\s*push\s*:/.test(text), "the player still posts a main-thread push");
  assert.ok(!/\.port\.postMessage/.test(text), "the player posts on the worklet port");
  // The only port handoff is attachAudio, once on open and once on a retry.
  assert.equal((text.match(/attachAudio\(/g) ?? []).length, 2,
    "the player must hand the port over exactly on open and retry");
  assert.match(text, /host\?\.input\(/, "the display does not post input");
  assert.ok(!text.includes("nowMs"), "a display timestamp still reaches the worker");
  assert.ok(!text.includes("host?.tick"), "the player still ticks the host");
});

test("the page CSP permits media previews with no worker-src and no inline script or style", async () => {
  // A same-origin module worker is permitted without a worker-src directive:
  // worker-src falls back to child-src, then script-src, then default-src, and
  // `script-src 'self'` already allows the digest-renamed worker. Only one of
  // these would force adding `worker-src 'self'`: (1) a blob:/data: worker URL;
  // (2) a worker on a different origin; (3) a script-src narrowed to nonces or
  // hashes with no host source; (4) a policy with neither script-src nor the
  // worker directive, so the chain reaches default-src. None is true here.
  const html = await read("index.html");
  const expected = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; "
    + "style-src 'self'; img-src 'self' data:; media-src 'self' blob:; connect-src 'self'; "
    + "object-src 'none'; base-uri 'none'; form-action 'none'";
  assert.ok(html.includes(`content="${expected}"`), "the meta CSP is not byte-identical");
  assert.doesNotMatch(html, /worker-src/, "a worker-src directive appeared");
  assert.doesNotMatch(html, /<script(?![^>]*\bsrc=)/, "an inline script appeared");
  assert.doesNotMatch(html, /<style/, "an inline style element appeared");
  assert.doesNotMatch(html, /style="/, "a style attribute appeared");
});
