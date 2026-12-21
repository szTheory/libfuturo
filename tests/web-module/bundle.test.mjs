// SPDX-License-Identifier: Apache-2.0
// The Playstead bundle proof (D-05, D-06). esbuild with `--bundle --target=es2022`
// and no `--format` emits an IIFE, discards exports and only warns about
// `import.meta`, then exits 0. The acceptance is therefore the recorded URL, not
// the exit code. The tool is pinned by version and two SHA-256 values and lives
// in ignored .local/tools/esbuild; a missing tool fails with the setup recipe.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import test from "node:test";

const ROOT = fileURLToPath(new URL("../../", import.meta.url));
const ESBUILD = join(ROOT, ".local/tools/esbuild/package/bin/esbuild");
const TARBALL_SHA256 = "1980cde09749094452b20d36ff267585ccb3f72749c7bc97291cd9996ccf5a2a";
const BINARY_SHA256 = "10b6243df618d374bb2d5c9cfbe7052e1405f6aa4e53a6164f11a91b9f2e1384";
const OUT = join(ROOT, ".local/phase24");
const SHIPPED = join(ROOT, "examples/browser-player");
const FIXTURES = join(ROOT, "tests/web-module/fixtures");

const SETUP = [
  "the pinned esbuild 0.28.2 tool is missing; install it once (ignored .local/):",
  "  mkdir -p .local/tools/esbuild",
  "  curl -sSL -o .local/tools/esbuild/darwin-arm64.tgz \\",
  "    https://registry.npmjs.org/@esbuild/darwin-arm64/-/darwin-arm64-0.28.2.tgz",
  `  echo '${TARBALL_SHA256}  .local/tools/esbuild/darwin-arm64.tgz' | shasum -a 256 -c -`,
  "  tar -xzf .local/tools/esbuild/darwin-arm64.tgz -C .local/tools/esbuild",
  `  # package/bin/esbuild must hash to ${BINARY_SHA256}`,
  "  .local/tools/esbuild/package/bin/esbuild --version   # 0.28.2",
].join("\n");

// The absolute URLs a manifest would carry. The fixture's recorded values must
// equal these exactly; a bundle that empties a module-relative base cannot.
const FILES = {
  worker: "https://example.test/core-worker.0123456789abcdef.mjs",
  a78: {
    module: "https://example.test/libfuturo-a7800.0123456789abcdef.mjs",
    wasm: "https://example.test/libfuturo-a7800.0123456789abcdef.wasm",
  },
  nes: {
    module: "https://example.test/libfuturo-nes.fedcba9876543210.mjs",
    wasm: "https://example.test/libfuturo-nes.fedcba9876543210.wasm",
  },
};

function requireTool() {
  if (!existsSync(ESBUILD)) assert.fail(SETUP);
  const digest = createHash("sha256").update(readFileSync(ESBUILD)).digest("hex");
  if (digest !== BINARY_SHA256) {
    assert.fail(`the esbuild binary is not the pinned 0.28.2 build (sha256 ${digest})\n${SETUP}`);
  }
}

function bundle(entry, name) {
  const directory = join(OUT, name);
  mkdirSync(directory, { recursive: true });
  const outfile = join(directory, "bundle.mjs");
  try {
    execFileSync(ESBUILD, ["--bundle", "--target=es2022", entry, `--outfile=${outfile}`],
      { stdio: "pipe" });
  } catch (error) {
    assert.fail(`esbuild failed for ${entry}: ${error.stderr?.toString() ?? error.message}`);
  }
  // The bundle embeds the absolute source path in a comment, so it stays ignored.
  return { outfile, text: readFileSync(outfile, "utf8") };
}

async function record(entry, name) {
  const { outfile } = bundle(entry, name);
  await import(pathToFileURL(outfile).href);
  return globalThis.__probe(FILES);
}

test("a Playstead-flag bundle keeps the manifest worker and wasm URLs", async () => {
  requireTool();

  // The release entry bundles as an IIFE with no module-relative primitive.
  const boot = bundle(join(SHIPPED, "boot.mjs"), "boot");
  assert.ok(!boot.text.includes("import.meta"), "the boot bundle kept import.meta");
  assert.ok(!boot.text.includes("import_meta"), "the boot bundle emptied import.meta");

  // The player fixture records exactly the `files` URLs through the real player.
  const player = bundle(join(FIXTURES, "bundle-player-entry.mjs"), "player");
  assert.ok(!player.text.includes("import.meta"), "the player bundle kept import.meta");
  assert.ok(!player.text.includes("import_meta"), "the player bundle emptied import.meta");

  await import(pathToFileURL(player.outfile).href);
  const recorded = await globalThis.__probe(FILES);
  assert.ok(recorded, "the fixture recorded no host");
  assert.equal(recorded.workerUrl, FILES.worker, "the worker URL did not survive the bundle");
  assert.equal(recorded.wasm.a78.module, FILES.a78.module, "the a78 module URL did not survive");
  assert.equal(recorded.wasm.a78.wasm, FILES.a78.wasm, "the a78 wasm URL did not survive");
  assert.equal(recorded.wasm.nes.module, FILES.nes.module, "the nes module URL did not survive");
  assert.equal(recorded.wasm.nes.wasm, FILES.nes.wasm, "the nes wasm URL did not survive");
});

test("a module-relative worker URL does not survive the bundle", async () => {
  requireTool();
  const entry = join(FIXTURES, "bundle-import-meta-entry.mjs");
  const source = readFileSync(entry, "utf8");
  assert.match(source, /new URL\("\.\/core-worker\.mjs",\s*import\.meta\.url\)/,
    "the control does not use the module-relative primitive");
  const { outfile, text } = bundle(entry, "import-meta");
  // esbuild only warns; the output carries the emptied marker and still exits 0.
  assert.ok(text.includes("import_meta"), "the bundle did not empty import.meta");
  await import(pathToFileURL(outfile).href);
  const recorded = await globalThis.__probe(FILES);
  assert.notEqual(recorded.workerUrl, FILES.worker,
    "the module-relative URL survived the bundle");
  assert.equal(recorded.workerUrl, "https://example.test/app/undefined",
    "the emptied base did not resolve against the page");
});

test("a hard-coded relative worker path resolves against the page", async () => {
  requireTool();
  const entry = join(FIXTURES, "bundle-relative-entry.mjs");
  const source = readFileSync(entry, "utf8");
  assert.match(source, /const HARD_CODED_WORKER = "\.\/static\/core-worker\.mjs"/,
    "the control does not hard-code a relative worker path");
  const recorded = await record(entry, "relative");
  assert.notEqual(recorded.workerUrl, FILES.worker,
    "a hard-coded relative path resolved to the manifest name");
  assert.equal(recorded.workerUrl, "https://example.test/app/static/core-worker.mjs",
    "the relative path did not resolve against the page base");
});

test("dropping files.worker falls back to the page-relative default", async () => {
  requireTool();
  const entry = join(FIXTURES, "bundle-drop-worker-entry.mjs");
  const source = readFileSync(entry, "utf8");
  assert.match(source, /withoutWorker/, "the control does not drop files.worker");
  const recorded = await record(entry, "drop-worker");
  assert.notEqual(recorded.workerUrl, FILES.worker,
    "the player resolved the manifest name without files.worker");
  assert.equal(recorded.workerUrl, "https://example.test/app/core-worker.mjs",
    "the fallback did not resolve against the page base");
});
