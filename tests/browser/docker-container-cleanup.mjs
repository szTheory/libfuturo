import { lstat, readFile } from "node:fs/promises";
import path from "node:path";

const CONTAINER_ID = /^[a-f0-9]{64}$/;
const RUN_NAME = /^lf-api7-(?:preflight|ready)-[a-f0-9]{24}$/;

function listContainerIds(result) {
  if (!result || result.error || result.status !== 0) return null;
  const lines = String(result.stdout ?? "").split(/\r?\n/).filter(Boolean);
  if (lines.some(line => !CONTAINER_ID.test(line))) return null;
  return new Set(lines);
}

function finish(record, retired, reason) {
  record.retired = retired;
  record.reason = reason;
  return { retired, reason, container_id: record.container_id ?? null };
}

export function trackContainer(report, name, cidFilePath, { primary = false } = {}) {
  if (!RUN_NAME.test(name) || path.basename(cidFilePath) !== `${name}.cid`) {
    throw new Error("invalid run-owned container identity");
  }
  report.cleanup.container_runs ??= [];
  const record = { name, cid_file: path.basename(cidFilePath), attempted: false, retired: false, reason: "not attempted" };
  report.cleanup.container_runs.push(record);
  if (primary) report.cleanup.container_name = name;
  report.cleanup.container_retired = false;
  return record;
}

export async function retireContainerRun(record, runDir, runDocker) {
  if (!record.attempted) return finish(record, true, "Docker process did not start");
  if (!RUN_NAME.test(record.name) || record.cid_file !== `${record.name}.cid`) {
    return finish(record, false, "container record is not run-owned");
  }

  const cidFilePath = path.join(runDir, record.cid_file);
  let id;
  try {
    const metadata = await lstat(cidFilePath);
    if (!metadata.isFile() || metadata.isSymbolicLink()) {
      return finish(record, false, "Docker cidfile is not a regular non-symlink file");
    }
    id = (await readFile(cidFilePath, "utf8")).trim();
  } catch {
    return finish(record, false, "Docker did not provide a container ID");
  }
  if (!CONTAINER_ID.test(id)) return finish(record, false, "Docker cidfile did not contain a full container ID");
  record.container_id = id;

  const list = () => listContainerIds(runDocker("container", "ls", "--all", "--no-trunc", "--format", "{{.ID}}"));
  const before = list();
  if (!before) return finish(record, false, "Docker could not confirm the container list");
  if (!before.has(id)) return finish(record, true, "Docker-confirmed container ID is absent");

  runDocker("rm", "-f", id);
  const after = list();
  if (!after) return finish(record, false, "Docker could not confirm cleanup after removal");
  if (after.has(id)) return finish(record, false, "container remains after removal");
  return finish(record, true, "Docker-confirmed container ID is absent after removal");
}

export function applyContainerCleanup(report, results) {
  report.cleanup.container_retired = results.every(result => result.retired);
  if (!report.cleanup.container_retired) {
    report.cleanup.container_cleanup_errors = results.filter(result => !result.retired)
      .map(({ name, reason }) => ({ name, reason }));
    if (report.runtime_outcome === "ready") {
      report.runtime_outcome = "failed";
      report.first_stage = { name: "cleanup", status: "failed", reason: "Docker could not confirm retirement of every run-owned container" };
    }
  }
  return report.cleanup.container_retired;
}

export function dockerCommandFailed(result) {
  return !result?.started || Boolean(result.timed_out) || !result.exit_observed ||
    !result.close_observed || Boolean(result.close_wait_expired) || result.code !== 0 || Boolean(result.signal);
}

export function dockerWorkerRuntimeOutcome(result, workerOutcome) {
  if (!dockerCommandFailed(result)) return workerOutcome;
  if (result.started) return "failed";
  return workerOutcome === "ready" ? "not-run" : workerOutcome;
}

export function dockerExitDescription(result) {
  if (!result?.started) return "launch-error";
  const status = !result.exit_observed ? null : Number.isInteger(result.code)
    ? `exit=${result.code}` : result.signal ? `signal=${result.signal}` : "exit-status-unobserved";
  if (result.timed_out) {
    if (!result.exit_observed) return "timed-out; exit-status-unobserved";
    return `timed-out after ${status}${result.close_observed ? "" : "; stdio-close-unobserved"}`;
  }
  if (result.exit_observed && !result.close_observed) return `${status}; stdio-close-unobserved`;
  if (!result.exit_observed && result.close_observed) return "stdio-closed; exit-status-unobserved";
  return status ?? "exit-status-unobserved";
}

export function recordDockerChildLifecycle(record, result) {
  record.docker_cli = {
    started: Boolean(result?.started),
    exit_observed: Boolean(result?.exit_observed),
    code: result?.exit_observed ? result.code ?? null : null,
    signal: result?.exit_observed ? result.signal ?? null : null,
    close_observed: Boolean(result?.close_observed),
    timed_out: Boolean(result?.timed_out),
    close_wait_expired: Boolean(result?.close_wait_expired),
  };
  return record;
}

export function waitForDockerChild(child, {
  timeoutMs = 180_000,
  terminateGraceMs = 4_000,
  killGraceMs = 5_000,
  onPreSpawnError = () => {},
  setTimeoutFn = setTimeout,
  clearTimeoutFn = clearTimeout,
} = {}) {
  return new Promise(resolve => {
    let started = false;
    let exitObserved = false;
    let exitCode = null;
    let exitSignal = null;
    let closeObserved = false;
    let settled = false;
    let timedOut = false;
    let childError = null;
    let timeoutTimer;
    let terminateTimer;
    let settleTimer;
    const finish = (closeWaitExpired = false) => {
      if (settled) return;
      settled = true;
      clearTimeoutFn(timeoutTimer);
      clearTimeoutFn(terminateTimer);
      clearTimeoutFn(settleTimer);
      resolve({
        started,
        exit_observed: exitObserved,
        code: exitObserved ? exitCode : null,
        signal: exitObserved ? exitSignal : null,
        close_observed: closeObserved,
        timed_out: timedOut,
        close_wait_expired: closeWaitExpired,
        error: childError,
      });
    };
    child.once("spawn", () => {
      if (settled) return;
      started = true;
    });
    child.on("error", error => {
      if (settled) return;
      childError ??= error;
      if (!started) {
        onPreSpawnError();
        finish();
      }
    });
    child.once("exit", (code, signal) => {
      if (settled) return;
      exitObserved = true;
      exitCode = code ?? null;
      exitSignal = signal ?? null;
    });
    child.once("close", () => {
      if (settled) return;
      closeObserved = true;
      finish();
    });
    const requestStop = signal => {
      if (settled || exitObserved) return;
      try { child.kill(signal); } catch (error) { childError ??= error; }
    };
    const expireCloseWait = () => {
      if (settled) return;
      // Settle from the observed facts before forced teardown can emit more events.
      finish(true);
      child.stdin?.destroy();
      child.stdout?.destroy();
      child.stderr?.destroy();
      child.unref?.();
    };
    timeoutTimer = setTimeoutFn(() => {
      if (settled) return;
      timedOut = true;
      requestStop("SIGTERM");
      terminateTimer = setTimeoutFn(() => {
        if (settled) return;
        requestStop("SIGKILL");
        settleTimer = setTimeoutFn(expireCloseWait, killGraceMs);
      }, terminateGraceMs);
    }, timeoutMs);
  });
}
