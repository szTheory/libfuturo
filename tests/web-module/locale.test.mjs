// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { catalogs, createLocale } from "../../examples/browser-player/locale.mjs";

const shell = createRequire(import.meta.url)("../../electron/locale.cjs");
const slots = text => text.split("{}").length - 1;

for (const [name, fr, de] of [
  ["player", catalogs.fr, catalogs.de],
  ["shell", shell.french, shell.german],
]) {
  test(`${name}: French and German cover the same strings with the same placeholders`, () => {
    assert.deepEqual(Object.keys(de).sort(), Object.keys(fr).sort());
    for (const catalog of [fr, de]) {
      for (const [key, value] of Object.entries(catalog)) {
        assert.ok(value.trim(), key);
        assert.equal(slots(value), slots(key), key);
      }
    }
  });
}

test("a language tag picks its catalog and unknown tags stay English", () => {
  assert.equal(createLocale("de-AT").t("Settings"), "Einstellungen");
  assert.equal(createLocale("fr").t("Language"), "Langue");
  assert.equal(createLocale("en-US").t("Settings"), "Settings");
  assert.equal(createLocale("es").t("Settings"), "Settings");
  assert.equal(shell.setLocale("de_DE"), "de");
  assert.equal(shell.t("File"), "Datei");
  shell.setLocale("en");
});
