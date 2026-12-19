// SPDX-License-Identifier: Apache-2.0
// The player imports the save rules at load time. A test that uses the fake
// glue folder as assetBase resolves this sibling, so re-export the real module.
export * from "../../../examples/browser-player/saves.mjs";
