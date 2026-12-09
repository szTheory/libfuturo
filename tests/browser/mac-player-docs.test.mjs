import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const playerGuide = readFileSync(new URL("../../docs/browser-player.md", import.meta.url), "utf8");
const browserHostGuide = readFileSync(new URL("../../docs/browser-host.md", import.meta.url), "utf8");

test("player guide has clean and dirty build paths and a loopback serve command", () => {
  assert.match(playerGuide, /check-browser-macos-player\.sh --build-only/);
  assert.match(playerGuide, /check-browser-host-worktree\.sh mac-player-build/);
  assert.match(playerGuide, /node examples\/web-player\/serve\.mjs --dir <asset-dir> --port 4173/);
  assert.match(playerGuide, /build\/browser-macos-player\/<run-id>\/player-build\/assets/);
  assert.match(playerGuide, /build\/browser-host-worktree\/<run-id>\/mac-player-build\/assets/);
});

test("player guide names the exact API 7 core profile and configuration", () => {
  assert.match(playerGuide, /Muhtari `0\.10\.0`, API 7/);
  assert.match(playerGuide, /`muhtari-ntsc-v1`/);
  assert.match(playerGuide, /`muhtari-ntsc-joystick-default`/);
  assert.match(playerGuide, /158\.0\.8127\.36/);
});

test("player guide documents local custody, session controls, and unsupported capabilities", () => {
  for (const text of [
    "does not upload",
    "Pause releases held input",
    "Hiding the page pauses the session",
    "There are no saves or snapshots",
    "no PAL mode",
    "physical-audio qualification",
  ]) assert.ok(playerGuide.includes(text), `missing guide claim: ${text}`);
});

test("player guide keeps local Mac, API 8 Linux, and hosted evidence distinct", () => {
  assert.match(playerGuide, /check-browser-host-worktree\.sh mac-player/);
  assert.match(playerGuide, /check-browser-host-worktree\.sh all/);
  assert.match(playerGuide, /GUI-capable macOS arm64/);
  assert.match(playerGuide, /temporary browser profile and HOME/);
  assert.match(playerGuide, /--use-mock-keychain/);
  assert.match(playerGuide, /cancel it and stop the run; never choose a\s+reset\/default action/);
  assert.match(playerGuide, /does not qualify the API 7 Mac player/);
  assert.match(playerGuide, /A local\s+result is not hosted CI evidence/);
});

test("player guide preserves the Firefox stop and API 7 contract", () => {
  assert.match(playerGuide, /single v2\.2 attempt; it was not retried/);
  assert.match(playerGuide, /API 8 one-button\s+diagnostic does not replace this API 7 player promise/);
});

test("browser host guide keeps its API 8 save route and links the separate player", () => {
  assert.match(browserHostGuide, /\[browser player guide\]\(browser-player\.md\)/);
  assert.match(browserHostGuide, /host-saves/);
  assert.match(browserHostGuide, /IndexedDB/);
  assert.match(browserHostGuide, /orderly reload/);
});
