// SPDX-License-Identifier: Apache-2.0
"use strict";

const { t } = require("./locale.cjs");
const fs = require("node:fs/promises");
const path = require("node:path");
const { randomUUID } = require("node:crypto");

// Native save export (WIN-09). The page's own export builds a blob and clicks an
// <a download>; the shell only chooses the destination. The handler validates
// the window and the initiator origin, asks a synchronous native save dialog,
// and sets the path inside will-download. A cancel prevents the download and
// writes nothing; the renderer never navigates and the page's #import-file input
// is untouched.

const DEFAULT_NAME = "libfuturo-save.sav";
const APP_ORIGIN = "app://libfuturo";
const SAVE_EXTENSION = ".sav";
const MAX_STEM = 120;

/**
 * Never let the page-supplied download name reach defaultPath as a path: take
 * the basename, drop a drive-letter prefix and colons, strip control
 * characters and leading dots, trim, cap the stem at MAX_STEM and force a .sav
 * name. A value that sanitizes to nothing falls back to the constant. The final
 * path is always the native dialog's choice.
 */
function sanitizeDefaultName(value) {
  const base = String(value ?? "").split(/[\\/]/).pop() ?? "";
  // Drop a Windows drive-letter prefix and any remaining colon (a colon in
  // defaultPath is drive-relative on Windows), then control characters.
  const withoutDrive = base.replace(/^[A-Za-z]:/, "");
  const withoutControl = withoutDrive.replace(/[\u0000-\u001f\u007f:]/g, "").trim();
  // Strip the extension and any leading dots so a hidden/dot-only stem cannot
  // survive as "..sav"; an empty stem falls back to the constant.
  const stem = withoutControl.replace(/\.[^.]*$/, "").replace(/^\.+/, "").slice(0, MAX_STEM);
  return stem ? `${stem}${SAVE_EXTENSION}` : DEFAULT_NAME;
}

/**
 * Ask for a path with the synchronous native dialog. It returns a path string on
 * success and an empty string on cancel; `|| null` normalizes cancel. The async
 * dialog plus setSavePath after the await sets the path but writes no file
 * (measured), so the synchronous form is the one used here.
 */
function defaultChooseSavePath({ dialog, win, item }) {
  const filePath = dialog.showSaveDialogSync(win, {
    title: t("Export save"),
    defaultPath: sanitizeDefaultName(item.getFilename()),
    filters: [{ name: t("Save files"), extensions: ["sav"] }],
  }) || null;
  return filePath;
}

/**
 * Register one will-download handler on the session. It denies a download from
 * any other webContents, cancels a non-app initiator, asks chooseSavePath for a
 * path and cancels when none is chosen, otherwise sets the path synchronously.
 * Returns a disposer that removes exactly this handler.
 */
function attachDownloads(
  ses,
  { win, dialog = require("electron").dialog, chooseSavePath = defaultChooseSavePath } = {},
) {
  const handler = (event, item, webContents) => {
    // Deny by default: a download initiated by any webContents other than this
    // window's own must not fall through to Electron's default save behavior.
    if (webContents !== win.webContents) {
      event.preventDefault();
      return;
    }
    if (item.getInitiatorOrigin() !== APP_ORIGIN) {
      event.preventDefault();
      return;
    }
    let filePath;
    try {
      filePath = chooseSavePath({ dialog, win, item });
    } catch {
      // A dialog failure must cancel the download, not escape the handler.
      event.preventDefault();
      return;
    }
    if (!filePath) {
      event.preventDefault();
      return;
    }
    try {
      item.setSavePath(filePath);
    } catch {
      // A rejected path must cancel rather than let the download proceed.
      event.preventDefault();
    }
  };
  ses.on("will-download", handler);
  return () => ses.removeListener("will-download", handler);
}

// A screenshot is a game frame. The renderer supplies bytes only, and the
// shell owns the destination and name. Keep this separate from save exports.
async function saveScreenshot(pictures, png) {
  if (!(png instanceof Uint8Array) || png.byteLength < 24 || png.byteLength > 16 * 1024 * 1024) return false;
  const bytes = Buffer.from(png);
  if (bytes.toString("hex", 0, 8) !== "89504e470d0a1a0a" || bytes.toString("ascii", 12, 16) !== "IHDR") return false;
  const width = bytes.readUInt32BE(16);
  const height = bytes.readUInt32BE(20);
  if (!width || !height || width * height > 16_777_216) return false;
  const directory = path.join(pictures, "FuturoPlayer");
  const stamp = new Date().toISOString().replaceAll(":", "-").replace("T", " ").slice(0, 23);
  const name = `FuturoPlayer ${stamp} ${randomUUID().slice(0, 8)}.png`;
  await fs.mkdir(directory, { recursive: true });
  const target = path.join(directory, name);
  const file = await fs.open(target, "wx", 0o600);
  try {
    await file.writeFile(bytes);
    await file.close();
    return true;
  } catch {
    await file.close().catch(() => {});
    await fs.unlink(target).catch(() => {});
    return false;
  }
}

module.exports = {
  saveScreenshot,
  APP_ORIGIN,
  DEFAULT_NAME,
  sanitizeDefaultName,
  defaultChooseSavePath,
  attachDownloads,
};
