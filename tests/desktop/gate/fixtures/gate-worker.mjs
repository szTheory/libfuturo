// SPDX-License-Identifier: Apache-2.0
// Gate-owned module worker. It is served at app://libfuturo/__gate/worker.mjs
// through the same protocol handler as the shipped worker, so it receives the
// same CSP response header and its own policy container. Its only job is to
// report whether eval is refused in this worker's context.
try {
  new Function("return 1");
  self.postMessage({ allowed: true, error: null });
} catch (error) {
  self.postMessage({ allowed: false, error: (error && error.name) || "Error" });
}
