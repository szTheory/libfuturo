#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Record the packaged artifact's identity: the asar allowlist, the fuse wire,
// and the asar/DMG digests. The receipt is path-free so it can be published as
// evidence. In app-only mode (no --dmg) the artifact digest is null rather than
// invented, so a --dir preflight build still records the asar and fuse facts.
//
//   node scripts/record-desktop-artifact.mjs --app <path> [--dmg <path>] --out <path>
import { createHash } from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { FUSE_WIRE_EXPECTED } from "../tests/desktop/gate/assertions.mjs";

const FUSE_INDICES = ["0", "2", "3", "5", "7"];

/** The asar allowlist: package.json plus every electron/<name>.cjs. */
export function expectedAsarEntries(electronDir) {
  const cjs = fs
    .readdirSync(electronDir)
    .filter(name => name.endsWith(".cjs"))
    .map(name => `electron/${name}`);
  return ["package.json", ...cjs].sort();
}

/** Throw unless the observed entry list is exactly the checkout's allowlist. */
export function assertAsarEntries(entries, electronDir) {
  const expected = expectedAsarEntries(electronDir);
  const actual = [...entries].sort();
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    const missing = expected.filter(name => !actual.includes(name));
    const extra = actual.filter(name => !expected.includes(name));
    throw new Error(`asar entries differ from the allowlist (missing: ${JSON.stringify(missing)}, extra: ${JSON.stringify(extra)})`);
  }
  return true;
}

/** Throw unless the observed fuse wire matches the frozen posture. */
export function assertFuseWire(wire) {
  const observed = Object.fromEntries(FUSE_INDICES.map(index => [index, wire?.[index] ?? null]));
  if (JSON.stringify(observed) !== JSON.stringify(FUSE_WIRE_EXPECTED)) {
    throw new Error(`fuse wire ${JSON.stringify(observed)} is not ${JSON.stringify(FUSE_WIRE_EXPECTED)}`);
  }
  return true;
}

/** Read width and height from a PNG's signature and IHDR chunk. */
export function readPngSize(buffer) {
  const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (buffer.length < 24 || signature.some((byte, index) => buffer[index] !== byte)) {
    throw new Error("not a PNG");
  }
  if (buffer.toString("ascii", 12, 16) !== "IHDR") {
    throw new Error("the PNG has no leading IHDR chunk");
  }
  return { width: buffer.readUInt32BE(16), height: buffer.readUInt32BE(20) };
}

/** The receipt shape, kept pure so tests can assert it stays path-free. */
export function buildReceipt({ appVersion, asarEntries, fuseWire, artifactSha256, asarSha256 }) {
  return {
    schemaVersion: 1,
    stage: "package",
    appVersion,
    asarEntries,
    fuseWire: Object.fromEntries(FUSE_INDICES.map(index => [index, fuseWire?.[index] ?? null])),
    artifactSha256: artifactSha256 ?? null,
    asarSha256,
  };
}

function sha256(buffer) {
  return createHash("sha256").update(buffer).digest("hex");
}

function parseArgs(argv) {
  const args = { app: null, dmg: null, out: null };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    const value = argv[index + 1];
    if (flag === "--app" || flag === "--dmg" || flag === "--out") {
      if (value === undefined) throw new Error(`${flag} needs a value`);
      args[flag.slice(2)] = value;
      index += 1;
    } else {
      throw new Error(`unknown argument: ${flag}`);
    }
  }
  return args;
}

function findExecutable(appDir) {
  const literal = path.join(appDir, "Contents/MacOS/LibFuturo Desktop");
  if (fs.existsSync(literal)) return literal;
  const macosDir = path.join(appDir, "Contents/MacOS");
  const executables = fs
    .readdirSync(macosDir)
    .map(name => path.join(macosDir, name))
    .filter(file => fs.statSync(file).isFile());
  if (executables.length !== 1) {
    throw new Error("could not identify the packaged executable in Contents/MacOS");
  }
  return executables[0];
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.app || !args.out) {
    process.stderr.write("usage: record-desktop-artifact.mjs --app <path> [--dmg <path>] --out <path>\n");
    process.exit(2);
  }

  const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
  const appDir = path.resolve(args.app);
  const asarPath = path.join(appDir, "Contents/Resources/app.asar");
  if (!fs.existsSync(asarPath)) throw new Error(`app.asar is missing under ${path.relative(process.cwd(), appDir)}`);

  const { listPackage, extractFile } = await import("@electron/asar");
  const { getCurrentFuseWire } = await import("@electron/fuses");

  // File entries only: listPackage also returns directory entries, which are
  // prefixes of the files they contain. A stray file or directory still fails.
  const rawNames = listPackage(asarPath).map(name => name.replace(/^\/+/, ""));
  const asarEntries = rawNames
    .filter(name => name.length > 0 && !rawNames.some(other => other !== name && other.startsWith(`${name}/`)))
    .sort();
  assertAsarEntries(asarEntries, path.join(repoRoot, "electron"));
  process.stdout.write(`ok asar-allowlist ${asarEntries.length} entries\n`);

  const packaged = JSON.parse(extractFile(asarPath, "package.json").toString("utf8"));
  const appVersion = packaged.version ?? null;

  const fuseWire = await getCurrentFuseWire(findExecutable(appDir));
  assertFuseWire(fuseWire);
  process.stdout.write(`ok fuse-wire ${JSON.stringify(Object.fromEntries(FUSE_INDICES.map(i => [i, fuseWire[i]])))}\n`);

  const asarSha256 = sha256(fs.readFileSync(asarPath));
  process.stdout.write(`ok asar-sha256 ${asarSha256}\n`);

  let artifactSha256 = null;
  if (args.dmg) {
    const dmgPath = path.resolve(args.dmg);
    if (!fs.existsSync(dmgPath)) throw new Error("the --dmg path is missing");
    artifactSha256 = sha256(fs.readFileSync(dmgPath));
    process.stdout.write(`ok artifact-sha256 ${artifactSha256}\n`);
  } else {
    process.stdout.write("ok artifact-sha256 null (app-only mode)\n");
  }

  const receipt = buildReceipt({ appVersion, asarEntries, fuseWire, artifactSha256, asarSha256 });
  const serialized = `${JSON.stringify(receipt, null, 2)}\n`;
  if (serialized.includes("/Users/") || serialized.includes("C:\\Users") || serialized.includes("file:")) {
    throw new Error("the receipt contains an absolute path or file: URL");
  }
  fs.mkdirSync(path.dirname(path.resolve(args.out)), { recursive: true });
  fs.writeFileSync(path.resolve(args.out), serialized);
  process.stdout.write(`receipt ${path.relative(process.cwd(), path.resolve(args.out))}\n`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => {
    process.stderr.write(`${error?.message ?? error}\n`);
    process.exit(1);
  });
}
