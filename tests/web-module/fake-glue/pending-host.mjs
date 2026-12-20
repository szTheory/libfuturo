// SPDX-License-Identifier: Apache-2.0
// A worker adapter whose first `ready` the test releases by hand, so a test can
// destroy the player between createWorkerHost and ready and prove the pending
// worker is terminated instead of leaked (WR-04). `terminate` is idempotent, as
// the shipped adapter's is, so the destroy chain and ensureHost can both ask.
export const gate = {
  created: 0,
  terminated: 0,
  audioFailed: 0,
  ready: null,
  release: null,
};

export function createWorkerHost() {
  gate.created += 1;
  gate.ready = new Promise(resolve => { gate.release = resolve; });
  let terminated = false;
  return {
    ready: gate.ready,
    load: async () => ({ ok: false, code: "stopped" }),
    input() {},
    attachAudio: async () => ({ ok: true }),
    flush() {},
    audioFailed() { gate.audioFailed += 1; },
    copyMedia: async () => ({ ok: false, status: 2, code: "unsupported" }),
    importMedia: async () => ({ ok: false, status: 1, code: "failed" }),
    stop() {},
    release() {},
    shutdown: async () => ({ ok: true }),
    terminate() {
      if (terminated) return;
      terminated = true;
      gate.terminated += 1;
    },
    close() {},
  };
}
