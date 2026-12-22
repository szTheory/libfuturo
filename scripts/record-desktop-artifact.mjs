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
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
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

/**
 * Throw unless the packaged app's version matches the checkout's version, so a
 * stale desktop-dist app cannot be recorded under the current checkout's
 * identity.
 */
export function assertPackagedVersion(packagedVersion, checkoutVersion) {
  if (packagedVersion !== checkoutVersion) {
    throw new Error(
      `the packaged app version ${packagedVersion} is not the checkout version ${checkoutVersion}`,
    );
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

/** True when a buffer starts with the DOS MZ signature of a PE image. */
export function isPeImage(buffer) {
  return Buffer.isBuffer(buffer) && buffer.length >= 2 && buffer[0] === 0x4d && buffer[1] === 0x5a;
}

/**
 * The receipt shape for the Windows installer and the Linux deb. Same
 * relative-name, path-free contract as the macOS receipt: names are basenames,
 * digests are hex, and every asserted metadata fact is recorded.
 */
export function buildBinaryReceipt({ deb = null, exe = null }) {
  const receipt = { schemaVersion: 1, stage: "package" };
  if (deb) receipt.deb = deb;
  if (exe) receipt.exe = exe;
  return receipt;
}

/**
 * True when a receipt text carries no home directory or file: URL. JSON escapes
 * a Windows path's backslashes, so the Windows arm must match one or more
 * literal backslashes (`C:\\Users` in the serialized text), not a single one.
 */
export function receiptIsPathFree(text) {
  if (typeof text !== "string") return false;
  return !/\/Users\//.test(text) && !/C:\\+Users/i.test(text) && !/file:/i.test(text);
}

function run(program, args, options = {}) {  const result = spawnSync(program, args, { encoding: "utf8", ...options });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    const detail = (result.stderr ?? "").trim();
    throw new Error(`${program} ${args.join(" ")} exited ${result.status}${detail ? `: ${detail}` : ""}`);
  }
  return result.stdout ?? "";
}

function commandExists(program) {
  const result = spawnSync(program, ["--version"], { stdio: "ignore" });
  return !result.error && result.status === 0;
}

/** Extract a .tar.gz/.tar.xz/.tar.bz2/.tar with the platform tar. */
function extractTar(file, destination) {
  const lower = file.toLowerCase();
  const flag = lower.endsWith(".gz")
    ? "-xzf"
    : lower.endsWith(".xz")
      ? "-xJf"
      : lower.endsWith(".bz2")
        ? "-xjf"
        : "-xf";
  run("tar", [flag, file, "-C", destination]);
}

function controlField(control, name) {
  const match = control.match(new RegExp(`^${name}:\\s*(.*)$`, "m"));
  return match ? match[1].trim() : "";
}

/**
 * The AppArmor profile electron-builder ships lives under the app resources and
 * the deb postinst installs it into /etc/apparmor.d at install time; older
 * layouts may place it directly in /etc/apparmor.d. Search both.
 */
function findAppArmorProfile(dataDir) {
  const direct = path.join(dataDir, "opt/LibFuturo Desktop/resources/apparmor-profile");
  if (fs.existsSync(direct)) return "opt/LibFuturo Desktop/resources/apparmor-profile";

  const stack = [path.join(dataDir, "opt")];
  while (stack.length > 0) {
    const dir = stack.pop();
    if (!fs.existsSync(dir)) continue;
    for (const name of fs.readdirSync(dir)) {
      const full = path.join(dir, name);
      if (fs.statSync(full).isDirectory()) {
        stack.push(full);
      } else if (name === "apparmor-profile") {
        return path.relative(dataDir, full).split(path.sep).join("/");
      }
    }
  }

  const etc = path.join(dataDir, "etc/apparmor.d");
  const etcFiles = fs.existsSync(etc) ? fs.readdirSync(etc) : [];
  return etcFiles.length > 0 ? `etc/apparmor.d/${etcFiles[0]}` : null;
}

/**
 * Read and assert the deb metadata. `dpkg-deb` is used when present (Linux CI);
 * on macOS it is absent, so `ar x` unpacks the control and data tarballs. The
 * Windows registry check is deliberately not here: it is read after install in
 * CI, because registration happens at install time.
 */
export function inspectDeb(debPath) {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), "lf-deb-"));
  try {
    const controlDir = path.join(work, "control");
    const dataDir = path.join(work, "data");
    fs.mkdirSync(controlDir);
    fs.mkdirSync(dataDir);

    let homepage;
    let maintainer;
    if (commandExists("dpkg-deb")) {
      homepage = run("dpkg-deb", ["-f", debPath, "Homepage"]).trim();
      maintainer = run("dpkg-deb", ["-f", debPath, "Maintainer"]).trim();
      run("dpkg-deb", ["-x", debPath, dataDir]);
    } else {
      const arDir = path.join(work, "ar");
      fs.mkdirSync(arDir);
      run("ar", ["x", debPath], { cwd: arDir });
      const controlTar = fs.readdirSync(arDir).find(name => name.startsWith("control.tar"));
      const dataTar = fs.readdirSync(arDir).find(name => name.startsWith("data.tar"));
      if (!controlTar) throw new Error("the deb has no control.tar");
      if (!dataTar) throw new Error("the deb has no data.tar");
      extractTar(path.join(arDir, controlTar), controlDir);
      extractTar(path.join(arDir, dataTar), dataDir);
      const control = fs.readFileSync(path.join(controlDir, "control"), "utf8");
      homepage = controlField(control, "Homepage");
      maintainer = controlField(control, "Maintainer");
    }

    if (!homepage) throw new Error("the deb control declares no Homepage");
    if (!maintainer) throw new Error("the deb control declares no Maintainer");
    process.stdout.write(`ok deb-homepage ${homepage}\n`);
    process.stdout.write(`ok deb-maintainer ${maintainer}\n`);

    const applications = path.join(dataDir, "usr/share/applications");
    const desktopFiles = fs.existsSync(applications)
      ? fs.readdirSync(applications).filter(name => name.endsWith(".desktop"))
      : [];
    if (desktopFiles.length === 0) throw new Error("the deb ships no .desktop entry");
    const desktop = fs.readFileSync(path.join(applications, desktopFiles[0]), "utf8");
    const execLine = desktop.split(/\r?\n/).find(line => line.startsWith("Exec="));
    if (!execLine) throw new Error("the .desktop entry has no Exec line");
    if (!execLine.trimEnd().endsWith("%F")) {
      throw new Error(`the .desktop Exec line does not end in %F: ${execLine.trim()}`);
    }
    if (/%U/.test(execLine)) throw new Error(`the .desktop Exec line uses %U: ${execLine.trim()}`);
    process.stdout.write(`ok deb-exec ${execLine.trim()}\n`);

    const mimeDir = path.join(dataDir, "usr/share/mime/packages");
    const mimeFiles = fs.existsSync(mimeDir)
      ? fs.readdirSync(mimeDir).filter(name => name.endsWith(".xml"))
      : [];
    if (mimeFiles.length === 0) throw new Error("the deb ships no MIME XML");
    const mime = mimeFiles
      .map(name => fs.readFileSync(path.join(mimeDir, name), "utf8"))
      .join("\n");
    for (const glob of ["*.nes", "*.a78"]) {
      if (!mime.includes(glob)) throw new Error(`the MIME XML has no ${glob} glob`);
    }
    if (mime.includes("*.bin")) throw new Error("the MIME XML registers *.bin");
    process.stdout.write("ok deb-mime *.nes *.a78 (no *.bin)\n");

    const apparmorProfile = findAppArmorProfile(dataDir);
    if (!apparmorProfile) throw new Error("the deb ships no AppArmor profile");
    process.stdout.write(`ok deb-apparmor ${apparmorProfile}\n`);

    const optBinary = path.join(dataDir, "opt/LibFuturo Desktop/libfuturo-desktop");
    if (!fs.existsSync(optBinary)) {
      throw new Error("the deb ships no opt/LibFuturo Desktop/libfuturo-desktop");
    }
    process.stdout.write("ok deb-binary opt/LibFuturo Desktop/libfuturo-desktop\n");

    return {
      name: path.basename(debPath),
      sha256: sha256(fs.readFileSync(debPath)),
      homepage,
      maintainer,
      exec: execLine.trim(),
      mimeGlobs: ["*.nes", "*.a78"],
      apparmorProfile,
      optBinary: "opt/LibFuturo Desktop/libfuturo-desktop",
    };
  } finally {
    fs.rmSync(work, { recursive: true, force: true });
  }
}

function sha256(buffer) {
  return createHash("sha256").update(buffer).digest("hex");
}

function parseArgs(argv) {
  const args = { app: null, dmg: null, deb: null, exe: null, out: null };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    const value = argv[index + 1];
    if (flag === "--app" || flag === "--dmg" || flag === "--deb" || flag === "--exe" || flag === "--out") {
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

  // Windows/Linux mode: record the installer or deb facts. No asar or fuse
  // read is possible without an unpacked app, so this mode asserts the
  // platform metadata and the artifact digest instead.
  if (args.deb || args.exe) {
    if (args.app) throw new Error("--app cannot be combined with --deb or --exe");
    if (!args.out) {
      process.stderr.write("usage: record-desktop-artifact.mjs [--deb <path>] [--exe <path>] --out <path>\n");
      process.exit(2);
    }
    const deb = args.deb ? inspectDeb(path.resolve(args.deb)) : null;
    let exe = null;
    if (args.exe) {
      const exePath = path.resolve(args.exe);
      if (!fs.existsSync(exePath)) throw new Error("the --exe path is missing");
      const bytes = fs.readFileSync(exePath);
      if (!isPeImage(bytes)) throw new Error("the --exe file is not a PE image");
      exe = { name: path.basename(exePath), sha256: sha256(bytes), peImage: true };
      process.stdout.write(`ok exe ${exe.name} ${exe.sha256}\n`);
    }
    const receipt = buildBinaryReceipt({ deb, exe });
    const serialized = `${JSON.stringify(receipt, null, 2)}\n`;
    if (!receiptIsPathFree(serialized)) {
      throw new Error("the receipt contains an absolute path or file: URL");
    }
    fs.mkdirSync(path.dirname(path.resolve(args.out)), { recursive: true });
    fs.writeFileSync(path.resolve(args.out), serialized);
    process.stdout.write(`receipt ${path.relative(process.cwd(), path.resolve(args.out))}\n`);
    return;
  }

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
  const checkoutVersion = JSON.parse(
    fs.readFileSync(path.join(repoRoot, "package.json"), "utf8"),
  ).version;
  assertPackagedVersion(appVersion, checkoutVersion);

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
  if (!receiptIsPathFree(serialized)) {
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
