// SPDX-License-Identifier: Apache-2.0
"use strict";

// Manual update surface (UPD-01). There is no network request, no "up to date"
// result and no updater package: a native message box shows both versions, says
// updates are manual (download and replace), and offers one button that opens
// the desktop-specific releases page only after the URL is validated. The URL is
// a constant; the validator is defense in depth.

const RELEASES_URL = "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=true";
const RELEASES_PATH_PREFIX = "/szTheory/libfuturo/releases";

/**
 * Accept only the desktop releases URL on github.com: https, exact host, no
 * credentials, no explicit port, the releases path prefix and never /latest.
 * Anything else — another scheme, a look-alike host, credentials, a port,
 * /releases/latest or an unparsable value — is rejected.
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
  if (!url.pathname.startsWith(RELEASES_PATH_PREFIX)) return false;
  if (/\/latest\/?$/.test(url.pathname)) return false;
  return true;
}

/**
 * The message box copy: the shell version in the message, the bundled player
 * version in the detail, and the manual-update statement. There is deliberately
 * no "up to date" branch because no check is performed.
 */
function buildUpdateMessage({ appVersion, playerVersion }) {
  return {
    message: `LibFuturo Desktop ${appVersion}`,
    detail: `Bundled browser player ${playerVersion}\n\n` +
      "Updates are manual: download the new version and replace the app. " +
      "There is no automatic update check.",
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
  const { response } = await dialog.showMessageBox(win, {
    type: "info",
    title: "Check for Updates",
    ...buildUpdateMessage({ appVersion, playerVersion }),
    buttons: ["Open Releases Page", "Close"],
    defaultId: 0,
    cancelId: 1,
  });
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
  RELEASES_PATH_PREFIX,
  isAllowedReleaseUrl,
  buildUpdateMessage,
  showUpdateDialog,
};
