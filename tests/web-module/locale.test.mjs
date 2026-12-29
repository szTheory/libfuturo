// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { catalogs, createLocale } from "../../examples/browser-player/locale.mjs";

const shell = createRequire(import.meta.url)("../../electron/locale.cjs");
const slots = text => text.split("{}").length - 1;

for (const [name, fr, others] of [
  ["player", catalogs.fr, [catalogs.de, catalogs.it, catalogs.es]],
  ["shell", shell.french, [shell.german, shell.italian, shell.spanish]],
]) {
  test(`${name}: every language covers the same strings with the same placeholders`, () => {
    for (const other of others) assert.deepEqual(Object.keys(other).sort(), Object.keys(fr).sort());
    for (const catalog of [fr, ...others]) {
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
  assert.equal(createLocale("pt").t("Settings"), "Settings");
  assert.equal(createLocale("es-ES").t("Settings"), "Ajustes");
  assert.equal(createLocale("it-IT").t("Language"), "Lingua");
  assert.equal(shell.setLocale("de_DE"), "de");
  assert.equal(shell.t("File"), "Datei");
  shell.setLocale("en");
});
