// SPDX-License-Identifier: Apache-2.0
// Generates the test cartridges under build/. Nothing here is committed output.
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readdirSync, renameSync, rmSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = fileURLToPath(new URL("../../", import.meta.url));

export function buildFixtures() {
  const directory = join(ROOT, "build/browser-player/fixtures");
  mkdirSync(directory, { recursive: true });
  // Test files run in parallel processes, so each builds aside and renames
  // into place: a reader never sees a half-written cartridge.
  const staging = mkdtempSync(join(directory, "staging-"));
  const tool = join(staging, "make_fixtures");
  execFileSync("cc", [
    "-std=c11", "-Wall", "-Wextra", "-Werror", "-Wno-unused-const-variable",
    "-Wno-unused-function",
    "-I", join(ROOT, "tests/installed-consumer"),
    join(ROOT, "tests/web-module/make_fixtures.c"), "-o", tool,
  ], { stdio: "inherit" });
  execFileSync(tool, [staging], { stdio: "inherit" });
  for (const name of readdirSync(staging)) {
    if (name.endsWith(".a78")) renameSync(join(staging, name), join(directory, name));
  }
  rmSync(staging, { recursive: true });
  return {
    directory,
    input: join(directory, "input.a78"),
    twoButton: join(directory, "two-button.a78"),
    reset: join(directory, "reset.a78"),
    select: join(directory, "select.a78"),
  };
}
