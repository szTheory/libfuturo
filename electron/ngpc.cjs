// SPDX-License-Identifier: Apache-2.0
"use strict";

// Neo Geo Pocket Color content package for the desktop shell. Plain Node: no
// Electron import. The console boots a user-supplied Color BIOS, so the shell
// keeps the user's own copy and joins it to the cartridge:
//
//   "GSPK", uint32le 1, uint32le 65536, uint32le cartLength, BIOS, cartridge
//
// No BIOS ships with the app. The page sends cartridge bytes and never sees or
// chooses a path, and no result carries one.

const fs = require("node:fs");
const fsp = require("node:fs/promises");

const BIOS_FILE_NAME = "ngpc-color-bios.bin";
const HEADER_BYTES = 16;
const BIOS_BYTES = 65536;
const CART_MAX_BYTES = 4 * 1024 * 1024;

async function readBios(biosPath) {
  if (typeof biosPath !== "string" || biosPath.length === 0) return { reason: "no-bios" };
  let handle;
  try {
    // Stat before opening, so a directory, FIFO or huge file is never read.
    const info = await fsp.stat(biosPath);
    if (!info.isFile() || info.size !== BIOS_BYTES) return { reason: "bad-bios" };
    handle = await fsp.open(biosPath, fs.constants.O_RDONLY | (fs.constants.O_NONBLOCK ?? 0));
    const opened = await handle.stat();
    if (!opened.isFile() || opened.size !== BIOS_BYTES) return { reason: "bad-bios" };
    const bytes = Buffer.alloc(BIOS_BYTES);
    let offset = 0;
    while (offset < BIOS_BYTES) {
      const { bytesRead } = await handle.read(bytes, offset, BIOS_BYTES - offset, offset);
      if (bytesRead === 0) return { reason: "bad-bios" };
      offset += bytesRead;
    }
    return { bytes };
  } catch {
    return { reason: "no-bios" };
  } finally {
    await handle?.close().catch(() => {});
  }
}

/**
 * Join one cartridge to the Color BIOS. Returns { ok: true, bytes } or
 * { ok: false, reason } where reason is "no-bios", "bad-bios" or "bad-cart".
 */
async function packageNgpc(cart, biosPath) {
  if (!(cart instanceof Uint8Array) || cart.byteLength === 0 || cart.byteLength > CART_MAX_BYTES) {
    return { ok: false, reason: "bad-cart" };
  }
  const bios = await readBios(biosPath);
  if (!bios.bytes) return { ok: false, reason: bios.reason };
  const bytes = Buffer.alloc(HEADER_BYTES + BIOS_BYTES + cart.byteLength);
  bytes.write("GSPK", 0, "latin1");
  bytes.writeUInt32LE(1, 4);
  bytes.writeUInt32LE(BIOS_BYTES, 8);
  bytes.writeUInt32LE(cart.byteLength, 12);
  bios.bytes.copy(bytes, HEADER_BYTES);
  bytes.set(cart, HEADER_BYTES + BIOS_BYTES);
  return { ok: true, bytes };
}

// Keep a private copy of the user's Color BIOS, replaced in one step.
async function storeBios(source, target) {
  const bios = await readBios(source);
  if (!bios.bytes) return { ok: false, reason: "bad-bios" };
  const temporary = `${target}.${process.pid}.tmp`;
  try {
    await fsp.writeFile(temporary, bios.bytes, { mode: 0o600 });
    await fsp.rename(temporary, target);
    return { ok: true };
  } catch {
    await fsp.rm(temporary, { force: true }).catch(() => {});
    return { ok: false, reason: "no-bios" };
  }
}

/**
 * The shell's BIOS setting. `override` is a development path that is only read.
 * Otherwise the BIOS is the private copy at `file`, asked for with `chooseFile`
 * (which resolves to a path, or null when the user cancels) when a cartridge
 * needs it and there is no usable copy.
 */
function createNgpc({ file, override = null, chooseFile }) {
  let asking = null;
  // One dialog at a time: a second request waits for the same answer.
  function choose() {
    asking ??= (async () => {
      const chosen = await chooseFile();
      return chosen ? storeBios(chosen, file) : { ok: false, reason: "no-bios" };
    })().finally(() => { asking = null; });
    return asking;
  }
  async function pack(cart) {
    const result = await packageNgpc(cart, override || file);
    if (result.ok || result.reason === "bad-cart" || override) return result;
    const chosen = await choose();
    return chosen.ok ? packageNgpc(cart, file) : chosen;
  }
  return { pack, choose };
}

module.exports = { BIOS_BYTES, BIOS_FILE_NAME, CART_MAX_BYTES, createNgpc, packageNgpc };
