#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// One cross-platform archive helper for the desktop pipeline: SHA-256 over a
// file and ZIP extraction. Git for Windows 2.56.1 dropped `unzip.exe` and Git
// Bash's tar cannot read zip, so the Windows path uses System32 `tar.exe`
// (bsdtar) and falls back to PowerShell `Expand-Archive` only when that
// executable is absent. Linux uses `unzip`; macOS uses `/usr/bin/tar`.
//
//   node scripts/desktop-archive.mjs sha256 <file>
//   node scripts/desktop-archive.mjs extract <zip> <dir>
import { createHash } from "node:crypto";
import { readFileSync, existsSync } from "node:fs";
import { spawnSync } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";

/** Lowercase hex SHA-256 of a file's bytes. */
export function sha256File(file) {
  return createHash("sha256").update(readFileSync(file)).digest("hex");
}

/**
 * Quote a value as a PowerShell single-quoted string. Doubling embedded single
 * quotes keeps a checkout path such as C:\Users\O'Brien\... from terminating
 * the literal, which would break extraction or inject a command.
 */
export function powerShellString(value) {
  return `'${String(value).replace(/'/g, "''")}'`;
}

/** True when an archive entry would escape the extraction root. */
export function isUnsafeArchiveEntry(entry) {
  const normalized = String(entry).replace(/\\/g, "/");
  if (normalized.startsWith("/")) return true; // POSIX absolute path
  if (/^[A-Za-z]:/.test(normalized)) return true; // Windows drive path
  return normalized.split("/").includes("..");
}

function listingCommand(archive, platform, exists) {
  if (platform === "linux") return { program: "unzip", args: ["-Z1", archive] };
  if (platform === "darwin") return { program: "/usr/bin/tar", args: ["-tf", archive] };
  if (platform === "win32") {
    const bsdtar = path.join(process.env.SystemRoot ?? "C:\\Windows", "System32", "tar.exe");
    if (exists(bsdtar)) return { program: bsdtar, args: ["-tf", archive] };
    return {
      program: "powershell.exe",
      args: [
        "-NoProfile",
        "-NonInteractive",
        "-Command",
        `Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip = [System.IO.Compression.ZipFile]::OpenRead(${powerShellString(archive)}); try { $zip.Entries | ForEach-Object { $_.FullName } } finally { $zip.Dispose() }`,
      ],
    };
  }
  throw new Error(`unsupported platform for archive extraction: ${platform}`);
}

/**
 * List the archive entries and reject any absolute path or `..` segment before
 * extraction. The pinned archive is SHA-checked first, but the staging script
 * also accepts a developer-supplied archive, so a traversal entry must not be
 * able to write outside the staging directory.
 */
export function assertSafeArchiveEntries(archive, options = {}) {
  const platform = options.platform ?? process.platform;
  const spawn = options.spawn ?? spawnSync;
  const exists = options.exists ?? existsSync;
  const listing = listingCommand(archive, platform, exists);
  const result = spawn(listing.program, listing.args, { encoding: "utf8" });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    throw new Error(`could not list the archive entries (exit ${result.status ?? "unknown"})`);
  }
  const entries = String(result.stdout ?? "")
    .split(/\r?\n/)
    .filter(entry => entry.length > 0);
  for (const entry of entries) {
    if (isUnsafeArchiveEntry(entry)) {
      throw new Error(`the archive contains an unsafe entry: ${entry}`);
    }
  }
  return true;
}

/**
 * Extract a ZIP archive into `destination` using the platform's own tool.
 * `spawn` and `exists` are injectable so the dispatch can be unit-tested
 * without touching a real archive or the real filesystem.
 */
export function extractArchive(archive, destination, options = {}) {
  const platform = options.platform ?? process.platform;
  const spawn = options.spawn ?? spawnSync;
  const exists = options.exists ?? existsSync;

  assertSafeArchiveEntries(archive, { platform, spawn, exists });

  let program;
  let args;
  if (platform === "linux") {
    program = "unzip";
    args = ["-q", archive, "-d", destination];
  } else if (platform === "darwin") {
    program = "/usr/bin/tar";
    args = ["-xf", archive, "-C", destination];
  } else if (platform === "win32") {
    const bsdtar = path.join(process.env.SystemRoot ?? "C:\\Windows", "System32", "tar.exe");
    if (exists(bsdtar)) {
      program = bsdtar;
      args = ["-xf", archive, "-C", destination];
    } else {
      // Expand-Archive is the only zip reader guaranteed on a stock Windows
      // runner when System32 tar.exe is unavailable. LiteralPath keeps a path
      // with spaces or brackets intact; powerShellString keeps quotes literal.
      program = "powershell.exe";
      args = [
        "-NoProfile",
        "-NonInteractive",
        "-Command",
        `Expand-Archive -LiteralPath ${powerShellString(archive)} -DestinationPath ${powerShellString(destination)} -Force`,
      ];
    }
  } else {
    throw new Error(`unsupported platform for archive extraction: ${platform}`);
  }

  const result = spawn(program, args, { stdio: "inherit" });
  if (result.error) throw result.error;
  return result.status;
}

function main() {
  const [command, ...rest] = process.argv.slice(2);
  if (command === "sha256" && rest.length === 1) {
    process.stdout.write(sha256File(rest[0]));
    return;
  }
  if (command === "extract" && rest.length === 2) {
    const status = extractArchive(rest[0], rest[1]);
    process.exit(status ?? 1);
  }
  process.stderr.write("usage: desktop-archive.mjs sha256 <file> | extract <zip> <dir>\n");
  process.exit(2);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
