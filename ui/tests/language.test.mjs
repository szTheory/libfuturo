// The language ratchet. Three checks that make docs/ux executable:
//
// 1. Every `job:` tag on a story names a job in docs/ux/jobs.json.
// 2. Every job is either tagged by a story or explicitly not-yet-storied.
// 3. No avoided word appears in the player's copy or the generated docs.
//
// The copy scan is deliberately small and explicit: HTML text nodes and the
// attributes that carry copy, string and template literals in page.mjs, and the
// generated MDX with code spans removed. Code identifiers are not copy.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { test } from "node:test";

const here = import.meta.dirname;
const uiRoot = path.resolve(here, "..");
const repoRoot = path.resolve(uiRoot, "..");
const sourceDir = path.join(repoRoot, "docs", "ux");
const docsDir = path.join(uiRoot, "docs");
const storiesDir = path.join(uiRoot, "stories");
const playerDir = path.join(repoRoot, "examples", "browser-player");

const readJson = name => JSON.parse(fs.readFileSync(path.join(sourceDir, name), "utf8"));
const jobs = readJson("jobs.json");
const glossary = readJson("glossary.json");
const voice = readJson("voice.json");

const walk = dir => {
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap(entry => {
    const full = path.join(dir, entry.name);
    return entry.isDirectory() ? walk(full) : [full];
  });
};

const escapeRegExp = value => value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
const wordPattern = word => new RegExp(`\\b${escapeRegExp(word)}\\b`, "i");

// HTML: text nodes plus the attributes that carry copy. Scripts, styles and
// code blocks are not copy.
const htmlCopy = html => {
  const attributes = [
    ...html.matchAll(/\b(?:aria-label|placeholder|alt|title)="([^"]*)"/g),
  ].map(match => match[1]);
  const text = html
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<pre[\s\S]*?<\/pre>/gi, " ")
    .replace(/<code[\s\S]*?<\/code>/gi, " ")
    .replace(/<!--[\s\S]*?-->/g, " ")
    .replace(/<[^>]+>/g, " ");
  return [text, ...attributes].join("\n");
};

// JavaScript: quoted and template strings that contain whitespace and a letter
// are copy; selectors and identifiers are not. Comments are skipped.
const jsCopy = source => {
  const found = [];
  let index = 0;
  while (index < source.length) {
    const char = source[index];
    if (char === "/" && source[index + 1] === "/") {
      const end = source.indexOf("\n", index);
      index = end === -1 ? source.length : end + 1;
      continue;
    }
    if (char === "/" && source[index + 1] === "*") {
      const end = source.indexOf("*/", index + 2);
      index = end === -1 ? source.length : end + 2;
      continue;
    }
    if (char !== '"' && char !== "'" && char !== "`") {
      index += 1;
      continue;
    }
    const quote = char;
    let cursor = index + 1;
    let buffer = "";
    while (cursor < source.length) {
      const next = source[cursor];
      if (next === "\\") {
        buffer += source[cursor + 1] ?? "";
        cursor += 2;
        continue;
      }
      if (next === quote) break;
      if (quote === "`" && next === "$" && source[cursor + 1] === "{") {
        let depth = 1;
        cursor += 2;
        while (cursor < source.length && depth > 0) {
          if (source[cursor] === "{") depth += 1;
          else if (source[cursor] === "}") depth -= 1;
          cursor += 1;
        }
        buffer += " ";
        continue;
      }
      buffer += next;
      cursor += 1;
    }
    if (/\s/.test(buffer) && /[a-z]/i.test(buffer)) found.push(buffer);
    index = cursor + 1;
  }
  return found.join("\n");
};

// MDX: prose only. Fenced code, inline code, JSX tags and imports are removed.
const mdxCopy = source =>
  source
    .replace(/\{\/\*[\s\S]*?\*\/\}/g, " ")
    .replace(/```[\s\S]*?```/g, " ")
    .replace(/`[^`]*`/g, " ")
    .replace(/<[^>]+>/g, " ")
    .replace(/^import\s.*$/gm, " ")
    .replace(/^export\s.*$/gm, " ");

const avoidedWords = () => {
  const words = new Map();
  const add = word => words.set(word.toLowerCase(), word);
  for (const term of glossary) for (const word of term.avoid) add(word);
  for (const pattern of voice.patterns) for (const word of pattern.avoid) add(word);
  for (const word of voice.avoid) add(word);
  return [...words.values()];
};

const hits = (label, text, words) =>
  words.flatMap(word => {
    const match = wordPattern(word).exec(text);
    if (!match) return [];
    const start = Math.max(0, match.index - 40);
    const end = Math.min(text.length, match.index + word.length + 40);
    const snippet = text.slice(start, end).replace(/\s+/g, " ").trim();
    return [`${label}: "${match[0]}" in "…${snippet}…"`];
  });

test("every job tag names a job in docs/ux/jobs.json", () => {
  const slugs = new Set(jobs.map(job => job.slug));
  const stories = walk(storiesDir).filter(file => file.endsWith(".stories.mjs"));
  const unknown = [];
  for (const file of stories) {
    const source = fs.readFileSync(file, "utf8");
    for (const match of source.matchAll(/\bjob:([a-z0-9-]+)/g)) {
      if (!slugs.has(match[1])) {
        unknown.push(`${path.relative(repoRoot, file)}: job:${match[1]}`);
      }
    }
  }
  assert.deepEqual(unknown, [], `unknown job tags:\n  ${unknown.join("\n  ")}`);
});

test("every job is tagged by a story or marked not-yet-storied", () => {
  const tagged = new Set();
  const stories = walk(storiesDir).filter(file => file.endsWith(".stories.mjs"));
  for (const file of stories) {
    const source = fs.readFileSync(file, "utf8");
    for (const match of source.matchAll(/\bjob:([a-z0-9-]+)/g)) tagged.add(match[1]);
  }
  const missing = jobs
    .filter(job => job.status !== "not-yet-storied" && !tagged.has(job.slug))
    .map(job => `${job.slug} (status: ${job.status ?? "absent"})`);
  assert.deepEqual(
    missing,
    [],
    `jobs with no story and no "not-yet-storied" status:\n  ${missing.join("\n  ")}`,
  );
});

test("player copy and generated docs contain no avoided word", () => {
  const words = avoidedWords();
  const docs = walk(docsDir).filter(file => file.endsWith(".mdx"));
  assert.ok(docs.length > 0, "generated docs are missing; run: npm --prefix ui run docs");

  const found = [
    ...hits(
      "examples/browser-player/index.html",
      htmlCopy(fs.readFileSync(path.join(playerDir, "index.html"), "utf8")),
      words,
    ),
    ...hits(
      "examples/browser-player/page.mjs",
      jsCopy(fs.readFileSync(path.join(playerDir, "page.mjs"), "utf8")),
      words,
    ),
    ...docs.flatMap(file =>
      hits(
        path.relative(repoRoot, file),
        mdxCopy(fs.readFileSync(file, "utf8")),
        words,
      ),
    ),
  ];
  assert.deepEqual(found, [], `avoided words found:\n  ${found.join("\n  ")}`);
});
