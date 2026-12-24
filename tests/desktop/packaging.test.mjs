// SPDX-License-Identifier: Apache-2.0
// Packaging invariants: the asar allowlist, the frozen fuse wire, the path-free
// receipt, the root build config, and the committed icon. No build is spawned.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";
import {
  expectedAsarEntries,
  assertAsarEntries,
  assertFuseWire,
  readPngSize,
  buildReceipt,
  buildBinaryReceipt,
  isPeImage,
  receiptIsPathFree,
  assertPackagedVersion,
} from "../../scripts/record-desktop-artifact.mjs";
import {
  sha256File,
  extractArchive,
  assertSafeArchiveEntries,
  isUnsafeArchiveEntry,
} from "../../scripts/desktop-archive.mjs";
import { FUSE_WIRE_EXPECTED } from "./gate/assertions.mjs";

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const ELECTRON_DIR = path.join(REPO_ROOT, "electron");
const PKG = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "package.json"), "utf8"));
const BUILD = PKG.build;
const WORKFLOW = fs.readFileSync(path.join(REPO_ROOT, ".github/workflows/desktop.yml"), "utf8");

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
  assert.equal(BUILD.productName, "FuturoPlayer");
  assert.equal(BUILD.artifactName, "FuturoPlayer-${version}-${arch}.${ext}");
  assert.equal(PKG.version, "0.2.2");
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

test("the app entry guard prefers require.main and gates the fallback", () => {
  const source = fs.readFileSync(path.join(ELECTRON_DIR, "main.cjs"), "utf8");
  assert.match(source, /require\.main === module \|\| \(!app\.isPackaged && !module\.parent\)/);
});

// The FuturoPlayer brand PNG. Pinned so a regenerated or swapped icon fails here
// instead of shipping silently; the pre-brand generated icon hashed 927bee53…
const BRAND_ICON_PNG_SHA256 =
  "b56e6aa8c1ed3dfdc07fa8daa543cc27240bb6102872d5e0ac1b52b3985c4aac";

test("the committed icon is the brand 1024x1024 PNG", () => {
  const buffer = fs.readFileSync(path.join(REPO_ROOT, "desktop-resources/icon.png"));
  assert.deepEqual(readPngSize(buffer), { width: 1024, height: 1024 });
  assert.equal(createHash("sha256").update(buffer).digest("hex"), BRAND_ICON_PNG_SHA256);
});

test("the committed ICNS is an icns container whose header length matches", () => {
  const buffer = fs.readFileSync(path.join(REPO_ROOT, "desktop-resources/icon.icns"));
  assert.equal(buffer.toString("ascii", 0, 4), "icns");
  assert.equal(buffer.readUInt32BE(4), buffer.length);
});

test("the committed ICO carries a 256 px image, electron-builder's minimum", () => {
  const buffer = fs.readFileSync(path.join(REPO_ROOT, "desktop-resources/icon.ico"));
  assert.deepEqual([...buffer.subarray(0, 4)], [0x00, 0x00, 0x01, 0x00]);
  const count = buffer.readUInt16LE(4);
  assert.ok(count > 0, "the ICO has at least one image");
  let largest = 0;
  for (let index = 0; index < count; index += 1) {
    const entry = 6 + index * 16;
    // A 0 width/height byte means 256 px in the ICO format.
    largest = Math.max(largest, buffer[entry] || 256, buffer[entry + 1] || 256);
  }
  assert.equal(largest, 256);
});

// The Linux hicolor set: eight brand drawings, each a distinct file. The 16 and
// 32 px entries are separate pixel-grid drawings from the brand book, so this
// pins every digest rather than trusting a resampler.
const LINUX_ICON_SET_SHA256 =
  "fa9cb59fe9cb3a4f8ef512397dd02cbeb13afcbfa7adfcc9b5dfbaef9f342c34";
const LINUX_ICON_SIZES = [16, 24, 32, 48, 64, 128, 256, 512];

test("the Linux icon set carries every hicolor size at its own dimensions", () => {
  const manifest = [];
  for (const size of LINUX_ICON_SIZES) {
    const file = path.join(REPO_ROOT, `desktop-resources/icons/${size}x${size}.png`);
    const buffer = fs.readFileSync(file);
    assert.deepEqual(readPngSize(buffer), { width: size, height: size }, `${size}x${size} is not ${size} px`);
    manifest.push(createHash("sha256").update(buffer).digest("hex"));
  }
  manifest.sort();
  assert.equal(
    createHash("sha256").update(manifest.map(digest => `${digest}\n`).join("")).digest("hex"),
    LINUX_ICON_SET_SHA256,
  );
});

test("the build points Linux at the icon set", () => {
  const pkg = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "package.json"), "utf8"));
  assert.equal(pkg.build.linux.icon, "desktop-resources/icons");
});

test("sha256File equals a direct createHash over the same bytes", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "lf-archive-"));
  try {
    const file = path.join(dir, "sample.bin");
    const bytes = Buffer.from("libfuturo archive fixture\n", "utf8");
    fs.writeFileSync(file, bytes);
    assert.equal(sha256File(file), createHash("sha256").update(bytes).digest("hex"));
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

function recordingSpawn() {
  const calls = [];
  const spawn = (program, args) => {
    calls.push({ program, args });
    return { status: 0 };
  };
  return { spawn, calls };
}

test("extractArchive dispatches unzip on linux", () => {
  const { spawn, calls } = recordingSpawn();
  const status = extractArchive("/a.zip", "/dest", { platform: "linux", spawn });
  assert.equal(status, 0);
  assert.deepEqual(calls, [
    { program: "unzip", args: ["-Z1", "/a.zip"] },
    { program: "unzip", args: ["-q", "/a.zip", "-d", "/dest"] },
  ]);
});

test("extractArchive dispatches /usr/bin/tar on darwin", () => {
  const { spawn, calls } = recordingSpawn();
  extractArchive("/a.zip", "/dest", { platform: "darwin", spawn });
  assert.deepEqual(calls, [
    { program: "/usr/bin/tar", args: ["-tf", "/a.zip"] },
    { program: "/usr/bin/tar", args: ["-xf", "/a.zip", "-C", "/dest"] },
  ]);
});

test("extractArchive dispatches System32 tar.exe on win32", () => {
  const { spawn, calls } = recordingSpawn();
  const expectedTar = path.join(process.env.SystemRoot ?? "C:\\Windows", "System32", "tar.exe");
  extractArchive("C:\\a.zip", "C:\\dest", { platform: "win32", spawn, exists: () => true });
  assert.deepEqual(calls, [
    { program: expectedTar, args: ["-tf", "C:\\a.zip"] },
    { program: expectedTar, args: ["-xf", "C:\\a.zip", "-C", "C:\\dest"] },
  ]);
});

test("extractArchive falls back to PowerShell when System32 tar.exe is absent", () => {
  const { spawn, calls } = recordingSpawn();
  extractArchive("C:\\a.zip", "C:\\dest", { platform: "win32", spawn, exists: () => false });
  assert.equal(calls.length, 2);
  assert.equal(calls[0].program, "powershell.exe");
  assert.equal(calls[1].program, "powershell.exe");
  const command = calls[1].args.join(" ");
  assert.ok(command.includes("Expand-Archive"));
  assert.ok(command.includes("C:\\a.zip"));
  assert.ok(command.includes("C:\\dest"));
});

test("isUnsafeArchiveEntry rejects absolute and parent segments", () => {
  assert.equal(isUnsafeArchiveEntry("manifest.json"), false);
  assert.equal(isUnsafeArchiveEntry("player/index.html"), false);
  assert.equal(isUnsafeArchiveEntry("../evil"), true);
  assert.equal(isUnsafeArchiveEntry("a/../../evil"), true);
  assert.equal(isUnsafeArchiveEntry("/etc/passwd"), true);
  assert.equal(isUnsafeArchiveEntry("C:\\Windows\\x"), true);
});

test("extractArchive refuses a traversal entry before extracting", () => {
  const calls = [];
  const spawn = (program, args) => {
    calls.push({ program, args });
    return program === "unzip" && args[0] === "-Z1"
      ? { status: 0, stdout: "manifest.json\n../evil\n" }
      : { status: 0 };
  };
  assert.throws(
    () => extractArchive("/a.zip", "/dest", { platform: "linux", spawn }),
    /unsafe entry/,
  );
  assert.equal(calls.length, 1, "no extraction ran after the guard failed");
});

test("assertSafeArchiveEntries accepts a clean listing", () => {
  const spawn = () => ({ status: 0, stdout: "manifest.json\nplayer/index.html\n" });
  assert.equal(assertSafeArchiveEntries("/a.zip", { platform: "linux", spawn }), true);
});

test("extractArchive throws on an unsupported platform", () => {
  assert.throws(
    () => extractArchive("/a.zip", "/dest", { platform: "aix", spawn: () => ({ status: 0 }) }),
    /unsupported platform/,
  );
});

test("the PowerShell fallback doubles single quotes in paths", () => {
  const { spawn, calls } = recordingSpawn();
  extractArchive("C:\\O'Brien\\a.zip", "C:\\O'Brien\\dest", {
    platform: "win32",
    spawn,
    exists: () => false,
  });
  const command = calls.map(call => call.args.join(" ")).join("\n");
  assert.ok(command.includes("C:\\O''Brien\\a.zip"), command);
  assert.ok(command.includes("C:\\O''Brien\\dest"), command);
});

test("the Windows target is a single per-user NSIS x64 installer", () => {
  assert.deepEqual(BUILD.win.target, [{ target: "nsis", arch: ["x64"] }]);
  assert.equal(BUILD.nsis.perMachine, false);
});

test("the Linux target is a single deb x64 with %F and a maintainer", () => {
  assert.deepEqual(BUILD.linux.target, [{ target: "deb", arch: ["x64"] }]);
  assert.equal(BUILD.linux.category, "Utility");
  assert.equal(BUILD.linux.executableName, "futuroplayer");
  assert.equal(BUILD.deb.packageName, "futuroplayer");
  assert.deepEqual(BUILD.linux.executableArgs, ["%F"]);
  assert.equal(typeof BUILD.linux.maintainer, "string");
  assert.ok(BUILD.linux.maintainer.length > 0);
  assert.equal(typeof PKG.homepage, "string");
  assert.ok(PKG.homepage.length > 0);
});

test("isPeImage accepts MZ and rejects other bytes", () => {
  assert.equal(isPeImage(Buffer.from([0x4d, 0x5a, 0x00])), true);
  assert.equal(isPeImage(Buffer.from("MZ")), true);
  assert.equal(isPeImage(Buffer.from([0x7f, 0x45])), false);
  assert.equal(isPeImage(Buffer.from([0x4d])), false);
});

test("a binary receipt records basenames and digests without a path", () => {
  const receipt = buildBinaryReceipt({
    deb: { name: "x.deb", sha256: "0".repeat(64) },
    exe: { name: "x.exe", sha256: "1".repeat(64), peImage: true },
  });
  const serialized = JSON.stringify(receipt);
  assert.equal(receiptIsPathFree(serialized), true);
  assert.equal(receipt.deb.name, "x.deb");
  assert.equal(receipt.exe.peImage, true);
});

test("the receipt path guard rejects a JSON-escaped Windows home path", () => {
  // JSON.stringify escapes C:\Users to C:\\Users, so the guard must match the
  // escaped form; a single-backslash substring test silently passes it.
  assert.equal(receiptIsPathFree(JSON.stringify({ p: "C:\\Users\\example\\save.sav" })), false);
  assert.equal(receiptIsPathFree(JSON.stringify({ payloadRoot: "player" })), true);
});

test("the packaged app version must match the checkout", () => {
  assert.equal(assertPackagedVersion("0.1.0", "0.1.0"), true);
  assert.throws(
    () => assertPackagedVersion("0.0.9", "0.1.0"),
    /not the checkout version/,
  );
});

test("the workflow has a three-platform package matrix with per-row artifacts", () => {
  assert.match(WORKFLOW, /^ {2}package:/m);
  const rows = [
    ["macos-15", "desktop-dist/*.dmg"],
    ["windows-latest", "desktop-dist/*.exe"],
    ["ubuntu-24.04", "desktop-dist/*.deb"],
  ];
  for (const [os, artifact] of rows) {
    assert.ok(WORKFLOW.includes(`os: ${os}`), `the matrix names ${os}`);
    assert.ok(WORKFLOW.includes(`artifact: ${artifact}`), `the matrix names ${artifact}`);
  }
  assert.ok(WORKFLOW.includes("fail-fast: false"));
  assert.ok(WORKFLOW.includes("timeout-minutes: 30"));
});

test("the package job dispatches on the host with no target flag", () => {
  assert.ok(WORKFLOW.includes("run: scripts/package-desktop.sh"));
  assert.equal(/scripts\/package-desktop\.sh --/.test(WORKFLOW), false);
});

test("the package job passes the matrix artifact to the launch smoke", () => {
  assert.ok(WORKFLOW.includes("node scripts/run-desktop-smoke.mjs --artifact"));
  assert.ok(WORKFLOW.includes("${{ matrix.artifact }}"));
});

test("the upload step runs even when the smoke fails", () => {
  assert.match(WORKFLOW, /name: Upload the artifact and its receipts\n\s+if: always\(\)/);
});

test("the Windows step asserts per-user associations and absent machine-wide keys", () => {
  assert.ok(WORKFLOW.includes("if: runner.os == 'Windows'"));
  assert.ok(WORKFLOW.includes("HKCU:\\Software\\Classes\\$ext"));
  assert.ok(WORKFLOW.includes("HKLM:\\Software\\Classes\\$ext"));
  assert.ok(WORKFLOW.includes("HKCU:\\Software\\Classes\\.bin"));
  assert.ok(WORKFLOW.includes("@('.nes', '.a78')"));
});

test("the package job installs xvfb on Linux and never disables the sandbox", () => {
  assert.ok(WORKFLOW.includes("if: runner.os == 'Linux'"));
  assert.ok(WORKFLOW.includes("sudo apt-get install -y xvfb"));
  assert.equal(WORKFLOW.includes("--no-sandbox"), false);
});

test("the unit job runs the static source guard in CI", () => {
  assert.ok(WORKFLOW.includes("scripts/check-desktop-sources.sh"));
});

test("the workflow keeps read-only permissions and no secrets", () => {
  assert.ok(WORKFLOW.includes("contents: read"));
  assert.ok(WORKFLOW.includes("persist-credentials: false"));
  assert.equal(WORKFLOW.includes("${{ secrets."), false);
});

test("the packaging script never publishes", () => {
  const script = fs.readFileSync(path.join(REPO_ROOT, "scripts/package-desktop.sh"), "utf8");
  assert.equal(script.includes("--publish never"), true);
  assert.equal(/--publish\s+(always|onTag)/i.test(script), false);
});

test("the local payload mode verifies digests and is refused in CI", () => {
  const packageScript = fs.readFileSync(path.join(REPO_ROOT, "scripts/package-desktop.sh"), "utf8");
  assert.match(packageScript, /--payload\)/);
  assert.match(packageScript, /--payload is a local dogfood mode and is refused in CI/);
  assert.match(packageScript, /verify-desktop-payload\.sh" --payload/);
  // The default pinned path is untouched: packaging still verifies the archive.
  assert.ok(packageScript.includes("verify-desktop-payload.sh\" --archive-only"));

  const verifyScript = fs.readFileSync(path.join(REPO_ROOT, "scripts/verify-desktop-payload.sh"), "utf8");
  assert.match(verifyScript, /--payload\)/);
  assert.match(verifyScript, /--payload is a local dogfood mode and is refused in CI/);
  assert.match(verifyScript, /payload digest mismatch/);
  assert.match(verifyScript, /payload size mismatch/);
  assert.match(verifyScript, /the payload entries do not match the manifest/);
  assert.match(verifyScript, /manifest moduleVersion/);
});

test("the packaging script resolves exactly one artifact without a pipe", () => {
  const script = fs.readFileSync(path.join(REPO_ROOT, "scripts/package-desktop.sh"), "utf8");
  assert.ok(script.includes("one_artifact"));
  const code = script
    .split("\n")
    .filter(line => !line.trimStart().startsWith("#"))
    .join("\n");
  assert.equal(/find[^\n]*\|\s*head/.test(code), false);
});

test("desktop CI verifies the pin, not the edited browser-player sources", () => {
  assert.equal(WORKFLOW.includes("examples/browser-player/**"), false);
  assert.ok(WORKFLOW.includes("scripts/verify-desktop-payload.sh --archive-only"));
  const script = fs.readFileSync(path.join(REPO_ROOT, "scripts/package-desktop.sh"), "utf8");
  assert.ok(script.includes("verify-desktop-payload.sh\" --archive-only"));
});

test("both path filters include desktop-resources", () => {
  const matches = WORKFLOW.match(/- "desktop-resources\/\*\*"/g) ?? [];
  assert.equal(matches.length, 2);
});

test("both path filters include .gitattributes and scripts/lib", () => {
  assert.equal((WORKFLOW.match(/- "\.gitattributes"/g) ?? []).length, 2);
  assert.equal((WORKFLOW.match(/- "scripts\/lib\/\*\*"/g) ?? []).length, 2);
});
