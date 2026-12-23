import { beforeAll } from "vitest";

// Story tests must never race a transition. The preview decorator reads the
// `animation` parameter per story; this sets the same switch once for the whole
// browser run so a story cannot forget it.
beforeAll(() => {
  document.documentElement.dataset.animations = "off";
});
