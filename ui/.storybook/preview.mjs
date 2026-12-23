import { withThemeByDataAttribute } from "@storybook/addon-themes";

import "../styles/preview.css";

/**
 * The catalog renders in FuturoPlayer's own dark world. The page keeps amber;
 * the shell and this catalog use mint as the single highlight.
 *
 * Viewports are the three widths the UI is designed at: phone 390, tablet 834
 * and laptop 1280. Animation is disabled for tests through the `animation`
 * parameter, and stays on for people browsing.
 */
export default {
  decorators: [
    withThemeByDataAttribute({
      themes: { night: "night", mist: "mist" },
      defaultTheme: "night",
      attributeName: "data-theme",
    }),
    (story, context) => {
      if (context.parameters.animation === false) {
        document.documentElement.dataset.animations = "off";
      }
      return story();
    },
  ],
  parameters: {
    layout: "fullscreen",
    backgrounds: {
      default: "night",
      options: {
        night: { name: "Night", value: "#0B0F13" },
        panel: { name: "Panel", value: "#121A21" },
        mist: { name: "Mist", value: "#EDF2EE" },
      },
    },
    viewport: {
      options: {
        phone: {
          name: "Phone (390)",
          styles: { width: "390px", height: "844px" },
          type: "mobile",
        },
        tablet: {
          name: "Tablet (834)",
          styles: { width: "834px", height: "1112px" },
          type: "tablet",
        },
        laptop: {
          name: "Laptop (1280)",
          styles: { width: "1280px", height: "800px" },
          type: "desktop",
        },
      },
    },
    a11y: {
      // A story that fails an axe rule fails its test run. Keep it honest from
      // the first catalogued page rather than baselining the noise later.
      test: "error",
    },
    options: {
      storySort: {
        order: ["Foundations", "Primitives", "Patterns", "Sections", "Pages", "Docs"],
      },
    },
  },
  initialGlobals: {
    theme: "night",
    backgrounds: { value: "night" },
  },
};
