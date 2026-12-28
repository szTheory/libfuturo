// SPDX-License-Identifier: Apache-2.0
"use strict";

// Optional personal descriptions, read from a local file and never shipped.
// Shape: { "<system>": { "<normalized title>": ["<french>", "<english>"] } }.
const fs = require("node:fs");
const path = require("node:path");

let loaded = null;

function load() {
  try {
    const file = process.env.FUTUROPLAYER_GAME_COPY
      || path.join(require("electron").app.getPath("userData"), "game-copy.json");
    if (loaded?.file !== file) loaded = { file, copy: JSON.parse(fs.readFileSync(file, "utf8")) };
    return loaded.copy;
  } catch {
    return {};
  }
}

function gameCopy({ system, name }, language) {
  const copy = load();
  if (!copy || !Object.hasOwn(copy, system) || typeof name !== "string") return;
  const title = name.replace(/(?:\s*\([^()]*\))+$/, "")
    .replace(/-(?:europe|usa|japan)$/i, "")
    .normalize("NFD").replace(/\p{M}/gu, "").toLowerCase()
    .replace(/[^a-z0-9]+/g, " ").trim();
  const entry = Object.hasOwn(copy[system], title) ? copy[system][title] : undefined;
  const text = entry?.[language === "fr" ? 0 : 1];
  if (typeof text === "string") return text;
}

module.exports = { gameCopy };
