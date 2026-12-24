// SPDX-License-Identifier: Apache-2.0
"use strict";

const { t } = require("./locale.cjs");

// Manual update surface (UPD-01). There is no network request, no "up to date"
// result and no updater package: a native message box shows both versions, says
// updates are manual (download and replace), and offers one button that opens
// the desktop-specific releases page only after the URL is validated. The URL is
// a constant; the validator is defense in depth.

const RELEASES_URL = "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=true";
const RELEASES_PATH = "/szTheory/libfuturo/releases";
const RELEASES_SEARCH = "?q=desktop-v&expanded=true";

/**
 * Accept only the exact desktop releases URL on github.com: https, exact host,
 * no credentials, no explicit port, the exact releases path and the exact
 * desktop-filter query. Anything else — another scheme, a look-alike host,
 * credentials, a port, a sibling path (releases-evil, releasesXYZ,
 * /releases/latestx), an encoded path, a different or absent query — is
 * rejected. The URL is a constant; this validator is defense in depth.
 */
function isAllowedReleaseUrl(value) {
  if (typeof value !== "string") return false;
  let url;
  try {
    url = new URL(value);
  } catch {
    return false;
  }
  if (url.protocol !== "https:") return false;
  if (url.hostname !== "github.com") return false;
  if (url.username !== "" || url.password !== "") return false;
  if (url.port !== "") return false;
  if (url.pathname !== RELEASES_PATH) return false;
  if (url.search !== RELEASES_SEARCH) return false;
  return true;
}

/**
 * The message box copy: the shell version in the message, the bundled player
 * version in the detail, and the manual-update statement. There is deliberately
 * no "up to date" branch because no check is performed.
 */
function buildUpdateMessage({ appVersion, playerVersion }) {
  // Mirror about.cjs: a missing or invalid payload manifest reads as "unknown",
  // never the string "null".
  const player = playerVersion ?? "unknown";
  return {
    message: `FuturoPlayer ${appVersion}`,
    detail: `${t("Bundled browser player")} ${player}\n\n` +
      t("Updates are manual: download the new version and replace the app. There is no automatic update check."),
  };
}

/**
 * Show one info message box. Response 0 opens the validated releases URL;
 * anything else opens nothing. A rejected handoff is swallowed. Returns
 * { opened } so the gate can record the real handoff.
 */
async function showUpdateDialog({
  dialog,
  win,
  shell,
  appVersion,
  playerVersion,
  releasesUrl = RELEASES_URL,
}) {
  let response;
  try {
    ({ response } = await dialog.showMessageBox(win, {
      type: "info",
      title: t("Check for Updates"),
      ...buildUpdateMessage({ appVersion, playerVersion }),
      buttons: [t("Open Releases Page"), t("Close")],
      defaultId: 0,
      cancelId: 1,
    }));
  } catch {
    // A destroyed parent window or dialog failure must not surface as an
    // unhandled rejection from the menu click handler.
    return { opened: false };
  }
  if (response !== 0) return { opened: false };
  if (!isAllowedReleaseUrl(releasesUrl)) return { opened: false };
  try {
    await shell.openExternal(releasesUrl);
  } catch {
    // Best effort: the OS browser is a convenience, not a guarantee.
  }
  return { opened: true };
}

module.exports = {
  RELEASES_URL,
  RELEASES_PATH,
  RELEASES_SEARCH,
  isAllowedReleaseUrl,
  buildUpdateMessage,
  showUpdateDialog,
};
