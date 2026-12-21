// SPDX-License-Identifier: Apache-2.0
// Negative control: build the worker URL from the module's own location. The
// IIFE bundle replaces import.meta with an empty object, so the base is
// undefined and the recorded URL is not the manifest's digest name.
import { createPlayer } from "../../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "../fake-dom.mjs";

const WORKER_HOST = "data:text/javascript,export function createWorkerHost(options){globalThis.__recorded={workerUrl:options.workerUrl,wasm:options.init.systems};return{ready:new Promise(()=>{}),terminate(){},close(){},load(){},flush(){},input(){}}}";
const CORE_PROTOCOL = "data:text/javascript,export const PROTOCOL_VERSION='libfuturo-host-v3';";

export async function probe(files) {
  // import.meta.url is undefined after bundling; record what that produces
  // instead of throwing, so the test can assert the mismatch.
  let worker;
  try {
    worker = new URL("./core-worker.mjs", import.meta.url).href;
  } catch {
    worker = String(import.meta.url);
  }
  globalThis.isSecureContext = true;
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase: "https://example.test/app/",
    files: { ...files, worker, workerHost: WORKER_HOST, coreProtocol: CORE_PROTOCOL },
  });
  player.load(new Uint8Array(16512)).catch(() => {});
  await settle();
  return globalThis.__recorded;
}

globalThis.__probe = probe;
