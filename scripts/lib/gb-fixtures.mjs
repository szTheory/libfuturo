// SPDX-License-Identifier: Apache-2.0
// Project-authored Game Boy test cartridges, built in memory. Nothing here is
// copied from a game or a boot ROM, and no logo bytes are included.
//
// The program plays a steady tone and paints the whole screen one colour. With
// cartridge RAM it counts its boots in the first save byte, writes a marker at
// the end of every 8 KiB RAM bank, and, when asked, copies the first byte of the
// last ROM bank into the second save byte.
//
// Screen colour, "boots" being the save's counter:
//   Game Boy:        shade 0 (first boot) or 1; shade 2 or 3 while A is held
//   Game Boy Color:  blue (first boot) or green; red while A is held

const ENTRY = 0x150;

// Opcodes are numbers; { to: label } is a relative jump's offset.
function assemble(program) {
  const labels = new Map();
  let at = ENTRY;
  for (const item of program) {
    if (typeof item === "string") labels.set(item, at);
    else at += 1;
  }
  const bytes = [];
  for (const item of program) {
    if (typeof item === "string") continue;
    if (typeof item === "number") { bytes.push(item); continue; }
    const offset = labels.get(item.to) - (ENTRY + bytes.length + 1);
    if (offset < -128 || offset > 127) throw new Error(`jump to ${item.to} is out of range`);
    bytes.push(offset & 0xff);
  }
  return bytes;
}

const JR = 0x18;
const JR_Z = 0x28;
const JR_NZ = 0x20;
const JR_C = 0x38;
const JR_NC = 0x30;
const loadA = value => [0x3e, value];
const storeHigh = port => [0xe0, port];
const readHigh = port => [0xf0, port];
const store = address => [0xea, address & 0xff, address >> 8];

// Turns the LCD off for about three frames, as games do while they load tiles.
// Only call this during vblank.
function lcdOff(label) {
  return [
    ...loadA(0x00), ...storeHigh(0x40),
    0x11, 0x4c, 0x1d, // ld de,7500
    label, 0x1b, 0x7a, 0xb3, JR_NZ, { to: label }, // dec de; ld a,d; or e
    ...loadA(0x91), ...storeHigh(0x40),
  ];
}

function program({ color, ramBanks, hasRam, mbc1, lastRomBank, blink }) {
  const code = [
    0xf3, // di
    0x31, 0xfe, 0xff, // ld sp,$fffe
    // Sound on, a square wave on channel 1.
    ...loadA(0x80), ...storeHigh(0x26), ...loadA(0x77), ...storeHigh(0x24),
    ...loadA(0x11), ...storeHigh(0x25), ...loadA(0x80), ...storeHigh(0x11),
    ...loadA(0xf0), ...storeHigh(0x12), ...loadA(0x00), ...storeHigh(0x13),
    ...loadA(0x87), ...storeHigh(0x14),
    0x06, 0x00, // ld b,0
    0x0e, 0x00, // ld c,0: frames since the start
  ];
  if (hasRam) {
    code.push(...loadA(0x0a), ...store(0x0000)); // enable cartridge RAM
    // MBC1 needs its advanced mode to reach RAM banks above the first.
    if (mbc1 && ramBanks > 1) code.push(...loadA(0x01), ...store(0x6000));
    for (let bank = ramBanks - 1; bank >= 0; bank -= 1) {
      code.push(...loadA(bank), ...store(0x4000), ...loadA(0xa0 | bank), ...store(0xbfff));
    }
    if (lastRomBank !== null) {
      code.push(...loadA(lastRomBank), ...store(0x2000), 0xfa, 0x00, 0x40, ...store(0xa001));
    }
    code.push(0xfa, 0x00, 0xa0, 0x3c, ...store(0xa000), 0x47); // count this boot in B
  }
  if (blink) {
    code.push(
      "setup", ...readHigh(0x44), 0xfe, 0x90, JR_C, { to: "setup" },
      ...lcdOff("first"),
    );
  }
  code.push(
    "frame",
    ...readHigh(0x44), 0xfe, 0x90, JR_NC, { to: "frame" }, // leave vblank
    "blank",
    ...readHigh(0x44), 0xfe, 0x90, JR_C, { to: "blank" }, // wait for the next one
  );
  if (blink) {
    // Every 32nd frame goes by with the LCD off.
    code.push(
      0x0c, 0x79, 0xe6, 0x1f, JR_NZ, { to: "lit" }, // inc c; ld a,c; and $1f
      ...lcdOff("again-off"),
      JR, { to: "frame" },
      "lit",
    );
  }
  code.push(
    ...loadA(0x10), ...storeHigh(0x00), ...readHigh(0x00), ...readHigh(0x00),
    0xe6, 0x01, JR_Z, { to: "held" }, // bit 0 is low while A is down
  );
  if (color) {
    code.push(
      0x78, 0xe6, 0x01, JR_NZ, { to: "again" },
      0x21, 0x00, 0x7c, JR, { to: "paint" }, // blue
      "again", 0x21, 0xe0, 0x03, JR, { to: "paint" }, // green
      "held", 0x21, 0x1f, 0x00, // red
      "paint",
      ...loadA(0x80), ...storeHigh(0x68), 0x7d, ...storeHigh(0x69), 0x7c, ...storeHigh(0x69),
      JR, { to: "frame" },
    );
  } else {
    code.push(
      0x78, 0xe6, 0x01, JR, { to: "paint" },
      "held", 0x78, 0xe6, 0x01, 0xf6, 0x02,
      "paint", ...storeHigh(0x47), JR, { to: "frame" },
    );
  }
  return assemble(code);
}

const RAM_BYTES = { 0x00: 0, 0x02: 8192, 0x03: 32768, 0x04: 131072, 0x05: 65536 };

/**
 * One cartridge. `cgb` is header byte $143, `type` $147, `romCode` $148 and
 * `ramCode` $149. `lastBank` makes the program read the last ROM bank, and
 * `blink` turns the LCD off at the start and then every 32 frames.
 */
export function gbRom({ cgb = 0x00, type = 0x00, romCode = 0, ramCode = 0, lastBank = false,
  blink = false } = {}) {
  const rom = new Uint8Array(0x8000 << romCode);
  const banks = rom.length / 0x4000;
  for (let bank = 1; bank < banks; bank += 1) rom[bank * 0x4000] = bank & 0xff;
  rom.set([0x00, 0xc3, ENTRY & 0xff, ENTRY >> 8], 0x100); // nop; jp entry
  rom.set(Array.from("LF FIXTURE", letter => letter.charCodeAt(0)), 0x134);
  rom[0x143] = cgb;
  rom[0x147] = type;
  rom[0x148] = romCode;
  rom[0x149] = ramCode;
  const mbc2 = type === 0x05 || type === 0x06;
  const ramBytes = mbc2 ? 512 : RAM_BYTES[ramCode] ?? 0;
  rom.set(program({
    // Only a CGB cartridge can write colour palettes.
    color: (cgb & 0x80) !== 0,
    hasRam: ramBytes > 0,
    // The 512-byte MBC2 RAM has no 8 KiB banks to mark.
    ramBanks: mbc2 ? 0 : ramBytes / 8192,
    mbc1: type >= 0x01 && type <= 0x03,
    lastRomBank: lastBank ? (banks - 1) & 0xff : null,
    blink,
  }), ENTRY);
  let checksum = 0;
  for (let at = 0x134; at <= 0x14c; at += 1) checksum = (checksum - rom[at] - 1) & 0xff;
  rom[0x14d] = checksum;
  return rom;
}

// The shape the release must carry: CGB only, MBC5 with a battery, 2 MiB of
// ROM and 32 KiB of RAM.
export const CGB_MBC5_2MIB = Object.freeze({
  cgb: 0xc0, type: 0x1b, romCode: 6, ramCode: 3, lastBank: true,
});
