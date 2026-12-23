// SPDX-License-Identifier: Apache-2.0
// A fake window.lfHome for the home stories. It answers with names, opaque ids
// and enums only, and deliberately attaches a path to every root and entry so a
// story can prove the page drops it before rendering.
export const HOME_PATH = "/secret/home";

export function listing({ root, breadcrumb, entries, truncated = false }) {
  return {
    ok: true,
    root: { id: root.id, name: root.name, path: `${HOME_PATH}/${root.name}` },
    breadcrumb: breadcrumb.map(crumb => ({
      id: crumb.id,
      name: crumb.name,
      path: `${HOME_PATH}/${crumb.name}`,
    })),
    entries: entries.map(entry => ({
      ...entry,
      path: `${HOME_PATH}/${entry.name}`,
    })),
    truncated,
  };
}

export function createHomeFixture({ roots = [], listings = {}, open = null } = {}) {
  const fixture = {
    roots: roots.map(root => ({ ...root })),
    listings: { ...listings },
    calls: { roots: 0, list: [], addFolder: 0, removeRoot: [], open: [] },
  };

  fixture.bridge = {
    roots: async () => {
      fixture.calls.roots += 1;
      return { roots: fixture.roots.map(root => ({ ...root, path: HOME_PATH })) };
    },
    list: async (rootId, folderId = null) => {
      fixture.calls.list.push({ rootId, folderId });
      const key = `${rootId}:${folderId ?? ""}`;
      const value = fixture.listings[key];
      return value ? structuredClone(value) : { ok: false, reason: "missing" };
    },
    addFolder: async () => {
      fixture.calls.addFolder += 1;
      const root = { id: "r-added", name: "More games" };
      fixture.roots.push(root);
      fixture.listings["r-added:"] = listing({
        root,
        breadcrumb: [root],
        entries: [
          {
            id: "added-game",
            name: "Bubble Bobble",
            kind: "file",
            system: "nes",
            supported: true,
            reason: null,
          },
        ],
      });
      return {
        ok: true,
        added: true,
        roots: fixture.roots.map(item => ({ ...item, path: HOME_PATH })),
      };
    },
    removeRoot: async id => {
      fixture.calls.removeRoot.push(id);
      fixture.roots = fixture.roots.filter(root => root.id !== id);
      return {
        ok: true,
        roots: fixture.roots.map(item => ({ ...item, path: HOME_PATH })),
      };
    },
    open: async id => {
      fixture.calls.open.push(id);
      if (typeof open === "function") return open(id);
      return { ok: true };
    },
  };

  return fixture;
}

export function installHomeBridge(page, fixture) {
  const win = page.document.defaultView;
  win.lfHome = fixture.bridge;
  win.dispatchEvent(new win.CustomEvent("lf:home-refresh"));
}

export function entryById(fixture, id) {
  for (const value of Object.values(fixture.listings)) {
    const found = value.entries?.find(entry => entry.id === id);
    if (found) return found;
  }
  return null;
}
