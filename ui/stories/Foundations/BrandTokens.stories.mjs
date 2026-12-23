import { measure, AA_LARGE, AA_TEXT } from "./contrast.mjs";

/**
 * The brand book's seven colours, as measured by this catalog rather than copied
 * from a table. Night, panel, ink, mint, mist, deep mint and amber are the whole
 * palette; the shell highlights with mint, the player page keeps amber.
 */
const tokens = [
  { name: "Night", hex: "#0B0F13", role: "Main background; text on mint, mist and amber." },
  { name: "Panel", hex: "#121A21", role: "Panels on night, and the app icon tile." },
  { name: "Ink", hex: "#E9EEF3", role: "Text, and the long bar of the symbol on night and panel." },
  { name: "Mint", hex: "#52F0B0", role: "The short bar. One highlight per screen on night or panel." },
  { name: "Mist", hex: "#EDF2EE", role: "Light background, for print and light-theme pages." },
  { name: "Deep mint", hex: "#0A9A6C", role: "The short bar on mist. Shapes only, never text." },
  { name: "Amber", hex: "#FFCF5C", role: "The player page accent, owned by the page." },
];

const byName = Object.fromEntries(tokens.map(token => [token.name, token.hex]));

const pairs = [
  { foreground: "Ink", background: "Night", text: true },
  { foreground: "Mint", background: "Night", text: true },
  { foreground: "Ink", background: "Panel", text: true },
  { foreground: "Mint", background: "Panel", text: true },
  { foreground: "Night", background: "Mint", text: true },
  { foreground: "Night", background: "Mist", text: true },
  { foreground: "Amber", background: "Night", text: true },
  { foreground: "Night", background: "Amber", text: true },
  { foreground: "Deep mint", background: "Mist", text: false },
];

const esc = value =>
  String(value).replace(/[&<>"]/g, char =>
    ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[char],
  );

// The swatch label must be readable on the swatch itself: pick the brand ink or
// the night ink by measured contrast, rather than assuming every swatch is dark.
const readableInk = hex => (measure("#0B0F13", hex) >= measure("#E9EEF3", hex)
  ? "#0B0F13"
  : "#E9EEF3");

const swatch = token => {
  const label = readableInk(token.hex);
  return `
    <li style="display:flex;flex-direction:column;gap:8px;min-width:0;">
      <div style="height:96px;border-radius:6px;border:1px solid #1F2A33;background:${token.hex};
                  display:flex;align-items:flex-end;padding:10px;box-sizing:border-box;">
        <span style="font:600 12px/1 ui-monospace,SFMono-Regular,Menlo,monospace;letter-spacing:0.04em;color:${label};">
          ${esc(token.hex)}
        </span>
      </div>
      <div>
        <p style="margin:0;font:600 15px/1.3 'Saira',system-ui,sans-serif;color:#E9EEF3;">${esc(token.name)}</p>
        <p style="margin:2px 0 0;font:400 13px/1.45 'Saira',system-ui,sans-serif;color:#9AA9B5;">${esc(token.role)}</p>
      </div>
    </li>`;
};

const row = pair => {
  const ratio = measure(byName[pair.foreground], byName[pair.background]);
  const threshold = AA_TEXT;
  const passes = ratio >= threshold;
  const verdict = pair.text
    ? passes
      ? `AA text (${threshold}:1)`
      : `Below AA text; large text only (${AA_LARGE}:1)`
    : "Shapes only; never text";
  return `
    <tr>
      <td style="padding:10px 12px;border-bottom:1px solid #1F2A33;color:#E9EEF3;">
        <span style="display:inline-block;width:14px;height:14px;border-radius:3px;border:1px solid #1F2A33;
                     vertical-align:-2px;margin-right:8px;background:${byName[pair.foreground]};"></span>
        ${esc(pair.foreground)} on ${esc(pair.background)}
      </td>
      <td style="padding:10px 12px;border-bottom:1px solid #1F2A33;font:600 14px/1 ui-monospace,SFMono-Regular,Menlo,monospace;color:#52F0B0;">
        ${ratio.toFixed(1)}:1
      </td>
      <td style="padding:10px 12px;border-bottom:1px solid #1F2A33;color:${passes || !pair.text ? "#9AA9B5" : "#FF8F85"};">
        ${esc(verdict)}
      </td>
    </tr>`;
};

const page = (title, intro, body) => `
  <main style="box-sizing:border-box;min-height:100vh;padding:32px;background:#0B0F13;color:#E9EEF3;">
    <h1 style="margin:0;font:600 26px/1.2 'Saira',system-ui,sans-serif;">${esc(title)}</h1>
    <p style="margin:8px 0 24px;max-width:70ch;font:400 15px/1.55 'Saira',system-ui,sans-serif;color:#9AA9B5;">
      ${esc(intro)}
    </p>
    ${body}
  </main>`;

export default {
  title: "Foundations/Brand tokens",
  tags: ["foundations"],
  parameters: {
    layout: "fullscreen",
    docs: {
      description: {
        component:
          "The seven brand colours with contrast measured from the hex values. " +
          "The shell highlights with mint; the player page keeps amber.",
      },
    },
  },
};

export const Palette = {
  name: "Palette",
  render: () =>
    page(
      "FuturoPlayer palette",
      "Seven colours. Mint is the shell's single highlight; amber belongs to the player page. " +
        "Deep mint is a shape colour and never carries text.",
      `<ul style="display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:20px;margin:0;padding:0;list-style:none;">
        ${tokens.map(swatch).join("")}
      </ul>`,
    ),
};

export const Contrast = {
  name: "Contrast",
  render: () =>
    page(
      "Measured contrast",
      "Ratios are computed here from the hex values with the WCAG relative-luminance formula. " +
        "Every text pair passes AA (4.5:1); deep mint on mist is a shape pair and does not carry text.",
      `<table style="width:100%;max-width:760px;border-collapse:collapse;text-align:left;
                     font:400 14px/1.4 'Saira',system-ui,sans-serif;">
        <thead>
          <tr>
            <th scope="col" style="padding:8px 12px;border-bottom:1px solid #5A6C7E;color:#9AA9B5;font-weight:600;">Pair</th>
            <th scope="col" style="padding:8px 12px;border-bottom:1px solid #5A6C7E;color:#9AA9B5;font-weight:600;">Ratio</th>
            <th scope="col" style="padding:8px 12px;border-bottom:1px solid #5A6C7E;color:#9AA9B5;font-weight:600;">Verdict</th>
          </tr>
        </thead>
        <tbody>${pairs.map(row).join("")}</tbody>
      </table>`,
    ),
};

export const Type = {
  name: "Type",
  render: () =>
    page(
      "Saira",
      "Display is width 125, weight 600. Text is width 100, weight 400. " +
        "The catalog falls back to the system face because the font files live in the private brand book.",
      `<div style="display:flex;flex-direction:column;gap:20px;max-width:70ch;">
        <p style="margin:0;font:600 48px/1.12 'Saira',system-ui,sans-serif;">Play the game you meant to.</p>
        <p style="margin:0;font:600 26px/1.15 'Saira',system-ui,sans-serif;">Section heading, 26/30</p>
        <p style="margin:0;font:400 18px/1.55 'Saira',system-ui,sans-serif;">
          Body text at 18/28. Short sentences that state what is true and what to do next.
        </p>
        <p style="margin:0;font:400 14px/1.43 'Saira',system-ui,sans-serif;color:#9AA9B5;">
          Caption at 14/20, for a limit or a hint.
        </p>
      </div>`,
    ),
};
