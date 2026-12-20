// SPDX-License-Identifier: Apache-2.0
// A tiny global drain registry. A test adapter registers its queue drain and
// fake-dom calls the hook at the end of page.tick(), so a synchronous refresh
// also delivers what it produced before the test observes it.
const drains = new Set();

export function registerDrain(drain) {
  drains.add(drain);
  return () => drains.delete(drain);
}

export function drainHosts() {
  for (const drain of [...drains]) {
    try {
      drain();
    } catch {
      // A drain must not break the refresh.
    }
  }
}

export function resetDrains() {
  drains.clear();
}

if (typeof globalThis !== "undefined") globalThis.__drainHost = drainHosts;
