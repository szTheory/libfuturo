// SPDX-License-Identifier: Apache-2.0
// N8: a probe run that exits nonzero must leave its result under a
// `.failed.json` name so `--reuse` cannot mistake it for a completed step.
// The Swift probe writes the calibration snapshots; this test covers the
// Node-side artifact contract the latency runner depends on.
import assert from "node:assert/strict";
import { chmodSync, existsSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";

import { runProbe } from "./key-picture.mjs";

function fakeProbe(dir, name, json, code) {
  const path = join(dir, name);
  writeFileSync(path, `#!/bin/sh
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --out) out="$2"; shift 2 ;;
    *) shift ;;
  esac
done
printf '%s' '${json}' > "$out"
exit ${code}
`);
  chmodSync(path, 0o755);
  return path;
}

test("a failed probe result is kept as .failed.json and the run rejects (N8)", async () => {
  const dir = mkdtempSync(join(tmpdir(), "lf-probe-fail-"));
  const error = "the second key changed only 0 points";
  const probe = fakeProbe(dir, "fail.sh", `{"error":"${error}"}`, 1);
  const out = join(dir, "browser-screen.json");

  await assert.rejects(runProbe(probe, [], out), new RegExp(error));
  assert.equal(existsSync(out), false, "a failed result must not keep its completed name");
  const failed = out.replace(/\.json$/, ".failed.json");
  assert.equal(existsSync(failed), true, "the failed result is kept for diagnosis");
  assert.equal(JSON.parse(readFileSync(failed, "utf8")).error, error);
});

test("a successful probe result stays .json and the run resolves (N8 control)", async () => {
  const dir = mkdtempSync(join(tmpdir(), "lf-probe-ok-"));
  const probe = fakeProbe(dir, "ok.sh", '{"presses":[]}', 0);
  const out = join(dir, "browser-screen.json");

  const result = await runProbe(probe, [], out);
  assert.deepEqual(result, { presses: [] });
  assert.equal(existsSync(out), true, "a completed result keeps its .json name");
  assert.equal(existsSync(out.replace(/\.json$/, ".failed.json")), false);
});
