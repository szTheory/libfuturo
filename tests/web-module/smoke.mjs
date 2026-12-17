// SPDX-License-Identifier: Apache-2.0
// End to end: run the one command as a person would (the opener is a stub, so
// no window appears), then drive the served page in headless Chrome.
import assert from "node:assert/strict";
import { execFileSync, spawn } from "node:child_process";
import { chmod, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { delimiter, join } from "node:path";

import { launchChrome, waitFor } from "./cdp.mjs";
import { buildFixtures, ROOT } from "./fixtures.mjs";

// Watches the audio path from outside; the player module has no test hook.
const OBSERVE_AUDIO = `(() => {
  const seen = window.__audio = { contexts: [], pushes: 0, received: 0 };
  window.AudioContext = class extends window.AudioContext {
    constructor(...args) { super(...args); seen.contexts.push(this); }
  };
  window.AudioWorkletNode = class extends window.AudioWorkletNode {
    constructor(...args) {
      super(...args);
      const post = this.port.postMessage.bind(this.port);
      this.port.postMessage = (message, transfer) => {
        if (message.push) seen.pushes += 1;
        post(message, transfer);
      };
      this.port.addEventListener("message", ({ data }) => { seen.received = data.received; });
      this.port.start();
    }
  };
})()`;

const fixtures = buildFixtures();
const stubDirectory = await mkdtemp(join(tmpdir(), "libfuturo-opener-"));
const record = join(stubDirectory, "arguments");
let server = null;
let chrome = null;

try {
  const stub = join(stubDirectory, "open");
  await writeFile(stub, `#!/bin/sh\nprintf '%s\\n' "$@" > '${record}'\n`);
  await chmod(stub, 0o755);
  const env = { ...process.env, PATH: `${stubDirectory}${delimiter}${process.env.PATH}` };
  const resolved = execFileSync("/bin/sh", ["-c", "command -v open"], { env }).toString().trim();
  if (resolved !== stub) throw new Error("the opener stub is not first on PATH; not launching");

  server = spawn(join(ROOT, "scripts/play-web.sh"), [], {
    env, stdio: ["ignore", "pipe", "inherit"],
  });
  let output = "";
  server.stdout.on("data", chunk => { output += chunk; });
  const url = await waitFor(() => {
    if (server.exitCode !== null) throw new Error(`play-web.sh exited:\n${output}`);
    return /Player server listening at (http:\/\/127\.0\.0\.1:\d+)\n/.exec(output)?.[1];
  }, "the server address", 600000);
  const opened = await waitFor(async () => {
    const text = await readFile(record, "utf8").catch(() => "");
    return text.endsWith("\n") && text;
  }, "the opener");
  assert.equal(opened, `-a\nGoogle Chrome\n${url}\n`);

  chrome = await launchChrome(["--autoplay-policy=no-user-gesture-required"]);
  const { page } = chrome;
  const errors = [];
  page.onEvent((method, params) => {
    if (method === "Runtime.exceptionThrown") errors.push(params.exceptionDetails.text);
    if (method === "Runtime.consoleAPICalled" && ["error", "assert"].includes(params.type)) {
      errors.push(params.args.map(arg => arg.value ?? arg.description).join(" "));
    }
    if (method === "Log.entryAdded" && params.entry.level === "error") {
      errors.push(`${params.entry.text} ${params.entry.url ?? ""}`);
    }
  });
  await page.send("Runtime.enable");
  await page.send("Log.enable");
  await page.send("Page.enable");
  await page.send("Page.addScriptToEvaluateOnNewDocument", { source: OBSERVE_AUDIO });
  await page.send("Page.navigate", { url: opened.trim().split("\n").at(-1) });
  await waitFor(() => page.evaluate(
    "document.readyState === 'complete' && !!document.querySelector('#file')"), "the page");

  const { root } = await page.send("DOM.getDocument");
  const { nodeId } = await page.send("DOM.querySelector", { nodeId: root.nodeId, selector: "#file" });
  await page.send("DOM.setFileInputFiles", { nodeId, files: [fixtures.input] });

  await waitFor(() => page.evaluate(
    "document.querySelector('#status').textContent === 'Playing input.a78.'"), "Playing");
  await waitFor(() => page.evaluate(`(() => {
    const canvas = document.querySelector("#screen");
    const { data } = canvas.getContext("2d").getImageData(0, 0, canvas.width, canvas.height);
    for (let at = 0; at < data.length; at += 4) {
      if (data[at] + data[at + 1] + data[at + 2] > 0) return true;
    }
    return false;
  })()`), "a picture");
  await waitFor(() => page.evaluate(
    "__audio.contexts.length === 1 && __audio.contexts[0].state === 'running'"), "running audio");
  await waitFor(() => page.evaluate("__audio.pushes > 30 && __audio.received > 24000"),
    "PCM in the worklet");

  assert.deepEqual(errors, []);
  console.log(`smoke: pass (${url}; picture, running audio, PCM received, opener arguments exact)`);
} finally {
  await chrome?.close();
  if (server && server.exitCode === null && server.signalCode === null) {
    const exited = new Promise(done => server.once("exit", done));
    server.kill("SIGTERM");
    await exited;
  }
  await rm(stubDirectory, { recursive: true, force: true });
}
