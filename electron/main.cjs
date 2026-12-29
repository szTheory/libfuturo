// SPDX-License-Identifier: Apache-2.0
"use strict";

const { setLocale, t } = require("./locale.cjs");

const path = require("node:path");
const { execFile } = require("node:child_process");
const { promisify } = require("node:util");
const { app, BrowserWindow, clipboard, dialog, ipcMain, nativeImage, protocol, session, shell } = require("electron");
const { SCHEME, registerScheme, createHandler } = require("./protocol.cjs");
const { applyProfilePaths, flagValue } = require("./identity.cjs");
const { runSmoke, startSmokeWatchdog, SMOKE_STAGES, writeRejectedStageReceipt } = require("./smoke.cjs");
const { runPlayStage, startPlayWatchdog, PLAY_STAGES } = require("./play-smoke.cjs");
const { createMainWindow, installPermissionGuards, isAuthorizedEvent } = require("./window.cjs");
const { installMenu, createFullscreenItem, buildHelpItems, buildGameItems,
  SAVE_STATE_ITEM_ID, RESTORE_STATE_ITEM_ID, RESET_ITEM_ID, PAUSE_ITEM_ID,
} = require("./menu.cjs");
const { createMetadata } = require("./metadata.cjs");
const { createIntake, openGameDialog, payloadExtensions } = require("./intake.cjs");
const { BIOS_FILE_NAME, createNgpc } = require("./ngpc.cjs");
const {
  createRecents,
  createRecentsIpc,
  RECENTS_FILE_NAME,
} = require("./recents.cjs");
const {
  createHome,
  createHomeIpc,
  openDirectoryDialog,
  HOME_FILE_NAME,
} = require("./home.cjs");
const {
  installOpenFile,
  installSingleInstance,
  acquireSingleInstance,
  parseFileArgument,
  focusWindow,
} = require("./single-instance.cjs");
const { attachFullscreen } = require("./fullscreen.cjs");
const { installAbout, readPlayerVersion, hostArgument } = require("./about.cjs");
const { createNoticesOpener } = require("./notices.cjs");
const { attachDownloads, saveScreenshot } = require("./downloads.cjs");
const { attachPreferenceIpc, PREFS_FILE_NAME } = require("./preferences.cjs");
const { showUpdateDialog } = require("./updates.cjs");
const {
  createGameLoadedTracker,
  attachLifecycle,
  attachWindowAllClosed,
} = require("./lifecycle.cjs");

const INDEX_URL = "app://libfuturo/index.html";

// The macOS development launcher can supply a local game controller reader.
// The packaged app and the smoke/gate profiles never start a helper.
function attachDevController(win) {
  const executable = process.env.LIBFUTURO_SWITCH_PRO_DEV;
  if (app.isPackaged || process.platform !== "darwin" || !executable) return;
  const addon = executable.endsWith(".node") ? require(path.resolve(executable)) : null;
  let child = null;
  const command = value => {
    if (addon) addon.command(value);
    else if (child?.stdin.writable) child.stdin.write(value + "\n");
  };
  let sample = null;
  let switch2 = null;
  let bluetooth = null;
  let scanStatus = "";
  const devices = new Map([
    ["switch", "Nintendo Switch Pro Controller"], ["xbox", "Xbox controller"],
    ["switch2", "Nintendo Switch 2 Pro Controller"],
    ["dualsense", "DualSense"], ["dualshock", "DualShock"],
  ]);
  const send = () => {
    if (!win.isDestroyed() && win.webContents.getURL() === INDEX_URL) {
      const selected = switch2 ?? sample;
      const input = selected && !win.isFocused() ? { ...selected, mask: 0, axes: [0, 0, 0, 0] } : selected;
      win.webContents.send("lf:switch-pro", input);
    }
  };
  const receive = (line, wireless = false) => {
    if (wireless && line === "vibration-failed") {
      if (!win.isDestroyed()) win.webContents.send("lf:switch2-status", line);
      return;
    }
    if (wireless && ["searching", "connecting", "denied", "failed"].includes(line)) {
      scanStatus = line;
      if (!win.isDestroyed()) win.webContents.send("lf:switch2-status", scanStatus);
      return;
    }
    const [type, ...values] = line.split(" ");
    const [mask, bound, battery, ...axes] = values.map(Number);
    let next;
    if (line === "-1") next = null;
    else if (devices.has(type) && Number.isInteger(mask) && mask >= 0 && mask <= (wireless ? 0x1fffff : 0x3ffff) && (bound === 0 || bound === 1) &&
             Number.isInteger(battery) && battery >= -1 && battery <= 100 && axes.length === 4 &&
             axes.every(value => Number.isInteger(value) && Math.abs(value) <= 100)) {
      next = { id: devices.get(type), mask, homeBound: bound === 1, battery: battery < 0 ? null : battery, axes: axes.map(value => value / 100) };
    } else return;
    if (wireless) switch2 = next ? { ...next, transport: "bluetooth" } : null;
    else sample = next;
    send();
  };
  const python = process.env.LIBFUTURO_SWITCH2_PYTHON;
  if (python) {
    const { spawn } = require("node:child_process");
    const { createInterface } = require("node:readline");
    bluetooth = spawn(python, [path.join(__dirname, "../scripts/switch2-pro-dev.py")],
      { stdio: ["pipe", "pipe", "inherit"] });
    bluetooth.stdin.on("error", () => {});
    createInterface({ input: bluetooth.stdout }).on("line", line => receive(line, true));
    bluetooth.on("error", error => console.error("Switch 2 reader:", error.message));
    bluetooth.on("close", () => {
      receive("-1", true);
      receive("failed", true);
    });
  }
  if (addon) {
    addon.start(receive);
  } else {
    const { spawn } = require("node:child_process");
    const { createInterface } = require("node:readline");
    child = spawn(executable, [], { stdio: ["pipe", "pipe", "inherit"] });
    createInterface({ input: child.stdout }).on("line", receive);
    child.on("error", error => console.error("Controller reader:", error.message));
    child.on("close", () => { sample = null; send(); });
    child.stdin.on("error", () => {});
  }
  let lastPulse = 0;
  const identify = event => {
    if (!win.isFocused() || !(switch2 ?? sample) || !isAuthorizedEvent(event, win) ||
        Date.now() - lastPulse < 500) return;
    lastPulse = Date.now();
    if (switch2) {
      if (bluetooth?.stdin.writable) bluetooth.stdin.write("identify\n");
    } else command("identify");
  };
  ipcMain.on("lf:identify-switch-pro", identify);
  const captureButtons = (event, active) => {
    if (!isAuthorizedEvent(event, win) || typeof active !== "boolean") return;
    command(active ? "capture-share" : "release-share");
  };
  ipcMain.on("lf:controller-capture", captureButtons);
  const ready = event => {
    if (!isAuthorizedEvent(event, win)) return;
    // A reload can finish while the pad is idle and its sample is unchanged.
    command("refresh");
    if (scanStatus) win.webContents.send("lf:switch2-status", scanStatus);
    send();
  };
  ipcMain.on("lf:controller-ready", ready);
  const updateFocus = () => {
    command(win.isFocused() ? "capture-home" : "release-home");
    send();
  };
  win.on("focus", updateFocus);
  win.on("blur", updateFocus);
  updateFocus();
  win.webContents.on("did-start-navigation", ({ isMainFrame, isSameDocument }) => {
    if (isMainFrame && !isSameDocument) command("release-share");
  });
  win.webContents.on("did-finish-load", send);
  win.once("closed", () => {
    ipcMain.removeListener("lf:identify-switch-pro", identify);
    ipcMain.removeListener("lf:controller-capture", captureButtons);
    ipcMain.removeListener("lf:controller-ready", ready);
    addon?.stop();
    child?.kill();
    bluetooth?.kill();
  });
}

function payloadRoot() {
  if (app.isPackaged) return path.join(process.resourcesPath, "player");
  // A development launcher may serve a local payload, for example one with an
  // unreleased core attached. The release folder stays untouched.
  const devPayload = process.env.FUTUROPLAYER_DEV_PAYLOAD;
  return devPayload
    ? path.resolve(devPayload)
    : path.join(__dirname, "..", "build", "browser-player", "dist");
}

async function openGateWindow() {
  const window = new BrowserWindow({
    show: false,
    webPreferences: {
      sandbox: true,
      contextIsolation: true,
      nodeIntegration: false,
    },
  });
  window.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  try {
    await window.loadURL(INDEX_URL);
    const origin = await window.webContents.executeJavaScript("location.origin");
    return {
      origin,
      userData: app.getPath("userData"),
      sessionData: app.getPath("sessionData"),
    };
  } finally {
    // Destroy the hidden window even when the load or eval rejects, so a gate
    // failure never leaves a window alive for the rest of the process (IN-08).
    window.destroy();
  }
}

function readLanguageChoice(file) {
  try {
    const { language } = JSON.parse(require("node:fs").readFileSync(file, "utf8"));
    return ["en", "fr", "de", "it", "es"].includes(language) ? language : null;
  } catch { return null; }
}

function writeLanguageChoice(file, language) {
  try {
    require("node:fs").writeFileSync(file, JSON.stringify({ language }));
  } catch (error) { console.error("Language choice:", error.message); }
}

/**
 * Production boot. Order matters: the scheme is registered before ready, the
 * frozen profile paths are applied before the single-instance lock (the lock is
 * scoped to userData) and before ready, and the handler is installed on ready.
 * Returns a promise that resolves to gate observations under --gate; production
 * keeps the app alive and the promise stays pending.
 */
function run() {
  let winRef = null;
  // Game menu (host contract). The page is the only thing that knows what the
  // loaded machine can do, so every gameplay item starts disabled and follows
  // the page's capabilities answer. Nothing is guessed from the window title.
  let gameMenu = null;
  let gameMenuState = { loaded: false, saveStates: false, paused: false };
  let gameCommandSeq = 0;
  let gameMenuIpcAttached = false;
  const applyGameMenuState = () => {
    if (!gameMenu) return;
    const enable = (id, on) => {
      const item = gameMenu.getMenuItemById(id);
      if (item) item.enabled = on;
    };
    enable(SAVE_STATE_ITEM_ID, gameMenuState.loaded && gameMenuState.saveStates);
    enable(RESTORE_STATE_ITEM_ID, gameMenuState.loaded && gameMenuState.saveStates);
    enable(RESET_ITEM_ID, gameMenuState.loaded);
    const pause = gameMenu.getMenuItemById(PAUSE_ITEM_ID);
    if (pause) {
      pause.enabled = gameMenuState.loaded;
      pause.label = t(gameMenuState.paused ? "Resume" : "Pause");
    }
  };
  const sendGameCommand = command => {
    const win = winRef;
    if (!win || win.isDestroyed()) return;
    gameCommandSeq += 1;
    const id = `game-${gameCommandSeq}`;
    win.webContents.send("lf:command", {
      contractVersion: 1,
      id,
      command: command === "pause" && gameMenuState.paused ? "resume" : command,
      idempotencyKey: `${command}-${id}`,
    });
  };
  const attachGameMenuIpc = () => {
    if (gameMenuIpcAttached) return;
    gameMenuIpcAttached = true;
    ipcMain.on("lf:event", (event, payload) => {
      if (!isAuthorizedEvent(event)) return;
      const win = winRef;
      if (!win || win.isDestroyed() || event.sender !== win.webContents) return;
      if (!payload || payload.contractVersion !== 1) return;
      if (payload.type !== "capabilities" || !payload.capabilities) return;
      gameMenuState = {
        loaded: payload.capabilities.loaded === true,
        saveStates: payload.capabilities.saveStates === true,
        paused: payload.capabilities.paused === true,
      };
      applyGameMenuState();
    });
  };
  let profileBase = null;
  // One intake for every OS entry point (the menu, open-file, second-instance,
  // argv and drag/drop all end here). It exists before the listeners and the
  // first load so a path arriving before ready is queued and the preload's
  // one-shot lf:open-ready is authorized; it lives for the app lifetime.
  const intake = createIntake({
    ipc: ipcMain,
    getWindow: () => winRef,
    isAuthorizedEvent,
  });
  // The recents store is created once the frozen profile paths exist (below).
  // Every OS entry point opens through this wrapper, so a successful read is
  // recorded exactly once and the path stays in main-process memory.
  let recents = null;
  // The home store remembers folders and lists them by opaque id. It is created
  // after the smoke and gate branches, next to recents, so neither touches a
  // real home file.
  let home = null;
  let enrich;
  const openGame = async filePath => {
    const result = await intake.openPath(filePath);
    if (result?.ok && recents) {
      try {
        recents.record({ path: filePath, name: result.name, size: result.size,
          contentSha256: result.contentSha256, catalogHash: result.catalogHash });
        void enrich?.pruneClips(recents.list().map(item => item.contentSha256)).catch(() => {});
      } catch {
        // Recents are best effort; a failed write must not block the game.
      }
    }
    return result;
  };
  // macOS open-file is registered synchronously before applyProfilePaths (a
  // blocking mkdirSync) and before ready. The intake holds only the last
  // pre-ready path until the player reports ready.
  installOpenFile(app, {
    onPath: filePath => {
      focusWindow(winRef, { app });
      openGame(filePath);
    },
  });
  // A second launch fails the lock before ready, forwards its file and focuses
  // the running window; this process never creates a second one.
  installSingleInstance(app, {
    onFile: filePath => openGame(filePath),
    focusWindow: () => focusWindow(winRef, { app }),
  });

  // The synchronous prologue runs before run() returns its promise, so a throw
  // here (e.g. applyProfilePaths' mkdirSync on EACCES/ENOSPC) would escape the
  // caller's run().catch and abort startup without the intended message.
  // Convert it into a rejected promise so the startup error path handles it.
  try {
    registerScheme();
    // The returned paths are the frozen values the packaged smoke asserts; keep
    // the base so runSmoke can compute the expected paths without re-reading
    // app.getPath a second time.
    profileBase = applyProfilePaths(app).base;
    // The display name drives the app-menu and About labels. It is set after the
    // frozen profile paths, so the storage identity never follows it.
    app.setName("FuturoPlayer");
  } catch (error) {
    return Promise.reject(error);
  }

  const gate = process.argv.includes("--gate");
  const smoke = process.argv.includes("--smoke");
  const smokeReceipt = flagValue(process.argv, "--smoke-receipt");
  // resolveProfileBase fails closed when --smoke has no --smoke-profile, so the
  // receipt's profileMode reflects the resolved override rather than a guess.
  const smokeProfile = flagValue(process.argv, "--smoke-profile");
  // Parse the command line before the lock so a second launch can forward its
  // file through additionalData, then fail the lock before ready. A smoke
  // launch passes --smoke-profile <base>; parseFileArgument would treat that
  // base as a candidate game file, so skip it entirely and pass no path.
  const commandLinePath = smoke
    ? null
    : parseFileArgument(process.argv, {
      defaultApp: process.defaultApp,
      cwd: process.cwd(),
    });
  if (!acquireSingleInstance(app, { filePath: commandLinePath })) {
    app.quit();
    return Promise.resolve(null);
  }

  return app.whenReady().then(async () => {
    protocol.handle(SCHEME, createHandler({ root: payloadRoot() }));
    installPermissionGuards(session.defaultSession);
    // Hidden packaged smoke. It composes the production window (createMainWindow,
    // the production protocol handler and the production preload) with show:false
    // so it proves the shipped boot path, not a test entry. The menu, downloads,
    // preferences and lifecycle are deliberately not installed: the close-hold
    // would race the deterministic exit, and the smoke asserts the boot path only.
    if (smoke) {
      // Every stage rides on --smoke so --smoke-profile and the watchdog are
      // inherited. An unknown stage fails closed with a receipt instead of
      // silently running the boot assertions under another name.
      const rawStage = flagValue(process.argv, "--stage");
      const stage = rawStage ?? "boot";
      // A --stage flag with a missing or --prefixed value is malformed, not
      // absent: fail closed with a rejected-stage receipt rather than treating
      // it as boot (IN-01).
      const stageMalformed = process.argv.includes("--stage") && rawStage === null;
      const smokeBase = {
        electron: process.versions?.electron ?? null,
        appVersion: app.getVersion(),
        profileMode: smokeProfile ? "override" : "default",
      };
      if (stageMalformed || !SMOKE_STAGES.includes(stage)) {
        writeRejectedStageReceipt({
          receiptPath: smokeReceipt,
          base: smokeBase,
          stage: stageMalformed ? "invalid" : stage,
        });
        app.exit(1);
        return null;
      }
      if (app.dock && typeof app.dock.hide === "function") app.dock.hide();
      // Play stages need a live page: backgroundThrottling:false keeps a hidden
      // window producing frames for the picture assertion. The boot stage keeps
      // the production default.
      const isPlay = PLAY_STAGES.includes(stage);
      const { win } = createMainWindow({
        show: false,
        backgroundThrottling: isPlay ? false : true,
      });
      winRef = win;
      win.webContents.on("did-start-navigation", intake.resetOnNavigation);
      // Arm the watchdog before the first load: a protocol handler that never
      // responds would otherwise hang before the stage creates its own timer and
      // write no receipt. Play stages need a larger ceiling for two fixtures and
      // a fullscreen transition.
      const watchdog = isPlay
        ? startPlayWatchdog({
          app,
          receiptPath: smokeReceipt,
          base: { ...smokeBase, stage },
        })
        : startSmokeWatchdog({
          app,
          receiptPath: smokeReceipt,
          base: { ...smokeBase, stage },
        });
      await win.loadURL(INDEX_URL);
      if (isPlay) {
        // Compose the production wiring the play stage drives: the menu and
        // fullscreen owner for the enter/exit transition, and the close hold
        // that proves the save flush path. holdState is flipped synchronously
        // when the hold engages, so the receipt records it before the release.
        const holdState = { value: false };
        const gameLoaded = createGameLoadedTracker({ win });
        attachLifecycle(win, {
          isGameLoaded: gameLoaded.isGameLoaded,
          onHold: () => {
            holdState.value = true;
          },
        });
        attachWindowAllClosed(app);
        const fullscreenTemplate = createFullscreenItem({ win });
        const installed = installMenu({
          isPackaged: app.isPackaged,
          win,
          fullscreenItem: fullscreenTemplate,
          help: buildHelpItems({ openNotices: () => {}, showUpdates: () => {}, showShortcuts: () => sendGameCommand("shortcuts") }),
          game: buildGameItems({ sendCommand: sendGameCommand }),
        });
        gameMenu = installed.menu;
        applyGameMenuState();
        attachGameMenuIpc();
        const { fullscreenItem } = installed;
        attachFullscreen(win, { menuItem: fullscreenItem });
        const result = await runPlayStage({
          app,
          win,
          intake,
          stage,
          profileBase,
          receiptPath: smokeReceipt,
          identityPath: path.join(process.resourcesPath, "player-identity.json"),
          expectRevision: flagValue(process.argv, "--smoke-expect-revision"),
          shotDir: flagValue(process.argv, "--smoke-shot-dir"),
          holdState,
          watchdog,
        });
        if (!result.ok) {
          app.exit(1);
          return null;
        }
        // The receipt is written and the close hold is running; window-all-closed
        // quits the app. A stuck close falls to a bounded exit so the runner's
        // timeout is not the only backstop.
        const fallback = setTimeout(() => app.exit(1), 15000);
        if (typeof fallback.unref === "function") fallback.unref();
        return null;
      }
      const result = await runSmoke({
        app,
        win,
        intake,
        payloadRoot: payloadRoot(),
        identityPath: path.join(process.resourcesPath, "player-identity.json"),
        receiptPath: smokeReceipt,
        appVersion: app.getVersion(),
        profileMode: smokeBase.profileMode,
        profileBase,
        stage,
        watchdog,
      });
      app.exit(result.ok ? 0 : 1);
      return null;
    }
    // The native About panel reads the shell version at ready and the bundled
    // player version from the staged payload manifest.
    installAbout({ app });
    // The Phase 25 --gate observation path is kept intact for the probe; the
    // Phase 26 harness has its own entry and never calls run().
    if (gate) {
      if (app.dock && typeof app.dock.hide === "function") app.dock.hide();
      return openGateWindow();
    }
    const language = app.getPreferredSystemLanguages?.()[0] ?? app.getLocale?.() ?? "en";
    const locale = setLocale(language);
    // A language picked in the player overrides the system one for the shell's
    // menus and dialogs. The page keeps its own copy of the choice.
    const languageFile = path.join(app.getPath("userData"), "language.json");
    let chosenLanguage = readLanguageChoice(languageFile);
    if (chosenLanguage) setLocale(chosenLanguage);
    const host = hostArgument({
      appVersion: app.getVersion(),
      platform: process.platform,
      systemVersion: process.getSystemVersion(),
      arch: process.arch,
    });
    const { win } = createMainWindow({ additionalArguments: ["--lf-locale=" + locale, host] });
    attachDevController(win);
    if (process.platform === "darwin") {
      ipcMain.on("lf:controller-settings", event => {
        if (!isAuthorizedEvent(event, win) || !win.isFocused()) return;
        const pane = "x-apple.systempreferences:com.apple.Game-Controller-Settings.extension";
        void shell.openExternal(pane).catch(() => {
          if (!win.isDestroyed()) win.webContents.send("lf:controller-settings-failed");
        });
      });
    }
    // The recents store lives under the frozen profile. It is created after the
    // smoke and gate branches so neither touches a real recents file.
    recents = createRecents({
      file: path.join(app.getPath("userData"), RECENTS_FILE_NAME),
    });
    const extensions = payloadExtensions(payloadRoot());
    home = createHome({
      file: path.join(app.getPath("userData"), HOME_FILE_NAME),
      extensions,
    });
    // Assign the ref before the first load so the preload's lf:open-ready and
    // the queued command-line/open-file path can find the window.
    winRef = win;
    // Readiness is two-way: a reload (the shipped View > Reload Player item) or
    // a renderer crash tears down the page and its preload, and the new page
    // re-announces lf:open-ready. Reset the intake on each navigation start and
    // crash so a file that arrives during the gap is queued again and flushed by
    // the next ready instead of being sent to a page that is not ready and lost.
    win.webContents.on("did-start-navigation", intake.resetOnNavigation);
    // Supervisor for the page itself: reload after a crash, at most three times a
    // minute so a page that cannot start does not loop.
    let reloads = [];
    win.webContents.on("render-process-gone", (_event, details) => {
      intake.reset();
      if (details?.reason === "clean-exit" || win.isDestroyed()) return;
      reloads = reloads.filter(at => Date.now() - at < 60_000);
      if (reloads.length >= 3) return;
      reloads.push(Date.now());
      setTimeout(() => { if (!win.isDestroyed()) win.webContents.reload(); }, 250);
    });
    const openGameDialogAction = () => openGameDialog({
      win,
      showOpenDialog: (target, options) => dialog.showOpenDialog(target, options),
      openPath: target => openGame(target),
      extensions,
    });
    // Neo Geo Pocket Color boots the user's own Color BIOS, which the app keeps
    // a private copy of. A development build may instead read one from
    // FUTUROPLAYER_NGPC_BIOS. None ships with the app.
    const ngpc = createNgpc({
      file: path.join(app.getPath("userData"), BIOS_FILE_NAME),
      override: app.isPackaged ? null : process.env.FUTUROPLAYER_NGPC_BIOS,
      chooseFile: async () => {
        const result = await dialog.showOpenDialog(win, {
          title: t("Choose your Color BIOS"),
          message: t("Choose your Neo Geo Pocket Color BIOS (65536 bytes). FuturoPlayer keeps a private copy on this computer."),
          properties: ["openFile", "dontAddToRecent"],
        });
        return result.canceled ? null : result.filePaths?.[0] ?? null;
      },
    });
    const chooseBios = async () => {
      const result = await ngpc.choose();
      if (result.ok) {
        await dialog.showMessageBox(win, {
          message: t("Color BIOS saved"),
          detail: t("It is used the next time you open a Neo Geo Pocket Color game."),
        });
      } else if (result.reason === "bad-bios") {
        await dialog.showMessageBox(win, {
          type: "error",
          message: t("That file is not a Color BIOS"),
          detail: t("A Neo Geo Pocket Color BIOS is exactly 65536 bytes."),
        });
      }
    };
    // Export durability: the page's blob download is routed through a native
    // save dialog. The handler must exist before the page can export, so it is
    // installed after the window and before the first load.
    attachDownloads(session.defaultSession, { win });
    // Display preferences: the preload observes #mute/#sharp and this handler
    // reads the stored file once, then writes only on a genuine transition.
    attachPreferenceIpc({
      ipc: ipcMain,
      win,
      file: path.join(app.getPath("userData"), PREFS_FILE_NAME),
    });
    // Quit durability: the preload reports a loaded game from #status, the
    // close hold flushes through a real pagehide, and window-all-closed quits.
    // The notices window keeps the app alive because that event fires only
    // after every window closes. Disposers live for the app lifetime.
    const gameLoaded = createGameLoadedTracker({ win });
    ipcMain.handle("lf:device-battery", async event => {
      if (!isAuthorizedEvent(event, win)) return null;
      try {
        if (process.platform === "linux") {
          const { readdir, readFile } = require("node:fs/promises");
          const base = "/sys/class/power_supply";
          const battery = (await readdir(base)).find(name => /^BAT\d+$/.test(name));
          if (!battery) return null;
          const read = field => readFile(path.join(base, battery, field), "utf8");
          const [capacity, status] = await Promise.all([read("capacity"), read("status")]);
          return { charge: Number(capacity), plugged: /^(Charging|Full|Not charging)$/.test(status.trim()) };
        }
        if (process.platform !== "darwin") return null;
        const { stdout } = await promisify(execFile)("/usr/bin/pmset", ["-g", "batt"], {
          timeout: 2000, maxBuffer: 4096,
        });
        const match = stdout.match(/InternalBattery-\d+[^\n]*?\b(\d{1,3})%/);
        if (!match || Number(match[1]) > 100) return null;
        return { charge: Number(match[1]), plugged: stdout.includes("'AC Power'") };
      } catch {
        return null;
      }
    });
    win.once("closed", () => ipcMain.removeHandler("lf:device-battery"));
    ipcMain.handle("lf:copy-error", (event, text) => {
      if (!isAuthorizedEvent(event, win) || typeof text !== "string" || !text || text.length > 2048) return false;
      clipboard.writeText(text);
      return true;
    });
    win.once("closed", () => ipcMain.removeHandler("lf:copy-error"));
    // The page sends cartridge bytes and never sees or chooses the BIOS path.
    ipcMain.handle("lf:ngpc-package", (event, cart) => {
      if (!isAuthorizedEvent(event, win)) return { ok: false, reason: "no-bios" };
      return ngpc.pack(cart);
    });
    win.once("closed", () => ipcMain.removeHandler("lf:ngpc-package"));
    ipcMain.handle("lf:quit-player", event => {
      if (!isAuthorizedEvent(event, win) || !win.isFocused()) return false;
      app.quit();
      return true;
    });
    win.once("closed", () => ipcMain.removeHandler("lf:quit-player"));
    let savingScreenshot = false;
    ipcMain.handle("lf:save-screenshot", async (event, png) => {
      if (!isAuthorizedEvent(event, win) || !win.isFocused() || !gameLoaded.isGameLoaded() || savingScreenshot) return false;
      savingScreenshot = true;
      try {
        return await saveScreenshot(app.getPath("pictures"), png);
      } catch {
        return false;
      } finally {
        savingScreenshot = false;
      }
    });
    win.once("closed", () => ipcMain.removeHandler("lf:save-screenshot"));
    attachLifecycle(win, { isGameLoaded: gameLoaded.isGameLoaded });
    attachWindowAllClosed(app);
    // One notices window per app lifetime. The preload originates lf:notices
    // from the footer click; main accepts it only from this window's app frame.
    const notices = createNoticesOpener({ BrowserWindow });
    ipcMain.on("lf:notices", event => {
      if (isAuthorizedEvent(event, win)) notices.open();
    });
    // The menu is installed after the window exists (its items act on it) and
    // before the first load. installMenu returns the built fullscreen item
    // (resolved by id, never the template object); attachFullscreen observes
    // the native events from the first transition. Help reuses the same notices
    // opener, so there is one notices window for both entry points.
    // Check for Updates… states the manual update path and opens only the
    // validated desktop releases page; there is no network check.
    const showUpdates = () => showUpdateDialog({
      dialog,
      win,
      shell,
      appVersion: app.getVersion(),
      playerVersion: readPlayerVersion(payloadRoot()),
    });
    let detachFullscreen = null;
    const buildAppMenu = () => {
      detachFullscreen?.();
      const help = buildHelpItems({
        openNotices: () => notices.open(),
        showUpdates,
        showShortcuts: () => sendGameCommand("shortcuts"),
      });
      const installed = installMenu({
        isPackaged: app.isPackaged,
        win,
        fullscreenItem: createFullscreenItem({ win }),
        help,
        openGame: openGameDialogAction,
        chooseBios: extensions.includes(".ngc") ? chooseBios : null,
        game: buildGameItems({ sendCommand: sendGameCommand }),
      });
      gameMenu = installed.menu;
      applyGameMenuState();
      detachFullscreen = attachFullscreen(win, { menuItem: installed.fullscreenItem });
      if (installed.fullscreenItem) installed.fullscreenItem.checked = win.isFullScreen();
    };
    buildAppMenu();
    attachGameMenuIpc();
    ipcMain.on("lf:language", (event, value) => {
      if (!isAuthorizedEvent(event, win) || !["system", "en", "fr", "de", "it", "es"].includes(value)) return;
      const next = value === "system" ? null : value;
      if (next === chosenLanguage) return;
      chosenLanguage = next;
      writeLanguageChoice(languageFile, next);
      setLocale(next ?? language);
      buildAppMenu();
    });
    // Recents: the page requests the list and opens by id through this
    // validated surface. The store is already built; the handlers need the
    // window ref, so they are installed before the first load.
    enrich = createMetadata({
        directory: path.join(app.getPath("userData"), "game-metadata"),
        mediaDirectory: process.env.FUTUROPLAYER_MEDIA_DIRECTORY || path.join(app.getPath("home"), "ES-DE", "downloaded_media"),
        screenScraper: {
          developerId: process.env.FUTUROPLAYER_SCREENSCRAPER_ID,
          developerPassword: process.env.FUTUROPLAYER_SCREENSCRAPER_PASSWORD,
        },
        resize: png => {
          const image = nativeImage.createFromBuffer(png);
          if (image.isEmpty()) return;
          const { height } = image.getSize();
          const thumbnail = height > 720 ? image.resize({ height: 720, quality: "best" }) : image;
          return "data:image/jpeg;base64," + thumbnail.toJPEG(90).toString("base64");
        },
        language: chosenLanguage ?? language.toLowerCase().split(/[-_]/)[0],
    });
    ipcMain.handle("lf:discovery-art", async (event, id, details) => {
      if (!isAuthorizedEvent(event, win)) return null;
      const entry = home.metadataEntry(id);
      if (!entry) return null;
      return enrich.artwork(entry, details === true).catch(() => null);
    });
    // The preview reads a library or recent game by id. The path stays here, so
    // that Play from the preview can still be recorded in recents.
    const previewed = new Map();
    ipcMain.handle("lf:preview-game", async (event, id) => {
      if (!isAuthorizedEvent(event, win)) return null;
      const fs = require("node:fs/promises");
      let game = null;
      const read = async file => {
        if ((await fs.stat(file)).size > 8 * 1024 * 1024) return { ok: false };
        const bytes = await fs.readFile(file);
        const name = require("node:path").basename(file);
        const hash = kind => require("node:crypto").createHash(kind).update(bytes).digest("hex");
        previewed.set(id, { path: file, name, size: bytes.length,
          contentSha256: hash("sha256"), catalogHash: hash("sha1") });
        game = { name, bytes };
        return { ok: true };
      };
      await home.openFile(id, { openPath: read }).catch(() => null);
      if (!game) await recents.open(id, { openPath: read }).catch(() => null);
      return game;
    });
    ipcMain.handle("lf:preview-played", (event, id) => {
      if (!isAuthorizedEvent(event, win) || !previewed.has(id)) return false;
      recents.record(previewed.get(id));
      return true;
    });
    ipcMain.handle("lf:sync-metadata", async (event, id) => {
      if (!isAuthorizedEvent(event, win) || typeof id !== "string") return false;
      const entry = recents.metadataEntries().find(item => item.id === id);
      if (!entry?.contentSha256) return false;
      await enrich([entry], item => {
        if (!win.isDestroyed()) win.webContents.send("lf:recent-metadata", item);
      });
      return true;
    });
    ipcMain.handle("lf:read-preview-clip", async (event, key) => {
      if (!isAuthorizedEvent(event, win) || !recents.metadataEntries().some(item => item.contentSha256 === key)) return;
      return enrich.readClip(key);
    });
    ipcMain.handle("lf:preview-clip", async (event, key, bytes, startup) => {
      if (!isAuthorizedEvent(event, win) || !recents.metadataEntries().some(item => item.contentSha256 === key)) return false;
      return enrich.storeClip(key, bytes, startup === true);
    });
    ipcMain.handle("lf:clear-clips", async event => {
      if (!isAuthorizedEvent(event, win)) return false;
      try {
        await enrich.pruneClips([]);
        return true;
      } catch { return false; }
    });
    win.once("closed", () => {
      ipcMain.removeHandler("lf:discovery-art");
      ipcMain.removeHandler("lf:sync-metadata");
      ipcMain.removeHandler("lf:preview-game");
      ipcMain.removeHandler("lf:preview-played");
      ipcMain.removeHandler("lf:read-preview-clip");
      ipcMain.removeHandler("lf:preview-clip");
      ipcMain.removeHandler("lf:clear-clips");
    });
    void enrich.pruneClips(recents.list().map(item => item.contentSha256)).catch(() => {});
    createRecentsIpc({
      ipc: ipcMain,
      recents,
      enrich,
      getWindow: () => winRef,
      isAuthorizedEvent,
      openPath: openGame,
    });
    // Home: remembered folders, a bounded listing and open-by-id. The directory
    // dialog lives in main; a cancelled dialog returns the roots unchanged.
    // Opening goes through the same intake wrapper, so a game opened from the
    // list is recorded in recents exactly once.
    createHomeIpc({
      ipc: ipcMain,
      home,
      getWindow: () => winRef,
      isAuthorizedEvent,
      showDirectoryDialog: target => openDirectoryDialog({
        win: target,
        showOpenDialog: (window, options) => (window
          ? dialog.showOpenDialog(window, options)
          : dialog.showOpenDialog(options)),
      }),
      openPath: openGame,
    });
    await win.loadURL(INDEX_URL);
    // The intake queue holds this until the preload reports ready; a null path
    // (no file argument) is a plain launch.
    if (commandLinePath) openGame(commandLinePath);
    return null;
  });
}

/**
 * Gate-only single-instance probe: apply the frozen profile paths, ask for the
 * lock, print the boolean and exit with no window and no receipt. The harness
 * runs this against a live instance (same base -> false) and against an unused
 * base (true) to prove the lock is scoped to userData.
 */
function probeSingleInstance() {
  registerScheme();
  applyProfilePaths(app);
  const locked = app.requestSingleInstanceLock();
  process.stdout.write(`LOCK_PROBE ${locked}\n`);
  setTimeout(() => app.exit(0), 50);
}

// Run when this file is the app entry. Neither check alone is sufficient: a
// packaged asar main has `module.parent` set (measured: boot silently skipped),
// while a dev launch via the Electron binary has `require.main` elsewhere. The
// packaged case is keyed on require.main === module; the !module.parent
// fallback is gated on !app.isPackaged so a future loader that nulls
// module.parent inside a packaged app cannot auto-run this module. The gate
// harness (which requires this module and calls run() itself) satisfies
// neither predicate, so it never double-runs.
const isAppEntry = require.main === module || (!app.isPackaged && !module.parent);
if (isAppEntry) {
  run().catch(error => {
    process.stderr.write(`Unable to start FuturoPlayer: ${error?.message ?? error}\n`);
    app.exit(1);
  });
}

module.exports = { run, probeSingleInstance, payloadRoot, INDEX_URL };
