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

/**
 * Extract a ZIP archive into `destination` using the platform's own tool.
 * `spawn` and `exists` are injectable so the dispatch can be unit-tested
 * without touching a real archive or the real filesystem.
 */
export function extractArchive(archive, destination, options = {}) {
  const platform = options.platform ?? process.platform;
  const spawn = options.spawn ?? spawnSync;
  const exists = options.exists ?? existsSync;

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
