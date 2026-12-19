// SPDX-License-Identifier: Apache-2.0
// Generates the test cartridges under build/. Nothing here is committed output.
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import {
  existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, renameSync,
  rmSync, writeFileSync,
} from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

export const ROOT = fileURLToPath(new URL("../../", import.meta.url));

// The pinned MIT Muhtari diagnostic; its digest is checked before copying.
const BATTERY_SOURCE = join(
  ROOT, "build/browser-player/lib/_deps/muhtari-src/tests/diag/battery.a78");
const BATTERY_SHA256 =
  "10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4";

function stageBatteryFixtures(directory) {
  if (!existsSync(BATTERY_SOURCE)) {
    throw new Error(
      "the pinned Muhtari source is required for the battery fixtures; " +
      "run scripts/play-web.sh --build-only first");
  }
  const battery = readFileSync(BATTERY_SOURCE);
  const digest = createHash("sha256").update(battery).digest("hex");
  if (digest !== BATTERY_SHA256) {
    throw new Error("the pinned Muhtari battery diagnostic digest changed");
  }
  writeFileSync(join(directory, "savekey.a78"), battery);
  // Byte 58 declares HSC (bit 0) and SaveKey (bit 1). Clear one bit to make
  // a SaveKey-only span (32,768 bytes) or an HSC-only image.
  const savekeyOnly = Buffer.from(battery);
  savekeyOnly[58] &= ~0x01;
  writeFileSync(join(directory, "savekey-only.a78"), savekeyOnly);
  const hscOnly = Buffer.from(battery);
  hscOnly[58] &= ~0x02;
  writeFileSync(join(directory, "hsc-only.a78"), hscOnly);
  // The two-button image with ProLine headers so the play configuration's
  // automatic ports resolve a two-button pad.
  const twoButton = readFileSync(join(directory, "two-button.a78"));
  twoButton[55] = 1;
  twoButton[56] = 1;
  writeFileSync(join(directory, "two-button-proline.a78"), twoButton);
}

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
    "-I", join(ROOT, "tests"),
    join(ROOT, "tests/web-module/make_fixtures.c"), "-o", tool,
  ], { stdio: "inherit" });
  execFileSync(tool, [staging], { stdio: "inherit" });
  for (const name of readdirSync(staging)) {
    if (name.endsWith(".a78") || name.endsWith(".nes") ||
        name.endsWith(".sav") || name.endsWith(".bin")) {
      renameSync(join(staging, name), join(directory, name));
    }
  }
  rmSync(staging, { recursive: true });
  stageBatteryFixtures(directory);
  return {
    directory,
    input: join(directory, "input.a78"),
    twoButton: join(directory, "two-button.a78"),
    reset: join(directory, "reset.a78"),
    select: join(directory, "select.a78"),
    palA78: join(directory, "pal.a78"),
    saveKey: join(directory, "savekey.a78"),
    saveKeyOnly: join(directory, "savekey-only.a78"),
    hscOnly: join(directory, "hsc-only.a78"),
    twoButtonProline: join(directory, "two-button-proline.a78"),
    headerlessBin: join(directory, "headerless.bin"),
    pause: join(directory, "pause.a78"),
    difficultyA: join(directory, "difficultya.a78"),
    battery: join(directory, "battery.nes"),
    nes2Byte15: join(directory, "nes2-byte15.nes"),
    pal: join(directory, "pal.nes"),
    palNes2: join(directory, "pal-nes2.nes"),
    unsupported: join(directory, "unsupported.nes"),
    nesInput: join(directory, "input.nes"),
    // A committed generated save, derived from the oracle literals.
    goldenSave: join(ROOT, "tests/web-module/fixtures/golden-frame3.sav"),
  };
}
