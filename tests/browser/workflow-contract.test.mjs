import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const checker = path.join(root, "cmake/CheckWorkflow.cmake");
const nativePath = path.join(root, ".github/workflows/native.yml");
const palCheckScript = path.join(root, "scripts/check-macos-player-pal.sh");
const checkScript = path.join(root, "scripts/check.sh");
const browserPackageScript = path.join(root, "scripts/check-browser-package.sh");
const browserApi7ConsumerScript = path.join(root, "scripts/check-browser-api7-consumer.sh");
const browserWorktreeScript = path.join(root, "scripts/check-browser-host-worktree.sh");
const expectedCheckScriptSha256 = "ac703ec5f3c89cea0a503b16ddc656038f807b5b1b0f6b845426fe85664b6765";

function checkWorkflow(content, workflowKind = "native") {
  const directory = mkdtempSync(path.join(os.tmpdir(), "libfuturo-workflow-contract-"));
  const file = path.join(directory, "workflow.yml");
  try {
    writeFileSync(file, content);
    return spawnSync("cmake", [`-DWORKFLOW_FILE=${file}`, `-DWORKFLOW_KIND=${workflowKind}`, "-P", checker], {
      cwd: root,
      encoding: "utf8",
    });
  } finally {
    rmSync(directory, { recursive: true, force: true });
  }
}

function insertAfterWorkflowDispatch(source, insertedLine) {
  const marker = "  workflow_dispatch:";
  assert.equal(source.split(marker).length - 1, 1, "native workflow has one standalone workflow_dispatch event");
  return source.replace(marker, `${marker}\n${insertedLine}`);
}

test("native workflow contract accepts manual-only qualification for the paused macOS player", () => {
  const result = checkWorkflow(readFileSync(nativePath, "utf8"));
  assert.equal(result.status, 0, `${result.stdout}\n${result.stderr}`);
});

test("native workflow contract rejects a removed or weakened DMG audio repeat step", () => {
  const source = readFileSync(nativePath, "utf8");
  const step = "      - name: Repeat the DMG audio check\n        run: ./scripts/check-macos-player.sh --tests '^host_dmg_audio$' --repeat 100\n\n";
  assert.equal(source.split(step).length - 1, 1, "authored native workflow has the repeat step once");
  assert.equal(checkWorkflow(source).status, 0);
  const mutations = [
    [source.replace(step, ""), "removed repeat step"],
    [source.replace("--repeat 100", "--repeat 1"), "weakened repeat count"],
  ];
  for (const [content, label] of mutations) {
    assert.notEqual(content, source, `${label} mutation did not match the authored workflow`);
    const result = checkWorkflow(content);
    assert.notEqual(result.status, 0, `${label} mutation was accepted`);
    assert.match(`${result.stdout}\n${result.stderr}`, /authored native workflow differs/, label);
  }
});

test("native PAL workflow contract rejects missing, masked, or weakly identified qualification", () => {
  const source = readFileSync(nativePath, "utf8");
  const palTests = "./scripts/check-macos-player-pal.sh --relocated-tests '^(pal_product_bundle_boundary|pal_product_launch_smoke|host_pal_session|host_pal_timing|host_audio_pal|host_display|host_pal_controls|host_pal_view|native_lifecycle)$'";
  const palStep = `      - name: Qualify the PAL host product\n        run: |\n          ./scripts/check-macos-player-pal.sh --prepare-ci\n          ${palTests}\n          ./scripts/check-macos-player-pal.sh --docs\n`;
  const mutations = [
    [source.replace(palTests, ""), "missing relocated PAL tests"],
    [source.replace(palTests, `${palTests} || true`), "masked PAL test failure"],
    [source.replace(palStep, `${palStep}        continue-on-error: true\n`), "continue-on-error"],
    [source.replace('test -n "${GITHUB_WORKFLOW_REF:-}"', 'test -n "${GITHUB_WORKFLOW:-}"'), "incorrect workflow identity"],
    [source.replace("      contents: read", "      contents: write"), "weakened read-only permission"],
  ];
  for (const [content, label] of mutations) {
    assert.notEqual(content, source, `${label} mutation did not match the authored workflow`);
    const result = checkWorkflow(content);
    assert.notEqual(result.status, 0, `${label} mutation was accepted`);
  }
});

test("PAL CI preparation builds only the pinned host prerequisite without canonical CTests", () => {
  const source = readFileSync(palCheckScript, "utf8");
  const prepareCi = source.match(/prepare_ci\(\) \{([\s\S]*?)\n\}/)?.[1];
  const cacheIdentity = source.match(/validate_api8_cache_identity\(\) \{([\s\S]*?)\n\}/)?.[1];
  assert.ok(prepareCi, "PAL check script exposes prepare_ci");
  assert.ok(cacheIdentity, "PAL check script validates the API 8 cache identity");
  assert.match(prepareCi, /select_native_toolchain/);
  assert.match(prepareCi, /LIBFUTURO_ENABLE_MUHTARI=ON/);
  assert.match(prepareCi, /LIBFUTURO_MUHTARI_API_REVISION=8/);
  assert.match(cacheIdentity, /LIBFUTURO_MUHTARI_CONFIGURED_VERSION:INTERNAL=0\.18\.1/);
  assert.match(cacheIdentity, /LIBFUTURO_MUHTARI_CONFIGURED_SOURCE_REVISION:INTERNAL=/);
  assert.match(prepareCi, /--target \\\n\s+libfuturo muhtari_api8_pal_consumer/);
  assert.match(prepareCi, /cmake --install/);
  assert.match(prepareCi, /validate_cached_api8/);
  assert.match(prepareCi, /canonical_api8_route=not-run reason=host-prerequisite-only/);
  assert.doesNotMatch(prepareCi, /\bctest\b/);
});

test("the canonical native route remains byte-identical", () => {
  const result = spawnSync("shasum", ["-a", "256", checkScript], { encoding: "utf8" });
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout.trim().split(/\s+/)[0], expectedCheckScriptSha256);
});

test("the native checker rejects each event inserted by the existing check.sh controls", () => {
  const source = readFileSync(nativePath, "utf8");
  const controls = [
    ["push", "unquoted"],
    ['"push"', "double-quoted"],
    ["'pull_request'", "single-quoted"],
    ['"\\u0070ush"', "escaped"],
    ["<<", "merge-key"],
  ];
  for (const [eventLine, label] of controls) {
    const result = checkWorkflow(insertAfterWorkflowDispatch(source, `  ${eventLine}:`));
    assert.notEqual(result.status, 0, `${label} mutation was accepted`);
    assert.match(`${result.stdout}\n${result.stderr}`, /workflow contract: unexpected trigger/,
      `${label} mutation failed for an unexpected reason`);
  }
});

test("native event coverage rejects automatic, missing, duplicate or conditional triggers", () => {
  const source = readFileSync(nativePath, "utf8");
  const mutations = [
    [source.replace("  workflow_dispatch:\n", ""), "missing manual dispatch"],
    [insertAfterWorkflowDispatch(source, "  workflow_dispatch:"), "duplicate dispatch"],
    [insertAfterWorkflowDispatch(source, "  pull_request:"), "automatic pull request"],
    [insertAfterWorkflowDispatch(source, "  push:\n    branches: [main]"), "automatic main push"],
    [insertAfterWorkflowDispatch(source, "  merge_group:\n    types: [checks_requested]"), "automatic merge group"],
    [source.replace("    runs-on: macos-15", "    if: ${{ github.event_name == 'push' }}\n    runs-on: macos-15"), "job condition"],
  ];
  for (const [content, label] of mutations) {
    assert.notEqual(content, source, `${label} mutation did not match the authored workflow`);
    const result = checkWorkflow(content);
    assert.notEqual(result.status, 0, `${label} mutation was accepted`);
  }
});

test("browser workflow contract accepts one unconditional Linux qualification job", () => {
  const browserPath = path.join(root, ".github/workflows/browser.yml");
  const result = checkWorkflow(readFileSync(browserPath, "utf8"), "browser");
  assert.equal(result.status, 0, `${result.stdout}\n${result.stderr}`);
});

test("browser container returns evidence ownership to the host runner", () => {
  const source = readFileSync(browserPackageScript, "utf8");
  assert.match(source, /readonly LIBFUTURO_RETURN_UID="\$\(id -u\)"/);
  assert.match(source, /readonly LIBFUTURO_RETURN_GID="\$\(id -g\)"/);
  assert.match(source, /-e LIBFUTURO_RETURN_UID="\$LIBFUTURO_RETURN_UID"/);
  assert.match(source, /-e LIBFUTURO_RETURN_GID="\$LIBFUTURO_RETURN_GID"/);
  assert.match(source, /chown -R "\$LIBFUTURO_RETURN_UID:\$LIBFUTURO_RETURN_GID" \/work\/evidence/);
});

test("browser canonical route checks API7 before the complete API8 suite", () => {
  const source = readFileSync(browserPackageScript, "utf8");
  const api7Consumer = readFileSync(browserApi7ConsumerScript, "utf8");
  const api7Gate = source.indexOf('"$ROOT_DIR/scripts/check-browser-package.sh" --api7-package-only');
  const api8Container = source.indexOf('docker run --rm --name "$DOCKER_CONTAINER_NAME"');
  assert.notEqual(api7Gate, -1, "canonical route invokes the API7 package gate");
  assert.notEqual(api8Container, -1, "canonical route invokes the API8 package/browser route");
  assert.ok(api7Gate < api8Container, "API7 must pass before the API8 regression begins");
  const api8Invocation = source.slice(api8Container, source.indexOf("\n  ' 2>&1 | tee", api8Container));
  assert.match(api8Invocation, /--label 'com\.libfuturo\.project=libfuturo'/,
    "the API8 container must be project-identifiable");
  assert.match(api8Invocation, /--label "com\.libfuturo\.task=\$DOCKER_TASK_LABEL"/,
    "the API8 container must carry its task label");
  assert.match(api8Invocation, /--label "com\.libfuturo\.stage=\$DOCKER_STAGE_LABEL"/,
    "the API8 container must carry its stage label");
  assert.match(api8Invocation, /--label "com\.libfuturo\.run-id=\$RUN_ID"/,
    "the API8 container must carry its unique run identity");
  assert.match(api8Invocation, /--label "com\.libfuturo\.parent-run=\$DOCKER_PARENT_RUN_ID"/,
    "the API8 container must carry its parent run identity");
  assert.match(api8Invocation, /--platform "\$SDK_PLATFORM"/,
    "the API8 container must retain the pinned platform");
  assert.equal(source.match(/\"\$ROOT_DIR\/scripts\/check-browser-package\.sh\" --api7-package-only/g)?.length, 1,
    "canonical route invokes API7 exactly once");
  assert.equal(source.match(/cmake --build \/work\/build --target libfuturo_web --verbose/g)?.length, 1,
    "API8 package is built once");
  assert.equal(source.match(/bash "\$ROOT_DIR\/scripts\/check-browser-api7-consumer\.sh"/g)?.length, 1,
    "API7 relocated consumer uses one isolated consumer container");
  assert.match(api7Consumer, /docker run --rm --name "\$DOCKER_CONTAINER_NAME"/,
    "API7 relocated consumer container must have an auto-removed run-specific name");
  assert.match(api7Consumer, /--label 'com\.libfuturo\.project=libfuturo'/,
    "API7 relocated consumer must be project-identifiable");
  assert.match(api7Consumer, /--label "com\.libfuturo\.task=\$DOCKER_TASK_LABEL"/,
    "API7 relocated consumer must carry its task label");
  assert.match(api7Consumer, /--label 'com\.libfuturo\.stage=api7-consumer'/,
    "API7 relocated consumer must carry its stage label");
  assert.match(api7Consumer, /--label "com\.libfuturo\.run-id=\$DOCKER_RUN_ID"/,
    "API7 relocated consumer must carry its unique run identity");
  assert.match(api7Consumer, /--label "com\.libfuturo\.parent-run=\$DOCKER_PARENT_RUN_ID"/,
    "API7 relocated consumer must carry its parent route run identity");
  assert.equal(api7Consumer.match(/cmake --build \/consumer-build --target api7_web_consumer --verbose/g)?.length, 1,
    "API7 relocated consumer is built once in its isolated container");
  assert.equal(source.match(/cmake --build \/work\/consumer-build --target libfuturo_web_consumer --verbose/g)?.length, 1,
    "API8 relocated consumer is built once");
  assert.match(source, /const inventory = \["identity", "host-tracer", "host-content", "host-input", "host-input-audio", "host-lifecycle", "host-saves", "host-ui"\]/,
    "API8 retains the full eight-scenario inventory");
  assert.match(source, /Google Chrome for Testing \$\{process\.env\.LIBFUTURO_EXPECTED_CHROME_VERSION\}/,
    "API8 report validation pins the exact Chrome product and version string");
  assert.match(source, /qualification\.identity\?\.source_commit[\s\S]*?qualification\.identity\?\.source_tree[\s\S]*?qualification\.identity\?\.source_snapshot_kind/,
    "qualification source identity is read from its nested identity object");
  assert.match(source, /qualification\.timings\?\.finalized/,
    "final timing completeness is required from the qualification aggregate");
  for (const artifact of ["API7_CONSUMER", "API8_CONSUMER", "CANONICAL_ROUTE"]) {
    assert.match(source, new RegExp(`\\["${artifact}",`),
      `${artifact} report is selected for hosted validation output`);
  }
  assert.match(source, /LIBFUTURO_\$\{name\}_BEGIN/,
    "each saved route report has an opening hosted-validation marker");
  assert.match(source, /LIBFUTURO_\$\{name\}_END/,
    "each saved route report has a closing hosted-validation marker");

  const canonicalRouteStart = source.indexOf('if [[ $# -eq 0 ]]; then\n  API7_GATE_START_NS=');
  const canonicalRoute = source.slice(canonicalRouteStart);
  const canonicalOuterRoute = canonicalRoute.slice(0, canonicalRoute.indexOf("  bash -lc '"));
  assert.notEqual(canonicalRouteStart, -1, "canonical no-argument route has an explicit API7 gate");
  assert.match(source, /FIREFOX_FEASIBILITY_ONLY=false/,
    "Firefox feasibility is off by default");
  assert.match(canonicalOuterRoute, /LIBFUTURO_FIREFOX_FEASIBILITY_ONLY="\$FIREFOX_FEASIBILITY_ONLY"/,
    "canonical route passes the disabled Firefox flag through to the container");
  const firefoxBranch = canonicalRoute.indexOf('if [[ "$LIBFUTURO_FIREFOX_FEASIBILITY_ONLY" == true ]]; then');
  const firefoxCall = canonicalRoute.indexOf("bash /src/scripts/check-browser-firefox-feasibility.sh", firefoxBranch);
  const firefoxBranchEnd = canonicalRoute.indexOf("\n        else", firefoxCall);
  assert.ok(firefoxBranch >= 0 && firefoxCall > firefoxBranch && firefoxBranchEnd > firefoxCall,
    "the sole Firefox invocation must remain inside its explicit option branch");
  assert.equal(source.match(/bash \/src\/scripts\/check-browser-firefox-feasibility\.sh/g)?.length, 1,
    "the script has no second or unconditional Firefox invocation");
});

test("browser worktree snapshots exclude planning and keep canonical report paths resolvable", () => {
  const source = readFileSync(browserWorktreeScript, "utf8");
  assert.match(source, /\.git\/\*\|build\/\*\|\.planning\/\*\) continue/,
    "unrelated planning metadata must not enter the synthetic source tree");
  assert.match(source, /api8-browser\/build\/browser-package\/\$route_id\/evidence/,
    "canonical report-relative paths must resolve under preserved evidence");
});

test("hosted browser evidence records the exact source, ref, and workflow identity", () => {
  const source = readFileSync(browserPackageScript, "utf8");
  assert.match(source, /const required = \["GITHUB_SHA", "GITHUB_REF", "GITHUB_WORKFLOW_REF"/,
    "hosted execution requires both ref and workflow-ref identity");
  assert.match(source, /sha: process\.env\.GITHUB_SHA,[\s\S]*?ref: process\.env\.GITHUB_REF, workflow_ref: process\.env\.GITHUB_WORKFLOW_REF/,
    "hosted runner observations bind the exact source to its ref and workflow ref");
  assert.match(source, /GITHUB_SHA !== process\.env\.SOURCE_REVISION/,
    "hosted package bytes must match the checked-out source revision");
  assert.match(source, /evidence_scope: `\$\{runner\.kind\} runner; \$\{source\.snapshot_kind\} source snapshot/,
    "the aggregate evidence scope must distinguish local and hosted runners");
  assert.doesNotMatch(source, /evidence_scope: "local-only;/,
    "a hosted workflow run must not be mislabeled as local-only");
});

test("browser workflow contract rejects trigger and coverage mutations", () => {
  const browserPath = path.join(root, ".github/workflows/browser.yml");
  const source = readFileSync(browserPath, "utf8");
  const mutations = [
    [source.replace("  pull_request:\n", ""), "missing pull_request"],
    [source.replace("    branches: [main]", "    branches: [release]"), "push branch filter drift"],
    [source.replace("  workflow_dispatch:\n", ""), "missing workflow_dispatch"],
    [source.replace("    types: [checks_requested]", "    types: [opened]"), "merge group activity drift"],
    [source.replace("  workflow_dispatch:\n", "  push:\n    branches: [main]\n  workflow_dispatch:\n"), "duplicate push"],
    [source.replace("  pull_request:\n", "  pull_request_target:\n"), "pull_request_target"],
    [source.replace("    name: Linux browser qualification", "    if: ${{ github.event_name == 'push' }}\n    name: Linux browser qualification"), "job guard"],
    [source.replace("      - name: Run canonical browser qualification", "      - name: Run canonical browser qualification\n        if: ${{ always() }}"), "step guard"],
  ];
  for (const [content, label] of mutations) {
    assert.notEqual(content, source, `${label} mutation did not match the authored workflow`);
    assert.notEqual(checkWorkflow(content, "browser").status, 0, `${label} mutation was accepted`);
  }
});

test("browser workflow contract rejects execution, timeout, pin, permission, and masking drift", () => {
  const browserPath = path.join(root, ".github/workflows/browser.yml");
  const source = readFileSync(browserPath, "utf8");
  const mutations = [
    [source.replace("runs-on: ubuntu-24.04", "runs-on: ubuntu-latest"), "runner drift"],
    [source.replace("timeout-minutes: 20", "timeout-minutes: 30"), "timeout drift"],
    [source.replace("run: ./scripts/check-browser-package.sh", "run: ./scripts/check-browser-package.sh --compile-only"), "command drift"],
    [source.replace("actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1", "actions/checkout@v7"), "weak checkout pin"],
    [source.replace("contents: read", "contents: write"), "write permission"],
    [source.replace("persist-credentials: false", "persist-credentials: true"), "persisted checkout credentials"],
    [source.replace("submodules: false", "submodules: recursive"), "recursive private submodule checkout"],
    [source.replace("        run: ./scripts/check-browser-package.sh", "        run: ./scripts/check-browser-package.sh\n        continue-on-error: true"), "success masking"],
    [source.replace("  browser:\n", "  browser:\n    strategy:\n      matrix:\n        os: [ubuntu-24.04]\n"), "matrix expansion"],
  ];
  for (const [content, label] of mutations) {
    assert.notEqual(content, source, `${label} mutation did not match the authored workflow`);
    assert.notEqual(checkWorkflow(content, "browser").status, 0, `${label} mutation was accepted`);
  }
});
