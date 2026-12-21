// SPDX-License-Identifier: Apache-2.0
// Negative control: a hard-coded relative worker path. It resolves against the
// page base, so the recorded URL is not the manifest's digest name and would
// 404 in the release folder.
import { createPlayer } from "../../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "../fake-dom.mjs";

const WORKER_HOST = "data:text/javascript,export function createWorkerHost(options){globalThis.__recorded={workerUrl:options.workerUrl,wasm:options.init.systems};return{ready:new Promise(()=>{}),terminate(){},close(){},load(){},flush(){},input(){}}}";
const CORE_PROTOCOL = "data:text/javascript,export const PROTOCOL_VERSION='libfuturo-host-v3';";
const HARD_CODED_WORKER = "./static/core-worker.mjs";

export async function probe(files) {
  globalThis.isSecureContext = true;
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase: "https://example.test/app/",
    files: { ...files, worker: HARD_CODED_WORKER, workerHost: WORKER_HOST, coreProtocol: CORE_PROTOCOL },
  });
  player.load(new Uint8Array(16512)).catch(() => {});
  await settle();
  return globalThis.__recorded;
}

globalThis.__probe = probe;
