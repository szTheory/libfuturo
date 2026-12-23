// SPDX-License-Identifier: Apache-2.0
// The native shell spec, rendered from the tracked markdown rather than retyped.
// Native surfaces cannot render in Storybook; the catalog shows the spec, its
// copy and the owner's capture commands, and the story fails if a surface or the
// capture step disappears. No screenshot is fabricated or embedded.
import { expect } from "storybook/test";

import spec from "../../../docs/ux/native-chrome.md?raw";

const esc = value => String(value).replace(/[&<>"]/g, char =>
  ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[char]);

// Inline markdown for the constructs this spec uses: code, bold, emphasis and
// links. Code spans are escaped and left alone by the later rules.
const inline = text => esc(text)
  .replace(/`([^`]+)`/g, "<code>$1</code>")
  .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
  .replace(/(^|[\s(])_([^_]+)_(?=[\s.,;:)]|$)/g, "$1<em>$2</em>")
  .replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2">$1</a>');

const splitRow = line => line.replace(/^\|/, "").replace(/\|$/, "").split("|").map(cell => cell.trim());

const table = (header, rows) => `
  <table>
    <thead><tr>${header.map(cell => `<th scope="col">${inline(cell)}</th>`).join("")}</tr></thead>
    <tbody>${rows.map(row => `<tr>${row.map(cell => `<td>${inline(cell)}</td>`).join("")}</tr>`).join("")}</tbody>
  </table>`;

// A deliberately small block renderer: headings, tables, fenced code, ordered
// and unordered lists, paragraphs. The spec is the source; this only makes it
// readable in the catalog.
function renderMarkdown(source) {
  const lines = source.split("\n");
  const output = [];
  let paragraph = [];
  let index = 0;

  const flush = () => {
    if (paragraph.length === 0) return;
    output.push(`<p>${inline(paragraph.join(" "))}</p>`);
    paragraph = [];
  };

  while (index < lines.length) {
    const line = lines[index];

    const fence = line.match(/^( {0,3})```/);
    if (fence) {
      flush();
      const indent = fence[1].length;
      const code = [];
      index += 1;
      while (index < lines.length && !/^ {0,3}```/.test(lines[index])) {
        code.push(lines[index].slice(indent));
        index += 1;
      }
      index += 1;
      output.push(`<pre><code>${esc(code.join("\n"))}</code></pre>`);
      continue;
    }

    if (/^#{1,3} /.test(line)) {
      flush();
      const level = line.match(/^#+/)[0].length;
      output.push(`<h${level}>${inline(line.replace(/^#+ /, ""))}</h${level}>`);
      index += 1;
      continue;
    }

    if (/^\|/.test(line) && /^\|[\s:|-]+\|$/.test(lines[index + 1] ?? "")) {
      flush();
      const header = splitRow(line);
      index += 2;
      const rows = [];
      while (index < lines.length && /^\|/.test(lines[index])) {
        rows.push(splitRow(lines[index]));
        index += 1;
      }
      output.push(table(header, rows));
      continue;
    }

    if (/^- /.test(line)) {
      flush();
      const items = [];
      while (index < lines.length && /^- /.test(lines[index])) {
        items.push(lines[index].slice(2));
        index += 1;
      }
      output.push(`<ul>${items.map(item => `<li>${inline(item)}</li>`).join("")}</ul>`);
      continue;
    }

    if (/^\d+\. /.test(line)) {
      flush();
      const items = [];
      while (index < lines.length && /^\d+\. /.test(lines[index])) {
        items.push(lines[index].replace(/^\d+\. /, ""));
        index += 1;
      }
      output.push(`<ol>${items.map(item => `<li>${inline(item)}</li>`).join("")}</ol>`);
      continue;
    }

    if (line.trim() === "") {
      flush();
      index += 1;
      continue;
    }

    paragraph.push(line.trim());
    index += 1;
  }

  flush();
  return output.join("\n");
}

const STYLE = `
  [data-native-spec] {
    box-sizing: border-box;
    min-height: 100vh;
    padding: 32px;
    background: #0B0F13;
    color: #E9EEF3;
    font: 400 15px/1.6 'Saira', system-ui, sans-serif;
  }
  [data-native-spec] .prose { max-width: 78ch; }
  [data-native-spec] h1 { margin: 0 0 16px; font: 600 26px/1.2 'Saira', system-ui, sans-serif; }
  [data-native-spec] h2 { margin: 32px 0 10px; font: 600 18px/1.3 'Saira', system-ui, sans-serif; color: #52F0B0; }
  [data-native-spec] h3 { margin: 24px 0 8px; font: 600 16px/1.3 'Saira', system-ui, sans-serif; }
  [data-native-spec] p { margin: 0 0 12px; }
  [data-native-spec] code {
    padding: 1px 5px;
    border: 1px solid #1F2A33;
    border-radius: 4px;
    background: #121A21;
    color: #FFCF5C;
    font: 13px/1.5 ui-monospace, SFMono-Regular, Menlo, monospace;
  }
  [data-native-spec] pre {
    margin: 0 0 16px;
    padding: 12px;
    overflow: auto;
    border: 1px solid #1F2A33;
    border-radius: 6px;
    background: #121A21;
  }
  [data-native-spec] pre code { padding: 0; border: 0; background: none; color: #E9EEF3; }
  [data-native-spec] a { color: #52F0B0; text-underline-offset: 2px; }
  [data-native-spec] table { width: 100%; margin: 0 0 16px; border-collapse: collapse; font-size: 14px; }
  [data-native-spec] th {
    padding: 8px 10px;
    border-bottom: 1px solid #5A6C7E;
    color: #9AA9B5;
    font-weight: 600;
    text-align: left;
  }
  [data-native-spec] td { padding: 8px 10px; border-bottom: 1px solid #1F2A33; vertical-align: top; }
  [data-native-spec] ul, [data-native-spec] ol { margin: 0 0 12px; padding-left: 22px; }
  [data-native-spec] li { margin: 0 0 6px; }
  [data-native-spec] em { color: #9AA9B5; }
`;

export default {
  title: "Docs/Native chrome",
  tags: ["docs"],
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "The native shell surfaces — menu, About, notices, update, open, file "
          + "associations and the quit hold — rendered from docs/ux/native-chrome.md. "
          + "Screenshots are captured by the owner; the catalog embeds none.",
      },
    },
  },
};

export const NativeShell = {
  name: "Native shell",
  tags: ["job:open-and-play-a-game", "job:quit-without-losing-progress"],
  render: () => `
    <style>${STYLE}</style>
    <main data-native-spec><div class="prose">${renderMarkdown(spec)}</div></main>`,
  async play({ canvasElement }) {
    const root = canvasElement.querySelector("[data-native-spec]");
    expect(root).not.toBeNull();
    expect(root.querySelector("h1").textContent).toBe("Native shell chrome");

    const text = root.textContent;
    for (const surface of [
      "About FuturoPlayer",
      "Licence notices",
      "Update dialog",
      "Open dialog",
      "File associations",
      "Quit with a game running",
    ]) {
      expect(text).toContain(surface);
    }

    // Real copy, not a paraphrase.
    expect(text).toContain("Check for Updates…");
    expect(text).toContain("FuturoPlayer Licence Notices");
    expect(text).toContain("Open Game…");
    expect(text).toContain("That game file is too large to open (over 64 MiB).");
    expect(text).toContain("Updates are manual: download the new version and replace the app.");

    // The renderer produced real structure, not raw markdown.
    expect(root.querySelectorAll("h2").length).toBeGreaterThanOrEqual(6);
    expect(root.querySelectorAll("table").length).toBeGreaterThanOrEqual(3);
    expect(root.querySelectorAll("pre code").length).toBeGreaterThanOrEqual(2);
    expect(text).not.toContain("|---");
    expect(text).not.toContain("```");

    // The capture step is the owner's, and no image is committed or embedded.
    expect(text).toContain("screencapture -x -o");
    expect(text).toContain("Open the surface by hand first");
    expect(root.querySelectorAll("img")).toHaveLength(0);
    expect(root.querySelectorAll("td em").length).toBeGreaterThanOrEqual(6);

    // The v2.8 self-updating copy is named as a target, not as the shipped state.
    expect(text).toContain("Restart to Update to <version>…");
  },
};
