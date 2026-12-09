import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { SCENARIO_INVENTORY } from "./qualification.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const FILES = [
  "README.md",
  "docs/development.md",
  "docs/muhtari-profile.md",
  "docs/browser-host.md",
  "scripts/check-browser-package.sh",
  "tests/web-consumer/CMakeLists.txt",
  "tests/web-consumer/consumer.html",
  "tests/web-consumer/consumer-host.js",
];

function readInputs(overrides = {}) {
  const files = Object.fromEntries(FILES.map(file => [
    file,
    overrides[file] ?? readFileSync(path.join(ROOT, file), "utf8"),
  ]));
  return files;
}

function capture(text, expression, label) {
  const match = text.match(expression);
  if (!match) throw new Error(`could not read ${label} from the browser qualification inputs`);
  return match[1];
}

function shellConstant(script, name) {
  return capture(script, new RegExp(`readonly ${name}='([^']+)'`), name);
}

function cmakeArgument(script, name) {
  const matches = [...script.matchAll(new RegExp(`-D${name}=([^\\s\\\\]+)`, "g"))];
  const value = matches.at(-1)?.[1];
  if (!value) throw new Error(`could not read ${name} from the API 8 consumer invocation`);
  return value;
}

function profileNumber(profileSource, consumerHost, name, label) {
  const value = capture(profileSource, new RegExp(`${name}:\\s*([A-Za-z0-9_]+)`), label);
  if (/^\d+$/.test(value)) return Number(value);
  return Number(capture(consumerHost, new RegExp(`const ${value} = (\\d+);`), label));
}

function routeIdentity(files) {
  const script = files["scripts/check-browser-package.sh"];
  const cmake = files["tests/web-consumer/CMakeLists.txt"];
  const consumerHtml = files["tests/web-consumer/consumer.html"];
  const consumerHost = files["tests/web-consumer/consumer-host.js"];
  const fixtureMatch = script.match(
    /fixture_metadata:\s*\{\s*id:\s*\\?"([^"\\]+)\\?",\s*bytes:\s*(\d+),\s*sha256:\s*\\?"([a-f0-9]{64})\\?"/,
  );
  if (!fixtureMatch) throw new Error("could not read generated fixture metadata from the browser route");
  const saveFixture = {
    id: capture(script, /save_fixture_metadata:\s*\{\s*id:\s*\\?"([^"\\]+)\\?"/, "save fixture ID"),
    sourcePath: capture(script, /HOST_SAVES_FIXTURE_SOURCE=\/work\/build\/_deps\/muhtari-src\/([^\s]+)/, "save fixture source path"),
    manifestPath: capture(script, /HOST_SAVES_FIXTURE_MANIFEST=\/work\/build\/_deps\/muhtari-src\/([^\s]+)/, "save fixture manifest path"),
    fixtureSourceCommit: capture(script, /fixture_source_commit:\s*\\?"([a-f0-9]{40})\\?"/, "save fixture source commit"),
    license: capture(script, /save_fixture_metadata:[\s\S]*?license:\s*\\?"([^"\\]+)\\?"/, "save fixture license"),
    bytes: capture(script, /HOST_SAVES_FIXTURE_BYTES" != (\d+)/, "save fixture size"),
    sha256: capture(script, /HOST_SAVES_FIXTURE_SHA256" != ([a-f0-9]{64})/, "save fixture digest"),
  };
  const identity = {
    coreVersion: cmakeArgument(script, "EXPECTED_MUHTARI_VERSION"),
    coreRevision: cmakeArgument(script, "EXPECTED_MUHTARI_SOURCE_REVISION"),
    apiRevision: cmakeArgument(script, "EXPECTED_MUHTARI_API_REVISION"),
    profile: cmakeArgument(script, "EXPECTED_PROFILE_ID"),
    configuration: cmakeArgument(script, "EXPECTED_CONFIGURATION_ID"),
    fixtureId: fixtureMatch[1],
    fixtureBytes: fixtureMatch[2],
    fixtureSha256: fixtureMatch[3],
    saveFixture,
    sdkImage: shellConstant(script, "SDK_IMAGE"),
    sdkPlatform: shellConstant(script, "SDK_PLATFORM"),
    browserVersion: shellConstant(script, "CFT_VERSION"),
    browserRevision: shellConstant(script, "CFT_REVISION"),
    browserArchiveSha256: shellConstant(script, "CFT_SHA256"),
    abiRevision: capture(cmake, /CORE_ABI_REVISION STREQUAL "([0-9]+)"/, "API 8 ABI revision"),
    behaviorRevision: capture(cmake, /CORE_BEHAVIOR_REVISION STREQUAL "([0-9]+)"/, "API 8 behavior revision"),
  };
  const hostProfiles = [...consumerHost.matchAll(
    /\{\s*index:\s*(\d+),\s*profileId:\s*"([^"]+)",\s*configurationId:\s*"([^"]+)",/g,
  )].map(([, index, profile, configuration]) => ({
    index: Number(index), profile, configuration,
  }));
  const reportProfilesStart = script.indexOf("profile_configurations: [");
  const reportProfilesEnd = script.indexOf("], libfuturo_build_id:", reportProfilesStart);
  if (reportProfilesStart < 0 || reportProfilesEnd < 0) {
    throw new Error("could not read API 8 profile/configuration pairs from the consumer report template");
  }
  const reportProfilesBlock = script.slice(reportProfilesStart, reportProfilesEnd);
  const reportedProfiles = [...reportProfilesBlock.matchAll(
    /\{\s*profile:\s*\\?"([^"\\]+)\\?",\s*configuration:\s*\\?"([^"\\]+)\\?"\s*\}/g,
  )].map(([, profile, configuration]) => ({ profile, configuration }));
  const cmakeProfiles = capture(cmake,
    /if\(NOT "\$\{libfuturo_web_PROFILE_IDS\}" STREQUAL\s+"([^"]+)"/,
    "ordered profile IDs").split(";");
  const cmakeConfigurations = capture(cmake,
    /NOT "\$\{libfuturo_web_CONFIGURATION_IDS\}" STREQUAL\s+"([^"]+)"/,
    "ordered configuration IDs").split(";");
  if (hostProfiles.length !== 2 || reportedProfiles.length !== 2) {
    throw new Error("could not read the ordered NTSC/PAL profile set from the consumer and route report");
  }
  const profileConfigurations = hostProfiles.map(({ profile, configuration }) => ({
    profile, configuration,
  }));
  assert.deepEqual(reportedProfiles, profileConfigurations,
    "route report and actual consumer must declare the same ordered profile/configuration pairs");
  assert.deepEqual(cmakeProfiles, hostProfiles.map(profile => profile.profile),
    "relocated consumer profile IDs must match the host's ordered profile contracts");
  assert.deepEqual(cmakeConfigurations, hostProfiles.map(profile => profile.configuration),
    "relocated consumer configuration IDs must match the host's ordered profile contracts");
  const profileOptions = [...consumerHtml.matchAll(
    /<option value="(\d+)"( selected)?>([^<]+)<\/option>/g,
  )].map(([, index, selected, label]) => ({ index: Number(index), selected: Boolean(selected), label }));
  assert.match(consumerHtml, /<label for="profile-select">Emulation profile<\/label>/,
    "profile selection must be visibly labeled");
  assert.deepEqual(profileOptions, [
    { index: hostProfiles[0].index, selected: true, label: "NTSC" },
    { index: hostProfiles[1].index, selected: false, label: "PAL" },
  ], "the visible NTSC/PAL control must map to the ordered profile set and default to NTSC");

  const palStart = consumerHost.indexOf(`profileId: "${hostProfiles[1].profile}"`);
  const palEnd = consumerHost.indexOf("\n    },", palStart);
  if (palStart < 0 || palEnd < 0) throw new Error("could not read the PAL profile contract");
  const palContract = consumerHost.slice(palStart, palEnd);
  if (!/const INDEX8_FORMAT = 3/.test(consumerHost) || !/videoFormat: INDEX8_FORMAT/.test(palContract)) {
    throw new Error("could not confirm the PAL INDEX8 video format");
  }
  if (!/const S16_NATIVE_ENCODING = 1/.test(consumerHost) ||
      !/audioEncoding: S16_NATIVE_ENCODING/.test(palContract)) {
    throw new Error("could not confirm the PAL S16 audio encoding");
  }
  const pal = {
    width: profileNumber(palContract, consumerHost, "width", "PAL raster width"),
    height: profileNumber(palContract, consumerHost, "height", "PAL raster height"),
    frameRateNumerator: Number(capture(palContract, /frameRateNumerator:\s*(\d+)/, "PAL frame rate numerator")),
    frameRateDenominator: Number(capture(palContract, /frameRateDenominator:\s*(\d+)/, "PAL frame rate denominator")),
    audioRateNumerator: Number(capture(palContract, /audioRateNumerator:\s*(\d+)/, "PAL audio rate numerator")),
    audioRateDenominator: Number(capture(palContract, /audioRateDenominator:\s*(\d+)/, "PAL audio rate denominator")),
    audioChannels: Number(capture(palContract, /audioChannels:\s*(\d+)/, "PAL audio channels")),
    maxAudioSamples: Number(capture(palContract, /maxAudioSamples:\s*(\d+)/, "PAL maximum audio samples")),
    mediaSupported: capture(palContract, /mediaSupported:\s*(true|false)/, "PAL media support") === "true",
    snapshotSupported: capture(palContract, /coreSnapshotSupported:\s*(true|false)/, "PAL snapshot support") === "true",
  };
  if (pal.mediaSupported || pal.snapshotSupported) {
    throw new Error("the browser guide cannot claim PAL saves or snapshots unsupported when the PAL contract enables them");
  }
  identity.profileConfigurations = profileConfigurations;
  identity.pal = pal;
  assert.match(identity.sdkImage, /@sha256:[a-f0-9]{64}$/,
    "the Emscripten image must remain digest-pinned");
  assert.equal(identity.sdkPlatform, "linux/amd64");
  assert.equal(identity.apiRevision, "8");
  assert.equal(identity.abiRevision, "1");
  assert.equal(identity.behaviorRevision, "6");
  assert.equal(identity.fixtureSha256,
    cmakeArgument(script, "EXPECTED_FIXTURE_SHA256"),
    "report fixture identity and relocated-consumer fixture input must agree");
  assert.match(script, /-sEXIT_RUNTIME=1[\s\S]*?-sEXIT_RUNTIME=0/,
    "the browser route must keep the exported C API runtime alive after main");
  assert.match(script, /browser-qualification\.json/,
    "the route must keep its aggregate report output name stable");
  assert.match(script, /LIBFUTURO_BROWSER_QUALIFICATION_EVIDENCE=\/work\/evidence\/qualification/,
    "the route must keep per-scenario evidence under the run evidence directory");
  assert.match(files["tests/web-consumer/CMakeLists.txt"], /"-sENVIRONMENT=web"/);
  assert.match(files["tests/web-consumer/consumer-host.js"], /Module\.UTF8ToString\(pointer\)/,
    "the browser host reads public profile strings through the exported Emscripten decoder");
  assert.match(files["tests/web-consumer/CMakeLists.txt"], /"-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString"/);
  return identity;
}

function localLinks(contents) {
  return [...contents.matchAll(/\[[^\]]+\]\(([^)]+)\)/g)]
    .map(([, target]) => target)
    .filter(target => !/^[a-z][a-z0-9+.-]*:/i.test(target) && !target.startsWith("#"));
}

function validateDocumentation(files) {
  const errors = [];
  let identity;
  try {
    identity = routeIdentity(files);
  } catch (error) {
    errors.push(`qualification inputs: ${error.message}`);
    return errors;
  }
  const guide = files["docs/browser-host.md"];
  const normalizedGuide = guide.replace(/\s+/g, " ");
  const requirements = [
    ["canonical command", "./scripts/check-browser-package.sh"],
    ["core version", identity.coreVersion],
    ["core source revision", identity.coreRevision],
    ["API revision", `API ${identity.apiRevision}`],
    ["ABI revision", `ABI ${identity.abiRevision}`],
    ["behavior revision", `behavior ${identity.behaviorRevision}`],
    ["profile", identity.profile],
    ["configuration", identity.configuration],
    ["NTSC profile/configuration pair", `\`${identity.profileConfigurations[0].profile}\` / \`${identity.profileConfigurations[0].configuration}\``],
    ["PAL profile/configuration pair", `\`${identity.profileConfigurations[1].profile}\` / \`${identity.profileConfigurations[1].configuration}\``],
    ["visible selector and NTSC default", "visibly labeled native profile selector with NTSC selected by default"],
    ["PAL complete raster format", `${identity.pal.width}×${identity.pal.height} INDEX8`],
    ["PAL exact frame cadence", `${Number(identity.pal.frameRateNumerator).toLocaleString("en-US")}/${Number(identity.pal.frameRateDenominator).toLocaleString("en-US")} frames per second`],
    ["PAL bounded audio format", `${Number(identity.pal.audioRateNumerator).toLocaleString("en-US")} Hz mono S16`],
    ["PAL maximum audio samples", `${identity.pal.maxAudioSamples} samples per frame`],
    ["PAL saves unsupported", "PAL battery saves are unsupported"],
    ["PAL machine snapshots unsupported", "machine snapshots remain unsupported"],
    ["fixture id", identity.fixtureId],
    ["fixture provenance", "project-generated input/audio fixture and a pinned MIT battery diagnostic"],
    ["fixture extent", `${Number(identity.fixtureBytes).toLocaleString("en-US")} bytes`],
    ["fixture digest", identity.fixtureSha256],
    ["save fixture ID", identity.saveFixture.id],
    ["save fixture source path", identity.saveFixture.sourcePath],
    ["save fixture manifest", identity.saveFixture.manifestPath],
    ["save fixture source commit", identity.saveFixture.fixtureSourceCommit],
    ["save fixture license", identity.saveFixture.license],
    ["save fixture extent", `${Number(identity.saveFixture.bytes).toLocaleString("en-US")} bytes`],
    ["save fixture digest", identity.saveFixture.sha256],
    ["SDK image", identity.sdkImage],
    ["SDK platform", identity.sdkPlatform],
    ["browser product", "Chrome for Testing Headless Shell"],
    ["browser version", identity.browserVersion],
    ["browser revision", `revision \`${identity.browserRevision}\``],
    ["browser archive digest", identity.browserArchiveSha256],
    ["reported browser runtime inventory", "installed-unpinned"],
    ["identity assurance limit", "not authentication or attestation"],
    ["clean committed source", "A clean checkout is required"],
    ["lineage identity", "source commit"],
    ["actual web link environment", "-sENVIRONMENT=web"],
    ["exported heap views and UTF-8 profile IDs", "-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString"],
    ["long-lived browser runtime", "-sEXIT_RUNTIME=0"],
    ["test launch sandbox flag", "--no-sandbox"],
    ["test launch GPU flag", "--disable-gpu"],
    ["aggregate success state", "qualification-pass"],
    ["diagnostic-only focused modes", "diagnostic-only"],
    ["scenario evidence", "host-input-audio"],
    ["aggregate report path", "build/browser-package/<run-id>/evidence/browser-qualification.json"],
    ["scenario report path", "evidence/qualification/"],
    ["accepted save guidance: orderly save reload", "orderly reload"],
    ["accepted save guidance: same origin and browser profile", "same origin and in the same browser profile"],
    ["accepted save guidance: local content reselection", "reselect the same local content"],
    ["accepted save guidance: selected content digest identity", "selected content digest"],
    ["accepted save guidance: core ID and build identity", "core ID and build"],
    ["accepted save guidance: LibFuturo build identity", "LibFuturo build ID"],
    ["accepted save guidance: API and behavior identity", "API and behavior revisions"],
    ["accepted save guidance: profile and configuration identity", "profile and effective configuration"],
    ["accepted save guidance: battery media identity and extent", "battery media identity and extent"],
    ["accepted save guidance: envelope identity", "envelope version"],
    ["accepted save guidance: refusal preserves the stored row", "Refusal does not import, replace, or delete the row"],
    ["accepted upgrade guidance: historical row validity", "valid under its historical build identity"],
    ["accepted upgrade guidance: current-build refusal", "refused by the current exact-build identity"],
    ["accepted upgrade guidance: no-save play", "Start without saving"],
    ["accepted upgrade guidance: no-save persistence boundary", "does not replace the preserved row"],
    ["accepted save guidance: selected-identity deletion", "delete only the saved row for the currently selected identity"],
    ["accepted upgrade guidance: explicit deletion confirmation", "explicitly confirm deleting the selected row"],
    ["accepted upgrade guidance: post-delete current save restore", "new current-build save can be restored after an orderly reload"],
    ["accepted upgrade guidance: no migration or row coexistence", "no automatic migration or cross-build row coexistence"],
    ["accepted save guidance: unrelated identities remain", "other content identities remain unchanged"],
    ["accepted save guidance: best-effort and user-clearable storage", "best-effort and user-clearable"],
    ["accepted save guidance: original content is not stored", "the original content bytes, filename, or path are not stored"],
    ["accepted save guidance: no encryption or confidentiality promise", "No encryption or confidentiality guarantee is made"],
    ["accepted save guidance: same-origin storage access limit", "same-origin code or another user of the browser profile"],
  ];
  for (const [label, value] of requirements) {
    if (!normalizedGuide.includes(value)) errors.push(`browser guide is missing ${label}: ${value}`);
  }
  for (const scenario of SCENARIO_INVENTORY) {
    if (!guide.includes(`\`${scenario}\``)) errors.push(`browser guide is missing scenario ${scenario}`);
  }

  const limitations = [
    ["bounded fixture set", /qualification is limited to the project.generated input\/audio fixture and the pinned battery diagnostic/i],
    ["same-origin browser save scope", /indexeddb[^.]{0,120}same.origin[^.]{0,100}reload|same.origin[^.]{0,100}reload[^.]{0,120}indexeddb/i],
    ["no browser snapshot qualification", /does not qualify[^.]{0,100}browser snapshots|does not qualify[^.]{0,100}machine.state recovery/i],
    ["software audio graph only", /(?:web audio|audio)[^.]{0,100}graph.only|graph.only[^.]{0,100}audio/i],
    ["no physical speaker qualification", /does not qualify physical speakers|no physical speaker qualification/i],
    ["BFCache not qualified", /BFCache[^.]{0,100}(?:not qualified|unqualified|does not qualify)/i],
    ["no cross-browser qualification", /no cross.browser[^.]{0,100}qualification/i],
    ["no mobile qualification", /no mobile[^.]{0,100}qualification/i],
    ["no hardware qualification", /hardware qualification/i],
    ["no broad Wasm qualification", /broad Wasm[^.]{0,100}qualification/i],
    ["no stable ABI or release promise", /no stable ABI[^.]{0,100}promise|no[^.]{0,80}release promise/i],
  ];
  for (const [label, expression] of limitations) {
    if (!expression.test(normalizedGuide)) errors.push(`browser guide is missing accepted limitation: ${label}`);
  }

  const unsupportedSavePromises = [
    ["crash or power-loss recovery", /\b(?:survive|survives|survival)\b[^.]{0,80}\b(?:browser )?(?:crash|power[- ]loss)\b/i],
    ["crash or power-loss recovery", /\b(?:browser )?(?:crash|power[- ]loss)\b[^.]{0,80}\b(?:recover|recovery|survival)\b/i],
    ["eviction resistance", /\b(?:never|cannot|can't|will not|won't)\s+(?:be\s+)?(?:cleared|removed|evict\w*)\b/i],
    ["encryption", /\b(?:browser saves?|battery saves?|saved data)\s+(?:are|is|remain)\s+encrypted\b/i],
    ["confidentiality", /\b(?:browser saves?|battery saves?|saved data)\s+(?:are|is|remain)\s+confidential\b/i],
    ["automatic backup or cross-browser sync", /\b(?:automatically backed up|automatically synchroni[sz]ed|syncs? across browsers|works across browsers|portable between browsers)\b/i],
  ];
  for (const [label, expression] of unsupportedSavePromises) {
    if (expression.test(normalizedGuide)) errors.push(`browser guide contains an unsupported browser-save promise: ${label}`);
  }

  for (const file of ["README.md", "docs/development.md", "docs/muhtari-profile.md"]) {
    const contents = files[file];
    const expectedTarget = file === "README.md" ? "docs/browser-host.md" : "browser-host.md";
    if (!localLinks(contents).includes(expectedTarget)) {
      errors.push(`${file} must link to ${expectedTarget}`);
    }
    if (file === "docs/muhtari-profile.md" && !/^## Browser execution qualification$/m.test(contents)) {
      errors.push("Muhtari profile must keep browser evidence in a separate Browser execution qualification section");
    }
    const normalizedContents = contents.replace(/\s+/g, " ");
    if (file === "docs/development.md" && !/does not replace the native macOS command/i.test(normalizedContents)) {
      errors.push("development guide must preserve the native and browser route distinction");
    }
    if (file === "docs/muhtari-profile.md" && !/does not expand the native snapshot contract/i.test(normalizedContents)) {
      errors.push("Muhtari profile must keep browser evidence separate from native snapshot behavior");
    }
  }

  for (const file of ["README.md", "docs/development.md", "docs/muhtari-profile.md", "docs/browser-host.md"]) {
    for (const target of localLinks(files[file])) {
      const relativeTarget = target.split("#", 1)[0];
      if (relativeTarget && !existsSync(path.resolve(path.dirname(path.join(ROOT, file)), relativeTarget))) {
        errors.push(`${file} has a broken local link: ${target}`);
      }
    }
  }

  if (!/qualification-pass/.test(guide) || !/all eight|all 8|eight scenarios/i.test(normalizedGuide)) {
    errors.push("browser guide must explain that the aggregate pass represents the complete eight-scenario route");
  }
  for (const scenario of SCENARIO_INVENTORY) {
    if (!normalizedGuide.includes(`\`${scenario}\``)) {
      errors.push(`browser guide must name required scenario ${scenario} in the aggregate evidence`);
    }
  }
  for (const expected of ["selected_profiles", "attempt-one", "source/build", "fixture", "browser", "served artifacts"]) {
    if (!normalizedGuide.includes(expected)) errors.push(`browser guide must explain required aggregate binding: ${expected}`);
  }
  if (!/local[^.]{0,80}hosted|hosted[^.]{0,80}local/i.test(normalizedGuide)) {
    errors.push("browser guide must distinguish local runner evidence from hosted runner evidence");
  }
  if (!/hosted execution is pending[^.]{0,180}exact tested source[^.]{0,180}(?:workflow|selected workflow)/i.test(normalizedGuide)) {
    errors.push("browser guide must keep hosted execution pending until exact source/workflow binding exists");
  }
  if (!/branch.protection[^.]{0,100}(?:unverified|not verified|not established)/i.test(normalizedGuide)) {
    errors.push("browser guide must state that branch-protection enforcement is unverified");
  }
  if (!/source[^.]{0,80}not authentication|identity[^.]{0,80}not authentication/i.test(normalizedGuide)) {
    errors.push("browser guide must explain that recorded identity is not authenticity or attestation");
  }
  return errors;
}

test("browser guide records the exact route identity, scope, and entry-point links", () => {
  const files = readInputs();
  const identity = routeIdentity(files);
  assert.deepEqual(identity.saveFixture, {
    id: "muhtari-battery-diagnostic-a78-v1",
    sourcePath: "tests/diag/battery.a78",
    manifestPath: "tests/roms/manifest.txt",
    fixtureSourceCommit: "4642ded6d026f456acf798a43efb081b76987018",
    license: "MIT",
    bytes: "16512",
    sha256: "10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4",
  });
  const errors = validateDocumentation(files);
  assert.deepEqual(errors, [], errors.join("\n"));
});

test("browser save guidance describes exact identity and lifecycle without unsupported promises", () => {
  const errors = validateDocumentation(readInputs());
  const saveErrors = errors.filter(error =>
    error.startsWith("browser guide is missing accepted save guidance:") ||
    error.startsWith("browser guide contains an unsupported browser-save promise:"));
  assert.deepEqual(saveErrors, [], saveErrors.join("\n"));
});

test("browser save guidance rejects unsupported recovery, retention, portability, and privacy promises", async t => {
  const claims = [
    ["crash recovery", "Browser saves survive browser crashes and power loss."],
    ["power-loss recovery", "Power-loss recovery is guaranteed for these saves."],
    ["eviction resistance", "The browser will never evict saved data."],
    ["encryption", "Browser saves are encrypted."],
    ["confidentiality", "Browser saves are confidential."],
    ["backup and cross-browser sync", "Browser saves are automatically backed up and synchronized across browsers."],
  ];
  for (const [name, claim] of claims) {
    await t.test(name, () => {
      const files = readInputs();
      files["docs/browser-host.md"] += `\n\n${claim}\n`;
      const errors = validateDocumentation(files);
      assert.ok(errors.some(error => error.startsWith(
        "browser guide contains an unsupported browser-save promise:")),
      `the unsupported ${name} promise was accepted`);
    });
  }
});

test("documentation controls reject one-fault identity, link, and scope drift", () => {
  const guideInputs = readInputs();

  const changedCore = readInputs();
  changedCore["scripts/check-browser-package.sh"] =
    changedCore["scripts/check-browser-package.sh"].replace(
      "-DEXPECTED_MUHTARI_SOURCE_REVISION=363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
      "-DEXPECTED_MUHTARI_SOURCE_REVISION=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    );
  assert.ok(validateDocumentation(changedCore).some(error => error.includes("core source revision")),
    "a changed Muhtari source pin must be rejected against the unchanged guide");

  const changedBrowser = readInputs();
  changedBrowser["scripts/check-browser-package.sh"] =
    changedBrowser["scripts/check-browser-package.sh"].replace(
      "readonly CFT_VERSION='157.0.8103.50'",
      "readonly CFT_VERSION='158.0.8103.50'",
    );
  assert.ok(validateDocumentation(changedBrowser).some(error => error.includes("browser version")),
    "a changed browser pin must be rejected against the unchanged guide");

  const changedProfileSet = readInputs();
  changedProfileSet["tests/web-consumer/consumer-host.js"] =
    changedProfileSet["tests/web-consumer/consumer-host.js"].replace(
      'profileId: "muhtari-pal-v1"', 'profileId: "muhtari-pal-v2"');
  assert.ok(validateDocumentation(changedProfileSet).some(error =>
    error.includes("ordered profile") || error.includes("PAL profile/configuration pair")),
  "the guide must remain bound to the consumer's ordered profile set");

  const changedPalFrameRate = readInputs();
  changedPalFrameRate["tests/web-consumer/consumer-host.js"] =
    changedPalFrameRate["tests/web-consumer/consumer-host.js"].replace(
      "frameRateNumerator: 3546894", "frameRateNumerator: 3546895");
  assert.ok(validateDocumentation(changedPalFrameRate).some(error => error.includes("PAL exact frame cadence")),
    "a changed PAL cadence contract must be rejected against the unchanged guide");

  const changedDefaultProfile = readInputs();
  changedDefaultProfile["tests/web-consumer/consumer.html"] =
    changedDefaultProfile["tests/web-consumer/consumer.html"].replace(
      '<option value="0" selected>NTSC</option>', '<option value="0">NTSC</option>');
  assert.ok(validateDocumentation(changedDefaultProfile).some(error => error.startsWith("qualification inputs:")),
    "the guide contract must reject a changed selector default");

  const changedFixture = readInputs();
  changedFixture["scripts/check-browser-package.sh"] =
    changedFixture["scripts/check-browser-package.sh"].replaceAll(
      "136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e",
      "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    );
  assert.ok(validateDocumentation(changedFixture).some(error => error.includes("fixture digest")),
    "a changed generated-fixture digest must be rejected against the unchanged guide");

  const changedSaveFixture = readInputs();
  changedSaveFixture["scripts/check-browser-package.sh"] =
    changedSaveFixture["scripts/check-browser-package.sh"].replaceAll(
      "10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4",
      "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    );
  assert.ok(validateDocumentation(changedSaveFixture).some(error => error.includes("save fixture digest")),
    "a changed battery-fixture digest must be rejected against the unchanged guide");

  const changedSaveManifest = readInputs();
  changedSaveManifest["scripts/check-browser-package.sh"] =
    changedSaveManifest["scripts/check-browser-package.sh"].replaceAll(
      "4642ded6d026f456acf798a43efb081b76987018",
      "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    );
  assert.ok(validateDocumentation(changedSaveManifest).some(error => error.includes("save fixture source commit")),
    "a changed battery-fixture manifest commit must be rejected against the unchanged guide");

  const brokenEntryLink = readInputs();
  brokenEntryLink["README.md"] = brokenEntryLink["README.md"].replace(
    "docs/browser-host.md", "docs/missing-browser-host.md");
  assert.ok(validateDocumentation(brokenEntryLink).some(error => error.includes("README.md must link")),
    "a broken README guide link must be rejected");

  const missingSourceDistinction = readInputs();
  missingSourceDistinction["docs/browser-host.md"] = guideInputs["docs/browser-host.md"].replace(
    "A clean checkout is required, including no untracked files. The script refuses\na dirty checkout, records the source commit and tree, and builds from a\nread-only archive of that committed revision. This keeps the reported source\nidentity aligned with the files compiled by the container.",
    "The report includes source information.",
  );
  assert.ok(validateDocumentation(missingSourceDistinction).some(error =>
    error.includes("clean committed source") || error.includes("source commit")),
  "removing the committed-source distinction must be rejected");

  const missingLimitation = readInputs();
  missingLimitation["docs/browser-host.md"] = guideInputs["docs/browser-host.md"].replace(
    "The `host-saves` scenario uses the pinned MIT battery diagnostic to qualify a\n  full-span 1/1 IndexedDB commit/readback, same-origin reload, local reselection,\n  1/1 restore before guest advancement, and independent 2/2 continuation and\n  readback. It does not qualify arbitrary game\n  media, browser snapshots, or machine-state recovery. Native snapshot evidence\n  is described separately in the [Muhtari profile](muhtari-profile.md); it does\n  not transfer to this route.",
    "Battery media is exercised by the browser route.",
  );
  assert.ok(validateDocumentation(missingLimitation).some(error =>
    error.includes("same-origin browser save scope") || error.includes("no browser snapshot qualification")),
  "omitting the browser battery and persistence limits must be rejected");

  const missingHostedGate = readInputs();
  missingHostedGate["docs/browser-host.md"] = guideInputs["docs/browser-host.md"].replace(
    /Hosted execution is pending until an authorized\s+remote ref contains the exact tested source and selected workflow; workflow\s+configuration alone does not show that hosted jobs passed\. Branch-protection\s+enforcement is unverified\./,
    "Hosted results are described in workflow configuration.");
  assert.notEqual(missingHostedGate["docs/browser-host.md"], guideInputs["docs/browser-host.md"],
    "hosted gate mutation must change the guide");
  const hostedErrors = validateDocumentation(missingHostedGate);
  assert.ok(hostedErrors.some(error => error.includes("hosted execution pending")), hostedErrors.join("\n"));
  assert.ok(hostedErrors.some(error => error.includes("branch-protection enforcement")), hostedErrors.join("\n"));
});

test("browser upgrade guidance keeps the old row and requires explicit user choices", () => {
  const original = readInputs();
  const mutations = [
    ["historical row validity", /valid under its historical build identity/, "written by an earlier version"],
    ["refusal preservation", /Refusal does not import, replace, or delete the row\./, "Refusal reports the incompatible identity."],
    ["start without saving", /Choosing \*\*Start\s+without saving\*\* allows non-persistent play and does not replace the preserved\s+row\./, "The consumer offers a play choice."],
    ["explicit selected deletion", /explicitly confirm deleting the selected\s+row for this game/, "delete game data"],
    ["post-delete current restore", /new current-build save can be\s+restored after an orderly reload/, "save data can be restored"],
    ["no migration or coexistence", /There is no automatic migration or\s+cross-build row coexistence/, "Rows are checked against the current identity"],
  ];
  for (const [label, expected, replacement] of mutations) {
    const files = readInputs();
    files["docs/browser-host.md"] = original["docs/browser-host.md"].replace(expected, replacement);
    assert.notEqual(files["docs/browser-host.md"], original["docs/browser-host.md"],
      `${label} mutation must change the guide`);
    const errors = validateDocumentation(files);
    assert.ok(errors.some(error => error.toLowerCase().includes(label.split(" ")[0].toLowerCase()) ||
      error.includes("accepted upgrade guidance") || error.includes("accepted save guidance")),
    `the unsupported ${label} change must be rejected: ${errors.join("\n")}`);
  }
});
