import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { test } from "node:test";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { SCENARIO_INVENTORY, runBrowserChild, runQualification, validateAggregate } from "./qualification.mjs";
import * as qualificationModule from "./qualification.mjs";
import { browserEnv, browserReportFor, consumerReport, createPassingRun, makeLogFiles } from "./qualification-fixtures.mjs";

const browserCdpSource = readFileSync(fileURLToPath(new URL("./cdp.mjs", import.meta.url)), "utf8");

const expectedScenarios = [
  "identity",
  "host-tracer",
  "host-content",
  "host-input",
  "host-input-audio",
  "host-lifecycle",
  "host-saves",
  "host-ui",
];

test("uses the exact eight-scenario browser qualification inventory", () => {
  assert.deepEqual(SCENARIO_INVENTORY, expectedScenarios);
  assert.equal(SCENARIO_INVENTORY.filter(scenario => scenario === "host-saves").length, 1);
});

test("browser scenario reports preserve the installed ordered profile set", () => {
  const runBrowserStart = browserCdpSource.indexOf("async function runBrowser() {");
  const inputStart = browserCdpSource.indexOf("    input: {", runBrowserStart);
  const inputEnd = browserCdpSource.indexOf("\n    },", inputStart);
  assert.ok(runBrowserStart >= 0 && inputStart > runBrowserStart && inputEnd > inputStart,
    "the browser report must build an input identity inside runBrowser");
  const inputIdentity = browserCdpSource.slice(inputStart, inputEnd);
  assert.match(inputIdentity,
    /profile_configurations:\s*packageInfo\.profile_configurations,/,
    "scenario reports must carry the exact ordered profile/configuration pairs from the installed consumer report");
});

test("preserves safe page readiness and partial identity results on browser startup timeout", () => {
  assert.match(browserCdpSource, /ready:\s*document\.body\?\.dataset\.ready/);
  assert.match(browserCdpSource, /identity_scenarios/);
  assert.match(browserCdpSource, /failure_kinds/);
  assert.match(browserCdpSource, /module_utf8_to_string_present/);
  assert.match(browserCdpSource, /profile_validation_failure/);
  assert.match(browserCdpSource, /error\.runtimeDiagnostics\s*=\s*\{[\s\S]{0,400}identity_startup/);
});

test("accepts focused host-saves selection while retaining the full no-argument route", () => {
  const packageCheck = readFileSync(
    fileURLToPath(new URL("../../scripts/check-browser-package.sh", import.meta.url)), "utf8",
  );
  assert.match(packageCheck, /^    --scenario=host-content\|--scenario=host-input\|--scenario=host-input-audio\|--scenario=host-lifecycle\|--scenario=host-saves\|--scenario=host-ui\) SCENARIO=/m);
  assert.match(packageCheck, /host-tracer\|host-content\|host-input\|host-input-audio\|host-lifecycle\|host-saves\|host-ui/);
  assert.ok(packageCheck.includes("if [[ $# -eq 0 ]]; then\n  BUILD_PACKAGE=true\n  BUILD_CONSUMER=true\n  RUN_BROWSER=true\n  RUN_FULL_SUITE=true"));
  assert.match(packageCheck, /node \/src\/tests\/browser\/qualification\.mjs --run/);
});

test("runs every scenario once, serially, against one consumer identity", async () => {
  const calls = [];
  const consumer = consumerReport();
  const runId = "run-control-01";
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-test-"));
  const reportPath = path.join(root, "browser-qualification.json");
  const evidenceDirectory = path.join(root, "qualification");
  const report = await runQualification({
    reportPath,
    evidenceDirectory,
    consumerReport: consumer,
    runId,
    env: browserEnv,
    spawnScenario: async spec => {
      calls.push(spec.scenario);
      writeFileSync(spec.stdoutPath, "", { mode: 0o600 });
      writeFileSync(spec.stderrPath, "", { mode: 0o600 });
      writeFileSync(spec.browserProcessLogPath, "", { mode: 0o600 });
      return {
        exitCode: 0,
        signal: null,
        timedOut: false,
        cancelled: false,
        browserReport: browserReportFor(spec.scenario, consumer),
      };
    },
  });

  assert.equal(report.status, "qualification-finalizing", report.failure?.validation_errors?.join("; ") ?? report.failure?.message);
  assert.deepEqual(calls, expectedScenarios);
  assert.deepEqual(report.results.map(result => result.scenario), expectedScenarios);
  assert.ok(report.results.every(result => result.attempt === 1));
  assert.ok(report.results.every(result => result.run_id === runId));
  assert.ok(report.results.every(result => result.status === "pass"));
});

test("embeds only the reviewed nested browser evidence fields in the aggregate", async t => {
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-sanitized-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const consumer = consumerReport();
  consumer.container.node_versions.node = "22.15.0";
  consumer.container.node_versions.undici = "6.21.0";
  const report = await runQualification({
    reportPath: path.join(root, "browser-qualification.json"),
    evidenceDirectory: path.join(root, "qualification"),
    consumerReport: consumer,
    runId: "run-sanitized-control-01",
    env: browserEnv,
    spawnScenario: async spec => {
      makeLogFiles(spec);
      const browserReport = browserReportFor(spec.scenario, consumer);
      if (spec.scenario === "identity") {
        browserReport.unexpected_secret = "top-level-canary";
        browserReport.served_artifact_hashes.unexpected_secret = "served-artifact-canary";
        browserReport.input.unexpected_secret = "input-canary";
        browserReport.input.save_fixture_metadata.private_session_digest = "save-fixture-private-canary";
        browserReport.input.link_command.unexpected_secret = "link-canary";
        browserReport.browser.unexpected_secret = "browser-canary";
        browserReport.container.unexpected_secret = "container-canary";
        browserReport.scenarios.unexpected_secret = "scenario-canary";
        browserReport.scenarios.selected_profiles[0].private_session_digest =
          "selected-profile-private-canary";
      }
      if (spec.scenario === "host-saves") {
        browserReport.scenarios.saves.private_session_digest = "host-saves-digest-canary";
        browserReport.scenarios.saves.payload = "host-saves-payload-canary";
      }
      if (spec.scenario === "host-tracer") {
        browserReport.scenarios.tracer.pal.private_session_digest = "pal-private-canary";
        browserReport.scenarios.tracer.pal.raw_pixels = [1, 2, 3];
      }
      return { exitCode: 0, signal: null, timedOut: false, cancelled: false, browserReport };
    },
  });

  assert.equal(report.status, "qualification-finalizing", report.failure?.validation_errors?.join("; "));
  const embedded = report.scenario_reports.identity;
  assert.equal(Object.hasOwn(embedded, "unexpected_secret"), false);
  assert.equal(Object.hasOwn(embedded.input, "unexpected_secret"), false);
  assert.equal(Object.hasOwn(embedded.input.save_fixture_metadata, "private_session_digest"), false);
  assert.equal(Object.hasOwn(embedded.input.link_command, "unexpected_secret"), false);
  assert.equal(Object.hasOwn(embedded.browser, "unexpected_secret"), false);
  assert.equal(Object.hasOwn(embedded.served_artifact_hashes, "unexpected_secret"), false);
  assert.deepEqual(embedded.served_artifact_hashes, {
    "/battery-saves.js": consumer.consumer.battery_saves_sha256,
    "/consumer-host.js": consumer.consumer.host_controller_sha256,
    "/consumer.js": consumer.consumer.javascript_sha256,
    "/consumer.wasm": consumer.consumer.wasm_sha256,
  });
  assert.equal(embedded.container.node_versions.node, "22.15.0");
  assert.equal(embedded.container.node_versions.undici, "6.21.0");
  assert.equal(Object.hasOwn(embedded.container, "unexpected_secret"), false);
  assert.equal(Object.hasOwn(embedded.scenarios, "unexpected_secret"), false);
  assert.deepEqual(Object.keys(embedded.scenarios.selected_profiles[0]).sort(),
    ["configuration", "profile"]);
  assert.equal(Object.hasOwn(embedded.scenarios.selected_profiles[0], "private_session_digest"), false);
  const saves = report.scenario_reports["host-saves"].scenarios.saves;
  assert.equal(Object.hasOwn(saves, "private_session_digest"), false);
  assert.equal(Object.hasOwn(saves, "payload"), false);
  const tracer = report.scenario_reports["host-tracer"].scenarios.tracer;
  assert.equal(Object.hasOwn(tracer.pal, "private_session_digest"), false);
  assert.equal(Object.hasOwn(tracer.pal, "raw_pixels"), false);
});

test("rejects missing source tree provenance", async t => {
  const fixture = await makePassingRun(t);
  delete fixture.report.identity.source_tree;
  const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });

  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some(error => /source_tree/.test(error)),
    `expected a source_tree diagnostic, got: ${validation.errors.join("; ")}`);
});

test("drops malformed served-artifact containers before persisting the aggregate", async t => {
  for (const [name, mutate] of [
    ["array", report => { report.served_artifact_hashes = ["served-artifact-private-canary"]; }],
    ["string", report => { report.served_artifact_hashes = "served-artifact-private-canary"; }],
    ["malformed allowed asset value", report => {
      report.served_artifact_hashes["/consumer.js"] = ["served-artifact-private-canary"];
    }],
    ["wrong allowed asset digest", report => {
      report.served_artifact_hashes["/consumer.js"] = "9".repeat(64);
    }],
  ]) {
    await t.test(name, async t => {
      const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-malformed-hashes-"));
      t.after(() => rmSync(root, { recursive: true, force: true }));
      const consumer = consumerReport();
      const reportPath = path.join(root, "browser-qualification.json");
      const report = await runQualification({
        reportPath,
        evidenceDirectory: path.join(root, "qualification"),
        consumerReport: consumer,
        runId: `run-malformed-${name.replaceAll(" ", "-")}-01`,
        env: browserEnv,
        spawnScenario: async spec => {
          makeLogFiles(spec);
          const browserReport = browserReportFor(spec.scenario, consumer);
          if (spec.scenario === "identity") mutate(browserReport);
          return { exitCode: 0, signal: null, timedOut: false, cancelled: false, browserReport };
        },
      });

      assert.equal(report.status, "qualification-failed");
      assert.ok(report.failure.validation_errors.some(error => /served[_ ]artifact/.test(error)));
      if (name === "array" || name === "string") {
        assert.deepEqual(report.scenario_reports.identity.served_artifact_hashes, {});
      } else {
        assert.equal(Object.hasOwn(report.scenario_reports.identity.served_artifact_hashes, "/consumer.js"), false);
      }
      assert.equal(readFileSync(reportPath, "utf8").includes("served-artifact-private-canary"), false);
    });
  }
});

test("requires the exact served artifact hash set and digests in embedded reports", async t => {
  const fixture = await makePassingRun(t);
  const baseline = copy(fixture.report);
  assert.equal(validateAggregate(baseline, {
    baseDirectory: fixture.root,
    requireEmbeddedScenarioReports: true,
  }).valid, true);

  const mutations = [
    ["missing map", hashes => { delete hashes["/battery-saves.js"]; }],
    ["wrong digest", hashes => { hashes["/consumer-host.js"] = "9".repeat(64); }],
    ["unexpected asset", hashes => { hashes["/unexpected.js"] = "a".repeat(64); }],
  ];
  const childReportPath = path.join(fixture.evidenceDirectory,
    "scenarios", "host-content", "browser-report.json");
  const originalChildReport = readFileSync(childReportPath, "utf8");
  for (const [name, mutate] of mutations) {
    await t.test(`embedded ${name}`, () => {
      const report = copy(baseline);
      mutate(report.scenario_reports["host-content"].served_artifact_hashes);
      const validation = validateAggregate(report, {
        baseDirectory: fixture.root, requireEmbeddedScenarioReports: true,
      });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => /served[_ ]artifact/.test(error)),
        `expected a served-artifact diagnostic, got: ${validation.errors.join("; ")}`);
    });
    await t.test(`external child report ${name}`, () => {
      const childReport = JSON.parse(originalChildReport);
      mutate(childReport.served_artifact_hashes);
      writeFileSync(childReportPath, `${JSON.stringify(childReport)}\n`);
      try {
        const validation = validateAggregate(copy(baseline), { baseDirectory: fixture.root });
        assert.equal(validation.valid, false);
        assert.ok(validation.errors.some(error => /served[_ ]artifact/.test(error)),
          `expected a served-artifact diagnostic, got: ${validation.errors.join("; ")}`);
      } finally {
        writeFileSync(childReportPath, originalChildReport);
      }
    });
  }
});

test("requires the exact number of frozen PCM oracle frames in audio evidence", async t => {
  const fixture = await makePassingRun(t);
  const valid = copy(fixture.report);
  assert.equal(validateAggregate(valid, {
    baseDirectory: fixture.root,
    requireEmbeddedScenarioReports: true,
  }).valid, true);

  const mutations = [
    ["missing expected count", audio => { delete audio.oracle_frames_expected; }],
    ["missing verified count", audio => { delete audio.oracle_frames_verified; }],
    ["incomplete digest sequence", audio => { audio.oracle_frames_verified = 14; }],
    ["overstated digest sequence", audio => { audio.oracle_frames_verified = 16; }],
    ["altered oracle length", audio => { audio.oracle_frames_expected = 16; audio.oracle_frames_verified = 16; }],
  ];
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const report = copy(valid);
      mutate(report.scenario_reports["host-input-audio"].scenarios.audio);
      const validation = validateAggregate(report, {
        baseDirectory: fixture.root,
        requireEmbeddedScenarioReports: true,
      });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => /frozen PCM coverage/.test(error)),
        `expected the audio-oracle diagnostic, got: ${validation.errors.join("; ")}`);
    });
  }
});

test("rejects missing resolved SDK platform", async t => {
  const fixture = await makePassingRun(t);
  delete fixture.report.identity.sdk.resolved_platform;
  const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });

  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some(error => /resolved_platform/.test(error)),
    `expected a resolved_platform diagnostic, got: ${validation.errors.join("; ")}`);
});

test("rejects missing generated link command evidence", async t => {
  const fixture = await makePassingRun(t);
  delete fixture.report.identity.consumer.link_command;
  const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });

  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some(error => /link command/.test(error)),
    `expected a link command diagnostic, got: ${validation.errors.join("; ")}`);
});

test("rejects a consumer link command that shuts down the runtime after main", async t => {
  const fixture = await makePassingRun(t);
  const command = fixture.report.identity.consumer.link_command.command_text
    .replace("-sEXIT_RUNTIME=0", "-sEXIT_RUNTIME=1");
  fixture.report.identity.consumer.link_command = qualificationModule.parseGeneratedLinkCommand(
    command,
    { buildDirectory: "/work/consumer-build", relocatedPrefix: "/work/relocated" },
  );
  const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });

  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some(error => /-sEXIT_RUNTIME=0/.test(error)),
    `expected live-runtime diagnostic, got: ${validation.errors.join("; ")}`);
});

test("rejects browser reports from a different outer runner", async t => {
  const fixture = await makePassingRun(t);
  const browserReportPath = path.join(fixture.evidenceDirectory, "scenarios", "identity", "browser-report.json");
  const browserReport = JSON.parse(readFileSync(browserReportPath, "utf8"));
  browserReport.outer_runner = { ...browserReport.outer_runner, architecture: "x64" };
  writeFileSync(browserReportPath, `${JSON.stringify(browserReport)}\n`);
  const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });

  assert.equal(validation.valid, false);
  assert.ok(validation.errors.some(error => /outer runner/.test(error)),
    `expected an outer runner mismatch, got: ${validation.errors.join("; ")}`);
});

test("parses ordered CMake link arguments and captures response-file contents", async t => {
  const parse = qualificationModule.parseGeneratedLinkCommand;
  assert.equal(typeof parse, "function", "the report builder must parse the actual generated link command");
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-link-command-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  mkdirSync(path.join(root, "CMakeFiles"), { recursive: true });
  const responseContents = "-sENVIRONMENT=web -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString";
  writeFileSync(path.join(root, "CMakeFiles", "consumer.rsp"), responseContents);
  const command = "emcc -O3 @CMakeFiles/consumer.rsp CMakeFiles/consumer.c.o -o artifacts/consumer.js /work/relocated/lib/libfuturo-web.a /work/relocated/lib/libmuhtari.a\n";
  const parsed = parse(command, { buildDirectory: root, relocatedPrefix: "/work/relocated" });

  assert.match(parsed.command_sha256, /^[a-f0-9]{64}$/);
  assert.deepEqual(parsed.ordered_arguments, [
    "emcc", "-O3", "-sENVIRONMENT=web", "-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString",
    "CMakeFiles/consumer.c.o", "-o", "artifacts/consumer.js",
    "/work/relocated/lib/libfuturo-web.a", "/work/relocated/lib/libmuhtari.a",
  ]);
  assert.equal(parsed.response_files[0].contents, responseContents);
  assert.match(parsed.normalized_command, /<relocated-prefix>\/lib\/libfuturo-web\.a/);
});

async function makePassingRun(t) {
  const fixture = await createPassingRun();
  t.after(fixture.cleanup);
  return fixture;
}

const copy = value => structuredClone(value);

function timingEvidence(aggregate) {
  const scenarios = Object.fromEntries(aggregate.results.map(result => [
    result.scenario,
    result.elapsed_seconds,
  ]));
  const scenarioExecution = Object.values(scenarios).reduce((sum, value) => sum + value, 0);
  const ns = seconds => seconds * 1e9;
  const containerIntervals = {
    package_configure: { start: ns(0), end: ns(1), unit: "nanoseconds" },
    package_build: { start: ns(1), end: ns(3), unit: "nanoseconds" },
    package_install_relocation: { start: ns(3), end: ns(6), unit: "nanoseconds" },
    consumer_configure: { start: ns(6), end: ns(7), unit: "nanoseconds" },
    consumer_build: { start: ns(7), end: ns(9), unit: "nanoseconds" },
    browser_setup: { start: ns(9), end: ns(10), unit: "nanoseconds" },
  };
  const scenarioIntervals = {};
  let scenarioStart = 0;
  for (const result of aggregate.results) {
    const duration = scenarios[result.scenario];
    scenarioIntervals[result.scenario] = {
      start: scenarioStart,
      end: scenarioStart + duration * 1000,
      unit: "milliseconds",
    };
    scenarioStart = scenarioIntervals[result.scenario].end;
  }
  return {
    schema_version: 1,
    finalized: true,
    clock_domains: {
      outer: "host CLOCK_MONOTONIC via Perl Time::HiRes",
      container: "SDK container CLOCK_MONOTONIC via Perl Time::HiRes",
      scenarios: "Node qualification-process performance.now()",
    },
    stage_clock_domains: {
      outer_setup_image_acquisition: "outer",
      docker_run: "outer",
      package_configure: "container",
      package_build: "container",
      package_install_relocation: "container",
      consumer_configure: "container",
      consumer_build: "container",
      browser_setup: "container",
      scenario_execution: "scenarios",
      scenarios: "scenarios",
      total: "outer",
    },
    durations_seconds: {
      outer_setup_image_acquisition: 2,
      docker_run: 10,
      package_configure: 1,
      package_build: 2,
      package_install_relocation: 3,
      consumer_configure: 1,
      consumer_build: 2,
      browser_setup: 1,
      scenario_execution: scenarioExecution,
      scenarios,
      total: 12,
    },
    intervals: {
      outer_setup_image_acquisition: { start: 0, end: ns(2), unit: "nanoseconds" },
      docker_run: { start: ns(2), end: ns(12), unit: "nanoseconds" },
      total: { start: 0, end: ns(12), unit: "nanoseconds" },
      ...containerIntervals,
      scenarios: scenarioIntervals,
    },
    cache_observations: {
      sdk_image: "verified-hit", browser_archive: "verified-hit", apt_packages: "not-claimed-unverified",
    },
    queue: {
      status: "not-available-locally",
      seconds: null,
      source: "hosted GitHub Actions run/job records only (Plan 03-05)",
    },
    nesting: {
      total_includes: ["outer_setup_image_acquisition", "docker_run"],
      docker_run_contains: ["package_configure", "package_build",
        "package_install_relocation", "consumer_configure", "consumer_build",
        "browser_setup", "scenario_execution"],
      scenario_execution: "sum-of-serial-scenario-intervals",
      warning: "container and scenario stage durations are nested inside docker_run; do not add them to total",
    },
  };
}

test("rejects missing, invalid, and contradictory timing evidence", async t => {
  const fixture = await makePassingRun(t);
  const valid = copy(fixture.report);
  valid.timings = timingEvidence(valid);
  assert.equal(validateAggregate(valid, { baseDirectory: fixture.root }).valid, true);

  const mutations = [
    ["missing stage", report => { delete report.timings.durations_seconds.package_configure; }, /package_configure/],
    ["negative duration", report => { report.timings.durations_seconds.package_build = -1; }, /package_build/],
    ["nonfinite duration", report => { report.timings.durations_seconds.consumer_build = Infinity; }, /consumer_build/],
    ["wrong clock domain", report => { report.timings.stage_clock_domains.browser_setup = "outer"; }, /browser_setup/],
    ["missing scenario duration", report => { delete report.timings.durations_seconds.scenarios.identity; }, /identity/],
    ["scenario total mismatch", report => { report.timings.durations_seconds.scenario_execution += 1; }, /scenario_execution/],
    ["scenario differs from result", report => { report.timings.durations_seconds.scenarios.identity += 1; }, /identity/],
    ["total shorter than setup", report => { report.timings.durations_seconds.total = 1; }, /total/],
    ["Docker duration contradiction", report => { report.timings.durations_seconds.docker_run = 11; }, /docker_run/],
    ["invented local queue time", report => { report.timings.queue = { status: "observed", seconds: 4, source: "local wall clock" }; }, /queue/],
    ["missing nesting contract", report => { delete report.timings.nesting; }, /nesting/],
    ["missing stage boundary", report => { delete report.timings.intervals.consumer_configure; }, /consumer_configure/],
    ["negative scenario boundary", report => { report.timings.intervals.scenarios.identity.start = -1; }, /identity/],
    ["nonfinite outer boundary", report => { report.timings.intervals.total.end = NaN; }, /total/],
  ];
  for (const [name, mutate, expectedError] of mutations) {
    await t.test(name, () => {
      const report = copy(valid);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => expectedError.test(error)),
        `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
    });
  }
});

test("requires finite, identity-bound host-saves duration and interval evidence", async t => {
  const fixture = await makePassingRun(t);
  const valid = copy(fixture.report);
  valid.timings = timingEvidence(valid);
  const mutations = [
    ["missing duration", report => { delete report.timings.durations_seconds.scenarios["host-saves"]; }],
    ["contradictory duration", report => { report.timings.durations_seconds.scenarios["host-saves"] += 1; }],
    ["missing boundary", report => { delete report.timings.intervals.scenarios["host-saves"]; }],
    ["malformed boundary", report => { report.timings.intervals.scenarios["host-saves"].end = NaN; }],
  ];
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const report = copy(valid);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => /host-saves|scenario boundary map is missing or incomplete/.test(error)),
        `expected host-saves timing diagnostic, got: ${validation.errors.join("; ")}`);
    });
  }
});

test("rejects host-saves missing, duplicate, unknown, failed, skipped, cancelled, timed-out, or retried results", async t => {
  const fixture = await makePassingRun(t);
  const mutations = [
    ["missing", report => { report.results = report.results.filter(item => item.scenario !== "host-saves"); }, /missing scenario result/],
    ["duplicate", report => { report.results[1].scenario = "host-saves"; }, /duplicate scenario result/],
    ["unknown", report => { report.results.find(item => item.scenario === "host-saves").scenario = "host-saves-unknown"; }, /unknown scenario result/],
    ["failed", report => { report.results.find(item => item.scenario === "host-saves").status = "failed"; }, /result status is not pass/],
    ["skipped", report => { report.results.find(item => item.scenario === "host-saves").status = "not-run"; }, /result status is not pass/],
    ["cancelled", report => { report.results.find(item => item.scenario === "host-saves").status = "cancelled"; }, /result status is not pass/],
    ["timed out", report => { report.results.find(item => item.scenario === "host-saves").status = "timed-out"; }, /result status is not pass/],
    ["retried", report => { report.results.find(item => item.scenario === "host-saves").retry_history = [{ attempt: 2 }]; }, /retry/],
  ];
  for (const [name, mutate, expectedError] of mutations) {
    await t.test(name, () => {
      const report = copy(fixture.report);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => expectedError.test(error)),
        `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
    });
  }
});

test("rejects each independent scenario-result failure with its class diagnostic", async t => {
  const fixture = await makePassingRun(t);
  const mutations = [
    ["missing", report => report.results.pop(), /missing scenario result/],
    ["duplicate", report => { report.results[1].scenario = "identity"; }, /duplicate scenario result/],
    ["unknown", report => { report.results[1].scenario = "unknown-scenario"; }, /unknown scenario result/],
    ["skipped", report => { report.results[0].status = "not-run"; }, /result status is not pass/],
    ["cancelled", report => { report.results[0].child.cancelled = true; }, /child cancelled must be false/],
    ["timeout", report => { report.results[0].child.timed_out = true; }, /child timed_out must be false/],
    ["failed", report => { report.results[0].status = "failed"; }, /result status is not pass/],
    ["nonzero child", report => { report.results[0].child.exit_code = 7; }, /child exit_code must equal zero/],
    ["signalled child", report => { report.results[0].child.signal = "SIGTERM"; }, /child signal must be null/],
    ["mismatched run", report => { report.results[0].run_id = "another-run-01"; }, /run_id does not match aggregate/],
    ["retried", report => { report.results[0].retry_history = [{ attempt: 1 }]; }, /retry_history must be an empty array/],
    ["attempt two", report => { report.results[0].attempt = 2; }, /attempt must equal one/],
  ];
  for (const [name, mutate, expectedError] of mutations) {
    await t.test(name, () => {
      const report = copy(fixture.report);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => expectedError.test(error)),
        `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
    });
  }
});

test("rejects absent, null, and incorrectly typed identity or child facts", async t => {
  const fixture = await makePassingRun(t);
  const mutations = [
    ["missing identity", report => { delete report.identity; }, /identity must be a JSON object/],
    ["null source commit", report => { report.identity.source_commit = null; }, /source_commit must be a 40-character commit SHA/],
    ["string API revision", report => { report.identity.package.api_revision = "8"; }, /package.api_revision must be a positive integer/],
    ["null fixture identity", report => { report.identity.fixture_metadata = null; }, /fixture_metadata must be a JSON object/],
    ["null save fixture identity", report => { report.identity.save_fixture_metadata = null; }, /save_fixture_metadata must be a JSON object/],
    ["number browser revision", report => { report.identity.browser.release_revision = 1717349; }, /release_revision must be a numeric revision/],
    ["missing child facts", report => { delete report.results[0].child; }, /child facts are missing/],
    ["missing result status", report => { delete report.results[0].status; }, /result status is not pass/],
    ["string child exit code", report => { report.results[0].child.exit_code = "0"; }, /child exit_code must equal zero/],
    ["null attempt", report => { report.results[0].attempt = null; }, /attempt must equal one/],
    ["null retry history", report => { report.results[0].retry_history = null; }, /retry_history must be an empty array/],
  ];
  for (const [name, mutate, expectedError] of mutations) {
    await t.test(name, () => {
      const report = copy(fixture.report);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => expectedError.test(error)),
        `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
    });
  }
});

test("rejects single-field mutations across source, runner, build, browser, and runtime identity", async t => {
  const fixture = await makePassingRun(t);
  const digest = value => value.repeat(64);
  const hostedRunner = (source, overrides = {}) => ({
    kind: "github-actions", os: "ubuntu", architecture: "x64",
    runner_name: { applicability: "observed", value: "GitHub Actions 2" },
    image_version: { applicability: "observed", value: "20261101.1" },
    github_actions: {
      applicability: "applicable", sha: source, ref: "refs/heads/main",
      workflow_ref: "owner/repo/.github/workflows/browser.yml@refs/heads/main",
      run_id: "12345", run_attempt: 1, workflow: "Browser qualification",
      job: "browser", event_name: "push", ...overrides,
    },
  });
  const mutations = [
    ["source commit", report => { report.identity.source_commit = "0".repeat(40); }],
    ["source tree", report => { report.identity.source_tree = "0".repeat(40); }],
    ["source snapshot kind", report => { report.identity.source_snapshot_kind = "archived-head"; }],
    ["package target", report => { report.identity.package.target = "other::target"; }],
    ["core name", report => { report.identity.package.core = "other-core"; }],
    ["core version", report => { report.identity.package.core_version = "0.0.0"; }],
    ["core source revision", report => { report.identity.package.core_source_revision = "0".repeat(40); }],
    ["profile", report => { report.identity.package.profile = "other-profile"; }],
    ["configuration", report => { report.identity.package.configuration = "other-config"; }],
    ["build ID", report => { report.identity.package.libfuturo_build_id = "other-build"; }],
    ["API revision", report => { report.identity.package.api_revision += 1; }],
    ["ABI revision", report => { report.identity.package.abi_revision += 1; }],
    ["behavior revision", report => { report.identity.package.behavior_revision += 1; }],
    ["web archive", report => { report.identity.package.archive_sha256 = digest("9"); }],
    ["core archive", report => { report.identity.package.core_archive_sha256 = digest("9"); }],
    ["fixture ID", report => { report.identity.fixture_metadata.id = "other-fixture"; }],
    ["fixture size", report => { report.identity.fixture_metadata.bytes += 1; }],
    ["fixture digest", report => { report.identity.fixture_metadata.sha256 = digest("9"); }],
    ["fixture loaded by consumer build", report => { report.identity.fixture_metadata.loaded_by_consumer_build = true; }],
    ["save fixture source path", report => { report.identity.save_fixture_metadata.source_path = "tests/roms/other.a78"; }],
    ["save fixture manifest path", report => { report.identity.save_fixture_metadata.manifest_path = "manifest.txt"; }],
    ["save fixture size", report => { report.identity.save_fixture_metadata.bytes += 1; }],
    ["save fixture digest", report => { report.identity.save_fixture_metadata.sha256 = digest("9"); }],
    ["save fixture source commit", report => { report.identity.save_fixture_metadata.fixture_source_commit = "0".repeat(40); }],
    ["save fixture core revision", report => { report.identity.save_fixture_metadata.core_source_revision = "0".repeat(40); }],
    ["save fixture license", report => { report.identity.save_fixture_metadata.license = "unknown"; }],
    ["save fixture consumer-build loaded flag", report => { report.identity.save_fixture_metadata.loaded_by_consumer_build = true; }],
    ["SDK image", report => { report.identity.sdk.image = `emscripten/emsdk:7.0.0@sha256:${digest("9")}`; }],
    ["requested SDK platform", report => { report.identity.sdk.requested_platform = "linux/arm64"; }],
    ["resolved SDK platform", report => { report.identity.sdk.resolved_platform = "linux/arm64"; }],
    ["SDK container architecture", report => { report.identity.sdk.container_architecture = "arm64"; }],
    ["compiler", report => { report.identity.sdk.compiler = "different compiler"; }],
    ["consumer JavaScript", report => { report.identity.consumer.javascript_sha256 = digest("9"); }],
    ["host controller", report => { report.identity.consumer.host_controller_sha256 = digest("9"); }],
    ["consumer Wasm", report => { report.identity.consumer.wasm_sha256 = digest("9"); }],
    ["battery save helper", report => { report.identity.consumer.battery_saves_sha256 = digest("9"); }],
    ["generated command digest", report => { report.identity.consumer.link_command.command_sha256 = digest("9"); }],
    ["generated command text", report => { report.identity.consumer.link_command.command_text += " -sASSERTIONS=1"; }],
    ["normalized command", report => { report.identity.consumer.link_command.normalized_command = "emcc different"; }],
    ["link path token", report => { report.identity.consumer.link_command.normalizations[0].token = "<arbitrary>"; }],
    ["ordered link settings", report => { report.identity.consumer.link_command.ordered_arguments.pop(); }],
    ["browser version", report => { report.identity.browser.version = "156.0.1"; }],
    ["browser archive", report => { report.identity.browser.archive_sha256 = digest("9"); }],
    ["browser release revision", report => { report.identity.browser.release_revision = "123"; }],
    ["browser platform", report => { report.identity.browser.requested_platform = "linux/arm64"; }],
    ["runtime package classification", report => { report.identity.browser.runtime_packages_classification = "pinned"; }],
    ["runtime package inventory", report => { report.identity.browser.runtime_packages[0] = "other-package=1.0"; }],
    ["outer runner OS", report => { report.identity.outer_runner.os = "linux"; }],
    ["outer runner architecture", report => { report.identity.outer_runner.architecture = "x64"; }],
    ["hosted source SHA", report => {
      report.identity.outer_runner = {
        kind: "github-actions", os: "ubuntu", architecture: "x64",
        runner_name: { applicability: "observed", value: "GitHub Actions 2" },
        image_version: { applicability: "observed", value: "20261101.1" },
        github_actions: {
          applicability: "applicable", sha: "b".repeat(40), ref: "refs/heads/main",
          workflow_ref: "owner/repo/.github/workflows/browser.yml@refs/heads/main",
          run_id: "12345", run_attempt: 1,
          workflow: "browser", job: "qualify", event_name: "push",
        },
      };
    }],
    ["hosted ref", report => { report.identity.outer_runner = hostedRunner(report.identity.source_commit, { ref: null }); }],
    ["hosted workflow ref", report => { report.identity.outer_runner = hostedRunner(report.identity.source_commit, { workflow_ref: null }); }],
    ["hosted retry attempt", report => {
      report.identity.outer_runner = {
        kind: "github-actions", os: "ubuntu", architecture: "x64",
        runner_name: { applicability: "not-provided", value: null },
        image_version: { applicability: "not-provided", value: null },
        github_actions: {
          applicability: "applicable", sha: report.identity.source_commit,
          ref: "refs/heads/main",
          workflow_ref: "owner/repo/.github/workflows/browser.yml@refs/heads/main",
          run_id: "12345", run_attempt: 2,
          workflow: "browser", job: "qualify", event_name: "push",
        },
      };
    }],
    ["local GitHub SHA", report => { report.identity.outer_runner.github_actions.sha = "a".repeat(40); }],
    ["Docker daemon", report => { report.identity.docker_daemon.platform = "linux/amd64"; }],
    ["container OS", report => { report.identity.container.os_name = "Debian"; }],
    ["container architecture", report => { report.identity.container.architecture = "arm64"; }],
    ["Node version", report => { report.identity.container.node_version = "v99.0.0"; }],
    ["Node platform", report => { report.identity.container.node_platform = "darwin"; }],
    ["Node architecture", report => { report.identity.container.node_architecture = "arm64"; }],
    ["Node modules ABI", report => { report.identity.container.node_versions.modules = "0"; }],
  ];
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const report = copy(fixture.report);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false, `${name} unexpectedly passed identity validation`);
    });
  }
});

test("binds the licensed battery fixture to the current core without changing its own provenance", () => {
  const report = consumerReport();
  assert.equal(report.package.core_source_revision,
    "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a");
  assert.equal(report.save_fixture_metadata.core_source_revision,
    report.package.core_source_revision);
  assert.deepEqual({
    source_path: report.save_fixture_metadata.source_path,
    manifest_path: report.save_fixture_metadata.manifest_path,
    fixture_source_commit: report.save_fixture_metadata.fixture_source_commit,
    bytes: report.save_fixture_metadata.bytes,
    sha256: report.save_fixture_metadata.sha256,
    license: report.save_fixture_metadata.license,
  }, {
    source_path: "tests/diag/battery.a78",
    manifest_path: "tests/roms/manifest.txt",
    fixture_source_commit: "4642ded6d026f456acf798a43efb081b76987018",
    bytes: 16512,
    sha256: "10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4",
    license: "MIT",
  });
});

test("rejects profile-set and PAL host-tracer mutation controls", async t => {
  const fixture = await makePassingRun(t);
  const profileSet = [
    { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
    { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
  ];
  const consumer = consumerReport();
  const expectedTracer = browserReportFor("host-tracer", consumer).scenarios.tracer;
  const baseline = copy(fixture.report);
  baseline.identity.package.profile_configurations = structuredClone(profileSet);
  const tracerReport = baseline.scenario_reports["host-tracer"];
  tracerReport.input.profile_configurations = structuredClone(profileSet);
  Object.assign(tracerReport.scenarios.tracer, structuredClone(expectedTracer));
  const baselineValidation = validateAggregate(baseline, {
    baseDirectory: fixture.root,
    requireEmbeddedScenarioReports: true,
  });
  assert.equal(baselineValidation.valid, true,
    `focused fixture should validate before mutations: ${baselineValidation.errors.join("; ")}`);

  const mutations = [
    ["package profile set missing", report => { delete report.identity.package.profile_configurations; }],
    ["package profile set reversed", report => { report.identity.package.profile_configurations.reverse(); }],
    ["package profile set duplicated", report => {
      report.identity.package.profile_configurations[1] = structuredClone(profileSet[0]);
    }],
    ["package profile set extra pair", report => {
      report.identity.package.profile_configurations.push({ profile: "other", configuration: "other" });
    }],
    ["package profile pair crossed", report => {
      report.identity.package.profile_configurations[1].configuration = profileSet[0].configuration;
    }],
    ["browser report profile set differs", report => {
      report.scenario_reports["host-tracer"].input.profile_configurations[1].profile = "unknown";
    }],
    ["selected PAL pair crossed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.selected_profiles[1].configuration =
        profileSet[0].configuration;
    }],
    ["selected profile order changed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.selected_profiles[0] =
        structuredClone(profileSet[1]);
    }],
    ["C query results differ from package", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.c_profile_configurations.pop();
    }],
    ["crossed C pair refusal missing", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.crossed_pairs_refused_before_load = false;
    }],
    ["PAL raster pixel omitted", report => {
      delete report.scenario_reports["host-tracer"].scenarios.tracer.pal.last_pixel_checked;
    }],
    ["PAL canvas oracle changed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.canvas_oracle = "fail";
    }],
    ["PAL cadence changed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.frame_rate_numerator += 1;
    }],
    ["PAL audio sample sequence changed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.audio_sample_counts[0] += 1;
    }],
    ["PAL audio queue exceeds capacity", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.audio_queue_peak_samples += 1;
    }],
    ["PAL PCM oracle omitted", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.pcm_oracle = "missing";
    }],
    ["PAL input mask changed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.input_mask = 0x10;
    }],
    ["unsupported PAL key accepted", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.unsupported_input_ignored = false;
    }],
    ["PAL host media call observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.host_media_copy_calls = 1;
    }],
    ["PAL media identity operation observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.media_identity_operations = 1;
    }],
    ["PAL C media import observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.c_media_import_api_calls = 1;
    }],
    ["PAL C media copy observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.c_media_copy_api_calls = 1;
    }],
    ["PAL IndexedDB open observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.indexeddb_open_calls = 1;
    }],
    ["PAL IndexedDB transaction observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.indexeddb_transaction_calls = 1;
    }],
    ["PAL IndexedDB object-store call observed", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.indexeddb_object_store_calls = 1;
    }],
    ["PAL save notice missing", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.pal.relocated_palette_notice_valid = false;
    }],
    ["return NTSC storage stale", report => {
      report.scenario_reports["host-tracer"].scenarios.tracer.returned_ntsc.video_height = 292;
    }],
  ];

  for (const [name, mutate] of mutations) {
    const report = copy(baseline);
    mutate(report);
    const validation = validateAggregate(report, {
      baseDirectory: fixture.root,
      requireEmbeddedScenarioReports: true,
    });
    assert.equal(validation.valid, false, `${name} unexpectedly passed validation`);
  }
});

test("requires exact selected-profile evidence for every scenario and the tracer sequence", async t => {
  const fixture = await makePassingRun(t);
  const baseline = copy(fixture.report);
  const baselineValidation = validateAggregate(baseline, {
    baseDirectory: fixture.root,
    requireEmbeddedScenarioReports: true,
  });
  assert.equal(baselineValidation.valid, true,
    `selected-profile baseline should pass: ${baselineValidation.errors.join("; ")}`);

  for (const scenario of SCENARIO_INVENTORY) {
    await t.test(`${scenario} rejects missing or drifted selected profile`, () => {
      for (const [name, mutate] of [
        ["missing", report => { delete report.scenario_reports[scenario].scenarios.selected_profiles; }],
        ["drifted", report => {
          report.scenario_reports[scenario].scenarios.selected_profiles[0].configuration = "wrong";
        }],
      ]) {
        const report = copy(baseline);
        mutate(report);
        const validation = validateAggregate(report, {
          baseDirectory: fixture.root,
          requireEmbeddedScenarioReports: true,
        });
        assert.equal(validation.valid, false,
          `${scenario} ${name} selected profile unexpectedly passed`);
      }
    });
  }

  const mutations = [
    ["wrong type", report => {
      report.scenario_reports.identity.scenarios.selected_profiles = "not-an-array";
    }],
    ["empty array", report => {
      report.scenario_reports.identity.scenarios.selected_profiles = [];
    }],
    ["malformed pair", report => {
      report.scenario_reports.identity.scenarios.selected_profiles = [{ profile: "muhtari-ntsc-v2" }];
    }],
    ["wrong selected profile", report => {
      report.scenario_reports.identity.scenarios.selected_profiles[0].profile = "unknown-profile";
    }],
    ["crossed profile and configuration", report => {
      report.scenario_reports.identity.scenarios.selected_profiles[0].configuration =
        "muhtari-pal-joystick-default";
    }],
    ["single-profile scenario switched away and back", report => {
      report.scenario_reports["host-content"].scenarios.selected_profiles = [
        { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
        { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
        { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
      ];
    }],
    ["extra selected pair", report => {
      report.scenario_reports.identity.scenarios.selected_profiles.push({
        profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default",
      });
    }],
    ["tracer omits PAL visit", report => {
      report.scenario_reports["host-tracer"].scenarios.selected_profiles.splice(1, 1);
    }],
    ["tracer reorders observed visits", report => {
      const profiles = report.scenario_reports["host-tracer"].scenarios.selected_profiles;
      [profiles[0], profiles[1]] = [profiles[1], profiles[0]];
    }],
    ["tracer duplicates NTSC visit", report => {
      report.scenario_reports["host-tracer"].scenarios.selected_profiles[1] = structuredClone(
        report.scenario_reports["host-tracer"].scenarios.selected_profiles[0],
      );
    }],
    ["tracer common sequence differs from host observations", report => {
      report.scenario_reports["host-tracer"].scenarios.selected_profiles[1].configuration =
        "muhtari-ntsc-battery-diagnostic";
    }],
  ];
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const report = copy(baseline);
      mutate(report);
      const validation = validateAggregate(report, {
        baseDirectory: fixture.root,
        requireEmbeddedScenarioReports: true,
      });
      assert.equal(validation.valid, false, `${name} unexpectedly passed validation`);
    });
  }
});

test("rejects report mismatch, stale metadata, path traversal, and status conflicts", async t => {
  const fixture = await makePassingRun(t);
  for (const [name, mutate, expectedError] of [
    ["path traversal", report => { report.results[0].browser_report = "../../outside.json"; }, /browser report reference is unsafe/],
    ["status and child conflict", report => { report.results[0].child.exit_code = 2; }, /child exit_code must equal zero/],
  ]) {
    await t.test(name, () => {
      const report = copy(fixture.report);
      mutate(report);
      const validation = validateAggregate(report, { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => expectedError.test(error)),
        `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
    });
  }

  const browserReportPath = path.join(fixture.evidenceDirectory, "scenarios", "identity", "browser-report.json");
  const original = readFileSync(browserReportPath, "utf8");
  for (const [name, mutate, expectedError] of [
    ["mismatched consumer", report => { report.input.wasm_sha256 = "9".repeat(64); }, /consumer Wasm digest does not match/],
    ["mismatched battery helper", report => { report.input.battery_saves_sha256 = "9".repeat(64); }, /battery save helper digest does not match/],
    ["mismatched core version", report => { report.input.core_version = "0.0.0"; }, /core version does not match/],
    ["mismatched core revision", report => { report.input.core_source_revision = "9".repeat(40); }, /core source revision does not match/],
    ["mismatched ABI revision", report => { report.input.abi_revision = 2; }, /ABI revision does not match/],
    ["malformed browser report JSON", null, /browser report could not be read/],
    ["stale run ID", report => { report.qualification.run_id = "stale-run-01"; }, /browser report is stale or has mismatched run/],
    ["browser failure with child success", report => { report.status = "browser-failed"; }, /browser report status conflicts with a passing child/],
  ]) {
    await t.test(name, () => {
      const browserReport = JSON.parse(original);
      if (name === "malformed browser report JSON") {
        writeFileSync(browserReportPath, "{\n");
        const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });
        assert.equal(validation.valid, false);
        assert.ok(validation.errors.some(error => expectedError.test(error)),
          `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
        writeFileSync(browserReportPath, original);
        return;
      }
      mutate(browserReport);
      writeFileSync(browserReportPath, `${JSON.stringify(browserReport)}\n`);
      const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => expectedError.test(error)),
        `expected ${expectedError}, got: ${validation.errors.join("; ")}`);
      writeFileSync(browserReportPath, original);
    });
  }
});

test("rejects lifecycle results without a queued source retired by the hidden event", async t => {
  const fixture = await makePassingRun(t);
  const reportPath = path.join(fixture.evidenceDirectory, "scenarios", "host-lifecycle", "browser-report.json");
  const original = readFileSync(reportPath, "utf8");
  const mutations = [
    ["no queued audio", lifecycle => { lifecycle.audio_retirement.queued_before_hide = false; }],
    ["empty queue", lifecycle => { lifecycle.audio_retirement.queue_samples_before_hide = 0; }],
    ["no source retirement", lifecycle => { lifecycle.audio_retirement.source_retired_on_hide = false; }],
    ["no stopped-source delta", lifecycle => {
      lifecycle.audio_retirement.sources_stopped_after_hide = lifecycle.audio_retirement.sources_stopped_before_hide;
    }],
  ];
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const browserReport = JSON.parse(original);
      mutate(browserReport.scenarios.lifecycle);
      writeFileSync(reportPath, `${JSON.stringify(browserReport)}\n`);
      const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => /lifecycle CDP evidence lacks audio retirement/.test(error)),
        `expected a lifecycle audio-retirement diagnostic, got: ${validation.errors.join("; ")}`);
      writeFileSync(reportPath, original);
    });
  }
});

test("rejects missing or malformed lifecycle media-copy measurements", async t => {
  const fixture = await makePassingRun(t);
  const reportPath = path.join(fixture.evidenceDirectory, "scenarios", "host-lifecycle", "browser-report.json");
  const original = readFileSync(reportPath, "utf8");
  const mutations = [
    ["missing media-copy diagnostics", lifecycle => { delete lifecycle.media_copy; }],
    ["copy count differs from advances", lifecycle => { lifecycle.media_copy.calls -= 1; }],
    ["incorrect extent", lifecycle => { lifecycle.media_copy.extent_bytes = 34815; }],
    ["incorrect byte count", lifecycle => { lifecycle.media_copy.bytes += 1; }],
    ["invalid identity", lifecycle => { lifecycle.media_copy.identity_valid = false; }],
    ["non-finite timing", lifecycle => { lifecycle.media_copy.duration_total_ms = Number.NaN; }],
    ["negative timing", lifecycle => { lifecycle.media_copy.duration_max_ms = -1; }],
  ];
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const browserReport = JSON.parse(original);
      mutate(browserReport.scenarios.lifecycle);
      writeFileSync(reportPath, `${JSON.stringify(browserReport)}\n`);
      const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error => /lifecycle CDP evidence lacks bounded media-copy diagnostics/.test(error)),
        `expected a lifecycle media-copy diagnostic, got: ${validation.errors.join("; ")}`);
      writeFileSync(reportPath, original);
    });
  }
});

test("rejects host-saves evidence without committed readback and pre-advance restore", async t => {
  const fixture = await makePassingRun(t);
  const reportPath = path.join(fixture.evidenceDirectory, "scenarios", "host-saves", "browser-report.json");
  const original = readFileSync(reportPath, "utf8");
  const mutations = [
    ["save not committed", saves => { saves.save_status = "saving"; }],
    ["transaction incomplete", saves => { saves.transaction_complete = false; }],
    ["fresh readback missing", saves => { saves.exact_fresh_readback = false; }],
    ["saved continuation oracle mismatch", saves => { saves.saved_media_oracle = false; }],
    ["wrong target after reload", saves => { saves.same_page_target = false; }],
    ["new JavaScript realm missing", saves => { saves.new_javascript_realm = false; }],
    ["fixture not reselected", saves => { saves.fixture_reselected = false; }],
    ["restore after positive progress", saves => { saves.restore_before_advance = false; }],
    ["restored continuation oracle mismatch", saves => { saves.restore_media_oracle = false; }],
    ["missing positive guest advance", saves => { saves.positive_advance = false; }],
    ["incorrect payload extent", saves => { saves.saved_extent_bytes = 34815; }],
    ["missing 2/2 continuation oracle", saves => { saves.continuation_media_oracle = false; }],
    ["missing 2/2 continuation commit", saves => { saves.continuation_transaction_complete = false; }],
    ["missing 2/2 continuation readback", saves => { saves.continuation_exact_fresh_readback = false; }],
    ["missing positive 1/1 save revision", saves => { saves.save_revision_count = 0; }],
    ["non-increasing continuation revision", saves => { saves.continuation_revision_count = saves.save_revision_count; }],
    ["missing native put-success abort", saves => { saves.abort_after_put_success = false; }],
    ["transaction completed after abort", saves => { saves.abort_transaction_no_complete = false; }],
    ["abort changed prior row", saves => { saves.abort_prior_row_preserved = false; }],
    ["abort changed acknowledgment", saves => { saves.abort_ack_preserved = false; }],
    ["stale writer did not conflict", saves => { saves.stale_writer_conflict = false; }],
    ["stale writer changed R2", saves => { saves.stale_writer_preserved_r2 = false; }],
    ["refusal imported media", saves => { saves.refusal_no_import = false; }],
    ["refusal advanced guest", saves => { saves.refusal_no_advance = false; }],
    ["refusal replaced row", saves => { saves.refusal_no_replace = false; }],
    ["refusal retained an acknowledgment", saves => { saves.refusal_ack_cleared = false; }],
    ["deletion lacked confirmation", saves => { saves.delete_confirmed = false; }],
    ["deletion changed unrelated row", saves => { saves.delete_selected_only = false; }],
    ["privacy scan failed", saves => { saves.privacy_clean = false; }],
  ];
  const legacyCompatibilityControls = [
    "legacy_identity_valid", "legacy_build_mismatch_refused", "legacy_row_preserved_on_refusal",
    "no_save_start_trusted", "no_save_positive_advance", "no_save_no_import",
    "no_save_no_replace", "no_save_row_preserved", "no_save_ack_cleared",
  ];
  for (const field of legacyCompatibilityControls) {
    mutations.push([`missing ${field}`, saves => { delete saves[field]; }]);
    mutations.push([`false ${field}`, saves => { saves[field] = false; }]);
  }
  for (const field of ["post_delete_current_save", "post_delete_current_restore_before_advance"]) {
    mutations.push([`missing ${field}`, saves => { delete saves[field]; }]);
    mutations.push([`false ${field}`, saves => { saves[field] = false; }]);
  }
  for (const [name, mutate] of mutations) {
    await t.test(name, () => {
      const browserReport = JSON.parse(original);
      mutate(browserReport.scenarios.saves);
      writeFileSync(reportPath, `${JSON.stringify(browserReport)}\n`);
      const validation = validateAggregate(copy(fixture.report), { baseDirectory: fixture.root });
      assert.equal(validation.valid, false);
      assert.ok(validation.errors.some(error =>
        /host-saves CDP evidence lacks (the 1\/1 save, pre-advance 1\/1 restore, or 2\/2 continuation readback|native abort rollback, stale-writer, legacy refusal\/no-save preservation, post-delete save\/restore, scoped deletion, or privacy checks)/.test(error)),
      `expected a host-saves diagnostic, got: ${validation.errors.join("; ")}`);
      writeFileSync(reportPath, original);
    });
  }
});

test("CLI validation accepts a complete pass and rejects malformed or failing reports", async t => {
  const fixture = await makePassingRun(t);
  const cli = fileURLToPath(new URL("./qualification.mjs", import.meta.url));
  const passing = spawnSync(process.execPath, [cli, "--validate", fixture.reportPath], { encoding: "utf8" });
  assert.equal(passing.status, 0, passing.stderr);
  assert.match(passing.stdout, /Qualification validation: PASS/);

  const failingPath = path.join(fixture.root, "failing-aggregate.json");
  const failingAggregate = copy(fixture.report);
  failingAggregate.results[0].status = "not-run";
  writeFileSync(failingPath, JSON.stringify(failingAggregate));
  const failing = spawnSync(process.execPath, [cli, "--validate", failingPath], { encoding: "utf8" });
  assert.equal(failing.status, 1);
  assert.match(failing.stderr, /Qualification validation: FAIL/);

  const malformedPath = path.join(fixture.root, "malformed-aggregate.json");
  writeFileSync(malformedPath, "{\n");
  const malformed = spawnSync(process.execPath, [cli, "--validate", malformedPath], { encoding: "utf8" });
  assert.equal(malformed.status, 1);
  assert.match(malformed.stderr, /Qualification validation: FAIL/);
});

test("failure stops after one attempt and cancellation does not spawn later scenarios", async t => {
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-failure-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const consumer = consumerReport();
  const attempts = [];
  const failed = await runQualification({
    reportPath: path.join(root, "browser-qualification.json"),
    evidenceDirectory: path.join(root, "qualification"),
    consumerReport: consumer,
    runId: "run-failure-control-01",
    env: browserEnv,
    spawnScenario: async spec => {
      attempts.push(spec.scenario);
      makeLogFiles(spec);
      return { exitCode: attempts.length === 1 ? 9 : 0, signal: null, timedOut: false,
        cancelled: false, browserReport: browserReportFor(spec.scenario, consumer) };
    },
  });
  assert.equal(failed.status, "qualification-failed");
  assert.deepEqual(attempts, ["identity"]);
  assert.equal(failed.results[0].status, "failed");
  assert.equal(failed.results[1].status, "not-run");
  assert.deepEqual(failed.results[0].retry_history, []);

  const cancelledRoot = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-cancel-"));
  t.after(() => rmSync(cancelledRoot, { recursive: true, force: true }));
  const controller = new AbortController();
  const calls = [];
  const started = performance.now();
  const cancelled = await runQualification({
    reportPath: path.join(cancelledRoot, "browser-qualification.json"),
    evidenceDirectory: path.join(cancelledRoot, "qualification"),
    consumerReport: consumer,
    runId: "run-cancel-control-01",
    env: browserEnv,
    signal: controller.signal,
    spawnScenario: async (spec, { signal }) => {
      calls.push(spec.scenario);
      assert.equal(signal, controller.signal);
      makeLogFiles(spec);
      setTimeout(() => controller.abort(), 10);
      await new Promise(resolve => signal.addEventListener("abort", resolve, { once: true }));
      return { exitCode: null, signal: "SIGTERM", timedOut: false, cancelled: true };
    },
  });
  assert.ok(performance.now() - started < 1_000, "fake child cancellation should return promptly");
  assert.deepEqual(calls, ["identity"]);
  assert.equal(cancelled.status, "qualification-failed");
  assert.equal(cancelled.results[0].status, "cancelled");
  assert.equal(cancelled.results[1].status, "not-run");
  assert.deepEqual(cancelled.results[0].retry_history, []);
});

test("refuses existing aggregate and evidence paths instead of reusing stale reports", async t => {
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-stale-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const consumer = consumerReport();
  const reportPath = path.join(root, "browser-qualification.json");
  const evidenceDirectory = path.join(root, "qualification");

  await t.test("existing aggregate path", async () => {
    writeFileSync(reportPath, "stale");
    await assert.rejects(runQualification({ reportPath, evidenceDirectory, consumerReport: consumer,
      runId: "run-stale-control-01", env: browserEnv }), /refusing stale report reuse/);
    rmSync(reportPath);
  });

  await t.test("existing evidence directory", async () => {
    const staleScenario = path.join(evidenceDirectory, "scenarios", "identity");
    mkdirSync(staleScenario, { recursive: true });
    writeFileSync(path.join(staleScenario, "browser-report.json"), "stale");
    await assert.rejects(runQualification({ reportPath, evidenceDirectory, consumerReport: consumer,
      runId: "run-stale-control-02", env: browserEnv,
      spawnScenario: async spec => {
        makeLogFiles(spec);
        return { exitCode: 0, signal: null, timedOut: false, cancelled: false,
          browserReport: browserReportFor(spec.scenario, consumer) };
      } }), /refusing stale scenario evidence reuse/);
  });
});

test("propagates cancellation to an unresponsive fake child and bounds cleanup", async t => {
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-child-cancel-"));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const controller = new AbortController();
  const stderrPath = path.join(root, "child.stderr.log");
  const started = performance.now();
  const outcomePromise = runBrowserChild({
    executable: process.execPath,
    args: ["-e", "process.on('SIGTERM', () => process.stderr.write('SIGTERM delivered\\n')); process.stderr.write('READY\\n'); setInterval(() => {}, 1000)"],
    env: process.env,
    stdoutPath: path.join(root, "child.stdout.log"),
    stderrPath,
  }, { signal: controller.signal, timeoutMs: 15_000 });
  const readyDeadline = performance.now() + 2_000;
  let childReady = false;
  while (performance.now() < readyDeadline) {
    try { childReady = readFileSync(stderrPath, "utf8").includes("READY"); }
    catch { /* child log stream may not have opened yet */ }
    if (childReady) break;
    await new Promise(resolve => setTimeout(resolve, 10));
  }
  controller.abort();
  const outcome = await outcomePromise;

  assert.equal(childReady, true, "fake child must install its SIGTERM handler before cancellation");
  assert.equal(outcome.cancelled, true);
  assert.equal(outcome.timedOut, false);
  assert.equal(outcome.signal, "SIGKILL");
  assert.equal(outcome.cleanupTimedOut, false);
  assert.ok(performance.now() - started < 7_000, "unresponsive child cleanup must be bounded");
  assert.match(readFileSync(stderrPath, "utf8"), /SIGTERM delivered/);
});
