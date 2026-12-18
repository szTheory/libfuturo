// SPDX-License-Identifier: Apache-2.0
// Small DevTools protocol client for a headless Chrome this process owns.
import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";

export const CHROME =
  process.env.CHROME_BIN ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";

export async function waitFor(check, what, timeoutMs = 20000) {
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    const value = await check();
    if (value) return value;
    if (Date.now() > deadline) throw new Error(`timed out waiting for ${what}`);
    await delay(50);
  }
}

function connect(url) {
  return new Promise((resolve, reject) => {
    const socket = new WebSocket(url);
    const pending = new Map();
    const listeners = [];
    let nextId = 0;
    socket.addEventListener("message", event => {
      const message = JSON.parse(event.data);
      if (message.id === undefined) {
        for (const listener of listeners) listener(message.method, message.params);
        return;
      }
      const call = pending.get(message.id);
      pending.delete(message.id);
      if (message.error) call.reject(new Error(`${call.method}: ${message.error.message}`));
      else call.resolve(message.result);
    });
    socket.addEventListener("error", () => reject(new Error("DevTools socket failed")));
    socket.addEventListener("open", () => resolve({
      send(method, params = {}) {
        const id = ++nextId;
        return new Promise((done, fail) => {
          pending.set(id, { method, resolve: done, reject: fail });
          socket.send(JSON.stringify({ id, method, params }));
        });
      },
      onEvent(listener) { listeners.push(listener); },
      async evaluate(expression) {
        const { result, exceptionDetails } = await this.send("Runtime.evaluate", {
          expression, awaitPromise: true, returnByValue: true,
        });
        if (exceptionDetails) throw new Error(exceptionDetails.text);
        return result.value;
      },
      close() { socket.close(); },
    }));
  });
}

/** Start Chrome with a temporary profile and one page. Headless (no window)
 * unless headed is set, which opens a visible window. */
export async function launchChrome(extraArgs = [], { headed = false } = {}) {
  const profile = await mkdtemp(join(tmpdir(), "libfuturo-chrome-"));
  const child = spawn(CHROME, [
    ...(headed ? [] : ["--headless=new"]),
    "--remote-debugging-port=0", `--user-data-dir=${profile}`,
    "--no-first-run", "--no-default-browser-check", "--use-mock-keychain",
    "--password-store=basic", ...extraArgs, "about:blank",
  ], { stdio: "ignore" });
  let failure = null;
  child.on("error", error => { failure = error; });

  async function stopChrome() {
    if (child.exitCode === null && child.signalCode === null && !failure) {
      const exited = new Promise(done => child.once("exit", done));
      child.kill("SIGTERM");
      await exited;
    }
    await rm(profile, { recursive: true, force: true, maxRetries: 10, retryDelay: 100 });
  }

  try {
    const port = await waitFor(async () => {
      if (failure) throw failure;
      try {
        return (await readFile(join(profile, "DevToolsActivePort"), "utf8")).split("\n")[0];
      } catch {
        return null;
      }
    }, "Chrome DevTools port");
    const target = await waitFor(async () => {
      const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
      return targets.find(entry => entry.type === "page");
    }, "a Chrome page");
    const page = await connect(target.webSocketDebuggerUrl);
    const pages = [page];
    let closed = false;
    return {
      page,
      pid: child.pid,
      // A same-window tab would hide the first page, and the player suspends a
      // hidden tab; one profile still shares IndexedDB and Web Locks with it.
      async newPage(url = "about:blank") {
        const response = await fetch(
          `http://127.0.0.1:${port}/json/new?${encodeURIComponent(url)}`,
          { method: "PUT" });
        if (!response.ok) {
          throw new Error(`Chrome refused a new page (${response.status})`);
        }
        const opened = await response.json();
        const connection = await connect(opened.webSocketDebuggerUrl);
        pages.push(connection);
        return connection;
      },
      async close() {
        if (closed) return;
        closed = true;
        for (const connection of pages) connection.close();
        await stopChrome();
      },
    };
  } catch (error) {
    await stopChrome();
    throw error;
  }
}
