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

// The third, fourth and fifth cores' builds fetch their source first; this
// stands in for git and reports the pinned revision.
const PINS = {
  "scripts/build-web-geosatchel.sh": "4af406df89ce94f452360de1f8052b84606d5432",
  "scripts/build-web-gabbaboy.sh": "8125c53e39102f98e68c29974dbc8e8fb6bebae6",
  "scripts/build-web-cogmaster.sh": "ce0bbf73fff659c30f5f651fee43f42b46245302",
};
const git = pin => `#!/usr/bin/env bash
case " $* " in
  *" clone "*) mkdir -p "\${@: -1}" ;;
  *" rev-parse "*) echo ${pin} ;;
esac
`;

async function interrupt(script, signal, args = dir => ["--build-only"]) {
  const dir = await mkdtemp(join(tmpdir(), "libfuturo-interrupt-"));
  await writeFile(join(dir, "docker"), DOCKER);
  await chmod(join(dir, "docker"), 0o755);
  if (Object.hasOwn(PINS, script)) {
    await writeFile(join(dir, "git"), git(PINS[script]));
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
  for (const script of Object.keys(PINS)) {
    test(`${signal} stops ${script} and removes its container`,
      () => interrupt(script, signal, dir => [join(dir, "out")]));
  }
}
