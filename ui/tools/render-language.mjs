#!/usr/bin/env node
// Render the language source of truth (docs/ux/*.json) as Storybook docs pages.
//
// The JSON is the source. The MDX under ui/docs is generated and committed so
// `--check` can prove the two are in sync without a browser. Edit the JSON, then
// run `npm run docs` (or `npm run build-storybook`, which renders first).
import fs from "node:fs";
import path from "node:path";

const here = import.meta.dirname;
const sourceDir = path.resolve(here, "../../docs/ux");
const outputDir = path.resolve(here, "../docs");

const GENERATED_BY =
  "Generated from docs/ux by ui/tools/render-language.mjs. Do not edit; run npm run docs.";

const fail = message => {
  console.error(`render-language: ${message}`);
  process.exit(1);
};

const readJson = name => {
  const file = path.join(sourceDir, name);
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch (error) {
    fail(`could not read ${path.relative(process.cwd(), file)}: ${error.message}`);
  }
};

// MDX treats {, } and <, > as syntax. Escape them in prose, and keep pipes out
// of table cells.
const esc = value => String(value).replace(/([{}<>])/g, "\\$1");
const cell = value => esc(value).replace(/\|/g, "\\|");
const code = value => {
  const text = String(value);
  return text.includes("`") ? `\`\`${text}\`\`` : `\`${text}\``;
};
const list = (items, format) => items.map(item => `- ${format(item)}`).join("\n");

const requireArray = (value, label) => {
  if (!Array.isArray(value)) fail(`${label} must be an array`);
  return value;
};

const requireString = (value, label) => {
  if (typeof value !== "string" || value.trim() === "") {
    fail(`${label} must be a non-empty string`);
  }
  return value;
};

const validateJobs = jobs => {
  requireArray(jobs, "jobs.json");
  if (jobs.length < 8) fail(`jobs.json needs at least 8 jobs, found ${jobs.length}`);
  const slugs = new Set();
  for (const [index, job] of jobs.entries()) {
    const at = `jobs.json[${index}]`;
    for (const key of ["slug", "title", "when", "want", "so", "who", "success_signal"]) {
      requireString(job[key], `${at}.${key}`);
    }
    if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(job.slug)) fail(`${at}.slug is not kebab-case`);
    if (slugs.has(job.slug)) fail(`duplicate job slug: ${job.slug}`);
    slugs.add(job.slug);
    requireArray(job.screens, `${at}.screens`);
    requireArray(job.edge_cases, `${at}.edge_cases`);
    if (job.edge_cases.length === 0) fail(`${at}.edge_cases must not be empty`);
    if (!["storied", "not-yet-storied"].includes(job.status)) {
      fail(`${at}.status must be "storied" or "not-yet-storied"`);
    }
  }
  return jobs;
};

const validateGlossary = terms => {
  requireArray(terms, "glossary.json");
  const seen = new Set();
  for (const [index, term] of terms.entries()) {
    const at = `glossary.json[${index}]`;
    requireString(term.term, `${at}.term`);
    requireString(term.definition, `${at}.definition`);
    requireString(term.code_name, `${at}.code_name`);
    requireArray(term.avoid, `${at}.avoid`);
    if (seen.has(term.term)) fail(`duplicate glossary term: ${term.term}`);
    seen.add(term.term);
    if (typeof term.decided !== "boolean") fail(`${at}.decided must be a boolean`);
    if (term.open !== null && typeof term.open !== "string") {
      fail(`${at}.open must be a string or null`);
    }
    if (term.divergence !== null && typeof term.divergence !== "string") {
      fail(`${at}.divergence must be a string or null`);
    }
  }
  return terms;
};

const validateVoice = voice => {
  if (!voice || typeof voice !== "object" || Array.isArray(voice)) {
    fail("voice.json must be an object");
  }
  requireString(voice.promise, "voice.json.promise");
  requireString(voice.character, "voice.json.character");
  requireArray(voice.principles, "voice.json.principles");
  requireArray(voice.patterns, "voice.json.patterns");
  requireArray(voice.avoid, "voice.json.avoid");
  for (const [index, pattern] of voice.patterns.entries()) {
    const at = `voice.json.patterns[${index}]`;
    requireString(pattern.element, `${at}.element`);
    requireString(pattern.pattern, `${at}.pattern`);
    requireArray(pattern.examples, `${at}.examples`);
    requireArray(pattern.avoid, `${at}.avoid`);
  }
  return voice;
};

const validateLayout = layout => {
  if (!layout || typeof layout !== "object" || Array.isArray(layout)) {
    fail("layout.json must be an object");
  }
  requireArray(layout.pieces, "layout.json.pieces");
  for (const [index, piece] of layout.pieces.entries()) {
    const at = `layout.json.pieces[${index}]`;
    requireString(piece.name, `${at}.name`);
    requireString(piece.purpose, `${at}.purpose`);
    requireString(piece.small_screen, `${at}.small_screen`);
  }
  return layout;
};

const titleCase = slug =>
  slug
    .split("-")
    .map(word => word.charAt(0).toUpperCase() + word.slice(1))
    .join(" ");

// The jobs store the outcome as a full sentence ("I can ..."); the rendered
// pattern supplies "so I can" itself.
const outcome = so => String(so).replace(/^I can\s+/i, "");

const renderJobs = jobs => `{/* ${GENERATED_BY} */}
import { Meta } from "@storybook/addon-docs/blocks";

<Meta title="Foundations/Jobs to be done" />

# Jobs to be done

The player's jobs are the working theory behind this interface until real use
confirms them. Every job names the situation, the edge cases that become
stories, and the signal that says the job is done well.

## Summary

| Job | Status | Screens |
|---|---|---|
${jobs
  .map(
    job =>
      `| ${cell(job.title)} | ${cell(
        job.status === "not-yet-storied" ? "Not yet storied" : "Storied",
      )} | ${cell(job.screens.join(", "))} |`,
  )
  .join("\n")}

${jobs
  .map(
    job => `## ${esc(job.title)}

**When** ${esc(job.when)},
**I want to** ${esc(job.want)},
**so I can** ${esc(outcome(job.so))}.

**Who**: ${esc(job.who)}.

**Screens**: ${esc(job.screens.join(", "))}.

**Edge cases**

${list(job.edge_cases, esc)}

**Success signal**: ${esc(job.success_signal)}.

**Status**: ${job.status === "not-yet-storied" ? "Not yet storied." : "Storied."}`,
  )
  .join("\n\n")}
`;

const renderGlossary = terms => `{/* ${GENERATED_BY} */}
import { Meta } from "@storybook/addon-docs/blocks";

<Meta title="Foundations/Domain language" />

# Glossary

Which word to use, and which word to avoid. Terms borrowed from Playstead say so;
where FuturoPlayer differs, the divergence is recorded rather than hidden.

| Term | Definition | Avoid | In code | Decided |
|---|---|---|---|---|
${terms
  .map(
    term =>
      `| **${cell(term.term)}** | ${cell(term.definition)} | ${term.avoid
        .map(word => code(word))
        .join(", ")} | ${code(term.code_name)} | ${
        term.decided ? "Yes" : "Open"
      } |`,
  )
  .join("\n")}

${terms
  .filter(term => term.divergence || term.open)
  .map(term => {
    const parts = [`### ${term.term}`];
    if (term.divergence) parts.push(`**Divergence**: ${esc(term.divergence)}`);
    if (term.open) parts.push(`**Open**: ${esc(term.open)}`);
    return parts.join("\n\n");
  })
  .join("\n\n")}
`;

const renderVoice = voice => `{/* ${GENERATED_BY} */}
import { Meta } from "@storybook/addon-docs/blocks";

<Meta title="Foundations/Voice" />

# Voice

**Promise:** ${esc(voice.promise)}

${esc(voice.character)}

## Principles

${list(voice.principles, esc)}

## Patterns

${voice.patterns
  .map(
    pattern => `### ${titleCase(pattern.element)}

**Pattern**: ${esc(pattern.pattern)}

**Examples**

${list(pattern.examples, esc)}

**Avoid**: ${pattern.avoid.map(word => code(word)).join(", ")}`,
  )
  .join("\n\n")}

## Words to avoid

${voice.avoid.map(word => code(word)).join(", ")}
`;

const renderLayout = layout => `{/* ${GENERATED_BY} */}
import { Meta } from "@storybook/addon-docs/blocks";

<Meta title="Foundations/Layout" />

# Layout

The shared pieces. Use the named piece instead of rebuilding it: an agent
rebuilds whatever it cannot find.

${layout.pieces
  .map(
    piece => `## ${esc(piece.name)}

${esc(piece.purpose)}

**Small screen**: ${esc(piece.small_screen)}`,
  )
  .join("\n\n")}
`;

const renderAll = () => {
  const jobs = validateJobs(readJson("jobs.json"));
  const glossary = validateGlossary(readJson("glossary.json"));
  const voice = validateVoice(readJson("voice.json"));
  const layout = validateLayout(readJson("layout.json"));
  return {
    "Jobs.mdx": renderJobs(jobs),
    "Glossary.mdx": renderGlossary(glossary),
    "Voice.mdx": renderVoice(voice),
    "Layout.mdx": renderLayout(layout),
  };
};

const main = () => {
  const files = renderAll();
  const check = process.argv.includes("--check");

  if (check) {
    const stale = [];
    for (const [name, content] of Object.entries(files)) {
      const file = path.join(outputDir, name);
      let current = null;
      try {
        current = fs.readFileSync(file, "utf8");
      } catch {
        current = null;
      }
      if (current !== content) stale.push(path.relative(process.cwd(), file));
    }
    if (stale.length > 0) {
      console.error(
        `render-language: docs are out of sync with docs/ux:\n  ${stale.join("\n  ")}\nRun: npm --prefix ui run docs`,
      );
      process.exit(1);
    }
    console.log("render-language: docs are in sync");
    return;
  }

  fs.mkdirSync(outputDir, { recursive: true });
  for (const [name, content] of Object.entries(files)) {
    fs.writeFileSync(path.join(outputDir, name), content);
  }
  console.log(`render-language: wrote ${Object.keys(files).length} docs pages`);
};

main();
