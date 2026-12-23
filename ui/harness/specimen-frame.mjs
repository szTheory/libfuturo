// SPDX-License-Identifier: Apache-2.0
// The specimen frame. It mounts ui/harness/specimen.html (served at
// /player/specimen.html beside the real page) in an iframe, waits for the
// shipped stylesheet to apply, and hides every primitive but the one the story
// catalogues. State the page applies at runtime is applied by `prepare`, so the
// specimen file itself stays a verbatim copy of the page's markup.
import { waitFor } from "./page-frame.mjs";

const SPECIMEN_URL = "/player/specimen.html";
const harnesses = new WeakMap();

export function mountSpecimen({ primitive, prepare = null } = {}) {
  if (!primitive) throw new Error("mountSpecimen needs a primitive name");

  const host = document.createElement("div");
  host.dataset.specimenHarness = "true";
  host.style.cssText = [
    "display:block",
    "width:100%",
    "height:100vh",
    "background:#0B0F13",
    "overflow:auto",
  ].join(";");

  const iframe = document.createElement("iframe");
  iframe.id = "story-specimen-frame";
  iframe.title = "FuturoPlayer primitives";
  iframe.style.cssText = "display:block;width:100%;height:100%;border:0;background:#0B0F13";
  host.append(iframe);

  let frameDocument = null;
  const ready = (async () => {
    iframe.src = new URL(SPECIMEN_URL, window.location.origin).href;
    frameDocument = await waitFor(() => {
      const doc = iframe.contentDocument;
      if (!doc || doc.readyState !== "complete") return null;
      const section = doc.querySelector(`[data-primitive="${primitive}"]`);
      if (!section) return null;
      // Prove the stylesheet is applied before a story measures anything: the
      // real .button rule sets a 32 px height with a 44 px hit area.
      const probe = doc.querySelector(".button");
      if (!probe || doc.defaultView.getComputedStyle(probe).height !== "32px") return null;
      return doc;
    }, { message: `the specimen to load ${primitive} with player.css` });

    for (const section of frameDocument.querySelectorAll("[data-primitive]")) {
      section.style.display = section.dataset.primitive === primitive ? "" : "none";
    }
    if (typeof prepare === "function") await prepare(frameDocument);
    return frameDocument;
  })();
  // A story that only renders the catalog must not produce an unhandled
  // rejection; a story that awaits `ready` still sees the failure.
  ready.catch(() => {});

  const harness = {
    element: host,
    iframe,
    ready,
    get document() {
      return frameDocument;
    },
    section() {
      return frameDocument?.querySelector(`[data-primitive="${primitive}"]`) ?? null;
    },
    text(selector) {
      return frameDocument?.querySelector(selector)?.textContent ?? null;
    },
    // A real Playwright Tab through the Vitest browser runner. The frame is
    // focused first, so Tab enters the specimen's own tab order. The catalog
    // has no runner; a story can fall back to programmatic focus there.
    async pressTab() {
      const runner = globalThis.__vitest_browser_runner__;
      if (!runner?.commands?.triggerCommand) return false;
      iframe.focus();
      await runner.commands.triggerCommand("__vitest_tab", [{}]);
      return true;
    },
    dispose() {
      harnesses.delete(host);
      host.remove();
    },
  };

  harnesses.set(host, harness);
  return harness;
}

export function specimenFor(element) {
  const host = element?.matches?.("[data-specimen-harness]")
    ? element
    : element?.querySelector?.("[data-specimen-harness]");
  if (!host) throw new Error("this story has no specimen harness");
  const harness = harnesses.get(host);
  if (!harness) throw new Error("this story's specimen harness is not mounted");
  return harness;
}
