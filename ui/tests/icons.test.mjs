// SPDX-License-Identifier: Apache-2.0
// The icon drift test. A control names its glyph in markup and rows built at
// runtime ask for one by name, so a renamed or missing glyph would fail quietly
// as a blank space. This test proves every name the page uses exists in the one
// icon set, and that the set carries nothing the page never asks for.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { test } from "node:test";

import { iconNames } from "../../examples/browser-player/icons.mjs";
import { entryGlyphName, systemGlyphName } from "../../examples/browser-player/home.mjs";

const consoles = ["nes", "a78", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"];
const here = import.meta.dirname;
const playerDir = path.join(here, "..", "..", "examples", "browser-player");
const read = file => fs.readFileSync(path.join(playerDir, file), "utf8");

const pageHtml = read("index.html");
const specimenHtml = fs.readFileSync(path.join(here, "..", "harness", "specimen.html"), "utf8");

const namedIn = html => [...html.matchAll(/data-icon="([^"]+)"/g)].map(match => match[1]);
// page.mjs and home.mjs build rows and ask for a glyph with glyph("name").
const askedAtRuntime = [...read("page.mjs").matchAll(/glyph\("([^"]+)"\)/g)]
  .concat([...read("home.mjs").matchAll(/glyph\("([^"]+)"\)/g)])
  .map(match => match[1]);

test("every control names a glyph the icon set carries", () => {
  const named = namedIn(pageHtml);
  assert.ok(named.length >= 12, `the page names ${named.length} glyphs; expected the control set`);
  for (const name of named) {
    assert.ok(iconNames.includes(name), `index.html asks for data-icon="${name}", which has no glyph`);
  }
});

test("every glyph a runtime row asks for exists", () => {
  // Rows mostly ask through a mapping (entryGlyphName / systemGlyphName), which
  // the two tests below cover directly; this catches a literal that was renamed.
  assert.ok(askedAtRuntime.length >= 1, "page.mjs and home.mjs should build rows with glyphs");
  for (const name of askedAtRuntime) {
    assert.ok(iconNames.includes(name), `a runtime row asks for "${name}", which has no glyph`);
  }
});

test("a row's glyph follows what the entry is", () => {
  const mapped = [
    entryGlyphName({ kind: "folder" }),
    entryGlyphName({ kind: "file", supported: true }),
    entryGlyphName({ kind: "file", supported: false }),
  ];
  assert.deepEqual(mapped, ["folder", "cartridge", "file"]);
  assert.equal(entryGlyphName({ kind: "file", supported: true, system: "nes" }), "system-nes");
  assert.equal(entryGlyphName({ kind: "file", supported: true, system: "a78" }), "system-a78");
  for (const name of mapped) {
    assert.ok(iconNames.includes(name), `a row maps to "${name}", which has no glyph`);
  }
});

test("each known system has its own mark", () => {
  const mapped = [...consoles, "snes"].map(systemGlyphName);
  assert.deepEqual(mapped, [...consoles.map(system => "system-" + system), "cartridge"]);
  for (const name of mapped) {
    assert.ok(iconNames.includes(name), `a system maps to "${name}", which has no glyph`);
  }
});

test("the specimen only names glyphs the page names", () => {
  for (const name of namedIn(specimenHtml)) {
    assert.ok(iconNames.includes(name), `specimen.html asks for data-icon="${name}", which has no glyph`);
  }
});

test("the icon set carries no glyph the page never uses", () => {
  // These controls choose their glyph from the current input or playback state.
  const dynamic = ["bluetooth", "usb", "muted", "windowed", "dpad"];
  const page = read("page.mjs");
  for (const name of dynamic) assert.ok(page.includes('"' + name + '"'));
  const used = new Set([
    ...dynamic,
    ...namedIn(pageHtml),
    ...askedAtRuntime,
    entryGlyphName({ kind: "folder" }),
    entryGlyphName({ kind: "file", supported: true }),
    entryGlyphName({ kind: "file", supported: false }),
    ...consoles.map(systemGlyphName),
  ]);
  assert.deepEqual(
    iconNames.filter(name => !used.has(name)),
    [],
    "an icon in icons.mjs is not named by the page or by a runtime row",
  );
});
