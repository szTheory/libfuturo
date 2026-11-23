import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { EventEmitter } from "node:events";
import { mkdtemp, rm, symlink, writeFile } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import test from "node:test";

import { applyContainerCleanup, dockerCommandFailed, dockerExitDescription, dockerWorkerRuntimeOutcome, recordDockerChildLifecycle, retireContainerRun, trackContainer, waitForDockerChild } from "./docker-container-cleanup.mjs";

const name = "lf-api7-ready-0123456789abcdef01234567";
const id = "a".repeat(64);
const listing = ids => ({ status: 0, stdout: `${ids.join("\n")}${ids.length ? "\n" : ""}` });

function controlledTimers() {
  let nextId = 0;
  let now = 0;
  const timers = new Map();
  return {
    setTimeoutFn(callback, delay) {
      const id = ++nextId;
      timers.set(id, { callback, at: now + delay });
      return id;
    },
    clearTimeoutFn(id) { timers.delete(id); },
    pending: () => timers.size,
    async advance(milliseconds) {
      const end = now + milliseconds;
      while (true) {
        const due = [...timers.entries()].filter(([, timer]) => timer.at <= end)
          .sort((left, right) => left[1].at - right[1].at || left[0] - right[0])[0];
        if (!due) break;
        const [id, timer] = due;
        timers.delete(id);
        now = timer.at;
        timer.callback();
        await Promise.resolve();
      }
      now = end;
      await Promise.resolve();
    },
  };
}

function controlledChild({ killResult = true, killError = null } = {}) {
  const child = new EventEmitter();
  child.signals = [];
  child.destroyedStreams = [];
  child.kill = signal => {
    child.signals.push(signal);
    if (killError) throw killError;
    return killResult;
  };
  child.stdin = { destroy: () => child.destroyedStreams.push("stdin") };
  child.stdout = { destroy: () => child.destroyedStreams.push("stdout") };
  child.stderr = { destroy: () => child.destroyedStreams.push("stderr") };
  child.unref = () => { child.unrefCalled = true; };
  return child;
}

function fakeTimerOptions(clock, overrides = {}) {
  return {
    timeoutMs: 10,
    terminateGraceMs: 4,
    killGraceMs: 6,
    setTimeoutFn: clock.setTimeoutFn,
    clearTimeoutFn: clock.clearTimeoutFn,
    ...overrides,
  };
}

async function runRecord(t, { attempted = true, contents = id } = {}) {
  const runDir = await mkdtemp(path.join(os.tmpdir(), "libfuturo-container-cleanup-"));
  t.after(() => rm(runDir, { recursive: true, force: true }));
  const cidFilePath = path.join(runDir, `${name}.cid`);
  if (contents !== null) await writeFile(cidFilePath, contents, { flag: "wx", mode: 0o600 });
  return { runDir, record: { name, cid_file: path.basename(cidFilePath), attempted, retired: false, reason: null }, cidFilePath };
}

test("an unstarted Docker CLI owns no container and needs no cidfile", async t => {
  const { runDir, record } = await runRecord(t, { attempted: false, contents: null });
  let called = false;
  const result = await retireContainerRun(record, runDir, () => { called = true; });
  assert.equal(result.retired, true);
  assert.equal(called, false);
});

test("a Docker-returned container ID is confirmed absent with a successful full-ID listing", async t => {
  const { runDir, record } = await runRecord(t);
  const calls = [];
  const result = await retireContainerRun(record, runDir, (...args) => {
    calls.push(args);
    return listing([]);
  });
  assert.equal(result.retired, true);
  assert.equal(result.container_id, id);
  assert.deepEqual(calls, [["container", "ls", "--all", "--no-trunc", "--format", "{{.ID}}"]]);
});

test("a still-listed Docker-returned ID is removed by ID and then confirmed absent", async t => {
  const { runDir, record } = await runRecord(t);
  const responses = [listing([id]), { status: 0 }, listing([])];
  const calls = [];
  const result = await retireContainerRun(record, runDir, (...args) => {
    calls.push(args);
    return responses.shift();
  });
  assert.equal(result.retired, true);
  assert.deepEqual(calls[1], ["rm", "-f", id]);
});

test("Docker list errors never count as cleanup evidence", async t => {
  const { runDir, record } = await runRecord(t);
  const result = await retireContainerRun(record, runDir, () => ({ status: 1, stderr: "daemon unavailable" }));
  assert.equal(result.retired, false);
  assert.match(result.reason, /could not confirm the container list/);
});

test("a failed post-removal listing leaves cleanup unconfirmed", async t => {
  const { runDir, record } = await runRecord(t);
  const responses = [listing([id]), { status: 1 }, { status: null, error: new Error("daemon unavailable") }];
  const result = await retireContainerRun(record, runDir, () => responses.shift());
  assert.equal(result.retired, false);
  assert.match(result.reason, /could not confirm cleanup after removal/);
});

test("an attempted Docker run without its cidfile stays unconfirmed", async t => {
  const { runDir, record } = await runRecord(t, { contents: null });
  let called = false;
  const result = await retireContainerRun(record, runDir, () => { called = true; });
  assert.equal(result.retired, false);
  assert.match(result.reason, /did not provide a container ID/);
  assert.equal(called, false);
});

test("malformed cidfile data never becomes a Docker target", async t => {
  const { runDir, record } = await runRecord(t, { contents: "a".repeat(12) });
  let called = false;
  const result = await retireContainerRun(record, runDir, () => { called = true; });
  assert.equal(result.retired, false);
  assert.match(result.reason, /full container ID/);
  assert.equal(called, false);
});

test("symlink cidfiles are rejected before Docker cleanup", async t => {
  const { runDir, record, cidFilePath } = await runRecord(t, { contents: null });
  const target = path.join(runDir, "other-file");
  await writeFile(target, id, { mode: 0o600 });
  await symlink(target, cidFilePath);
  let called = false;
  const result = await retireContainerRun(record, runDir, () => { called = true; });
  assert.equal(result.retired, false);
  assert.match(result.reason, /non-symlink/);
  assert.equal(called, false);
});

test("container tracking rejects names or cidfile paths outside the run-owned directory", () => {
  const report = { cleanup: {} };
  assert.throws(() => trackContainer(report, "host-container", "/tmp/host-container.cid"), /invalid run-owned/);
  assert.throws(() => trackContainer(report, name, "/tmp/other.cid"), /invalid run-owned/);
  assert.deepEqual(report.cleanup, {});
});

test("cleanup failure does not overwrite a recorded runtime failure", () => {
  const report = { runtime_outcome: "failed", cleanup: {} };
  assert.equal(applyContainerCleanup(report, [{ name, retired: false, reason: "daemon unavailable" }]), false);
  assert.equal(report.runtime_outcome, "failed");
  assert.deepEqual(report.cleanup.container_cleanup_errors, [{ name, reason: "daemon unavailable" }]);
});

test("cleanup failure downgrades readiness and names cleanup as the failed stage", () => {
  const report = { runtime_outcome: "ready", cleanup: {} };
  assert.equal(applyContainerCleanup(report, [{ name, retired: false, reason: "container remains" }]), false);
  assert.equal(report.runtime_outcome, "failed");
  assert.equal(report.first_stage.name, "cleanup");
});

test("cleanup failure leaves a not-run outcome not-run", () => {
  const report = { runtime_outcome: "not-run", cleanup: {} };
  applyContainerCleanup(report, [{ name, retired: false, reason: "cidfile missing" }]);
  assert.equal(report.runtime_outcome, "not-run");
});

test("Docker command classification requires observed exit, complete stdio, and no timeout", () => {
  assert.equal(dockerCommandFailed({ started: false, code: null, error: new Error("spawn failed") }), true);
  assert.equal(dockerCommandFailed({ started: true, exit_observed: true, code: 0, signal: null, close_observed: true,
    error: new Error("late signal error"), timed_out: false }), false);
  assert.equal(dockerCommandFailed({ started: true, exit_observed: false, code: null, signal: null, close_observed: true }), true);
  assert.equal(dockerCommandFailed({ started: true, exit_observed: true, code: 0, signal: null, close_observed: false }), true);
  assert.equal(dockerCommandFailed({ started: true, exit_observed: true, code: 2, signal: null, close_observed: true }), true);
  assert.equal(dockerCommandFailed({ started: true, exit_observed: true, code: null, signal: "SIGTERM", close_observed: true }), true);
  assert.equal(dockerCommandFailed({ started: true, exit_observed: true, code: 0, signal: null, close_observed: true, timed_out: true }), true);
  assert.equal(dockerExitDescription({ started: true, exit_observed: true, code: 0, signal: null, close_observed: false }),
    "exit=0; stdio-close-unobserved");
  assert.equal(dockerExitDescription({ started: true, exit_observed: false, code: null, signal: null, timed_out: true }),
    "timed-out; exit-status-unobserved");
  assert.equal(dockerExitDescription({ started: true, exit_observed: true, code: 0, signal: null, close_observed: true }), "exit=0");
});

test("a started worker lifecycle failure downgrades every reported outcome", () => {
  const failedLifecycle = { started: true, exit_observed: true, code: 0, signal: null,
    close_observed: false, timed_out: true, close_wait_expired: true };
  assert.equal(dockerWorkerRuntimeOutcome(failedLifecycle, "ready"), "failed");
  assert.equal(dockerWorkerRuntimeOutcome(failedLifecycle, "not-run"), "failed");
  assert.equal(dockerWorkerRuntimeOutcome(failedLifecycle, "failed"), "failed");
});

test("a prelaunch not-run outcome stays not-run and a complete worker keeps its result", () => {
  const notStarted = { started: false, exit_observed: false, code: null, signal: null,
    close_observed: false, timed_out: false, close_wait_expired: false };
  const success = { started: true, exit_observed: true, code: 0, signal: null,
    close_observed: true, timed_out: false, close_wait_expired: false };
  assert.equal(dockerWorkerRuntimeOutcome(notStarted, "not-run"), "not-run");
  assert.equal(dockerWorkerRuntimeOutcome(notStarted, "ready"), "not-run");
  assert.equal(dockerWorkerRuntimeOutcome(success, "ready"), "ready");
});

test("container evidence serializes unknown exit separately from stdio closure", () => {
  const record = {};
  recordDockerChildLifecycle(record, { started: true, exit_observed: false, code: null, signal: null,
    close_observed: true, timed_out: false, close_wait_expired: false });
  assert.deepEqual(record.docker_cli, { started: true, exit_observed: false, code: null, signal: null,
    close_observed: true, timed_out: false, close_wait_expired: false });
});

test("a pre-spawn child error marks its container attempt as never started", async () => {
  const child = new EventEmitter();
  child.kill = () => true;
  const record = { attempted: true };
  const resultPromise = waitForDockerChild(child, { timeoutMs: 100, onPreSpawnError: () => { record.attempted = false; } });
  child.emit("error", new Error("spawn failed"));
  const result = await resultPromise;
  assert.equal(result.started, false);
  assert.equal(record.attempted, false);
  assert.equal(result.error.message, "spawn failed");
});

test("post-spawn errors wait for close and do not erase a successful final exit", async () => {
  const child = new EventEmitter();
  child.kill = () => true;
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  child.emit("error", new Error("late signal error"));
  child.emit("exit", 0, null);
  child.emit("close", 0, null);
  const result = await resultPromise;
  assert.equal(result.started, true);
  assert.equal(result.exit_observed, true);
  assert.equal(result.code, 0);
  assert.equal(result.close_observed, true);
  assert.equal(result.error.message, "late signal error");
  assert.equal(dockerCommandFailed(result), false);
  assert.equal(clock.pending(), 0, "normal close clears the bounded wait timer");
});

test("close without an exit event cannot supply code or signal", async () => {
  const child = controlledChild();
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  child.emit("close", 0, null);
  const result = await resultPromise;
  child.emit("exit", 0, null);
  assert.equal(result.exit_observed, false);
  assert.equal(result.close_observed, true);
  assert.equal(result.code, null);
  assert.equal(result.signal, null);
  assert.equal(dockerCommandFailed(result), true);
  assert.equal(clock.pending(), 0);
});

test("deadline with open stdio after observed exit sends no signals and remains failed", async () => {
  const child = controlledChild();
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  child.emit("exit", 0, null);
  await clock.advance(10);
  await clock.advance(10);
  const result = await resultPromise;
  assert.deepEqual(child.signals, []);
  assert.equal(result.started, true);
  assert.equal(result.exit_observed, true);
  assert.equal(result.code, 0);
  assert.equal(result.close_observed, false);
  assert.equal(result.close_wait_expired, true);
  assert.equal(result.timed_out, true);
  assert.equal(dockerCommandFailed(result), true);
  assert.equal(dockerExitDescription(result), "timed-out after exit=0; stdio-close-unobserved");
});

test("timeout sends TERM then KILL only until exit is observed", async () => {
  const child = controlledChild({ killResult: true });
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  await clock.advance(10);
  assert.deepEqual(child.signals, ["SIGTERM"]);
  await clock.advance(4);
  assert.deepEqual(child.signals, ["SIGTERM", "SIGKILL"]);
  child.emit("exit", 0, null);
  await clock.advance(6);
  const result = await resultPromise;
  child.emit("close", 0, null);
  assert.deepEqual(child.signals, ["SIGTERM", "SIGKILL"]);
  assert.equal(result.exit_observed, true);
  assert.equal(result.code, 0);
  assert.equal(result.close_observed, false);
  assert.equal(result.timed_out, true);
  assert.equal(result.close_wait_expired, true);
  assert.equal(dockerCommandFailed(result), true);
});

test("exit during TERM grace prevents KILL and still waits for stdio close", async () => {
  const child = controlledChild();
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  await clock.advance(10);
  child.emit("exit", 2, null);
  await clock.advance(4);
  assert.deepEqual(child.signals, ["SIGTERM"]);
  child.emit("close", 2, null);
  const result = await resultPromise;
  assert.equal(result.exit_observed, true);
  assert.equal(result.close_observed, true);
  assert.equal(result.code, 2);
  assert.equal(result.timed_out, true);
  assert.equal(dockerCommandFailed(result), true);
});

test("no observed exit after escalation is unknown even when kill returns true", async () => {
  const child = controlledChild({ killResult: true });
  const clock = controlledTimers();
  child.stdout.destroy = () => {
    child.destroyedStreams.push("stdout");
    child.emit("close", 0, null);
  };
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  await clock.advance(20);
  const result = await resultPromise;
  assert.deepEqual(child.signals, ["SIGTERM", "SIGKILL"]);
  assert.deepEqual(child.destroyedStreams, ["stdin", "stdout", "stderr"]);
  assert.equal(child.unrefCalled, true);
  assert.equal(result.exit_observed, false);
  assert.equal(result.code, null);
  assert.equal(result.signal, null);
  assert.equal(result.close_observed, false);
  assert.equal(result.close_wait_expired, true);
  assert.equal(dockerCommandFailed(result), true);
  assert.equal(dockerExitDescription(result), "timed-out; exit-status-unobserved");
  assert.equal(clock.pending(), 0);
  child.emit("exit", 0, null);
  child.emit("close", 0, null);
  assert.equal(result.exit_observed, false, "late events cannot rewrite the timeout snapshot");
});

test("an observed signal exit remains distinct from an unknown exit", async () => {
  const child = controlledChild();
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  child.emit("exit", null, "SIGTERM");
  child.emit("close", null, "SIGTERM");
  const result = await resultPromise;
  assert.equal(result.exit_observed, true);
  assert.equal(result.code, null);
  assert.equal(result.signal, "SIGTERM");
  assert.equal(result.close_observed, true);
  assert.equal(dockerExitDescription(result), "signal=SIGTERM");
  assert.equal(dockerCommandFailed(result), true);
});

test("throwing kill calls are recorded but do not fabricate exit evidence", async () => {
  const child = controlledChild({ killError: new Error("kill failed") });
  const clock = controlledTimers();
  const resultPromise = waitForDockerChild(child, fakeTimerOptions(clock));
  child.emit("spawn");
  await clock.advance(20);
  const result = await resultPromise;
  assert.deepEqual(child.signals, ["SIGTERM", "SIGKILL"]);
  assert.equal(result.error.message, "kill failed");
  assert.equal(result.exit_observed, false);
  assert.equal(result.signal, null);
  assert.equal(dockerCommandFailed(result), true);
});

test("a real child reports exit before close and only passes after output drains", async t => {
  const child = spawn(process.execPath, ["-e", "process.stdout.write('bounded-child-marker\\n')"], { stdio: ["ignore", "pipe", "pipe"] });
  t.after(() => {
    if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL");
  });
  const events = [];
  let stdout = "";
  child.once("exit", () => events.push("exit"));
  child.once("close", () => events.push("close"));
  child.stdout.on("data", chunk => { stdout += chunk.toString(); });
  const resultPromise = waitForDockerChild(child, { timeoutMs: 2_000 });
  const result = await resultPromise;
  assert.deepEqual(events, ["exit", "close"]);
  assert.equal(stdout, "bounded-child-marker\n");
  assert.equal(result.started, true);
  assert.equal(result.exit_observed, true);
  assert.equal(result.code, 0);
  assert.equal(result.close_observed, true);
  assert.equal(dockerCommandFailed(result), false);
});
