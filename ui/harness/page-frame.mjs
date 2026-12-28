// SPDX-License-Identifier: Apache-2.0
// The page harness. It mounts the real examples/browser-player/index.html in an
// iframe through the Storybook dev server, waits for a condition rather than a
// fixed delay, and exposes the frame's document. Only the core is faked: the
// manifest served at /player/manifest.json points the two module roles at
// fake-core.mjs and the two wasm roles at a stub.
//
// A story fails, rather than silently passing, when:
// - the story manifest is missing or does not point the core roles at the fake;
// - the page reports a boot failure;
// - the fake core is asked for a route it does not implement (the fake throws).
import { BASE_RGBA } from "./fixtures.mjs";

const PLAYER_URL = "/player/index.html";
const MANIFEST_URL = "/player/manifest.json";
const SAVE_DATABASE = "libfuturo-saves";
const RECENTS_DATABASE = "libfuturo-recents";
const STATE_DATABASE = "libfuturo-states";
const REQUIRED_ROLES = [
  "entry", "page", "recents", "home", "locale", "icons", "player", "saves", "states", "css",
  "audioWorklet", "core-protocol", "pacing", "host", "worker", "worker-host",
  "a78-module", "a78-wasm", "nes-module", "nes-wasm", "notice",
];

const harnesses = new WeakMap();

// A condition poll, not a fixed wait: the check runs until it returns a truthy
// value or the timeout expires. No story sleeps for a duration.
export function waitFor(check, { message = "condition", timeout = 10000 } = {}) {
  return new Promise((resolve, reject) => {
    const started = Date.now();
    const tick = () => {
      let value;
      try {
        value = check();
      } catch (error) {
        reject(error);
        return;
      }
      if (value) {
        resolve(value);
        return;
      }
      if (Date.now() - started > timeout) {
        reject(new Error(`Timed out waiting for ${message}`));
        return;
      }
      setTimeout(tick, 16);
    };
    tick();
  });
}

// The manifest is the proof that the page roles point at the fake core. It is
// read before the page navigates, so a wrong manifest fails before a real core
// can load.
export async function verifyManifest() {
  const response = await fetch(MANIFEST_URL, { cache: "no-store" });
  if (!response.ok) throw new Error(`the story manifest is missing (${response.status})`);
  const manifest = await response.json();
  if (manifest?.format !== "libfuturo-web-release-v1" || !Array.isArray(manifest.files)) {
    throw new Error("the story manifest has the wrong format");
  }
  const roles = new Map(manifest.files.map(file => [file.role, file.name]));
  for (const role of REQUIRED_ROLES) {
    if (!roles.has(role)) throw new Error(`the story manifest has no ${role} file`);
  }
  for (const role of ["a78-module", "nes-module"]) {
    if (roles.get(role) !== "fake-core.mjs") {
      throw new Error(
        `the story manifest points ${role} at ${roles.get(role)}, not the fake core`);
    }
  }
  for (const role of ["a78-wasm", "nes-wasm"]) {
    if (roles.get(role) !== "fake-core.wasm") {
      throw new Error(
        `the story manifest points ${role} at ${roles.get(role)}, not the stub wasm`);
    }
  }
  return manifest;
}

function clearSaveDatabase() {
  return new Promise(resolve => {
    let remaining = 3;
    const done = () => {
      remaining -= 1;
      if (remaining === 0) resolve();
    };
    for (const name of [SAVE_DATABASE, RECENTS_DATABASE, STATE_DATABASE]) {
      let request;
      try {
        request = indexedDB.deleteDatabase(name);
      } catch {
        done();
        continue;
      }
      request.onsuccess = done;
      request.onerror = done;
      // A previous story's iframe may still hold the database; unique fixture
      // salts keep the new story's save key separate either way.
      request.onblocked = done;
    }
  });
}

async function waitForBoot(iframe) {
  const doc = await waitFor(() => {
    const candidate = iframe.contentDocument;
    return candidate?.documentElement?.dataset.player === "ready" ? candidate : null;
  }, { message: "the player page to boot" });
  const status = doc.querySelector("#status")?.textContent ?? "";
  if (/could not start/i.test(status)) {
    throw new Error(`the page reported a boot failure: ${status}`);
  }
  return doc;
}

// Mount the real page. `width` is "100%" for the desktop stories or a pixel
// width for the phone story; the iframe has its own viewport, so the page's
// media queries respond to that width.
export function mountPage({
  width = "100%",
  height = "100vh",
  clearStorage = true,
} = {}) {
  const host = document.createElement("div");
  host.dataset.playerHarness = "true";
  host.dataset.width = width === "100%" ? "fluid" : String(width);
  host.style.cssText = [
    "display:flex",
    "justify-content:center",
    "align-items:stretch",
    "background:#0B0F13",
    "overflow:auto",
    "margin:0 auto",
    // A fixed-width story must not shrink below the width it asserts. The
    // section wrapper scrolls instead, so 390 and 1280 are the real layouts.
    "flex:0 0 auto",
    `width:${width === "100%" ? "100%" : `${width}px`}`,
    `height:${height}`,
  ].join(";");

  const iframe = document.createElement("iframe");
  iframe.id = "story-player-frame";
  iframe.title = "FuturoPlayer page";
  // A real controller on the developer's machine must not race the fixture pads.
  const permissions = globalThis.__vitest_browser_runner__
    ? "autoplay; fullscreen; gamepad 'none'" : "autoplay; fullscreen";
  iframe.setAttribute("allow", permissions);
  iframe.style.cssText =
    "display:block;width:100%;height:100%;border:0;background:#0B0F13";
  host.append(iframe);

  let frameDocument = null;
  const ready = (async () => {
    await verifyManifest();
    if (clearStorage) await clearSaveDatabase();
    iframe.src = new URL(PLAYER_URL, window.location.origin).href;
    frameDocument = await waitForBoot(iframe);
    return frameDocument;
  })();
  // A story that only renders the page (the catalog, not the test run) must not
  // produce an unhandled rejection; a story that awaits `ready` still sees it.
  ready.catch(() => {});

  const harness = {
    element: host,
    iframe,
    ready,
    get document() {
      return frameDocument;
    },
    text(selector) {
      return frameDocument?.querySelector(selector)?.textContent ?? null;
    },
    visible(selector) {
      const element = frameDocument?.querySelector(selector);
      if (!element) return false;
      const rect = element.getBoundingClientRect();
      return rect.width > 0 && rect.height > 0 && !element.hidden;
    },
    waitForText(selector, expected) {
      return waitFor(() => {
        const text = frameDocument?.querySelector(selector)?.textContent ?? "";
        if (typeof expected === "function") return expected(text) ? text : false;
        return text === expected ? text : false;
      }, { message: `${selector} to read ${String(expected)}` });
    },
    async waitForPlaying() {
      await ready;
      return waitFor(() => {
        const status = frameDocument.querySelector("#status")?.textContent ?? "";
        return /^Playing/.test(status) ? status : false;
      }, { message: "the page to report Playing" });
    },
    // Assign the FileList through a DataTransfer and fire the page's change
    // listener. This drives the real input, not a copy of the page's logic.
    async selectFile(name, bytes) {
      await ready;
      const input = frameDocument.querySelector("#file");
      if (!input) throw new Error("the player page has no file input");
      const file = new File([bytes], name, { type: "application/octet-stream" });
      const transfer = new DataTransfer();
      transfer.items.add(file);
      input.files = transfer.files;
      input.dispatchEvent(new Event("change", { bubbles: true }));
    },
    recordText(selector) {
      const node = frameDocument?.querySelector(selector);
      if (!node) throw new Error(`the player page has no ${selector}`);
      const values = [node.textContent];
      const observer = new MutationObserver(() => {
        const next = node.textContent;
        if (next !== values[values.length - 1]) values.push(next);
      });
      observer.observe(node, { childList: true, characterData: true, subtree: true });
      return { values, stop: () => observer.disconnect() };
    },
    pixelAt(fractionX, fractionY) {
      const canvas = frameDocument?.querySelector("#screen");
      if (!canvas || !canvas.width || !canvas.height) return null;
      const x = Math.min(canvas.width - 1, Math.max(0, Math.floor(canvas.width * fractionX)));
      const y = Math.min(canvas.height - 1, Math.max(0, Math.floor(canvas.height * fractionY)));
      const data = canvas.getContext("2d").getImageData(x, y, 1, 1).data;
      return [data[0], data[1], data[2], data[3]];
    },
    centerPixel() {
      return this.pixelAt(0.5, 0.5);
    },
    counterRed() {
      const pixel = this.pixelAt(0.1, 0.1);
      return pixel ? pixel[0] : null;
    },
    // The center of the picture is the fake core's literal amber. A real core
    // would not paint this exact pixel, so this is also the proof the story
    // manifest's core role is the fake.
    waitForPicture() {
      return waitFor(() => {
        const pixel = this.centerPixel();
        return pixel
          && pixel[0] === BASE_RGBA[0] && pixel[1] === BASE_RGBA[1]
          && pixel[2] === BASE_RGBA[2] && pixel[3] === BASE_RGBA[3]
          ? pixel : false;
      }, { message: "the fake core's literal picture" });
    },
    // A real Playwright click (trusted user activation) through the Vitest
    // browser runner when the story runs as a test. The Storybook catalog has
    // no runner, so the caller can branch; the automated gate always has one.
    async trustedClick(selector) {
      const runner = globalThis.__vitest_browser_runner__;
      if (!runner?.commands?.triggerCommand) return false;
      const target = `#story-player-frame >> internal:control=enter-frame >> ${selector}`;
      await runner.commands.triggerCommand("__vitest_click", [
        { selector: target, locator: selector },
        {},
      ]);
      return true;
    },
    // A real Playwright Tab through the Vitest browser runner. The catalog has
    // no runner, so a story can fall back to asserting the tab order itself.
    // Focus the iframe only when the page has no focused control, so a story
    // can start from a known control and prove the next stop.
    async pressTab() {
      const runner = globalThis.__vitest_browser_runner__;
      if (!runner?.commands?.triggerCommand) return false;
      if (!frameDocument || frameDocument.activeElement === frameDocument.body) iframe.focus();
      await runner.commands.triggerCommand("__vitest_tab", [{}]);
      return true;
    },
    horizontalOverflow() {
      const root = frameDocument?.documentElement;
      if (!root) return null;
      return { scrollWidth: root.scrollWidth, clientWidth: root.clientWidth };
    },
    // The element's layout box in the frame's viewport, for the section stories'
    // reachability and stacking assertions.
    box(selector) {
      const element = frameDocument?.querySelector(selector);
      if (!element) return null;
      const rect = element.getBoundingClientRect();
      return {
        left: rect.left,
        right: rect.right,
        top: rect.top,
        bottom: rect.bottom,
        width: rect.width,
        height: rect.height,
      };
    },
    visibleElements(selector) {
      return [...(frameDocument?.querySelectorAll(selector) ?? [])].filter(element => {
        const rect = element.getBoundingClientRect();
        return rect.width > 0 && rect.height > 0;
      });
    },
    // Isolate a real element for a pattern view: hide every sibling on the path
    // from the element up to <body>. No markup is copied and nothing is
    // re-parented; the page's own nodes are hidden and revealed.
    isolate(selector) {
      const target = frameDocument?.querySelector(selector);
      if (!target) throw new Error(`the player page has no ${selector}`);
      const hidden = [];
      let node = target;
      while (node && node !== frameDocument.body) {
        const parent = node.parentElement;
        if (!parent) break;
        for (const sibling of parent.children) {
          if (sibling === node) continue;
          hidden.push([sibling, sibling.style.display]);
          sibling.style.display = "none";
        }
        node = parent;
      }
      return {
        target,
        restore() {
          for (const [element, display] of hidden) element.style.display = display;
        },
      };
    },
    dispose() {
      harnesses.delete(host);
      host.remove();
    },
  };

  harnesses.set(host, harness);
  return harness;
}

export function harnessFor(element) {
  const host = element?.matches?.("[data-player-harness]")
    ? element
    : element?.querySelector?.("[data-player-harness]");
  if (!host) throw new Error("this story has no player harness");
  const harness = harnesses.get(host);
  if (!harness) throw new Error("this story's player harness is not mounted");
  return harness;
}

// Every page mounted in this story, in DOM order. The section stories mount one
// page per width so a single story can assert the same section at 390 and 1280.
export function harnessesFor(element) {
  const hosts = element?.matches?.("[data-player-harness]")
    ? [element]
    : [...(element?.querySelectorAll?.("[data-player-harness]") ?? [])];
  return hosts.map(host => {
    const harness = harnesses.get(host);
    if (!harness) throw new Error("this story's player harness is not mounted");
    return harness;
  });
}
