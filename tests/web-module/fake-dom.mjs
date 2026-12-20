// SPDX-License-Identifier: Apache-2.0
// Just enough of a page for libfuturo-player.mjs to run in Node.
import { drainHosts, resetDrains } from "./fake-glue/drain.mjs";

// Counts listeners, so a test can see that none are left.
class Target {
  listeners = new Map();
  addEventListener(type, listener) {
    if (!this.listeners.has(type)) this.listeners.set(type, new Set());
    this.listeners.get(type).add(listener);
  }
  removeEventListener(type, listener) {
    this.listeners.get(type)?.delete(listener);
  }
  dispatch(type, detail = {}) {
    const event = {
      type, defaultPrevented: false, ...detail,
      preventDefault() { this.defaultPrevented = true; },
    };
    for (const listener of [...this.listeners.get(type) ?? []]) listener(event);
    return event;
  }
  count() {
    return [...this.listeners.values()].reduce((sum, set) => sum + set.size, 0);
  }
}

// Lets pending promise callbacks run, including dynamic imports.
export const settle = () => new Promise(done => setTimeout(done, 5));

export function installPage({ audioAllowed = true } = {}) {
  resetDrains();
  const page = {
    audioAllowed,
    contexts: [],
    messages: [],
    requests: new Map(),
    observers: 0,
    now: 0,
    nextRequest: 1,
    focused: true,
    draws: [],
    nodes: [],
  };

  const document = Object.assign(new Target(), {
    baseURI: "http://127.0.0.1/",
    visibilityState: "visible",
    hasFocus: () => page.focused,
  });
  const window = new Target();

  class AudioContext {
    state = "suspended";
    onstatechange = null;
    destination = {};
    audioWorklet = { addModule: async () => {} };
    constructor(options) { this.options = options; page.contexts.push(this); }
    // As in a browser, the state changes after the call returns.
    change(state) {
      return new Promise(done => queueMicrotask(() => {
        if (this.state !== state && this.state !== "closed") {
          this.state = state;
          queueMicrotask(() => this.onstatechange?.());
        }
        done();
      }));
    }
    // Without a gesture the real promise never settles.
    resume() {
      if (!page.audioAllowed) return new Promise(() => {});
      return this.change("running");
    }
    suspend() { return this.change("suspended"); }
    close() { return this.change("closed"); }
    createGain() {
      this.gain = { gain: { value: 1 }, connect() {}, disconnect() {} };
      return this.gain;
    }
  }

  class AudioWorkletNode {
    port = { postMessage: message => page.messages.push(message) };
    constructor() { page.nodes.push(this); }
    connect() {}
    disconnect() {}
  }

  class ResizeObserver {
    constructor(callback) { this.callback = callback; this.targets = 0; }
    observe(target) {
      this.targets += 1;
      page.observers += 1;
      const fire = () => this.callback([]);
      if (target === document.body) page.resizeBody = fire;
      else page.resize = fire;
    }
    disconnect() { page.observers -= this.targets; this.targets = 0; }
  }

  // Canvas calls are recorded; no pixels are drawn.
  const context2d = canvas => ({
    createImageData: (width, height) => ({ width, height, data: new Uint8ClampedArray(width * height * 4) }),
    putImageData: image => { canvas.put = image; },
    drawImage(source, x, y, width, height) {
      page.draws.push({ source, x, y, width, height, smoothing: this.imageSmoothingEnabled });
    },
  });
  const element = () => {
    const canvas = { width: 0, height: 0 };
    canvas.context = context2d(canvas);
    canvas.getContext = () => canvas.context;
    return canvas;
  };
  document.createElement = element;

  document.body = {};

  window.devicePixelRatio = 1;
  window.media = new Set();
  window.matchMedia = query => {
    const list = Object.assign(new Target(), { media: query });
    window.media.add(list);
    return list;
  };
  page.pads = [];
  // Counts navigator.getGamepads() calls: the pad is polled once per refresh
  // inside frame(), and never from the key handler (D-01, D-07).
  page.gamepadPolls = 0;
  // A fake device list: only `devicechange` is modeled, so the guarded listener
  // can be exercised and counted. No getUserMedia is provided (D-08).
  const mediaDevices = new Target();
  page.mediaDevices = mediaDevices;
  Object.defineProperty(globalThis, "navigator", {
    configurable: true,
    value: {
      mediaDevices,
      getGamepads: () => {
        page.gamepadPolls += 1;
        return page.pads;
      },
    },
  });

  Object.assign(globalThis, {
    isSecureContext: true,
    document,
    window,
    AudioContext,
    AudioWorkletNode,
    ResizeObserver,
    requestAnimationFrame: callback => {
      const id = page.nextRequest;
      page.nextRequest += 1;
      page.requests.set(id, callback);
      return id;
    },
    cancelAnimationFrame: id => page.requests.delete(id),
    fakeCore: { loads: [], frames: [], halt: false, destroyed: 0 },
  });

  // The box is what the host gives the picture; origin is where the page puts
  // the canvas before the player's own offsets.
  page.resizeBody = () => {};
  page.box = { width: 640, height: 480 };
  page.origin = { left: 0, top: 0 };
  const attributes = new Map();
  page.canvas = Object.assign(new Target(), element(), {
    width: 320,
    height: 242,
    style: {},
    hasAttribute: name => attributes.has(name),
    getAttribute: name => attributes.get(name) ?? null,
    setAttribute: (name, value) => attributes.set(name, String(value)),
    parentElement: { getBoundingClientRect: () => ({ ...page.box }) },
    getBoundingClientRect: () => ({
      left: page.origin.left + (parseFloat(page.canvas.style.left) || 0),
      top: page.origin.top + (parseFloat(page.canvas.style.top) || 0),
    }),
  });

  // One display refresh, so many ms after the last. The drain hook runs after
  // the rAF callbacks so a synchronous refresh also delivers what it produced.
  page.tick = (ms = 1000 / 60) => {
    page.now += ms;
    const due = [...page.requests.values()];
    page.requests.clear();
    for (const callback of due) callback(page.now);
    drainHosts();
  };
  page.ticks = count => { for (let index = 0; index < count; index += 1) page.tick(); };
  page.hide = () => { document.visibilityState = "hidden"; document.dispatch("visibilitychange"); };
  page.show = () => { document.visibilityState = "visible"; document.dispatch("visibilitychange"); };
  page.blur = () => { page.focused = false; window.dispatch("blur"); };
  page.focus = () => { page.focused = true; window.dispatch("focus"); };
  page.deviceChange = () => page.mediaDevices.dispatch("devicechange");
  page.listeners = () => window.count() + document.count() + page.canvas.count()
    + page.mediaDevices.count()
    + [...window.media].reduce((sum, list) => sum + list.count(), 0);
  page.ratio = value => {
    window.devicePixelRatio = value;
    for (const list of [...window.media]) list.dispatch("change");
  };
  page.window = window;
  // The deterministic test adapter reads the same fake page clock the display
  // advanced, so one refresh posts one input at the time the page now holds.
  globalThis.__pageNow = () => page.now;
  return page;
}
