// SPDX-License-Identifier: Apache-2.0
// Release entry. Fetch manifest.json, then load the stylesheet, page and
// modules it names. The manifest is integrity metadata, never rendered.
const FORMAT = "libfuturo-web-release-v1";
const base = new URL("./", document.baseURI);
let locale;

function fail() {
  const status = document.querySelector("#status");
  if (status) {
    const message = "The player could not start. Reload the page.";
    status.textContent = locale?.t(message) ?? message;
    status.setAttribute("role", "alert");
    status.classList.add("error");
  }
  for (const control of document.querySelectorAll("button, select, input")) {
    control.disabled = true;
  }
}

const load = name => import(new URL(name, base).href);

async function boot() {
  try {
    const response = await fetch(new URL("manifest.json", base), { cache: "no-store" });
    if (!response.ok) throw new Error("the manifest is missing");
    const manifest = await response.json();
    if (manifest?.format !== FORMAT || !Array.isArray(manifest.files)) {
      throw new Error("the manifest has the wrong format");
    }
    const roles = new Map();
    for (const file of manifest.files) {
      if (file && typeof file.name === "string" && typeof file.role === "string") {
        roles.set(file.role, file.name);
      }
    }
    const name = role => {
      const found = roles.get(role);
      if (!found) throw new Error(`the manifest has no ${role} file`);
      return found;
    };

    const stylesheet = document.createElement("link");
    stylesheet.rel = "stylesheet";
    stylesheet.href = new URL(name("css"), base).href;
    // The page sizes the frame against its own CSS, so start only after the
    // stylesheet has applied (or failed, in which case the page still runs).
    const stylesReady = new Promise(resolve => {
      stylesheet.addEventListener("load", resolve, { once: true });
      stylesheet.addEventListener("error", resolve, { once: true });
    });
    document.head.append(stylesheet);

    const notices = document.querySelector("#browser-notices");
    notices.href = new URL(name("notice"), base).href;
    notices.hidden = document.documentElement.dataset.shell === "desktop";
    const { createLocale } = await load(name("locale"));
    let language;
    try { language = localStorage.getItem("lf:language"); } catch { /* Session only. */ }
    locale = createLocale(language || (window.lfLocale ?? navigator.language));
    const page = await load(name("page"));
    const { createRecents } = await load(name("recents"));
    const { createHome } = await load(name("home"));
    const icons = await load(name("icons"));
    const { createPlayer, SYSTEMS, refusalReport } = await load(name("player"));
    const { importSizeMatches } = await load(name("saves"));
    const states = await load(name("states"));
    await stylesReady;
    page.start({
      locale,
      createPlayer,
      systems: SYSTEMS,
      // The desktop shell sets lfHost; a plain browser reports only the core build.
      report: fields => refusalReport({ ...fields, cores: manifest.cores, host: window.lfHost }),
      createRecents,
      createHome,
      icons,
      createStateStore: states.createIndexedDbStateStore,
      stateRules: states,
      importSizeMatches,
      files: {
        a78: { module: name("a78-module"), wasm: name("a78-wasm") },
        ...(roles.has("gb-module") && roles.has("gb-wasm") ? {
          gb: { module: name("gb-module"), wasm: name("gb-wasm") },
          gbc: { module: name("gb-module"), wasm: name("gb-wasm") },
        } : {}),
        ...(roles.has("sms-module") && roles.has("sms-wasm") ? {
          sms: { module: name("sms-module"), wasm: name("sms-wasm") },
          gg: { module: name("sms-module"), wasm: name("sms-wasm") },
        } : {}),
        ...(roles.has("md-module") && roles.has("md-wasm") ? {
          md: { module: name("md-module"), wasm: name("md-wasm") },
        } : {}),
        ...(roles.has("ws-module") && roles.has("ws-wasm") ? {
          ws: { module: name("ws-module"), wasm: name("ws-wasm") },
          wsc: { module: name("ws-module"), wasm: name("ws-wasm") },
        } : {}),
        ...(roles.has("pce-module") && roles.has("pce-wasm") ? {
          pce: { module: name("pce-module"), wasm: name("pce-wasm") },
        } : {}),
        ...(roles.has("ngpc-module") && roles.has("ngpc-wasm") ? {
          ngpc: { module: name("ngpc-module"), wasm: name("ngpc-wasm") },
        } : {}),
        ...(roles.has("neogeo-module") && roles.has("neogeo-wasm") ? {
          neogeo: { module: name("neogeo-module"), wasm: name("neogeo-wasm") },
        } : {}),
        nes: { module: name("nes-module"), wasm: name("nes-wasm") },
        audioWorklet: name("audioWorklet"),
        saveRules: name("saves"),
        pacing: name("pacing"),
        coreProtocol: name("core-protocol"),
        host: name("host"),
        worker: name("worker"),
        workerHost: name("worker-host"),
      },
    });
  } catch {
    fail();
  }
  // A test or host can wait for the page wiring without polling the controls.
  document.documentElement.dataset.player = "ready";
}

void boot();
