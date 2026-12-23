import path from "node:path";

import { defineConfig } from "vitest/config";

import { storybookTest } from "@storybook/addon-vitest/vitest-plugin";

import { playwright } from "@vitest/browser-playwright";

// Story tests are configured now so the catalog is testable from the first
// catalogued page. `npm test` runs the language ratchet; `npm run test:stories`
// runs the stories in a real browser. Chromium is installed on demand with
// `npx playwright install chromium`.
export default defineConfig({
  test: {
    projects: [
      {
        extends: true,
        plugins: [
          storybookTest({
            configDir: path.join(import.meta.dirname, ".storybook"),
          }),
        ],
        test: {
          name: "storybook",
          setupFiles: [path.join(import.meta.dirname, ".storybook/vitest.setup.mjs")],
          browser: {
            enabled: true,
            headless: true,
            // The shipped page honours prefers-reduced-motion; the tests run
            // with it so a transition can never be measured mid-flight.
            provider: playwright({ contextOptions: { reducedMotion: "reduce" } }),
            instances: [{ browser: "chromium" }],
          },
        },
      },
    ],
  },
});
