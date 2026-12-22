#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Generate the committed 1024x1024 desktop icon with no dependency: a dark
// background and a light play mark, written as a standard RGBA PNG using only
// node:fs, node:zlib and a local CRC32 table. Two runs produce identical bytes.
import { createHash } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync } from "node:zlib";

const SIZE = 1024;
const BACKGROUND = [0x12, 0x14, 0x1a];
const MARK = [0xec, 0xee, 0xf2];
// Play triangle, pointing right, centred in the square.
const TRIANGLE = [
  [430, 330],
  [430, 694],
  [716, 512],
];

const HERE = path.dirname(fileURLToPath(import.meta.url));
const OUTPUT = path.join(HERE, "..", "desktop-resources", "icon.png");

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n += 1) {
    let c = n;
    for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(buffer) {
  let crc = 0xffffffff;
  for (const byte of buffer) crc = CRC_TABLE[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  return (crc ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
  return Buffer.concat([length, body, crc]);
}

// Half-plane sign of the cross product for edge a->b against point p.
function side(a, b, x, y) {
  return (b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0]);
}

function insideTriangle(x, y) {
  const [a, b, c] = TRIANGLE;
  const s1 = side(a, b, x, y);
  const s2 = side(b, c, x, y);
  const s3 = side(c, a, x, y);
  return (s1 >= 0 && s2 >= 0 && s3 >= 0) || (s1 <= 0 && s2 <= 0 && s3 <= 0);
}

function makePixels() {
  const stride = SIZE * 4 + 1;
  const raw = Buffer.alloc(SIZE * stride);
  for (let y = 0; y < SIZE; y += 1) {
    const rowStart = y * stride;
    raw[rowStart] = 0; // filter type 0 (none)
    for (let x = 0; x < SIZE; x += 1) {
      const [r, g, b] = insideTriangle(x + 0.5, y + 0.5) ? MARK : BACKGROUND;
      const offset = rowStart + 1 + x * 4;
      raw[offset] = r;
      raw[offset + 1] = g;
      raw[offset + 2] = b;
      raw[offset + 3] = 0xff;
    }
  }
  return raw;
}

function makePng() {
  const signature = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(SIZE, 0);
  ihdr.writeUInt32BE(SIZE, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // colour type: RGBA
  ihdr[10] = 0; // compression
  ihdr[11] = 0; // filter
  ihdr[12] = 0; // interlace
  return Buffer.concat([
    signature,
    chunk("IHDR", ihdr),
    chunk("IDAT", deflateSync(makePixels(), { level: 9 })),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

const png = makePng();
mkdirSync(path.dirname(OUTPUT), { recursive: true });
writeFileSync(OUTPUT, png);
process.stdout.write(`${createHash("sha256").update(png).digest("hex")}  desktop-resources/icon.png\n`);
