// SPDX-License-Identifier: Apache-2.0
// Ctrl-C or kill must stop a build script's container at once. A stand-in
// docker on PATH plays the daemon, so Docker itself is not needed.
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { existsSync } from "node:fs";
import { chmod, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { delimiter, join } from "node:path";
import test from "node:test";
import { setTimeout as delay } from "node:timers/promises";

import { ROOT } from "./fixtures.mjs";

// "run" stays up, deaf to signals, until "rm -f" takes the container away.
const DOCKER = `#!/usr/bin/env bash
case "$1" in
  run)
    trap '' INT TERM
    printf '%s\\n' "$*" >"$FAKE_DIR/run"
    for _ in $(seq 100); do
      [[ -e "$FAKE_DIR/removed" ]] && exit 137
      sleep 0.1
    done ;;
  rm) printf '%s\\n' "$*" >"$FAKE_DIR/removed" ;;
esac
`;

// The third core's build fetches its source first; this stands in for git.
const GIT = `#!/usr/bin/env bash
case " $* " in
  *" clone "*) mkdir -p "\${@: -1}" ;;
  *" rev-parse "*) echo 22268a976540f96ee785eb190efd67f043a61379 ;;
esac
`;

async function interrupt(script, signal, args = dir => ["--build-only"]) {
  const dir = await mkdtemp(join(tmpdir(), "libfuturo-interrupt-"));
  await writeFile(join(dir, "docker"), DOCKER);
  await chmod(join(dir, "docker"), 0o755);
  if (script.includes("geosatchel")) {
    await writeFile(join(dir, "git"), GIT);
    await chmod(join(dir, "git"), 0o755);
  }
  // Its own process group, which is what Ctrl-C in a terminal signals.
  const child = spawn("bash", [join(ROOT, script), ...args(dir)], {
    detached: true,
    stdio: "ignore",
    env: { ...process.env, FAKE_DIR: dir, PATH: `${dir}${delimiter}${process.env.PATH}` },
  });
  const exited = new Promise(done => child.on("exit", code => done(code)));
  try {
    for (let tries = 0; !existsSync(join(dir, "run")); tries += 1) {
      assert.ok(tries < 100, "docker run was never reached");
      await delay(50);
    }
    const run = await readFile(join(dir, "run"), "utf8");
    const name = run.match(/--name (\S+)/)[1];
    process.kill(signal === "SIGINT" ? -child.pid : child.pid, signal);
    const code = await Promise.race([exited, delay(3000, "still running", { ref: false })]);
    assert.equal(code, signal === "SIGINT" ? 130 : 143);
    assert.equal(await readFile(join(dir, "removed"), "utf8"), `rm -f ${name}\n`);
    assert.match(run, / --init /, "signals reach the build inside the container");
  } finally {
    try { process.kill(-child.pid, "SIGKILL"); } catch { /* the group is gone */ }
    await rm(dir, { recursive: true, force: true });
  }
}

for (const signal of ["SIGINT", "SIGTERM"]) {
  test(`${signal} stops scripts/play-web.sh and removes its container`,
    () => interrupt("scripts/play-web.sh", signal));
  test(`${signal} stops scripts/build-web-geosatchel.sh and removes its container`,
    () => interrupt("scripts/build-web-geosatchel.sh", signal, dir => [join(dir, "out")]));
}
