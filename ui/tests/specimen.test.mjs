// SPDX-License-Identifier: Apache-2.0
// The specimen drift test. The primitive catalogue renders the page's own
// markup, so it must not be able to rot away from the page. This test reads
// examples/browser-player/index.html and ui/harness/specimen.html, extracts
// each primitive fragment, normalises whitespace, attribute order and class
// token order, and fails on any other difference.
//
// The one declared delta is the error status line: page.mjs sets role=alert and
// adds .error at runtime, so that state is applied by the story to the same
// real #status element rather than copied into the specimen.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { test } from "node:test";

import { PRIMITIVES } from "../harness/primitives.mjs";

const here = import.meta.dirname;
const repoRoot = path.resolve(here, "../..");
const pageFile = path.join(repoRoot, "examples", "browser-player", "index.html");
const specimenFile = path.join(here, "..", "harness", "specimen.html");

const pageHtml = fs.readFileSync(pageFile, "utf8");
const specimenHtml = fs.readFileSync(specimenFile, "utf8");

const VOID = new Set([
  "area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta",
  "param", "source", "track", "wbr",
]);

// One pass over the markup. Attribute values may contain '>', so quoted runs
// are matched before the closing bracket.
const TOKEN = /<!--[\s\S]*?-->|<!doctype[^>]*>|<\/([a-zA-Z][\w:-]*)\s*>|<([a-zA-Z][\w:-]*)((?:"[^"]*"|'[^']*'|[^>"'])*?)(\/?)>/gi;
const ATTR = /([^\s=/"'>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+)))?/g;

function parseAttrs(source) {
  const attrs = new Map();
  for (const match of String(source ?? "").matchAll(ATTR)) {
    const value = match[2] ?? match[3] ?? match[4];
    attrs.set(match[1].toLowerCase(), value === undefined ? "" : value);
  }
  return attrs;
}

function tokenize(html) {
  const tokens = [];
  let last = 0;
  for (const match of html.matchAll(TOKEN)) {
    if (match.index > last) {
      tokens.push({ type: "text", text: html.slice(last, match.index), start: last, end: match.index });
    }
    const [raw, close, open, attrs, selfClose] = match;
    const start = match.index;
    const end = start + raw.length;
    if (raw.startsWith("<!--") || raw.toLowerCase().startsWith("<!doctype")) {
      tokens.push({ type: "skip", start, end });
    } else if (close) {
      tokens.push({ type: "close", name: close.toLowerCase(), start, end });
    } else {
      tokens.push({
        type: "open",
        name: open.toLowerCase(),
        attrs: parseAttrs(attrs),
        selfClose: selfClose === "/",
        start,
        end,
      });
    }
    last = end;
  }
  if (last < html.length) tokens.push({ type: "text", text: html.slice(last), start: last, end: html.length });
  return tokens;
}

function locatorMatches(token, locator) {
  if (token.type !== "open") return false;
  if (locator.id && token.attrs.get("id") !== locator.id) return false;
  if (locator.tag && token.name !== locator.tag) return false;
  for (const [name, value] of Object.entries(locator.attrs ?? {})) {
    if (token.attrs.get(name) !== value) return false;
  }
  return true;
}

// Extract one element's source, by matching its opening tag and walking to its
// balanced close. Returns null when the element is absent or unbalanced, so a
// missing primitive is a test failure with a useful message rather than a crash.
function extract(html, locator) {
  const tokens = tokenize(html);
  for (let index = 0; index < tokens.length; index += 1) {
    const token = tokens[index];
    if (!locatorMatches(token, locator)) continue;
    if (token.selfClose || VOID.has(token.name)) return html.slice(token.start, token.end);
    let depth = 1;
    for (let cursor = index + 1; cursor < tokens.length; cursor += 1) {
      const next = tokens[cursor];
      if (next.type === "open" && next.name === token.name && !next.selfClose && !VOID.has(next.name)) {
        depth += 1;
      } else if (next.type === "close" && next.name === token.name) {
        depth -= 1;
        if (depth === 0) return html.slice(token.start, next.end);
      }
    }
    return null;
  }
  return null;
}

const describe = locator => (locator.id
  ? `#${locator.id}`
  : `<${locator.tag}${Object.entries(locator.attrs ?? {}).map(([name, value]) => ` ${name}="${value}"`).join("")}>`);

// Serialise a fragment: tags lowercased, attributes sorted, class tokens
// sorted, whitespace collapsed, comments dropped.
function normalize(html) {
  const tokens = tokenize(html);
  const output = [];
  for (const token of tokens) {
    if (token.type === "skip") continue;
    if (token.type === "text") {
      const text = token.text.replace(/\s+/g, " ").trim();
      if (text) output.push(text);
      continue;
    }
    if (token.type === "close") {
      output.push(`</${token.name}>`);
      continue;
    }
    const attrs = new Map(token.attrs);
    if (attrs.has("class")) {
      attrs.set("class", attrs.get("class").split(/\s+/).filter(Boolean).sort().join(" "));
    }
    const serialized = [...attrs.keys()].sort().map(name => {
      const value = attrs.get(name);
      return value === "" ? name : `${name}="${value.replace(/"/g, "&quot;")}"`;
    });
    output.push(`<${token.name}${serialized.length ? ` ${serialized.join(" ")}` : ""}>`);
  }
  return output.join("");
}

test("the specimen links the shipped stylesheet", () => {
  assert.match(
    specimenHtml,
    /<link[^>]+href="player\.css"/,
    "ui/harness/specimen.html must link examples/browser-player/player.css",
  );
});

for (const primitive of PRIMITIVES) {
  test(`specimen ${primitive.name} matches the shipped page`, () => {
    const section = extract(specimenHtml, { attrs: { "data-primitive": primitive.name } });
    assert.ok(section, `specimen.html has no [data-primitive="${primitive.name}"] section`);

    for (const part of primitive.parts) {
      const inPage = extract(pageHtml, part);
      assert.ok(inPage, `index.html has no ${describe(part)} for ${primitive.name}`);
      const inSpecimen = extract(section, part);
      assert.ok(inSpecimen, `the ${primitive.name} section has no ${describe(part)}`);

      assert.equal(
        normalize(inSpecimen),
        normalize(inPage),
        `${primitive.name}: the specimen fragment differs from examples/browser-player/index.html`,
      );
    }
  });
}
