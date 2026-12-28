// SPDX-License-Identifier: Apache-2.0
"use strict";

// Neo Geo Pocket Color content package for the desktop shell. Plain Node: no
// Electron import. The console boots a user-supplied Color BIOS, so the shell
// reads it from its own setting and joins it to the cartridge:
//
//   "GSPK", uint32le 1, uint32le 65536, uint32le cartLength, BIOS, cartridge
//
// The BIOS path comes from the shell's environment, never from the page, and
// no result carries it.

const fs = require("node:fs");
const fsp = require("node:fs/promises");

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

module.exports = { BIOS_BYTES, CART_MAX_BYTES, packageNgpc };
