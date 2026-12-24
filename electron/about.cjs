// SPDX-License-Identifier: Apache-2.0
"use strict";

const { t } = require("./locale.cjs");

// Native About panel options. The shell version is app.getVersion(); the
// bundled player version is read from the staged payload's manifest, never a
// literal. The panel is a platform surface: no custom window, HTML page or
// renderer route is created.

const fs = require("node:fs");
const path = require("node:path");

const ABOUT_NAME = "FuturoPlayer";
const COPYRIGHT = "Apache-2.0";
const UNKNOWN_VERSION = "unknown";

/**
 * Read the bundled player version from `<payloadRoot>/manifest.json`. Returns
 * moduleVersion only when it is a non-empty string; a missing file, invalid
 * JSON, or any other shape returns null and never throws.
 */
function readPlayerVersion(payloadRoot) {
  try {
    const manifest = JSON.parse(fs.readFileSync(path.join(payloadRoot, "manifest.json"), "utf8"));
    const version = manifest?.moduleVersion;
    return typeof version === "string" && version.length > 0 ? version : null;
  } catch {
    return null;
  }
}

/**
 * Map the measured About panel fields: applicationName is the panel title,
 * applicationVersion renders before the parenthesized version, version holds
 * the bundled player version, credits labels it, copyright is the licence.
 */
function buildAboutOptions({ appVersion, playerVersion }) {
  const player = playerVersion ?? UNKNOWN_VERSION;
  return {
    applicationName: ABOUT_NAME,
    applicationVersion: appVersion,
    version: player,
    credits: `${t("Bundled browser player")} ${player}`,
    copyright: COPYRIGHT,
  };
}

/**
 * Install the native About panel options at ready. Returns the options that
 * were set so the gate can record the real mapping instead of recomputing it.
 */
function installAbout({ app, payloadRoot }) {
  const options = buildAboutOptions({
    appVersion: app.getVersion(),
    playerVersion: readPlayerVersion(payloadRoot),
  });
  app.setAboutPanelOptions(options);
  return options;
}

module.exports = {
  ABOUT_NAME,
  COPYRIGHT,
  readPlayerVersion,
  buildAboutOptions,
  installAbout,
};
