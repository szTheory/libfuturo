// SPDX-License-Identifier: Apache-2.0
// Pure receipt helpers. Every assertion records the observed value, not only a
// pass/fail bit, so a failure can be diagnosed from the receipt alone.
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { CSP } = require("../../../electron/security.cjs");

export const EXPECTED_ELECTRON = "45.8.2";
export const GATE_SENTINEL = "libfuturo-gate-sentinel-v1";
export const WORKER_EXPECTED = Object.freeze({
  url: "app://libfuturo/core-worker.mjs",
  type: "module",
  ready: "ready",
});

export function makeAssertion(id, expected, observed) {
  const status = JSON.stringify(expected) === JSON.stringify(observed) ? "pass" : "fail";
  return { id, status, expected, observed };
}

export function summarize(assertions) {
  let pass = 0;
  let fail = 0;
  for (const assertion of assertions) {
    if (assertion.status === "pass") pass += 1;
    else fail += 1;
  }
  return { pass, fail };
}

export function validateReceipt(receipt) {
  const errors = [];
  if (receipt?.schemaVersion !== 1) errors.push("schemaVersion must be 1");
  if (!Array.isArray(receipt?.assertions)) {
    errors.push("assertions must be an array");
    return { ok: false, errors };
  }
  for (const assertion of receipt.assertions) {
    if (!assertion || typeof assertion.id !== "string" || assertion.id.length === 0) {
      errors.push("every assertion needs a non-empty id");
      continue;
    }
    if (assertion.status !== "pass" && assertion.status !== "fail") {
      errors.push(`assertion ${assertion.id} status must be pass or fail`);
    }
    if (!Object.prototype.hasOwnProperty.call(assertion, "expected")) {
      errors.push(`assertion ${assertion.id} is missing expected`);
    }
    if (!Object.prototype.hasOwnProperty.call(assertion, "observed")) {
      errors.push(`assertion ${assertion.id} is missing observed`);
    }
  }
  const counts = summarize(receipt.assertions);
  if (receipt.summary?.pass !== counts.pass) errors.push("summary.pass does not match assertions");
  if (receipt.summary?.fail !== counts.fail) errors.push("summary.fail does not match assertions");
  return { ok: errors.length === 0, errors };
}

// Wire bytes for the fuses the gate flips and pins. RunAsNode (0) and
// NODE_OPTIONS (2) are disabled, OnlyLoadAppFromAsar (5) is enabled, and
// GrantFileProtocolExtraPrivileges (7) is disabled. CLI-inspect (3) stays
// enabled: the ROADMAP records it as debt (DEL-04), so flipping it would
// contradict a locked decision.
export const FUSE_WIRE_EXPECTED = Object.freeze({ "0": 48, "2": 48, "3": 49, "5": 49, "7": 48 });

// @electron/fuses FuseState wire bytes: 48 disable, 49 enable, 114 removed.
export function decodeFuseState(value) {
  if (value === 48) return "disabled";
  if (value === 49) return "enabled";
  if (value === 114) return "removed";
  return "unknown";
}

function capabilityAssertions(capabilities) {
  const gate = capabilities?.gate ?? {};
  const electron = capabilities?.electron ?? {};
  const mime = name => gate.mimes?.[name] ?? { status: null, type: null };
  const worker = gate.worker ?? {};
  const indexeddb = gate.indexeddb ?? {};
  return [
    makeAssertion("version", { electron: EXPECTED_ELECTRON }, { electron: electron.version ?? null }),
    makeAssertion("origin", "app://libfuturo", capabilities?.origin ?? null),
    makeAssertion("secure-context", true, gate.secureContext ?? null),
    makeAssertion("audio-worklet", true, gate.audioWorklet ?? null),
    makeAssertion("web-locks", true, gate.webLocks ?? null),
    makeAssertion(
      "manifest",
      { status: 200, type: "application/json; charset=utf-8" },
      { status: mime("manifest.json").status ?? null, type: mime("manifest.json").type ?? null },
    ),
    makeAssertion("mjs-mime", "text/javascript; charset=utf-8", gate.mjsMime ?? null),
    makeAssertion("wasm-mime", "application/wasm", gate.wasmMime ?? null),
    makeAssertion(
      "worker",
      WORKER_EXPECTED,
      {
        url: worker.url ?? null,
        type: worker.type ?? null,
        ready: worker.ready ?? null,
      },
    ),
    makeAssertion(
      "add-module",
      { count: 1, error: null },
      { count: gate.addModule?.count ?? null, error: gate.addModule?.error ?? null },
    ),
    makeAssertion("wasm-streaming", true, gate.wasmStreaming ?? null),
    makeAssertion("indexeddb", GATE_SENTINEL, indexeddb.read ?? null),
  ];
}

function cspAssertions(gate) {
  const csp = gate?.csp ?? {};
  const blob = csp.blob ?? {};
  const file = csp.file ?? {};
  const violation = entry => (entry
    ? { effectiveDirective: entry.effectiveDirective ?? null, blockedURI: entry.blockedURI ?? null }
    : null);
  return [
    makeAssertion(
      "page-eval",
      { threw: true, name: "EvalError" },
      { threw: csp.pageEval?.threw ?? null, name: csp.pageEval?.name ?? null },
    ),
    makeAssertion("worker-eval", "EvalError", csp.workerEval?.error ?? null),
    makeAssertion("header-worker", CSP, csp.headerWorker ?? null),
    makeAssertion(
      "blob-worker",
      { replied: false, violation: { effectiveDirective: "worker-src", blockedURI: "blob" } },
      { replied: blob.replied ?? null, violation: violation(blob.violation) },
    ),
    makeAssertion(
      "file-fetch",
      {
        rejected: true,
        errorName: "TypeError",
        violation: { effectiveDirective: "connect-src", blockedURI: "file" },
      },
      {
        rejected: file.rejected ?? null,
        errorName: file.errorName ?? null,
        violation: violation(file.violation),
      },
    ),
    makeAssertion("violation-capture-probe", true, csp.captureProbe?.captured ?? null),
    makeAssertion("player-violations", [], csp.playerViolations ?? null),
  ];
}

function refusalAssertions(gate) {
  const refusals = gate?.refusals ?? {};
  const summarize = entries => {
    const list = Array.isArray(entries) ? entries : [];
    return {
      count: list.length,
      allRefused: list.length > 0 && list.every(entry => entry.status === 404),
      allHaveCsp: list.length > 0 && list.every(entry => entry.csp === CSP),
    };
  };
  return [
    makeAssertion(
      "host-pin",
      { status: 404, csp: CSP },
      { status: refusals.hostPin?.status ?? null, csp: refusals.hostPin?.csp ?? null },
    ),
    makeAssertion("traversal", { count: 7, allRefused: true, allHaveCsp: true }, summarize(refusals.traversal)),
    makeAssertion("symlink", { count: 2, allRefused: true, allHaveCsp: true }, summarize(refusals.symlink)),
    makeAssertion(
      "missing",
      { status: 404, csp: CSP },
      { status: refusals.missing?.status ?? null, csp: refusals.missing?.csp ?? null },
    ),
    makeAssertion(
      "wire-mimes",
      {
        mjs: "text/javascript; charset=utf-8",
        wasm: "application/wasm",
        json: "application/json; charset=utf-8",
      },
      {
        mjs: refusals.mimes?.mjs?.type ?? null,
        wasm: refusals.mimes?.wasm?.type ?? null,
        json: refusals.mimes?.json?.type ?? null,
      },
    ),
  ];
}

// Per-launch path assertions. Each launch gets a distinct id prefix so
// `evaluateReceipt`'s dedup cannot drop the restart/absence path checks: the
// capabilities launch owns `user-data`/`session-data`, launch 2 owns
// `restart-*`, and launch 3 owns `absence-*`.
function pathAssertions(observed, expectedBase, prefix = "") {
  const label = prefix ? `${prefix}-` : "";
  if (!expectedBase) {
    // Fail closed: a caller that omits the profile base must not silently drop
    // the path checks. The expected value is descriptive so the failure is
    // self-explanatory in the receipt.
    return [
      makeAssertion(`${label}user-data`, "an expected profile base", null),
      makeAssertion(`${label}session-data`, "an expected profile base", null),
    ];
  }
  const expectedUserData = path.join(expectedBase, "LibFuturo Desktop");
  const expectedSessionData = path.join(expectedUserData, "session");
  return [
    makeAssertion(`${label}user-data`, expectedUserData, observed?.userData ?? null),
    makeAssertion(`${label}session-data`, expectedSessionData, observed?.sessionData ?? null),
  ];
}

function fuseAssertions(fuseWire) {
  const observedWire = {
    "0": fuseWire?.["0"],
    "2": fuseWire?.["2"],
    "3": fuseWire?.["3"],
    "5": fuseWire?.["5"],
    "7": fuseWire?.["7"],
  };
  return [
    makeAssertion("fuse-wire", FUSE_WIRE_EXPECTED, observedWire),
    makeAssertion("fuse-node-options", "disabled", decodeFuseState(fuseWire?.["2"])),
  ];
}

const EMPTY_COPY = "No game loaded. Choose a .nes, .a78 or .bin file to play.";
const ROM_EXTENSION = /\.(?:nes|a78|bin)\b/i;
const PATH_SEPARATOR = /[\\/]/;

// WIN-07 lifecycle constants. The payload is pinned, so the manifest version is
// asserted literally; a payload bump must update this deliberately.
const PLAYER_VERSION = "0.6.1";
// The shell version is app.getVersion() (package.json). Until the packaging
// phase stamps a real version it is this recorded placeholder. Accept either a
// real semver or the known placeholder so a stale value is explicit, never a
// silent pass.
const SHELL_VERSION_PLACEHOLDER = "0.0.0";
const isShellVersionRealOrPlaceholder = value =>
  typeof value === "string" &&
  (value === SHELL_VERSION_PLACEHOLDER || /^\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?$/.test(value));
const NOTICES_URL = "app://libfuturo/NOTICE.md";
const NOTICES_TITLE = "FuturoPlayer Licence Notices";
const NOTICES_FIRST_LINE = "# LibFuturo browser player licence notices";
const RELEASES_URL = "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=true";
// The reject table, mirrored by the gate's own list. A validator change that
// accepts any of these must fail here.
const RELEASE_REJECT_URLS = [
  "http://github.com/szTheory/libfuturo/releases",
  "https://github.com.evil/szTheory/libfuturo/releases",
  "https://user:pass@github.com/szTheory/libfuturo/releases",
  "https://github.com:8443/szTheory/libfuturo/releases",
  "https://github.com/szTheory/libfuturo/releases/latest",
  "https://github.com/szTheory/libfuturo/releases/latest/",
  "https://github.com/szTheory/libfuturo/releases/latestx",
  "https://github.com/szTheory/libfuturo/releases-evil",
  "https://github.com/szTheory/libfuturo/releasesXYZ",
  "https://github.com/szTheory/libfuturo/releases%2Flatest",
  "https://github.com/szTheory/libfuturo/releases",
  "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=false",
  "javascript:alert(1)",
  "file:///etc/hosts",
  "not a url",
];

function normalizeColor(value) {
  return typeof value === "string" ? value.trim().toLowerCase() : null;
}

function rectOf(value) {
  return value && Number.isFinite(value.x)
    ? { x: value.x, y: value.y, width: value.width, height: value.height }
    : null;
}

// A bounds assertion must fail when either side is missing. `makeAssertion`
// compares with JSON.stringify, so a null-vs-null pair would otherwise pass
// vacuously; `boundsPresent` is true only when both rects were observed.
function boundsAssertion(id, expectedValue, observedValue, extraExpected = {}, extraObserved = {}) {
  const expectedRect = rectOf(expectedValue);
  const observedRect = rectOf(observedValue);
  return makeAssertion(
    id,
    { boundsPresent: true, bounds: expectedRect, ...extraExpected },
    { boundsPresent: expectedRect !== null && observedRect !== null, bounds: observedRect, ...extraObserved },
  );
}

// Packaged-visible menu hygiene. Roles are compared as exact strings against the
// built menu; role-expanded defaults (e.g. editMenu's CmdOrCtrl+Z/X) are read
// from the built menu, never assumed. Electron lowercases role names on built
// items ("appMenu" becomes "appmenu"), so comparisons are case-insensitive.
const FORBIDDEN_MENU_ROLES = new Set([
  "reload", "forcereload", "toggledevtools", "resetzoom", "zoomin", "zoomout",
  "recentdocuments", "viewmenu",
]);
// Accelerators are compared as exact strings after normalizing the CmdOrCtrl
// alias, because a built role item reports "CommandOrControl+R" while a template
// literal may say "CmdOrCtrl+R". Gameplay keys are compared separately.
const FORBIDDEN_ACCELERATORS = new Set([
  "commandorcontrol+r", "shift+commandorcontrol+r", "alt+command+i",
  "commandorcontrol+0", "commandorcontrol+plus", "commandorcontrol+-",
  "commandorcontrol+f", "commandorcontrol+p",
]);
// Gameplay keys are page keydown listeners. Only a modifier-free base key on a
// shell-owned item would collide; the mandated editMenu CmdOrCtrl+Z/X expansion
// carries a modifier and is not a collision.
const GAMEPLAY_BASE_KEYS = new Set([
  "P", "LEFT", "RIGHT", "UP", "DOWN", "Z", "X", "ENTER", "RETURN", "SHIFT", "SPACE",
]);
const SETTINGS_LABEL = /settings|open recent/i;
// Item ids are duplicated here as literals so this module stays importable in
// plain Node (menu.cjs requires Electron at load time).
const FULLSCREEN_ITEM_ID = "view-toggle-fullscreen";
const RELOAD_ITEM_ID = "view-reload-player";
const OPEN_GAME_ITEM_ID = "file-open-game";

function normalizeAccelerator(value) {
  if (typeof value !== "string") return null;
  return value.replace(/CmdOrCtrl/gi, "CommandOrControl").toLowerCase();
}

// Shortcut hygiene shared by the window and fullscreen built-menu assertions,
// so the two copies cannot drift.
function forbiddenAccelerators(items) {
  return items
    .filter(item => FORBIDDEN_ACCELERATORS.has(normalizeAccelerator(item.accelerator)))
    .map(item => item.accelerator);
}

function gameplayViolations(items) {
  return items
    .filter(item => {
      const accelerator = item.accelerator;
      if (typeof accelerator !== "string" || accelerator.length === 0) return false;
      // Role-expanded accelerators all carry a modifier ("CommandOrControl+Z"),
      // so the "+" check skips them; a bare base key on any shell item collides
      // with a page gameplay listener.
      if (accelerator.includes("+")) return false;
      return GAMEPLAY_BASE_KEYS.has(accelerator.toUpperCase());
    })
    .map(item => ({ id: item.id, accelerator: item.accelerator }));
}

function flattenMenu(menuTopLevel) {
  const out = [];
  for (const top of Array.isArray(menuTopLevel) ? menuTopLevel : []) {
    if (!top || typeof top !== "object") continue;
    out.push(top);
    for (const child of Array.isArray(top.submenu) ? top.submenu : []) {
      if (child && typeof child === "object") out.push(child);
    }
  }
  return out;
}

function forbiddenMenuRoles(items) {
  return items
    .map(item => item.role)
    .filter(role => typeof role === "string" && FORBIDDEN_MENU_ROLES.has(role.toLowerCase()));
}

// The built Help submenu, read from the dumped top level. A missing Help entry
// yields empty lists, so window-help fails rather than passing vacuously.
function helpSubmenu(topLevel) {
  const top = topLevel.find(entry => entry?.label === "Help");
  return Array.isArray(top?.submenu) ? top.submenu : [];
}

function menuAssertions(observed) {
  const menu = observed?.menu ?? {};
  const topLevel = Array.isArray(menu.topLevel) ? menu.topLevel : [];
  const items = flattenMenu(topLevel);
  const names = topLevel.map(entry => (
    typeof entry?.role === "string" && entry.role.toLowerCase() === "appmenu"
      ? "appMenu"
      : entry?.label ?? null
  ));
  const forbiddenRoles = forbiddenMenuRoles(items);
  const forbiddenLabels = items
    .map(item => item.label)
    .filter(label => typeof label === "string" && SETTINGS_LABEL.test(label));
  const badAccelerators = forbiddenAccelerators(items);
  const badGameplayKeys = gameplayViolations(items);
  const reload = menu.reload ?? {};
  const loadsBefore = Number.isFinite(reload.loadsBefore) ? reload.loadsBefore : null;
  const loadsAfter = Number.isFinite(reload.loadsAfter) ? reload.loadsAfter : null;
  const help = helpSubmenu(topLevel);
  const fileTop = topLevel.find(entry => entry?.label === "File");
  const fileItems = Array.isArray(fileTop?.submenu) ? fileTop.submenu : [];
  const fileHasOpenGame = fileItems.some(item => item?.id === OPEN_GAME_ITEM_ID);
  return [
    makeAssertion(
      "window-menu",
      {
        topLevel: ["appMenu", "File", "Edit", "View", "Window", "Help"],
        forbiddenRoles: [],
        forbiddenLabels: [],
        fileHasOpenGame: true,
      },
      { topLevel: names, forbiddenRoles, forbiddenLabels, fileHasOpenGame },
    ),
    makeAssertion(
      "window-help",
      { labels: ["Check for Updates…", "Licence Notices"], accelerators: [null, null] },
      {
        labels: help.map(item => item.label ?? null),
        accelerators: help.map(item => item.accelerator ?? null),
      },
    ),
    makeAssertion(
      "window-menu-accelerators",
      { menuNonEmpty: true, forbiddenRoles: [], forbiddenAccelerators: [], gameplayViolations: [] },
      {
        menuNonEmpty: items.length > 0,
        forbiddenRoles,
        forbiddenAccelerators: badAccelerators,
        gameplayViolations: badGameplayKeys,
      },
    ),
    makeAssertion(
      "window-reload",
      { accelerator: null, loadDelta: 1 },
      {
        accelerator: reload.accelerator ?? null,
        loadDelta: loadsBefore === null || loadsAfter === null ? null : loadsAfter - loadsBefore,
      },
    ),
  ];
}

// The same shortcut-hygiene checks as window-menu-accelerators, run over the
// fullscreen stage's own built-menu dump. It proves the built fullscreen item
// carries the platform accelerator and the Reload Player item carries none.
function fullscreenMenuAssertions(observed) {
  const fullscreen = observed?.fullscreen ?? {};
  const topLevel = Array.isArray(fullscreen.menu?.topLevel) ? fullscreen.menu.topLevel : [];
  const items = flattenMenu(topLevel);
  const forbiddenRoles = forbiddenMenuRoles(items);
  const badAccelerators = forbiddenAccelerators(items);
  const badGameplayKeys = gameplayViolations(items);
  const findItem = id => items.find(item => item.id === id) ?? null;
  return [
    makeAssertion(
      "window-fullscreen-menu-accelerators",
      {
        menuNonEmpty: true,
        forbiddenRoles: [],
        forbiddenAccelerators: [],
        gameplayViolations: [],
        fullscreenAccelerator: process.platform === "darwin" ? "Control+Command+F" : "F11",
        reloadAccelerator: null,
        builtInstanceLinked: true,
      },
      {
        menuNonEmpty: items.length > 0,
        forbiddenRoles,
        forbiddenAccelerators: badAccelerators,
        gameplayViolations: badGameplayKeys,
        fullscreenAccelerator: findItem(FULLSCREEN_ITEM_ID)?.accelerator ?? null,
        reloadAccelerator: findItem(RELOAD_ITEM_ID)?.accelerator ?? null,
        builtInstanceLinked: fullscreen.builtInstanceLinked ?? null,
      },
    ),
  ];
}

function screenRectEqualsViewport(screenRect, viewport) {
  return Boolean(
    screenRect &&
    viewport &&
    Number.isFinite(screenRect.width) &&
    Number.isFinite(screenRect.height) &&
    screenRect.width === viewport.width &&
    screenRect.height === viewport.height,
  );
}

function fullscreenAssertions(observed) {
  const fullscreen = observed?.fullscreen ?? {};
  return [
    makeAssertion(
      "window-fullscreen",
      {
        entered: true,
        isFullScreen: true,
        onlyScreenVisible: ["screen"],
        screenRectEqualsViewport: true,
        documentFullscreenElement: false,
        classPresent: true,
        menuChecked: true,
      },
      {
        entered: fullscreen.entered ?? null,
        isFullScreen: fullscreen.isFullScreen ?? null,
        onlyScreenVisible: fullscreen.visibleChildren ?? null,
        screenRectEqualsViewport: screenRectEqualsViewport(fullscreen.screenRect, fullscreen.viewport),
        documentFullscreenElement: fullscreen.documentFullscreenElement ?? null,
        classPresent: fullscreen.classPresent ?? null,
        menuChecked: fullscreen.checkedAfterEnter ?? null,
      },
    ),
    makeAssertion(
      "window-click-interception",
      { requestFullscreenCalls: 0, nativeEntered: true, activeElementId: "screen" },
      {
        requestFullscreenCalls: fullscreen.requestFullscreenCalls ?? null,
        nativeEntered: fullscreen.entered ?? null,
        activeElementId: fullscreen.activeElementId ?? null,
      },
    ),
    makeAssertion(
      "window-menu-sync",
      { checkedAfterEnter: true, checkedAfterReload: true, checkedAfterExit: false },
      {
        checkedAfterEnter: fullscreen.checkedAfterEnter ?? null,
        checkedAfterReload: fullscreen.checkedAfterReload ?? null,
        checkedAfterExit: fullscreen.checkedAfterExit ?? null,
      },
    ),
    makeAssertion(
      "window-reload-fullscreen",
      { reloaded: true, classPresent: true, menuChecked: true },
      {
        reloaded: fullscreen.reloaded ?? null,
        classPresent: fullscreen.classAfterReload ?? null,
        menuChecked: fullscreen.checkedAfterReload ?? null,
      },
    ),
    makeAssertion(
      "window-escape",
      { escapes: 1, isFullScreen: false, classAfterExit: false, menuChecked: false },
      {
        escapes: fullscreen.escapes ?? null,
        isFullScreen: fullscreen.isFullScreenAfterExit ?? null,
        classAfterExit: fullscreen.classAfterExit ?? null,
        menuChecked: fullscreen.checkedAfterExit ?? null,
      },
    ),
    makeAssertion(
      "window-console",
      { probeCaptured: true, problems: [] },
      {
        probeCaptured: fullscreen.consoleProbeCaptured ?? null,
        problems: fullscreen.console ?? null,
      },
    ),
    ...fullscreenMenuAssertions(observed),
  ];
}

function windowAssertions(observed) {
  const prefs = observed?.sandboxPrefs ?? {};
  const caps = observed?.preloadCaps ?? {};
  const globals = observed?.pageGlobals ?? {};
  const title = observed?.title ?? {};
  const permissions = observed?.permissions ?? {};
  const windowOpen = observed?.windowOpen ?? {};

  const titleAfter = typeof title.after === "string" ? title.after : null;
  const bodyAfter = typeof title.bodyAfter === "string" ? title.bodyAfter : null;
  const fixtureBase = typeof title.fixtureBase === "string" ? title.fixtureBase : null;
  const titleClean = titleAfter !== null &&
    !PATH_SEPARATOR.test(titleAfter) &&
    !ROM_EXTENSION.test(titleAfter) &&
    !(fixtureBase && titleAfter.includes(fixtureBase));
  const bodyClean = bodyAfter !== null &&
    !PATH_SEPARATOR.test(bodyAfter) &&
    !(fixtureBase && bodyAfter.includes(fixtureBase));

  return [
    makeAssertion(
      "window-sandbox",
      {
        sandboxed: true,
        contextIsolated: true,
        nodeIntegration: false,
        webSecurity: true,
        webviewTag: false,
        buffer: "undefined",
        setImmediate: "undefined",
      },
      {
        sandboxed: caps.sandboxed ?? null,
        contextIsolated: caps.contextIsolated ?? null,
        nodeIntegration: prefs.nodeIntegration ?? null,
        webSecurity: prefs.webSecurity ?? null,
        webviewTag: prefs.webviewTag ?? null,
        buffer: caps.buffer ?? null,
        setImmediate: caps.setImmediate ?? null,
      },
    ),
    makeAssertion(
      "window-page-globals",
      { require: "undefined", process: "undefined", module: "undefined", exports: "undefined" },
      {
        require: globals.require ?? null,
        process: globals.process ?? null,
        module: globals.module ?? null,
        exports: globals.exports ?? null,
      },
    ),
    makeAssertion(
      "window-navigation",
      {
        originBefore: "app://libfuturo",
        originAfter: "app://libfuturo",
        willNavigate: ["https://example.org/nav"],
      },
      {
        originBefore: observed?.originBefore ?? null,
        originAfter: observed?.originAfter ?? null,
        willNavigate: observed?.willNavigate ?? null,
      },
    ),
    makeAssertion(
      "window-open",
      { returnedNull: true, handled: ["https://example.com/"] },
      {
        returnedNull: windowOpen.returnedNull ?? null,
        handled: windowOpen.handled ?? null,
      },
    ),
    makeAssertion(
      "window-permissions",
      { notification: "denied", fullscreenAllowed: true, notificationsAllowed: false },
      {
        notification: observed?.notification ?? null,
        fullscreenAllowed: permissions.fullscreenAllowed ?? null,
        notificationsAllowed: permissions.notificationsAllowed ?? null,
      },
    ),
    makeAssertion(
      "window-external",
      { handled: ["https://example.org/nav"] },
      { handled: observed?.navigationHandoff ?? null },
    ),
    boundsAssertion(
      "window-default-bounds",
      observed?.defaultBounds,
      observed?.normalBounds,
      { minSize: [960, 600] },
      { minSize: observed?.minSize ?? null },
    ),
    makeAssertion(
      "window-background",
      normalizeColor(observed?.expectedBackground),
      normalizeColor(observed?.backgroundColor),
    ),
    makeAssertion(
      "window-show",
      { readyToShow: true, visible: true },
      { readyToShow: observed?.readyToShow ?? null, visible: observed?.visible ?? null },
    ),
    makeAssertion(
      "window-title",
      {
        before: "LibFuturo Player",
        after: "LibFuturo NES Player",
        lastIpcEqualsWindow: true,
        includesNeutral: true,
        titleClean: true,
        bodyClean: true,
      },
      {
        before: title.before ?? null,
        after: title.after ?? null,
        lastIpcEqualsWindow: title.lastIpcEqualsWindow ?? null,
        includesNeutral: title.includesNeutral ?? null,
        titleClean,
        bodyClean,
      },
    ),
    makeAssertion(
      "window-empty-copy",
      { status: EMPTY_COPY, inIndex: true },
      { status: observed?.status ?? null, inIndex: observed?.copyInIndex ?? null },
    ),
    makeAssertion("window-recent-documents", [], observed?.recentDocuments ?? null),
    boundsAssertion("window-bounds-save", observed?.boundsSave?.normal, observed?.boundsSave?.saved),
    boundsAssertion("window-bounds-restore", observed?.boundsRestore?.saved, observed?.boundsRestore?.observed),
    boundsAssertion(
      "window-bounds-offscreen",
      observed?.boundsOffscreen?.expected,
      observed?.boundsOffscreen?.observed,
    ),
    ...menuAssertions(observed),
    ...fullscreenAssertions(observed),
  ];
}

/** Evaluate the raw window receipt into pass/fail assertions plus evidence. */
export function evaluateWindowReceipt({
  window: observed,
  fuseWire,
  electron = null,
  userData = null,
  sessionData = null,
} = {}) {
  const assertions = windowAssertions(observed ?? {});
  return {
    schemaVersion: 1,
    stage: "window",
    electron,
    userData,
    sessionData,
    fuseWire: fuseWire ?? null,
    window: observed ?? null,
    assertions,
    summary: summarize(assertions),
  };
}

// Intake rejection rows (OPEN-06). Each row must report its reason enum and the
// matching reason copy, change no title, inject nothing and leave the current
// game advancing. A directory, device or oversized file whose supported
// extension should reach not-file/too-large must fail if it reports unsupported.
const INTAKE_COPY = Object.freeze({
  "not-file": "That is not a game file. Choose a file, not a folder or device.",
  "too-large": "That game file is too large to open (over 64 MiB).",
  unsupported: "That file type is not a game file. Choose a .nes, .a78 or .bin file.",
});

function rejectionAssertions(rejects) {
  const rows = rejects?.rows ?? {};
  const observed = key => rows[key] ?? {};
  const ringIncreased = row => Number.isInteger(row.ringBefore) &&
    Number.isInteger(row.ringAfter) &&
    row.ringAfter > row.ringBefore;
  const rejectAssertion = (id, key, expectedReason) => {
    const row = observed(key);
    return makeAssertion(
      id,
      {
        reason: expectedReason,
        copy: INTAKE_COPY[expectedReason],
        titleUnchanged: true,
        injections: 0,
        ringIncreased: true,
      },
      {
        reason: row.reason ?? null,
        copy: row.status ?? null,
        titleUnchanged: row.titleUnchanged ?? null,
        injections: row.injections ?? null,
        ringIncreased: ringIncreased(row),
      },
    );
  };
  const keys = ["directory", "device", "tooLarge", "unsupported"];
  return [
    rejectAssertion("intake-reject-directory", "directory", "not-file"),
    rejectAssertion("intake-reject-device", "device", "not-file"),
    rejectAssertion("intake-reject-too-large", "tooLarge", "too-large"),
    rejectAssertion("intake-reject-unsupported", "unsupported", "unsupported"),
    makeAssertion(
      "intake-no-native-dialog",
      { showMessageBox: 0, showErrorBox: 0 },
      {
        showMessageBox: rejects?.nativeDialogs?.showMessageBox ?? null,
        showErrorBox: rejects?.nativeDialogs?.showErrorBox ?? null,
      },
    ),
    makeAssertion(
      "intake-game-untouched",
      {
        titleUnchanged: { directory: true, device: true, tooLarge: true, unsupported: true },
        ringIncreased: { directory: true, device: true, tooLarge: true, unsupported: true },
      },
      {
        titleUnchanged: Object.fromEntries(
          keys.map(key => [key, observed(key).titleUnchanged ?? null]),
        ),
        ringIncreased: Object.fromEntries(
          keys.map(key => [key, ringIncreased(observed(key))]),
        ),
      },
    ),
  ];
}

/**
 * Evaluate the hidden open receipt (OPEN-01): the built File submenu, the stub
 * dialog options, the page's own load through the injected File, and the empty
 * recent-documents list. Later tasks extend the same stage with the .bin
 * prompt, cancel and the rejection dwell.
 */
export function evaluateOpenReceipt({
  open,
  sources = null,
  electron = null,
  userData = null,
  sessionData = null,
} = {}) {
  const observed = open ?? {};
  const menu = observed.menu ?? {};
  const topLevel = Array.isArray(menu.topLevel) ? menu.topLevel : [];
  const fileTop = topLevel.find(entry => entry?.label === "File") ?? null;
  const fileItems = Array.isArray(fileTop?.submenu) ? fileTop.submenu : [];
  const openItem = fileItems.find(item => item?.id === OPEN_GAME_ITEM_ID) ?? null;
  const openRecent = fileItems
    .map(item => item?.label)
    .filter(label => typeof label === "string" && /open recent/i.test(label));
  const calls = Array.isArray(observed.dialogCalls) ? observed.dialogCalls : [];
  const firstCall = calls[0] ?? {};
  const filters = Array.isArray(firstCall.filters) ? firstCall.filters : [];
  const extensions = Array.isArray(filters[0]?.extensions) ? filters[0].extensions : null;
  const properties = Array.isArray(firstCall.properties) ? firstCall.properties : null;
  const payloads = Array.isArray(observed.payloads) ? observed.payloads : [];
  // The first accepted payload is the fixture; the later .bin step sends its own.
  const firstPayload = payloads[0] ?? {};
  const fixtureBase = observed.fixtureBase ?? null;

  // Rejection dwell: a stable shell copy at all three samples, aria-live off
  // during the dwell, the page's previous text/role/aria-live restored after
  // it, the game still advancing, and the close-hold state never flipped.
  const dwell = observed.dwell ?? {};
  const samples = Array.isArray(dwell.samples) ? dwell.samples : [];
  const copyText = samples[0]?.text ?? null;
  const copyStable = samples.length === 3 &&
    typeof copyText === "string" &&
    copyText !== (dwell.statusBefore ?? null) &&
    samples.every(sample => sample && sample.text === copyText);
  const restoredText = typeof dwell.statusBefore === "string" &&
    dwell.restored?.text === dwell.statusBefore;
  const ringIncreased = Number.isInteger(dwell.ringBefore) &&
    Number.isInteger(dwell.ringAfter) &&
    dwell.ringAfter > dwell.ringBefore;
  const gameLoadedFlipped = Array.isArray(dwell.gameLoadedMessages) &&
    dwell.gameLoadedMessages.includes(false);

  const assertions = [
    makeAssertion(
      "open-menu",
      {
        openGame: true,
        label: "Open Game…",
        accelerator: "commandorcontrol+o",
        openRecent: [],
      },
      {
        openGame: openItem !== null,
        label: openItem?.label ?? null,
        accelerator: normalizeAccelerator(openItem?.accelerator),
        openRecent,
      },
    ),
    makeAssertion(
      "open-dialog",
      {
        calls: 3,
        extensions: ["nes", "a78", "bin"],
        properties: ["openFile", "dontAddToRecent"],
        multiSelections: false,
      },
      {
        calls: calls.length,
        extensions,
        properties,
        multiSelections: Array.isArray(properties) ? properties.includes("multiSelections") : null,
      },
    ),
    makeAssertion(
      "open-dialog-load",
      {
        title: "LibFuturo NES Player",
        origin: "app://libfuturo",
        willNavigate: [],
        injectedName: fixtureBase,
        payloadKeys: ["bytes", "name"],
        payloadName: fixtureBase,
      },
      {
        title: observed.documentTitle ?? null,
        origin: observed.origin ?? null,
        willNavigate: observed.willNavigate ?? null,
        injectedName: firstPayload.name ?? null,
        payloadKeys: firstPayload.keys ?? null,
        payloadName: firstPayload.name ?? null,
      },
    ),
    makeAssertion(
      "open-bin-prompt",
      {
        pendingVisible: true,
        actions: ["ntsc", "pal", "cancel"],
        statusUnchanged: true,
        nativeDialogs: 0,
      },
      {
        pendingVisible: observed.bin?.pendingVisible ?? null,
        actions: observed.bin?.actions ?? null,
        statusUnchanged: observed.bin?.statusUnchanged ?? null,
        nativeDialogs: observed.bin?.nativeDialogs ?? null,
      },
    ),
    makeAssertion(
      "open-cancel",
      {
        statusUnchanged: true,
        filesUnchanged: true,
        pendingUnchanged: true,
        titleUnchanged: true,
        openGameSent: 0,
      },
      {
        statusUnchanged: observed.cancel?.statusUnchanged ?? null,
        filesUnchanged: observed.cancel?.filesUnchanged ?? null,
        pendingUnchanged: observed.cancel?.pendingUnchanged ?? null,
        titleUnchanged: observed.cancel?.titleUnchanged ?? null,
        openGameSent: observed.cancel?.openGameSent ?? null,
      },
    ),
    makeAssertion(
      "intake-status-dwell",
      {
        reason: "not-file",
        copyStable: true,
        roles: ["alert", "alert", "alert"],
        live: ["off", "off", "off"],
        restoredText: true,
        restoredRole: "status",
        restoredLive: "polite",
        ringIncreased: true,
        gameLoadedFlipped: false,
        nativeDialogs: 0,
      },
      {
        reason: dwell.reason ?? null,
        copyStable,
        roles: samples.map(sample => sample?.role ?? null),
        live: samples.map(sample => sample?.live ?? null),
        restoredText,
        restoredRole: dwell.restored?.role ?? null,
        restoredLive: dwell.restored?.live ?? null,
        ringIncreased,
        gameLoadedFlipped,
        nativeDialogs: dwell.nativeDialogs ?? null,
      },
    ),
    // Two rejections inside one dwell (WR-03): the second gets its own full
    // dwell (a stale first timer must not clear it early) and the status
    // restores after it, which also proves the second observer disconnected.
    makeAssertion(
      "intake-status-dwell-rapid",
      { heldAt1600: true, restored: true },
      {
        heldAt1600: dwell.rapid?.heldAt1600 ?? null,
        restored: dwell.rapid?.restored ?? null,
      },
    ),
    // Drag and drop (OPEN-05). The overlay copy is static; the drop never
    // navigates and a bounded rejection leaves the current game advancing.
    makeAssertion(
      "drag-over",
      { attribute: true, overlayContains: true },
      {
        attribute: observed.drag?.over?.attribute ?? null,
        overlayContains: typeof observed.drag?.over?.overlay === "string" &&
          observed.drag.over.overlay.includes("Drop a game file to play"),
      },
    ),
    makeAssertion(
      "drop-load",
      {
        overPrevented: true,
        dropPrevented: true,
        title: "LibFuturo NES Player",
        willNavigate: [],
      },
      {
        overPrevented: observed.drag?.over?.prevented ?? null,
        dropPrevented: observed.drag?.drop?.prevented ?? null,
        title: observed.drag?.drop?.title ?? null,
        willNavigate: observed.willNavigate ?? null,
      },
    ),
    makeAssertion(
      "drop-no-navigation",
      { origin: "app://libfuturo" },
      { origin: observed.drag?.origin ?? null },
    ),
    makeAssertion(
      "drop-bin-prompt",
      { pendingVisible: true, statusUnchanged: true },
      {
        pendingVisible: observed.drag?.bin?.pendingVisible ?? null,
        statusUnchanged: observed.drag?.bin?.statusUnchanged ?? null,
      },
    ),
    makeAssertion(
      "drop-too-large",
      {
        copy: "That game file is too large to open (over 64 MiB).",
        titleUnchanged: true,
        ringIncreased: true,
      },
      {
        copy: observed.drag?.tooLarge?.copy ?? null,
        titleUnchanged: observed.drag?.tooLarge?.titleUnchanged ?? null,
        ringIncreased: Number.isInteger(observed.drag?.tooLarge?.ringBefore) &&
          Number.isInteger(observed.drag?.tooLarge?.ringAfter) &&
          observed.drag.tooLarge.ringAfter > observed.drag.tooLarge.ringBefore,
      },
    ),
    makeAssertion(
      "drop-unsupported",
      { copy: "That file type is not a game file. Choose a .nes, .a78 or .bin file." },
      { copy: observed.drag?.unsupported?.copy ?? null },
    ),
    // Rejections on real filesystem objects, rapid last-wins and path privacy
    // (OPEN-06 and success criteria 1, 4 and 5). The static source claims are
    // folded into the same receipt so the runtime and static facts fail together.
    ...rejectionAssertions(observed.rejects),
    makeAssertion(
      "intake-last-wins",
      {
        title: "LibFuturo Atari 7800 Player",
        windowCount: 1,
        origin: "app://libfuturo",
      },
      {
        title: observed.lastWins?.title ?? null,
        windowCount: observed.lastWins?.windowCount ?? null,
        origin: observed.lastWins?.origin ?? null,
      },
    ),
    makeAssertion(
      "path-privacy",
      {
        bodyClean: true,
        titleClean: true,
        windowTitleClean: true,
        payloadKeys: ["name", "bytes"],
        injectedName: fixtureBase,
      },
      (() => {
        const privacy = observed.privacy ?? {};
        const dir = typeof privacy.fixtureDir === "string" ? privacy.fixtureDir : null;
        const full = typeof privacy.fullPath === "string" ? privacy.fullPath : null;
        const leaks = value => dir !== null && full !== null &&
          (value.includes(dir) || value.includes(full));
        return {
          bodyClean: typeof privacy.body === "string" && !leaks(privacy.body),
          titleClean: typeof privacy.documentTitle === "string" && !leaks(privacy.documentTitle),
          windowTitleClean: typeof privacy.windowTitle === "string" && !leaks(privacy.windowTitle),
          payloadKeys: privacy.payloadKeys ?? null,
          injectedName: privacy.payloadName ?? null,
        };
      })(),
    ),
    makeAssertion(
      "sources",
      {
        intakeHasElectronImport: false,
        preloadHasWorkerSignal: false,
        mainHasGlobalShortcut: false,
        mainHasRecentDocument: false,
      },
      {
        intakeHasElectronImport: sources?.intakeHasElectronImport ?? null,
        preloadHasWorkerSignal: sources?.preloadHasWorkerSignal ?? null,
        mainHasGlobalShortcut: sources?.mainHasGlobalShortcut ?? null,
        mainHasRecentDocument: sources?.mainHasRecentDocument ?? null,
      },
    ),
    makeAssertion("open-recent-documents", [], observed.recentDocuments ?? null),
  ];

  // Receipts are meant to be portable evidence: keep the fixture basenames and
  // the boolean privacy results, but never persist the absolute fixture
  // directory or full path from this checkout.
  const persistedOpen = {
    ...observed,
    fixtureDir: undefined,
    privacy: observed.privacy
      ? { ...observed.privacy, fixtureDir: undefined, fullPath: undefined }
      : observed.privacy,
  };

  return {
    schemaVersion: 1,
    stage: "open",
    electron,
    userData,
    sessionData,
    sources: sources ?? null,
    open: persistedOpen,
    assertions,
    summary: summarize(assertions),
  };
}

/**
 * Evaluate the hidden launch receipt (OPEN-02/OPEN-03): open-file registered
 * before ready with a last-wins pre-ready queue, a post-ready open-file that
 * loads immediately, and a real second process that fails the lock, forwards
 * its file through additionalData, focuses once and never opens a window.
 */
export function evaluateLaunchReceipt({
  launch,
  electron = null,
  userData = null,
  sessionData = null,
} = {}) {
  const observed = launch ?? {};
  const openFile = observed.openFile ?? {};
  const afterReady = observed.afterReady ?? {};
  const secondInstance = observed.secondInstance ?? {};
  const secondExit = observed.secondExit ?? {};
  const marker = secondExit.marker ?? {};

  const assertions = [
    makeAssertion(
      "open-file-queue",
      {
        preventDefaultCalled: true,
        queuedBeforeReady: true,
        loadsBeforeReady: 1,
        preReadyTitle: "LibFuturo Atari 7800 Player",
      },
      {
        preventDefaultCalled: openFile.preventDefaultCalled ?? null,
        queuedBeforeReady: openFile.queuedBeforeReady ?? null,
        loadsBeforeReady: openFile.loadsBeforeReady ?? null,
        preReadyTitle: observed.preReadyTitle ?? null,
      },
    ),
    makeAssertion(
      "open-file-after-ready",
      { loads: 1, windowCount: 1 },
      { loads: afterReady.loads ?? null, windowCount: afterReady.windowCount ?? null },
    ),
    makeAssertion(
      "second-instance",
      {
        exitCode: 0,
        lock: false,
        ready: false,
        file: true,
        events: 1,
        forwardedBasename: "input.nes",
      },
      {
        exitCode: Number.isInteger(secondExit.code) ? secondExit.code : null,
        lock: marker.lock ?? null,
        ready: marker.ready ?? null,
        file: marker.file ?? null,
        events: secondInstance.events ?? null,
        forwardedBasename: secondInstance.forwardedBasename ?? null,
      },
    ),
    makeAssertion(
      "second-instance-no-window",
      { windows: 0, ready: false },
      {
        windows: marker.windows ?? null,
        ready: marker.ready ?? null,
      },
    ),
    makeAssertion(
      "second-instance-focus",
      { focusCount: 1 },
      { focusCount: secondInstance.focusCount ?? null },
    ),
  ];

  return {
    schemaVersion: 1,
    stage: "launch",
    electron,
    userData,
    sessionData,
    launch: observed,
    assertions,
    summary: summarize(assertions),
  };
}

/**
 * Evaluate the hidden argv receipt (OPEN-04): the production parser opens a
 * command-line file, the --gate switch is filtered, and a path containing a
 * space stays one argv element.
 */
export function evaluateArgvReceipt({
  argv,
  kind = "argv-file",
  expectedBasename = "input.nes",
  electron = null,
  userData = null,
  sessionData = null,
} = {}) {
  const observed = argv ?? {};
  const assertions = [
    makeAssertion(
      kind,
      {
        defaultApp: false,
        gateFiltered: true,
        basename: expectedBasename,
        title: "LibFuturo NES Player",
        windowCount: 1,
        origin: "app://libfuturo",
      },
      {
        defaultApp: observed.defaultApp ?? null,
        gateFiltered: observed.gateFiltered ?? null,
        basename: observed.parsedBasename ?? null,
        title: observed.title ?? null,
        windowCount: observed.windowCount ?? null,
        origin: observed.origin ?? null,
      },
    ),
  ];

  return {
    schemaVersion: 1,
    stage: "argv",
    electron,
    userData,
    sessionData,
    argv: observed,
    assertions,
    summary: summarize(assertions),
  };
}

/**
 * Evaluate the hidden lifecycle receipt (WIN-07): the About options and the
 * built appMenu about item, the one notices window opened from the real footer
 * click, its sandbox and document facts, and the un-intercepted control.
 */
export function evaluateLifecycleReceipt({
  lifecycle,
  quit = null,
  prefsApply = null,
  prefsMalformed = null,
  sourcesLifecycleForcedExit = null,
  electron = null,
  userData = null,
  sessionData = null,
} = {}) {
  const about = lifecycle?.about ?? {};
  const notices = lifecycle?.notices ?? {};
  const single = lifecycle?.noticesSingle ?? {};
  const control = lifecycle?.noticesControl ?? {};
  const closeHold = lifecycle?.closeHold ?? {};
  const closeSecond = lifecycle?.closeSecond ?? {};
  const closeNoGame = lifecycle?.closeNoGame ?? {};
  const exportStep = lifecycle?.export ?? {};
  const prefsWrite = lifecycle?.prefsWrite ?? {};
  const prefsApplyStep = prefsApply ?? {};
  const prefsMalformedStep = prefsMalformed ?? {};
  const updatesStep = lifecycle?.updates ?? {};
  const quitPath = quit?.quit ?? {};
  const holdInRange = value => Number.isFinite(value) && value >= 600 && value <= 800;
  const options = about.options ?? {};
  const prefs = notices.prefs ?? {};
  const globals = notices.globals ?? {};
  const manifestVersion = typeof about.manifestVersion === "string" ? about.manifestVersion : null;
  const credits = typeof options.credits === "string" ? options.credits : null;

  const assertions = [
    makeAssertion(
      "about-menu",
      {
        aboutItem: { role: "about", accelerator: null },
        showAboutPanel: "function",
        applicationVersionMatchesApp: true,
        applicationVersionRealOrPlaceholder: true,
        manifestVersion: PLAYER_VERSION,
        versionMatchesManifest: true,
        creditsHasPlayer: true,
        applicationName: "FuturoPlayer",
        credits: `Bundled browser player ${PLAYER_VERSION}`,
        copyright: "Apache-2.0",
      },
      {
        aboutItem: about.menuAbout ?? null,
        showAboutPanel: about.showAboutPanel ?? null,
        applicationVersionMatchesApp:
          typeof options.applicationVersion === "string" &&
          options.applicationVersion === about.appVersion,
        applicationVersionRealOrPlaceholder: isShellVersionRealOrPlaceholder(options.applicationVersion),
        manifestVersion,
        versionMatchesManifest: manifestVersion !== null && options.version === manifestVersion,
        creditsHasPlayer:
          manifestVersion !== null && credits !== null && credits.includes(manifestVersion),
        applicationName: options.applicationName ?? null,
        credits,
        copyright: options.copyright ?? null,
      },
    ),
    makeAssertion(
      "notices",
      {
        playerOrigin: "app://libfuturo",
        playerUrl: "app://libfuturo/index.html",
        willNavigate: [],
        windowCount: 1,
        url: NOTICES_URL,
        title: NOTICES_TITLE,
        contentType: "text/markdown",
        bodyLengthPositive: true,
        firstLine: NOTICES_FIRST_LINE,
        csp: CSP,
        pageGlobals: { require: "undefined", process: "undefined", module: "undefined" },
      },
      {
        playerOrigin: notices.playerOriginAfter ?? null,
        playerUrl: notices.playerUrlAfter ?? null,
        willNavigate: notices.willNavigate ?? null,
        windowCount: notices.windowCount ?? null,
        url: notices.url ?? null,
        title: notices.title ?? null,
        contentType: notices.contentType ?? null,
        bodyLengthPositive: typeof notices.bodyLength === "number" && notices.bodyLength > 0,
        firstLine: notices.firstLine ?? null,
        csp: notices.csp ?? null,
        pageGlobals: {
          require: globals.require ?? null,
          process: globals.process ?? null,
          module: globals.module ?? null,
        },
      },
    ),
    makeAssertion(
      "notices-single",
      { clicks: 2, count: 1, sameIdentity: true },
      {
        clicks: single.clicks ?? null,
        count: single.count ?? null,
        sameIdentity: single.sameIdentity ?? null,
      },
    ),
    makeAssertion(
      "notices-control",
      { navigated: true, willNavigateHasNotices: true },
      {
        navigated: control.navigated ?? null,
        willNavigateHasNotices: Array.isArray(control.willNavigate)
          ? control.willNavigate.includes(NOTICES_URL)
          : null,
      },
    ),
    makeAssertion(
      "lifecycle-sandbox",
      {
        sandbox: true,
        contextIsolation: true,
        nodeIntegration: false,
        webSecurity: true,
        webviewTag: false,
        hasPreload: false,
      },
      {
        sandbox: prefs.sandbox ?? null,
        contextIsolation: prefs.contextIsolation ?? null,
        nodeIntegration: prefs.nodeIntegration ?? null,
        webSecurity: prefs.webSecurity ?? null,
        webviewTag: prefs.webviewTag ?? null,
        hasPreload: prefs.hasPreload ?? null,
      },
    ),
    makeAssertion(
      "close-hold",
      { closeCount: 2, pagehideCount: 1, holdMsInRange: true, closed: true, destroyed: true },
      {
        closeCount: closeHold.closeCount ?? null,
        pagehideCount: closeHold.pagehideCount ?? null,
        holdMsInRange: holdInRange(closeHold.holdMs),
        closed: closeHold.closed ?? null,
        destroyed: closeHold.destroyed ?? null,
      },
    ),
    makeAssertion(
      "close-second",
      { closeCount: 3, holdMsInRange: true, closed: true },
      {
        closeCount: closeSecond.closeCount ?? null,
        holdMsInRange: holdInRange(closeSecond.holdMs),
        closed: closeSecond.closed ?? null,
      },
    ),
    makeAssertion(
      "close-no-game",
      { closeCount: 1, pagehideCount: 0, held: false },
      {
        closeCount: closeNoGame.closeCount ?? null,
        pagehideCount: closeNoGame.pagehideCount ?? null,
        held: closeNoGame.held ?? null,
      },
    ),
    makeAssertion(
      "export-page",
      {
        initiatorOrigin: "app://libfuturo",
        filenameSafe: true,
        state: "completed",
        fileNonEmpty: true,
        originAfter: "app://libfuturo",
      },
      {
        initiatorOrigin: exportStep.page?.initiatorOrigin ?? null,
        filenameSafe: exportStep.page?.filenameSafe ?? null,
        state: exportStep.page?.state ?? null,
        fileNonEmpty: exportStep.page?.fileNonEmpty ?? null,
        originAfter: exportStep.page?.originAfter ?? null,
      },
    ),
    makeAssertion(
      "export-sync",
      {
        initiatorOrigin: "app://libfuturo",
        filename: "probe-save.sav",
        mime: "application/octet-stream",
        totalBytes: 64,
        state: "completed",
        bytesMatch: true,
        originAfter: "app://libfuturo",
      },
      {
        initiatorOrigin: exportStep.sync?.initiatorOrigin ?? null,
        filename: exportStep.sync?.filename ?? null,
        mime: exportStep.sync?.mime ?? null,
        totalBytes: exportStep.sync?.totalBytes ?? null,
        state: exportStep.sync?.state ?? null,
        bytesMatch: exportStep.sync?.bytesMatch ?? null,
        originAfter: exportStep.sync?.originAfter ?? null,
      },
    ),
    makeAssertion(
      "export-cancel",
      { state: "cancelled", fileAbsent: true, originAfter: "app://libfuturo" },
      {
        state: exportStep.cancel?.state ?? null,
        fileAbsent: exportStep.cancel?.fileAbsent ?? null,
        originAfter: exportStep.cancel?.originAfter ?? null,
      },
    ),
    makeAssertion(
      "import-untouched",
      { importFile: true, importButton: true, lfImportListeners: 0 },
      {
        importFile: exportStep.importUntouched?.importFile ?? null,
        importButton: exportStep.importUntouched?.importButton ?? null,
        lfImportListeners: exportStep.importUntouched?.lfImportListeners ?? null,
      },
    ),
    makeAssertion(
      "prefs-write",
      { file: { muted: true, sharp: true }, transitionCount: 3, duplicateCount: 0 },
      {
        file: prefsWrite.file ?? null,
        transitionCount: prefsWrite.transitionCount ?? null,
        duplicateCount: prefsWrite.duplicateCount ?? null,
      },
    ),
    makeAssertion(
      "prefs-apply",
      { muted: "Unmute", sharp: "true", muteClicks: 1, sharpClicks: 1, reapplyClicks: 0 },
      {
        muted: prefsApplyStep.muted ?? null,
        sharp: prefsApplyStep.sharp ?? null,
        muteClicks: prefsApplyStep.muteClicks ?? null,
        sharpClicks: prefsApplyStep.sharpClicks ?? null,
        reapplyClicks: prefsApplyStep.reapplyClicks ?? null,
      },
    ),
    makeAssertion(
      "prefs-malformed",
      { muted: "Mute", sharp: "false", clicks: 0, crashed: false, rewritten: false },
      {
        muted: prefsMalformedStep.muted ?? null,
        sharp: prefsMalformedStep.sharp ?? null,
        clicks: prefsMalformedStep.clicks ?? null,
        crashed: prefsMalformedStep.crashed ?? null,
        rewritten: prefsMalformedStep.rewritten ?? null,
      },
    ),
    makeAssertion(
      "updates-dialog",
      {
        messageHasShell: true,
        detailHasPlayer: true,
        manual: true,
        noUpToDate: true,
        openedUrl: RELEASES_URL,
        response1Opened: false,
      },
      {
        messageHasShell: updatesStep.dialog?.messageHasShell ?? null,
        detailHasPlayer: updatesStep.dialog?.detailHasPlayer ?? null,
        manual: updatesStep.dialog?.manual ?? null,
        noUpToDate: updatesStep.dialog?.noUpToDate ?? null,
        openedUrl: updatesStep.dialog?.openedUrl ?? null,
        response1Opened: updatesStep.dialog?.response1Opened ?? null,
      },
    ),
    makeAssertion(
      "updates-url",
      {
        acceptsExact: true,
        rejects: RELEASE_REJECT_URLS.map(url => ({ url, accepted: false })),
      },
      {
        acceptsExact: updatesStep.url?.acceptsExact ?? null,
        rejects: updatesStep.url?.rejects ?? null,
      },
    ),
    makeAssertion(
      "quit-path",
      {
        events: [
          "before-quit", "close", "close", "closed",
          "window-all-closed", "before-quit", "will-quit",
        ],
        closeCount: 2,
        pagehideCount: 1,
        holdMsInRange: true,
        forcedExit: false,
      },
      {
        events: quitPath.events ?? null,
        closeCount: quitPath.closeCount ?? null,
        pagehideCount: quitPath.pagehideCount ?? null,
        holdMsInRange: holdInRange(quitPath.holdMs),
        forcedExit: quitPath.forcedExit ?? null,
      },
    ),
    makeAssertion(
      "window-all-closed",
      { event: true },
      { event: quit?.windowAllClosed === true },
    ),
    makeAssertion(
      "sources-lifecycle",
      false,
      typeof sourcesLifecycleForcedExit === "boolean" ? sourcesLifecycleForcedExit : null,
    ),
  ];

  return {
    schemaVersion: 1,
    stage: "lifecycle",
    electron,
    userData,
    sessionData,
    lifecycle: lifecycle ?? null,
    assertions,
    summary: summarize(assertions),
  };
}

/**
 * Evaluate the merged receipt. `capabilities` is the full-boot launch (base A);
 * `restart` is the second launch on base A; `absence` is the third launch on
 * base B (`absenceBase`, defaulting to `expectedBase`). Optional blocks are
 * omitted until the plan task that adds them.
 */
export function evaluateReceipt({
  capabilities,
  restart,
  absence,
  fuseWire,
  expectedBase,
  absenceBase,
  singleInstance,
  zeroNetwork,
} = {}) {
  const assertions = [];
  const push = assertion => {
    if (!assertions.some(existing => existing.id === assertion.id)) assertions.push(assertion);
  };

  for (const assertion of capabilityAssertions(capabilities)) push(assertion);
  for (const assertion of cspAssertions(capabilities?.gate)) push(assertion);
  for (const assertion of refusalAssertions(capabilities?.gate)) push(assertion);
  for (const assertion of pathAssertions(capabilities, expectedBase)) push(assertion);

  if (restart) {
    for (const assertion of pathAssertions(restart, expectedBase, "restart")) push(assertion);
    push(makeAssertion("storage-restart", GATE_SENTINEL, restart?.gate?.indexeddb?.read ?? null));
  }

  if (absence) {
    for (const assertion of pathAssertions(absence, absenceBase ?? expectedBase, "absence")) push(assertion);
    push(makeAssertion("storage-absence", null, absence?.gate?.indexeddb?.read ?? null));
  }

  if (restart && absence) {
    const expectedUserData = expectedBase ? path.join(expectedBase, "LibFuturo Desktop") : null;
    const expectedSessionData = expectedUserData ? path.join(expectedUserData, "session") : null;
    push(
      makeAssertion(
        "storage-paths",
        { userData: expectedUserData, sessionData: expectedSessionData },
        {
          userData: capabilities?.userData ?? null,
          sessionData: capabilities?.sessionData ?? null,
        },
      ),
    );
  }

  if (singleInstance) {
    push(
      makeAssertion(
        "single-instance",
        { sameProfile: false, differentProfile: true },
        {
          sameProfile: singleInstance.sameProfile ?? null,
          differentProfile: singleInstance.differentProfile ?? null,
        },
      ),
    );
  }

  if (zeroNetwork) {
    push(
      makeAssertion(
        "zero-network",
        { allAppOrigin: true, nonAppUrls: [], countPositive: true },
        {
          allAppOrigin: zeroNetwork.allAppOrigin ?? null,
          nonAppUrls: zeroNetwork.nonAppUrls ?? null,
          countPositive: zeroNetwork.countPositive ?? null,
        },
      ),
    );
  }

  for (const assertion of fuseAssertions(fuseWire)) push(assertion);

  return {
    schemaVersion: 1,
    electron: capabilities?.electron ?? null,
    origin: capabilities?.origin ?? null,
    userData: capabilities?.userData ?? null,
    sessionData: capabilities?.sessionData ?? null,
    fuseWire: fuseWire ?? null,
    gate: capabilities?.gate ?? null,
    zeroNetwork: zeroNetwork ?? null,
    assertions,
    summary: summarize(assertions),
  };
}
