// SPDX-License-Identifier: Apache-2.0
// Packaging invariants: the asar allowlist, the frozen fuse wire, the path-free
// receipt, the root build config, and the committed icon. No build is spawned.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  expectedAsarEntries,
  assertAsarEntries,
  assertFuseWire,
  readPngSize,
  buildReceipt,
} from "../../scripts/record-desktop-artifact.mjs";
import { FUSE_WIRE_EXPECTED } from "./gate/assertions.mjs";

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const ELECTRON_DIR = path.join(REPO_ROOT, "electron");
const PKG = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "package.json"), "utf8"));
const BUILD = PKG.build;

test("expectedAsarEntries is package.json plus every electron .cjs", () => {
  const cjs = fs.readdirSync(ELECTRON_DIR).filter(name => name.endsWith(".cjs")).sort();
  assert.ok(cjs.length > 0, "electron/ has at least one .cjs module");
  assert.deepEqual(expectedAsarEntries(ELECTRON_DIR), ["package.json", ...cjs.map(name => `electron/${name}`)].sort());
});

test("the asar allowlist rejects an extra entry", () => {
  const expected = expectedAsarEntries(ELECTRON_DIR);
  assert.throws(
    () => assertAsarEntries([...expected, "electron/stray.cjs"], ELECTRON_DIR),
    /asar entries differ/,
  );
});

test("the asar allowlist rejects a missing entry", () => {
  const expected = expectedAsarEntries(ELECTRON_DIR);
  assert.throws(
    () => assertAsarEntries(expected.slice(1), ELECTRON_DIR),
    /asar entries differ/,
  );
});

test("assertFuseWire accepts the frozen wire", () => {
  assert.equal(assertFuseWire({ ...FUSE_WIRE_EXPECTED }), true);
});

test("assertFuseWire rejects index 5 disabled", () => {
  assert.throws(
    () => assertFuseWire({ ...FUSE_WIRE_EXPECTED, "5": 48 }),
    /fuse wire/,
  );
});

test("assertFuseWire rejects index 0 enabled", () => {
  assert.throws(
    () => assertFuseWire({ ...FUSE_WIRE_EXPECTED, "0": 49 }),
    /fuse wire/,
  );
});

test("a receipt built from relative inputs carries no absolute path", () => {
  const receipt = buildReceipt({
    appVersion: "0.1.0",
    asarEntries: ["package.json", "electron/main.cjs"],
    fuseWire: { ...FUSE_WIRE_EXPECTED },
    artifactSha256: null,
    asarSha256: "0".repeat(64),
  });
  const serialized = JSON.stringify(receipt);
  assert.equal(serialized.includes("/Users/"), false);
  assert.equal(serialized.includes("C:\\Users"), false);
  assert.equal(serialized.includes("file:"), false);
  assert.equal(receipt.artifactSha256, null);
});

test("the build config carries the frozen identity and layout", () => {
  assert.equal(BUILD.appId, "org.libfuturo.desktop");
  assert.equal(BUILD.productName, "LibFuturo Desktop");
  assert.equal(PKG.version, "0.1.0");
  assert.equal(BUILD.directories.output, "desktop-dist");
  assert.equal(BUILD.directories.buildResources, "desktop-resources");
  for (const value of [BUILD.directories.output, BUILD.directories.buildResources]) {
    assert.notEqual(value.split("/")[0], "build", `${value} must not resolve under build/`);
  }
  assert.deepEqual(BUILD.files, ["electron/**/*", "package.json"]);
  assert.deepEqual(BUILD.extraResources, [
    { from: ".local/desktop-stage/player", to: "player" },
    { from: ".local/desktop-stage/player-identity.json", to: "player-identity.json" },
  ]);
  assert.equal(BUILD.npmRebuild, false);
  assert.deepEqual(BUILD.electronFuses, {
    runAsNode: false,
    enableNodeOptionsEnvironmentVariable: false,
    grantFileProtocolExtraPrivileges: false,
    onlyLoadAppFromAsar: true,
  });
});

test("the macOS target is an ad-hoc-signed arm64 DMG", () => {
  assert.equal(BUILD.mac.identity, "-");
  assert.equal(BUILD.mac.hardenedRuntime, false);
  assert.equal(BUILD.mac.gatekeeperAssess, false);
  assert.deepEqual(BUILD.mac.target, [{ target: "dmg", arch: ["arm64"] }]);
});

test("fileAssociations declares exactly .nes and .a78 with Owner rank", () => {
  const associations = BUILD.fileAssociations;
  assert.equal(Array.isArray(associations), true);
  const extensions = associations.map(entry => entry.ext).sort();
  assert.deepEqual(extensions, ["a78", "nes"]);
  for (const entry of associations) {
    assert.equal(typeof entry.ext, "string", "ext is one string per entry");
    assert.equal(entry.rank, "Owner");
    assert.equal(entry.role, "Viewer");
  }
  assert.equal(JSON.stringify(associations).includes("bin"), false, ".bin is not registered");
});

test("the build config declares no portable, zip or AppImage target", () => {
  const serialized = JSON.stringify(BUILD).toLowerCase();
  assert.equal(serialized.includes("appimage"), false);
  assert.equal(serialized.includes("portable"), false);
  assert.equal(serialized.includes('"zip"'), false);
});

test("electron/ never disables the sandbox or web security", () => {
  for (const name of fs.readdirSync(ELECTRON_DIR).filter(file => file.endsWith(".cjs"))) {
    const source = fs.readFileSync(path.join(ELECTRON_DIR, name), "utf8");
    assert.equal(/sandbox\s*:\s*false/.test(source), false, `${name} disables the sandbox`);
    assert.equal(/webSecurity\s*:\s*false/.test(source), false, `${name} disables web security`);
  }
});

test("the committed icon is a 1024x1024 PNG", () => {
  const buffer = fs.readFileSync(path.join(REPO_ROOT, "desktop-resources/icon.png"));
  assert.deepEqual(readPngSize(buffer), { width: 1024, height: 1024 });
});
