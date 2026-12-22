// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { EventEmitter } from "node:events";
import { createTracker, installProcessCleanup } from "./gate/cleanup.mjs";

function spawnLongLived() {
  return spawn(process.execPath, ["-e", "setInterval(() => {}, 1000)"], { stdio: "ignore" });
}

function hasExited(child) {
  return child.exitCode !== null || child.signalCode !== null;
}

test("killAll terminates a tracked child and empties the tracker", async t => {
  const tracker = createTracker();
  const child = spawnLongLived();
  t.after(() => {
    try {
      child.kill("SIGKILL");
    } catch {
      // Already gone.
    }
  });

  tracker.track(child);
  assert.equal(tracker.size(), 1);

  await tracker.killAll();

  assert.equal(tracker.size(), 0);
  assert.equal(hasExited(child), true);
});

test("the exit handler SIGKILLs tracked children synchronously", async t => {
  const tracker = createTracker();
  const proc = new EventEmitter();
  proc.kill = () => {};
  const child = spawnLongLived();
  t.after(() => {
    try {
      child.kill("SIGKILL");
    } catch {
      // Already gone.
    }
  });
  tracker.track(child);
  const exited = new Promise(resolve => child.once("exit", resolve));

  installProcessCleanup(tracker, proc, { reraise: false });
  proc.emit("exit");
  await exited;

  assert.equal(child.signalCode, "SIGKILL");
});

test("installProcessCleanup registers exit/SIGINT/SIGTERM and kills on SIGTERM", async t => {
  const tracker = createTracker();
  const proc = new EventEmitter();
  let killed = null;
  proc.kill = (pid, signal) => {
    killed = { pid, signal };
  };

  const child = spawnLongLived();
  t.after(() => {
    try {
      child.kill("SIGKILL");
    } catch {
      // Already gone.
    }
  });
  tracker.track(child);
  const exited = new Promise(resolve => child.once("exit", resolve));

  installProcessCleanup(tracker, proc, { reraise: false });
  assert.equal(proc.listenerCount("exit"), 1);
  assert.equal(proc.listenerCount("SIGINT"), 1);
  assert.equal(proc.listenerCount("SIGTERM"), 1);

  proc.emit("SIGTERM");
  await exited;

  assert.equal(tracker.size(), 0);
  // reraise false: the fake proc never signals the real test runner.
  assert.equal(killed, null);
});
