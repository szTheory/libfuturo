// SPDX-License-Identifier: Apache-2.0
// The real save rules with a sha256Hex the test can hold open, so two loads can
// overlap between hashing and the save-session decision (CR-02).
export * from "../../examples/browser-player/saves.mjs";
import { sha256Hex as realSha256Hex } from "../../examples/browser-player/saves.mjs";

export async function sha256Hex(bytes) {
  const gate = globalThis.__gateSha256;
  if (gate) await gate(bytes);
  return realSha256Hex(bytes);
}
