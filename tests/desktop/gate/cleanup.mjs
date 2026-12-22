// SPDX-License-Identifier: Apache-2.0
"use strict";

// Child-process tracking for the gate harness. Every spawned gate child is
// tracked and killed on normal exit and on SIGINT/SIGTERM, so no Electron
// process can survive a gate run (maintainer instruction, 2026-12-21).

export function createTracker({ kill = (pid, signal) => process.kill(pid, signal) } = {}) {
  const children = new Set();

  function track(child) {
    if (!child || typeof child.pid !== "number") return child;
    children.add(child);
    const drop = () => children.delete(child);
    if (typeof child.once === "function") {
      child.once("close", drop);
      child.once("exit", drop);
    }
    return child;
  }

  function waitForExit(child, timeoutMs) {
    return new Promise(resolve => {
      if (child.exitCode !== null || child.signalCode !== null) {
        resolve();
        return;
      }
      const timer = setTimeout(resolve, timeoutMs);
      const done = () => {
        clearTimeout(timer);
        resolve();
      };
      child.once("close", done);
      child.once("exit", done);
    });
  }

  async function killAll({ timeoutMs = 5000 } = {}) {
    const pending = [...children];
    if (pending.length === 0) return;
    for (const child of pending) {
      try {
        kill(child.pid, "SIGTERM");
      } catch {
        // Already gone.
      }
    }
    await Promise.all(pending.map(child => waitForExit(child, timeoutMs)));
    for (const child of [...children]) {
      if (child.exitCode === null && child.signalCode === null) {
        try {
          kill(child.pid, "SIGKILL");
        } catch {
          // Already gone.
        }
      }
    }
    await Promise.all([...children].map(child => waitForExit(child, timeoutMs)));
  }

  // Node's `exit` event runs only synchronous work, so the async TERM-then-KILL
  // escalation in killAll cannot complete there. SIGKILL every tracked child
  // synchronously; the OS reaps them after the harness is gone.
  function killAllSync() {
    for (const child of [...children]) {
      try {
        kill(child.pid, "SIGKILL");
      } catch {
        // Already gone.
      }
    }
  }

  function size() {
    return children.size;
  }

  return { track, killAll, killAllSync, size };
}

/**
 * Register cleanup on the runner's exit and signals. Only a real process
 * (reraise true) re-raises SIGINT/SIGTERM after cleanup, so the harness exits
 * with the conventional status while a fake proc in a test never signals the
 * test runner.
 */
export function installProcessCleanup(tracker, proc = process, { reraise = proc === process } = {}) {
  let cleanedUp = false;
  const handlers = {};
  const cleanup = signal => {
    if (cleanedUp) return Promise.resolve();
    cleanedUp = true;
    return tracker.killAll().then(() => {
      if (reraise && signal) {
        proc.removeListener(signal, handlers[signal]);
        proc.kill(proc.pid, signal);
      }
    });
  };
  // `exit` is synchronous-only: use the SIGKILL path so a tracked child that
  // outlives SIGTERM cannot survive a normal harness exit.
  handlers.exit = () => tracker.killAllSync();
  handlers.SIGINT = () => cleanup("SIGINT");
  handlers.SIGTERM = () => cleanup("SIGTERM");
  proc.on("exit", handlers.exit);
  proc.on("SIGINT", handlers.SIGINT);
  proc.on("SIGTERM", handlers.SIGTERM);
  return cleanup;
}
