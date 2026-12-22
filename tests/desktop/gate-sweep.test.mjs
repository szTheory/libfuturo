// SPDX-License-Identifier: Apache-2.0
// Negative control for the desktop gate survivor sweep (CR-01). The gate
// scripts run under `set -euo pipefail`, so a bare harness invocation would
// abort before the sweep on a harness failure. These tests source the shared
// scripts/lib/desktop-gate-sweep.sh helper with stubbed pgrep/kill and prove:
//   - a forced harness failure still runs the sweep and returns the harness status
//   - a clean harness with no survivors returns 0 and sweeps nothing
//   - a surviving process makes the script exit non-zero after TERM and KILL
import test from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const LIB = path.resolve(HERE, "../../scripts/lib/desktop-gate-sweep.sh");

function makeStubs(pgrepOutputs) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-gate-sweep-"));
  const counter = path.join(dir, "pgrep.count");
  fs.writeFileSync(counter, "0");
  const pgrep = path.join(dir, "pgrep");
  const cases = pgrepOutputs
    .map((output, index) => `  ${index + 1}) printf '%s\\n' "${output}" ;;`)
    .join("\n");
  fs.writeFileSync(
    pgrep,
    `#!/usr/bin/env bash
n=$(cat "${counter}")
n=$((n + 1))
printf '%s' "$n" > "${counter}"
case "$n" in
${cases}
  *) printf '\\n' ;;
esac
`,
  );
  fs.chmodSync(pgrep, 0o755);
  const kill = path.join(dir, "kill");
  const killLog = path.join(dir, "kill.log");
  fs.writeFileSync(kill, `#!/usr/bin/env bash
printf '%s\\n' "$*" >> "${killLog}"
`);
  fs.chmodSync(kill, 0o755);
  return { dir, pgrep, kill, killLog };
}

function runSweep({ pgrepOutputs, harnessExit }) {
  const stubs = makeStubs(pgrepOutputs);
  const script = `set -euo pipefail
source "${LIB}"
run_gate_then_sweep "BUNDLE --gate" bash -c "exit ${harnessExit}"
`;
  const result = spawnSync("bash", ["-c", script], {
    env: {
      ...process.env,
      GATE_PGREP: stubs.pgrep,
      GATE_KILL: stubs.kill,
      GATE_SWEEP_GRACE_SECONDS: "0",
    },
    encoding: "utf8",
  });
  const killLog = fs.existsSync(stubs.killLog) ? fs.readFileSync(stubs.killLog, "utf8") : "";
  fs.rmSync(stubs.dir, { recursive: true, force: true });
  return { status: result.status, stderr: result.stderr, killLog };
}

test("a forced harness failure still runs the sweep and returns the harness status", () => {
  const result = runSweep({ pgrepOutputs: ["4242"], harnessExit: 7 });
  assert.equal(result.status, 7);
  assert.match(result.killLog, /-TERM 4242/);
  assert.match(result.stderr, /surviving --gate Electron processes: 4242/);
});

test("a clean harness with no survivors returns 0 and sweeps nothing", () => {
  const result = runSweep({ pgrepOutputs: [""], harnessExit: 0 });
  assert.equal(result.status, 0);
  assert.equal(result.killLog, "");
});

test("a surviving process fails the script after TERM and KILL", () => {
  const result = runSweep({ pgrepOutputs: ["4242", "4242"], harnessExit: 0 });
  assert.equal(result.status, 1);
  assert.match(result.killLog, /-TERM 4242/);
  assert.match(result.killLog, /-KILL 4242/);
});
