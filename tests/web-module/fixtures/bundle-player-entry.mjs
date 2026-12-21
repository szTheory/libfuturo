// SPDX-License-Identifier: Apache-2.0
// The Playstead bundle proof entry. esbuild with no --format emits an IIFE and
// discards exports, so the probe is published on globalThis. The worker and wasm
// URLs are data from `files`; the adapter stub records what the player passed.
import { createPlayer } from "../../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "../fake-dom.mjs";

// A data: URL module exports a stub host, so the real adapter is never
// constructed and the worker never starts.
const WORKER_HOST = "data:text/javascript,export function createWorkerHost(options){globalThis.__recorded={workerUrl:options.workerUrl,wasm:options.init.systems};return{ready:new Promise(()=>{}),terminate(){},close(){},load(){},flush(){},input(){}}}";
const CORE_PROTOCOL = "data:text/javascript,export const PROTOCOL_VERSION='libfuturo-host-v3';";

export async function probe(files) {
  globalThis.isSecureContext = true; // createPlayer refuses an insecure context
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase: "https://example.test/app/",
    files: { ...files, workerHost: WORKER_HOST, coreProtocol: CORE_PROTOCOL },
  });
  // The stub's `ready` never settles; the URLs are recorded synchronously when
  // the player constructs the adapter.
  player.load(new Uint8Array(16512)).catch(() => {});
  await settle();
  return globalThis.__recorded;
}

globalThis.__probe = probe;
