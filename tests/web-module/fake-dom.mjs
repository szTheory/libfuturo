// SPDX-License-Identifier: Apache-2.0
// Just enough of a page for libfuturo-player.mjs to run in Node.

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
  dispatch(type) {
    for (const listener of this.listeners.get(type) ?? []) listener({ type });
  }
  count() {
    return [...this.listeners.values()].reduce((sum, set) => sum + set.size, 0);
  }
}

// Lets pending promise callbacks run, including dynamic imports.
export const settle = () => new Promise(done => setTimeout(done, 5));

export function installPage({ audioAllowed = true } = {}) {
  const page = {
    audioAllowed,
    contexts: [],
    messages: [],
    requests: new Map(),
    observers: 0,
    now: 0,
    nextRequest: 1,
    focused: true,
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
    constructor() { page.contexts.push(this); }
    change(state) {
      if (this.state === state || this.state === "closed") return;
      this.state = state;
      queueMicrotask(() => this.onstatechange?.());
    }
    // Without a gesture the real promise never settles.
    resume() {
      if (!page.audioAllowed) return new Promise(() => {});
      this.change("running");
      return Promise.resolve();
    }
    suspend() { this.change("suspended"); return Promise.resolve(); }
    close() { this.change("closed"); return Promise.resolve(); }
    createGain() {
      this.gain = { gain: { value: 1 }, connect() {}, disconnect() {} };
      return this.gain;
    }
  }

  class AudioWorkletNode {
    port = { postMessage: message => page.messages.push(message) };
    connect() {}
    disconnect() {}
  }

  class ResizeObserver {
    observe() { page.observers += 1; }
    disconnect() { page.observers = 0; }
  }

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

  page.canvas = {
    parentElement: { clientWidth: 640, clientHeight: 480 },
    style: {},
    getContext: () => ({
      createImageData: (width, height) => ({ width, height, data: new Uint8Array(width * height * 4) }),
      putImageData: () => {},
    }),
  };

  // One display refresh, so many ms after the last.
  page.tick = (ms = 1000 / 60) => {
    page.now += ms;
    const due = [...page.requests.values()];
    page.requests.clear();
    for (const callback of due) callback(page.now);
  };
  page.ticks = count => { for (let index = 0; index < count; index += 1) page.tick(); };
  page.hide = () => { document.visibilityState = "hidden"; document.dispatch("visibilitychange"); };
  page.show = () => { document.visibilityState = "visible"; document.dispatch("visibilitychange"); };
  page.blur = () => { page.focused = false; window.dispatch("blur"); };
  page.focus = () => { page.focused = true; window.dispatch("focus"); };
  page.listeners = () => window.count() + document.count();
  return page;
}
