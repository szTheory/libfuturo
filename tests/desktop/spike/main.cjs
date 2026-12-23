// SPDX-License-Identifier: Apache-2.0
"use strict";

// Fullscreen spike app (macOS only). It loads the staged 0.7.0 payload from
// app://libfuturo, installs the shell's constructed fullscreen stylesheet, makes
// exactly one native fullscreen transition, captures picture-only evidence with
// `screencapture`, proves Esc exits, and exits fullscreen before quitting.
//
// Probe deviation, recorded in 26-SPIKE.md: this two-file probe installs the
// constructed stylesheet from the page world and handles Esc with
// `before-input-event` in main. The production path (isolated-world preload
// stylesheet plus capture-phase Esc) is proven by the 26-03 gate and was already
// measured in 26-RESEARCH.md.

const { execFileSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const { app, BrowserWindow, protocol, screen } = require("electron");
const { SCHEME, registerScheme, createHandler } = require("../../../electron/protocol.cjs");

const INDEX_URL = "app://libfuturo/index.html";
const BACKGROUND_COLOR = "#0b0f13";
const ENTER_TIMEOUT_MS = 10000;
const LEAVE_TIMEOUT_MS = 10000;

const PAYLOAD = process.env.LIBFUTURO_SPIKE_PAYLOAD || "";
const FIXTURE = process.env.LIBFUTURO_SPIKE_FIXTURE || "";
const SHOTS = process.env.LIBFUTURO_SPIKE_SHOTS || "";
const RECEIPT = process.env.LIBFUTURO_SPIKE_RECEIPT || "";

// Any DNS lookup fails loudly instead of reaching the network.
app.commandLine.appendSwitch("host-resolver-rules", "MAP * ~NOTFOUND");

const FULLSCREEN_CSS = `
html.desktop-fullscreen body > *:not(.screen) { display: none !important; }
html.desktop-fullscreen, html.desktop-fullscreen body { overflow: hidden !important; background: #000 !important; }
html.desktop-fullscreen .screen {
  position: fixed !important; inset: 0 !important; margin: 0 !important;
  padding: 0 !important; border: 0 !important; border-radius: 0 !important;
  min-width: 0 !important; min-height: 0 !important;
  width: 100vw !important; height: 100vh !important; background: #000 !important;
}
`;

const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

function writeReceipt(receipt) {
  fs.mkdirSync(path.dirname(RECEIPT), { recursive: true });
  const temp = `${RECEIPT}.tmp`;
  fs.writeFileSync(temp, `${JSON.stringify(receipt, null, 2)}\n`);
  fs.renameSync(temp, RECEIPT);
}

function rectOf(value) {
  return value && Number.isFinite(value.x)
    ? { x: value.x, y: value.y, width: value.width, height: value.height }
    : null;
}

function capture(name) {
  const file = path.join(SHOTS, name);
  fs.mkdirSync(SHOTS, { recursive: true });
  execFileSync("/usr/sbin/screencapture", ["-x", file], { stdio: "ignore" });
  return { path: file, bytes: fs.statSync(file).size };
}

function waitForEvent(emitter, name, timeoutMs) {
  return new Promise(resolve => {
    const timer = setTimeout(() => {
      emitter.removeListener(name, onEvent);
      resolve(false);
    }, timeoutMs);
    function onEvent() {
      clearTimeout(timer);
      resolve(true);
    }
    emitter.once(name, onEvent);
  });
}

async function waitFor(contents, expression, timeoutMs, label) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const value = await contents.executeJavaScript(expression);
    if (value) return value;
    await delay(100);
  }
  throw new Error(`timed out waiting for ${label}`);
}

async function injectFixture(contents, fixturePath) {
  const bytes = fs.readFileSync(fixturePath).toString("base64");
  return contents.executeJavaScript(`(() => {
    const binary = atob(${JSON.stringify(bytes)});
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
    const file = new File([bytes], "input.nes", { type: "application/octet-stream" });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    const input = document.querySelector("#file");
    input.files = transfer.files;
    input.dispatchEvent(new Event("change", { bubbles: true }));
    return { bytes: bytes.length };
  })()`);
}

function installStylesheet(contents) {
  return contents.executeJavaScript(`(() => {
    const css = ${JSON.stringify(FULLSCREEN_CSS)};
    const sheet = new CSSStyleSheet();
    sheet.replaceSync(css);
    document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
    window.__spikeSheet = sheet;
    window.__spikeSetClass = on => {
      document.documentElement.classList.toggle("desktop-fullscreen", Boolean(on));
    };
    return {
      rules: sheet.cssRules.length,
      adopted: document.adoptedStyleSheets.includes(sheet),
    };
  })()`);
}

function readDom(contents) {
  return contents.executeJavaScript(`(() => {
    const visible = [...document.body.children]
      .filter(element => getComputedStyle(element).display !== "none")
      .map(element => element.id || element.className || element.tagName.toLowerCase());
    const screenElement = document.querySelector(".screen");
    const rect = screenElement ? screenElement.getBoundingClientRect() : null;
    return {
      visibleChildren: visible,
      screenRect: rect ? { x: rect.x, y: rect.y, width: rect.width, height: rect.height } : null,
      viewport: { width: window.innerWidth, height: window.innerHeight },
      documentFullscreenElement: Boolean(document.fullscreenElement),
      background: getComputedStyle(document.body).backgroundColor,
      classPresent: document.documentElement.classList.contains("desktop-fullscreen"),
    };
  })()`);
}

async function run() {
  if (!PAYLOAD || !FIXTURE || !SHOTS || !RECEIPT) {
    throw new Error("LIBFUTURO_SPIKE_PAYLOAD, _FIXTURE, _SHOTS and _RECEIPT are required");
  }
  const display = screen.getPrimaryDisplay();
  const consoleMessages = [];
  let escapes = 0;
  let entered = false;
  let left = false;
  const receipt = {
    schemaVersion: 1,
    electron: {
      version: process.versions.electron,
      chrome: process.versions.chrome,
      node: process.versions.node,
    },
    platform: process.platform,
    display: {
      bounds: rectOf(display.bounds),
      workArea: rectOf(display.workArea),
      scaleFactor: display.scaleFactor,
    },
  };

  if (app.dock && typeof app.dock.hide === "function") app.dock.hide();
  protocol.handle(SCHEME, createHandler({ root: PAYLOAD }));

  const win = new BrowserWindow({
    show: true,
    backgroundColor: BACKGROUND_COLOR,
    webPreferences: {
      sandbox: true,
      contextIsolation: true,
      nodeIntegration: false,
      webSecurity: true,
    },
  });
  win.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  win.webContents.on("console-message", details => {
    consoleMessages.push({
      level: typeof details?.level === "string" ? details.level : "",
      message: typeof details?.message === "string" ? details.message : "",
    });
  });
  // Esc exits native fullscreen only when the shell handles it; this probe uses
  // before-input-event because it deliberately has no preload file.
  win.webContents.on("before-input-event", (event, input) => {
    if (input?.key !== "Escape") return;
    escapes += 1;
    if (win.isFullScreen()) win.setFullScreen(false);
  });

  await win.loadURL(INDEX_URL);
  // boot.mjs sets data-player="ready" once the player factory is constructed;
  // inject the fixture only after that so the change handler exists.
  await waitFor(
    win.webContents,
    `document.documentElement.dataset.player === "ready" ? true : null`,
    30000,
    "the player boot",
  );
  await injectFixture(win.webContents, FIXTURE);
  await waitFor(
    win.webContents,
    `(() => {
      const status = document.querySelector("#status");
      const text = status ? status.textContent || "" : "";
      return text.startsWith("Playing") ? text : null;
    })()`,
    30000,
    "the playing state",
  );

  const stylesheet = await installStylesheet(win.webContents);
  await delay(400);
  receipt.normalScreenshot = capture("normal.png");
  receipt.normalBoundsBefore = rectOf(win.getNormalBounds());
  receipt.domBefore = await readDom(win.webContents);

  // One native transition. isFullScreen() is false until the event fires.
  const enterEvent = waitForEvent(win, "enter-full-screen", ENTER_TIMEOUT_MS);
  const startedAt = Date.now();
  win.setFullScreen(true);
  receipt.immediateIsFullScreen = win.isFullScreen();
  entered = await enterEvent;
  receipt.entered = entered;
  receipt.msToEnter = entered ? Date.now() - startedAt : null;

  if (!entered) {
    receipt.error = "enter-full-screen timed out";
    receipt.domInFullscreen = await readDom(win.webContents);
    win.setFullScreen(false);
    await waitForEvent(win, "leave-full-screen", LEAVE_TIMEOUT_MS);
    return receipt;
  }

  await win.webContents.executeJavaScript("window.__spikeSetClass(true)");
  await delay(400);
  receipt.fullscreenBounds = rectOf(win.getBounds());
  receipt.normalBoundsInFullscreen = rectOf(win.getNormalBounds());
  receipt.domInFullscreen = await readDom(win.webContents);
  receipt.onlyScreenVisible = Array.isArray(receipt.domInFullscreen.visibleChildren) &&
    receipt.domInFullscreen.visibleChildren.length === 1 &&
    receipt.domInFullscreen.visibleChildren[0] === "screen";
  receipt.screenRectEqualsViewport = Boolean(
    receipt.domInFullscreen.screenRect &&
    receipt.domInFullscreen.viewport &&
    receipt.domInFullscreen.screenRect.width === receipt.domInFullscreen.viewport.width &&
    receipt.domInFullscreen.screenRect.height === receipt.domInFullscreen.viewport.height,
  );
  receipt.fullscreenScreenshot = capture("fullscreen.png");
  receipt.stylesheet = {
    ...stylesheet,
    consoleErrors: consoleMessages.filter(entry => entry.level === "error"),
    cspMessages: consoleMessages.filter(entry => /content security policy/i.test(entry.message)),
  };

  // Esc must exit: the before-input-event handler increments the counter and
  // calls setFullScreen(false) while the window is fullscreen.
  const leaveEvent = waitForEvent(win, "leave-full-screen", LEAVE_TIMEOUT_MS);
  win.webContents.sendInputEvent({ type: "keyDown", keyCode: "Escape" });
  win.webContents.sendInputEvent({ type: "keyUp", keyCode: "Escape" });
  left = await leaveEvent;
  await win.webContents.executeJavaScript("window.__spikeSetClass(false)");
  await delay(300);
  receipt.escapes = escapes;
  receipt.leftFullScreen = left;
  receipt.isFullScreenAfterExit = win.isFullScreen();
  receipt.classAfterExit = (await readDom(win.webContents)).classPresent;
  receipt.escapeExited = escapes > 0 && left && !win.isFullScreen() && !receipt.classAfterExit;

  if (win.isFullScreen()) {
    // Never quit from fullscreen, even on a failed Esc.
    win.setFullScreen(false);
    await waitForEvent(win, "leave-full-screen", LEAVE_TIMEOUT_MS);
  }
  return receipt;
}

registerScheme();

app.whenReady().then(async () => {
  try {
    const receipt = await run();
    writeReceipt(receipt);
    process.stdout.write(`SPIKE_RECEIPT ${JSON.stringify({ path: RECEIPT, entered: receipt.entered })}\n`);
    app.exit(receipt.entered ? 0 : 1);
  } catch (error) {
    try {
      writeReceipt({
        schemaVersion: 1,
        electron: {
          version: process.versions.electron,
          chrome: process.versions.chrome,
          node: process.versions.node,
        },
        platform: process.platform,
        error: String((error && error.stack) || error),
      });
    } catch {
      // The receipt is best effort on a failed run.
    }
    process.stderr.write(`spike failed: ${(error && error.stack) || error}\n`);
    for (const window of BrowserWindow.getAllWindows()) {
      if (window.isFullScreen()) window.setFullScreen(false);
    }
    // Give the native exit a moment before quitting; never quit from fullscreen.
    await delay(600);
    app.exit(1);
  }
});
