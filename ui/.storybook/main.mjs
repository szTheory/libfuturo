/**
 * Storybook 11 catalog for FuturoPlayer.
 *
 * This package is a development tool only. The shipped player page
 * (examples/browser-player) has no dependency on anything here, and the app
 * root package.json does not list Storybook.
 *
 * Docs come from the language source of truth in ../../docs/ux. The JSON there
 * is rendered to MDX by tools/render-language.mjs; the generated pages live in
 * ../docs and are committed so `--check` can prove they are in sync.
 *
 * @type { import("@storybook/html-vite").StorybookConfig }
 */
const config = {
  stories: [
    "../stories/**/*.stories.@(js|mjs)",
    "../docs/**/*.mdx",
  ],
  addons: [
    "@storybook/addon-docs",
    "@storybook/addon-a11y",
    "@storybook/addon-themes",
    "@storybook/addon-vitest",
  ],
  framework: {
    name: "@storybook/html-vite",
    options: {},
  },
  docs: {
    // Docs pages are generated from docs/ux, so they are never hand-written.
    defaultName: "Docs",
  },
  core: {
    disableTelemetry: true,
  },
};

export default config;
