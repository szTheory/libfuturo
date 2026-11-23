import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { chmod, mkdtemp, mkdir, readFile, readdir, rm, symlink, writeFile } from "node:fs/promises";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const PROJECT_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const WRAPPER_SOURCE = path.join(PROJECT_ROOT, "scripts/check-browser-host-worktree.sh");
const PLAYER_SOURCE = process.env.LIBFUTURO_TEST_MAC_PLAYER ??
  path.join(PROJECT_ROOT, "scripts/check-browser-macos-player.sh");

async function makeWrapperScratch(t) {
  const scratch = await mkdtemp(path.join(os.tmpdir(), "libfuturo-shell-cleanup-"));
  t.after(() => rm(scratch, { recursive: true, force: true }));
  const repo = path.join(scratch, "repo");
  const temp = path.join(scratch, "tmp");
  const bin = path.join(scratch, "bin");
  await Promise.all([mkdir(repo), mkdir(temp), mkdir(bin)]);

  const wrapper = await readFile(process.env.LIBFUTURO_TEST_WORKTREE_WRAPPER ?? WRAPPER_SOURCE, "utf8");
  await writeFile(path.join(repo, "check-browser-host-worktree.sh"), wrapper, { mode: 0o755 });
  await writeFile(path.join(repo, ".gitignore"), "build/\n");
  await mkdir(path.join(repo, "scripts"));
  await writeFile(path.join(repo, "scripts/check-browser-package.sh"), `#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/browser-package/stub/evidence
printf 'compile route passed\\n' > build/browser-package/stub/evidence/compile-route.log
printf 'consumer route passed\\n' > build/browser-package/stub/evidence/consumer-report.json
exit "\${LIBFUTURO_STUB_STATUS:-0}"
`, { mode: 0o755 });

  const realCp = execFileSync("which", ["cp"], { encoding: "utf8" }).trim();
  const realMkdir = execFileSync("which", ["mkdir"], { encoding: "utf8" }).trim();
  const realRm = execFileSync("which", ["rm"], { encoding: "utf8" }).trim();
  await writeFile(path.join(bin, "cp"), `#!/usr/bin/env bash
for arg in "$@"; do
  case "$arg" in
    */build/browser-host-worktree/*/api7-package/consumer-report.json|*/build/browser-host-worktree/*/consumer-report.json)
      printf '%s\\n' "$*" >> "$FAULT_LOG"
      if [[ -n "\${FAIL_EVIDENCE_COPY:-}" && ! -e "$FAULT_MARKER" ]]; then
        : > "$FAULT_MARKER"
        exit 39
      fi
      ;;
  esac
done
exec "${realCp}" "$@"
`);
  await writeFile(path.join(bin, "mkdir"), `#!/usr/bin/env bash
for arg in "$@"; do
  case "$arg" in
    */build/browser-host-worktree/*)
      printf '%s\\n' "$*" >> "$FAULT_LOG"
      if [[ -n "\${FAIL_EVIDENCE_DIRECTORY:-}" && ! -e "$FAULT_MARKER" ]]; then
        : > "$FAULT_MARKER"
        exit 38
      fi
      ;;
  esac
done
exec "${realMkdir}" "$@"
`);
  await writeFile(path.join(bin, "rm"), `#!/usr/bin/env bash
for arg in "$@"; do
  case "$arg" in
    */libfuturo-browser-host.*)
      printf '%s\\n' "$arg" >> "$RM_LOG"
      if [[ -n "\${FAIL_SNAPSHOT_REMOVE:-}" ]]; then exit 41; fi
      ;;
  esac
done
exec "${realRm}" "$@"
`);
  await Promise.all(["cp", "mkdir", "rm"].map(name => chmod(path.join(bin, name), 0o755)));

  execFileSync("git", ["init", "--quiet"], { cwd: repo });
  execFileSync("git", ["config", "user.name", "Shell Cleanup Test"], { cwd: repo });
  execFileSync("git", ["config", "user.email", "shell-cleanup@localhost"], { cwd: repo });
  execFileSync("git", ["add", "--all"], { cwd: repo });
  execFileSync("git", ["commit", "--quiet", "-m", "scratch browser wrapper"], { cwd: repo });

  return {
    scratch, repo, temp, bin,
    run(extraEnv = {}) {
      return spawnSync(path.join(repo, "check-browser-host-worktree.sh"), ["all"], {
        cwd: repo,
        encoding: "utf8",
        env: {
          ...process.env,
          PATH: `${bin}${path.delimiter}${process.env.PATH}`,
          TMPDIR: temp,
          FAULT_LOG: path.join(scratch, "faults.log"),
          FAULT_MARKER: path.join(scratch, "fault-once"),
          RM_LOG: path.join(scratch, "rm.log"),
          ...extraEnv,
        },
      });
    },
  };
}

async function findNamedFile(root, name) {
  let entries;
  try {
    entries = await readdir(root, { withFileTypes: true });
  } catch {
    return undefined;
  }
  for (const entry of entries) {
    const candidate = path.join(root, entry.name);
    if (entry.isFile() && entry.name === name) return candidate;
    if (entry.isDirectory()) {
      const nested = await findNamedFile(candidate, name);
      if (nested) return nested;
    }
  }
  return undefined;
}

async function makeMacCleanupScratch(t) {
  const scratch = await mkdtemp(path.join(os.tmpdir(), "libfuturo-mac-cleanup-"));
  t.after(() => rm(scratch, { recursive: true, force: true }));
  const fixture = path.join(scratch, "run", "fixtures-owned");
  const extraction = path.join(scratch, "run", "chrome-owned");
  const cache = path.join(scratch, "cache");
  const partial = path.join(cache, "chrome.partial-owned");
  const pinned = path.join(cache, "chrome-pinned.zip");
  const unrelated = path.join(scratch, "unrelated-sentinel");
  const bin = path.join(scratch, "bin");
  await mkdir(cache);
  await Promise.all([
    mkdir(fixture, { recursive: true }), mkdir(extraction, { recursive: true }),
    mkdir(bin), writeFile(partial, "partial"), writeFile(pinned, "pinned"),
    writeFile(unrelated, "unrelated"),
  ]);

  const player = await readFile(PLAYER_SOURCE, "utf8");
  const seamStart = player.indexOf('FIXTURE_DIR=""\nCHROME_EXTRACT_DIR=""');
  const trapEnd = player.indexOf("trap cleanup_on_exit EXIT", seamStart);
  assert.ok(seamStart >= 0 && trapEnd >= 0, "the owned-input cleanup seam remains available in the Mac route");
  const seam = player.slice(seamStart, trapEnd + "trap cleanup_on_exit EXIT".length);
  const seamPath = path.join(scratch, "cleanup-seam.sh");
  await writeFile(seamPath, seam);

  const realRm = execFileSync("which", ["rm"], { encoding: "utf8" }).trim();
  const logPath = path.join(scratch, "rm.log");
  const binPath = path.join(bin, "rm");
  await writeFile(binPath, `#!/usr/bin/env bash
for arg in "$@"; do
  if [[ "$arg" == "$FIXTURE_PATH" || "$arg" == "$EXTRACTION_PATH" || "$arg" == "$PARTIAL_PATH" ]]; then
    printf '%s\\n' "$arg" >> "$RM_LOG"
  fi
  if [[ "$arg" == "$FIXTURE_PATH" && -n "\${FAIL_FIXTURE_REMOVE:-}" ]]; then exit 43; fi
done
exec "${realRm}" "$@"
`);
  await chmod(binPath, 0o755);

  return {
    scratch, fixture, extraction, partial, pinned, unrelated, logPath,
    async run({ routeStatus = 0, earlyExit = false, failFixture = false, reportExists = true } = {}) {
      const reportPath = path.join(scratch, "report.json");
      if (reportExists) {
        await writeFile(reportPath, JSON.stringify({ cleanup: {}, scenarios: [{ name: "cleanup", details: {} }] }));
      } else {
        await rm(reportPath, { force: true });
      }
      const shell = `set -euo pipefail
readonly CFT_DOWNLOAD_TEMP="$PARTIAL_PATH"
readonly ROOT_DIR="$SCRATCH_ROOT"
source "$CLEANUP_SEAM"
FIXTURE_DIR="$FIXTURE_PATH"
CHROME_EXTRACT_DIR="$EXTRACTION_PATH"
if [[ "$EARLY_EXIT" == 1 ]]; then exit "$ROUTE_STATUS"; fi
if finish_browser_route "$ROUTE_STATUS" "$REPORT_PATH"; then
  exit 0
else
  finish_status="$?"
  exit "$finish_status"
fi
`;
      return spawnSync("/bin/bash", ["-c", shell], {
        cwd: scratch,
        encoding: "utf8",
        env: {
          ...process.env,
          PATH: `${bin}${path.delimiter}${process.env.PATH}`,
          FIXTURE_PATH: fixture,
          EXTRACTION_PATH: extraction,
          PARTIAL_PATH: partial,
          REPORT_PATH: reportPath,
          CLEANUP_SEAM: seamPath,
          SCRATCH_ROOT: scratch,
          RM_LOG: logPath,
          ROUTE_STATUS: String(routeStatus),
          EARLY_EXIT: earlyExit ? "1" : "0",
          FAIL_FIXTURE_REMOVE: failFixture ? "1" : "",
        },
      });
    },
  };
}

test("worktree wrapper preserves success evidence and removes its snapshot", async t => {
  const scratch = await makeWrapperScratch(t);
  const result = scratch.run();
  assert.equal(result.status, 0, result.stderr);
  const evidenceRoot = path.join(scratch.repo, "build/browser-host-worktree");
  const consumerLog = await findNamedFile(evidenceRoot, "consumer-report.json");
  assert.ok(consumerLog, "the stub route evidence is preserved");
  assert.equal(await readFile(consumerLog, "utf8"), "consumer route passed\n");
  const removals = await readFile(path.join(scratch.scratch, "rm.log"), "utf8");
  const snapshot = removals.trim();
  assert.match(snapshot, /^.*\/libfuturo-browser-host\./);
  assert.deepEqual(await readdir(scratch.temp), []);
});

test("evidence-copy failure is retained while later evidence and snapshot cleanup proceed", async t => {
  const scratch = await makeWrapperScratch(t);
  const result = scratch.run({ FAIL_EVIDENCE_COPY: "1" });
  assert.notEqual(result.status, 0, `${result.stdout}\n${result.stderr}`);
  assert.match(result.stderr, /evidence preservation failed/);
  const evidenceRoot = path.join(scratch.repo, "build/browser-host-worktree");
  const compileLog = await findNamedFile(evidenceRoot, "compile-route.log");
  assert.ok(compileLog, "a later evidence copy still succeeds after an earlier copy failure");
  assert.equal(await readFile(compileLog, "utf8"), "compile route passed\n");
  assert.ok(await findNamedFile(evidenceRoot, "snapshot.txt"), "snapshot identity writing proceeds after copy failure");
  assert.deepEqual(await readdir(scratch.temp), []);
});

test("evidence-directory and snapshot-removal failures fail a successful route", async t => {
  const scratch = await makeWrapperScratch(t);
  const result = scratch.run({ FAIL_EVIDENCE_DIRECTORY: "1", FAIL_SNAPSHOT_REMOVE: "1" });
  assert.notEqual(result.status, 0, `${result.stdout}\n${result.stderr}`);
  assert.match(result.stderr, /evidence preservation failed/);
  assert.match(result.stderr, /snapshot removal failed/);
  const removals = await readFile(path.join(scratch.scratch, "rm.log"), "utf8");
  const snapshot = removals.trim();
  assert.match(snapshot, /^.*\/libfuturo-browser-host\./);
  assert.deepEqual(await readdir(scratch.temp), [path.basename(snapshot)]);
});

test("original route failure takes precedence over preservation and removal failures", async t => {
  const scratch = await makeWrapperScratch(t);
  const result = scratch.run({
    LIBFUTURO_STUB_STATUS: "23",
    FAIL_EVIDENCE_COPY: "1",
    FAIL_SNAPSHOT_REMOVE: "1",
  });
  assert.equal(result.status, 23, `${result.stdout}\n${result.stderr}`);
  assert.match(result.stderr, /evidence preservation failed/);
  assert.match(result.stderr, /snapshot removal failed/);
  assert.equal((await readFile(path.join(scratch.scratch, "rm.log"), "utf8")).trim().split("\n").length, 1);
});

test("worktree wrapper does not register cleanup without a snapshot", async t => {
  const scratch = await makeWrapperScratch(t);
  const result = scratch.run({ TMPDIR: path.join(scratch.scratch, "missing-tmp") });
  assert.equal(result.status, 1, `${result.stdout}\n${result.stderr}`);
  assert.match(result.stderr, /could not allocate a temporary browser worktree snapshot/);
  await assert.rejects(readFile(path.join(scratch.scratch, "rm.log")), { code: "ENOENT" });
});

test("Mac cleanup removes each owned input independently and reports actual absence", async t => {
  const scratch = await makeMacCleanupScratch(t);
  const result = await scratch.run({ failFixture: true });
  assert.equal(result.status, 43, `${result.stdout}\n${result.stderr}`);
  const attempted = (await readFile(scratch.logPath, "utf8")).trim().split("\n");
  assert.deepEqual(attempted, [scratch.fixture, scratch.extraction, scratch.partial]);
  assert.equal(await readFile(scratch.pinned, "utf8"), "pinned");
  assert.equal(await readFile(scratch.unrelated, "utf8"), "unrelated");
  const report = JSON.parse(await readFile(path.join(scratch.scratch, "report.json"), "utf8"));
  assert.equal(report.cleanup.generated_fixtures_removed, false);
  assert.equal(report.cleanup.browser_extraction_removed, true);
  assert.deepEqual(report.scenarios[0].details, report.cleanup);
});

test("Mac normal completion records successful cleanup before qualification", async t => {
  const scratch = await makeMacCleanupScratch(t);
  const result = await scratch.run();
  assert.equal(result.status, 0, `${result.stdout}\n${result.stderr}`);
  assert.deepEqual((await readFile(scratch.logPath, "utf8")).trim().split("\n"),
    [scratch.fixture, scratch.extraction, scratch.partial]);
  const report = JSON.parse(await readFile(path.join(scratch.scratch, "report.json"), "utf8"));
  assert.equal(report.cleanup.generated_fixtures_removed, true);
  assert.equal(report.cleanup.browser_extraction_removed, true);
  assert.deepEqual(report.scenarios[0].details, report.cleanup);
  assert.equal(await readFile(scratch.pinned, "utf8"), "pinned");
  assert.equal(await readFile(scratch.unrelated, "utf8"), "unrelated");
});

test("Mac cleanup evidence treats a dangling owned symlink as still present", async t => {
  const scratch = await makeMacCleanupScratch(t);
  await rm(scratch.fixture, { recursive: true });
  await symlink("missing-fixture-target", scratch.fixture);
  const result = await scratch.run({ failFixture: true });
  assert.equal(result.status, 43, `${result.stdout}\n${result.stderr}`);
  const report = JSON.parse(await readFile(path.join(scratch.scratch, "report.json"), "utf8"));
  assert.equal(report.cleanup.generated_fixtures_removed, false);
  assert.equal(report.cleanup.browser_extraction_removed, true);
});

test("Mac EXIT cleanup keeps an earlier setup failure and does not retry normal cleanup", async t => {
  const scratch = await makeMacCleanupScratch(t);
  const early = await scratch.run({ routeStatus: 19, earlyExit: true, failFixture: true });
  assert.equal(early.status, 19, `${early.stdout}\n${early.stderr}`);
  const attempted = (await readFile(scratch.logPath, "utf8")).trim().split("\n");
  assert.deepEqual(attempted, [scratch.fixture, scratch.extraction, scratch.partial]);
  assert.equal(await readFile(scratch.pinned, "utf8"), "pinned");
  assert.equal(await readFile(scratch.unrelated, "utf8"), "unrelated");
});

test("Mac normal completion uses shared cleanup and keeps browser status over report failure", async t => {
  const scratch = await makeMacCleanupScratch(t);
  const result = await scratch.run({ routeStatus: 17, failFixture: true, reportExists: false });
  assert.equal(result.status, 17, `${result.stdout}\n${result.stderr}`);
  const attempted = (await readFile(scratch.logPath, "utf8")).trim().split("\n");
  assert.deepEqual(attempted, [scratch.fixture, scratch.extraction, scratch.partial]);

  const player = await readFile(PLAYER_SOURCE, "utf8");
  const normalCompletion = player.indexOf('if finish_browser_route "$BROWSER_STATUS" "$BROWSER_REPORT"; then');
  const validation = player.indexOf('node "$ROOT_DIR/tests/browser/mac-player-evidence.mjs"', normalCompletion);
  assert.ok(normalCompletion >= 0 && validation > normalCompletion,
    "the normal browser path must finish cleanup and report publication before qualification validation");
});
