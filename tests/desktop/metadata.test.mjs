// SPDX-License-Identifier: Apache-2.0
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { mkdir, mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { createMetadata } from "../../electron/metadata.cjs";

const recent = { id: "one", system: "nes", name: "Example (USA)", contentSha256: "a".repeat(64) };
const catalog = 'game (\n name "Example (USA)"\n)\n';
const cover = Buffer.alloc(500000);
cover.write("89504e470d0a1a0a", "hex");
cover.writeUInt32BE(512, 16);
cover.writeUInt32BE(720, 20);
const resized = "data:image/jpeg;base64,AA==";

async function cache(t) {
  const directory = await mkdtemp(join(tmpdir(), "lf-metadata-"));
  t.after(() => rm(directory, { recursive: true, force: true }));
  await writeFile(join(directory, "nes.dat"), catalog);
  return directory;
}

test("recent games beyond the download limit receive cached covers without a network request", async t => {
  const directory = await cache(t);
  const entries = Array.from({ length: 6 }, (_, index) => ({
    ...recent, id: String(index), contentSha256: String(index).repeat(64),
  }));
  const key = createHash("sha256").update(["nes", "fr", recent.name].join("\0")).digest("hex");
  await writeFile(join(directory, key + "-art3.json"), JSON.stringify({ artwork: resized }));
  const service = createMetadata({
    directory, language: "fr",
    fetcher: async () => { throw new Error("offline"); },
  });
  const covers = [];
  await service(entries, item => { if (item.artwork) covers.push(item.id); });
  assert.deepEqual(covers.sort(), entries.map(item => item.id));
});

test("library backfill deduplicates catalog matches and skips cached previews", async t => {
  const directory = await cache(t);
  const service = createMetadata({
    directory,
    fetcher: async () => new Response(cover.subarray(0, 24)),
  });
  const entries = [recent, { ...recent, name: "Example" }, { ...recent, name: "Unknown" }];
  assert.deepEqual(await service.backfill(entries), {
    scanned: 3, matched: 1, cached: 0, added: 1, missing: 0,
  });
  const offline = createMetadata({ directory, fetcher: async () => { throw new Error("offline"); } });
  assert.deepEqual(await offline.backfill(entries), {
    scanned: 3, matched: 1, cached: 1, added: 0, missing: 0,
  });
  assert.equal((await service.backfill(entries, { covers: true })).added, 1);
  const images = await offline.artwork(recent);
  assert.ok(images.titleArt && images.artwork);
  assert.equal((await offline.backfill(entries, { covers: true })).cached, 1);
});

test("discovery gets one title screen first, then fills in the remaining metadata", async t => {
  const directory = await cache(t);
  const requests = [];
  const service = createMetadata({
    directory, language: "fr",
    fetcher: async url => {
      const request = new URL(url);
      requests.push(request.pathname.split("/").at(-2));
      return new Response(cover.subarray(0, 24));
    },
  });
  const first = await service.artwork(recent);
  assert.deepEqual(Object.keys(first), ["titleArt"]);
  assert.deepEqual(requests, ["Named_Titles"]);
  const offline = createMetadata({ directory, language: "fr", fetcher: async () => { throw new Error("offline"); } });
  assert.deepEqual(await offline.artwork(recent), first);
  const full = await service.artwork(recent, true);
  assert.equal(full.titleArt, first.titleArt);
  assert.ok(full.artwork && full.screenshot);
  assert.equal(full.description, undefined);
  assert.deepEqual(requests, ["Named_Titles", "Named_Boxarts", "Named_Snaps"]);
});

test("a missing title falls back to the screenshot without waiting for a cover", async t => {
  const directory = await cache(t);
  const requests = [];
  const service = createMetadata({
    directory,
    fetcher: async url => {
      requests.push(new URL(url).pathname.split("/").at(-2));
      return url.includes("Named_Snaps") ? new Response(cover.subarray(0, 24)) : new Response(null, { status: 404 });
    },
  });
  assert.deepEqual(Object.keys(await service.artwork(recent)), ["screenshot"]);
  assert.deepEqual(requests, ["Named_Titles", "Named_Snaps"]);
});

test("legacy screenshots do not mask a large cover and cached results survive offline", async t => {
  const directory = await cache(t);
  const key = createHash("sha256").update(["nes", "fr", recent.name].join("\0")).digest("hex");
  const screenshot = "data:image/png;base64,AA==";
  await writeFile(join(directory, key + "-art2.json"), JSON.stringify({ artwork: screenshot, description: "Exemple" }));
  const results = [];
  const service = createMetadata({
    directory, language: "fr",
    fetcher: async url => new Response(url.includes("Named_Boxarts") ? cover : "", { status: url.includes("Named_Boxarts") ? 200 : 404 }),
    resize: bytes => { assert.deepEqual(bytes, cover); return resized; },
  });
  await service([recent], item => results.push(item));
  assert.equal(results[0].screenshot, screenshot);
  assert.equal(results[0].description, undefined);
  assert.equal(results.at(-1).artwork, resized);
  const offline = createMetadata({ directory, language: "fr", fetcher: async () => { throw new Error("offline"); } });
  const cached = [];
  await offline([recent], item => cached.push(item));
  assert.equal(cached[0].artwork, resized);
  assert.equal(cached[0].description, undefined);
});

test("editorial descriptions work offline across regions, independently of cached artwork", async t => {
  const directory = await cache(t);
  const entry = { ...recent, name: "Test Title (Europe) (Rev A)" };
  const copyFile = join(directory, "game-copy.json");
  await writeFile(copyFile, JSON.stringify({ [recent.system]: { "test title": ["Texte de test.", "Test text."] } }));
  process.env.FUTUROPLAYER_GAME_COPY = copyFile;
  t.after(() => { delete process.env.FUTUROPLAYER_GAME_COPY; });
  const service = createMetadata({ directory, language: "fr", fetcher: async () => { throw new Error("offline"); } });
  const fields = [];
  await service([entry], item => fields.push(item));
  assert.equal(fields[0].description, "Texte de test.");
  assert.equal(fields[0].source, undefined);
  assert.equal((await service.artwork(entry, true)).description, fields[0].description);
});

test("a failed clip write cannot overwrite a previous preview", async t => {
  const directory = await cache(t);
  const service = createMetadata({ directory, language: "fr", fetcher: async () => { throw new Error("offline"); } });
  const bytes = Uint8Array.of(26, 69, 223, 163, 1, 2, 3, 4, 5, 6, 7, 8);
  assert.equal(await service.storeClip("../clip", bytes), false);
  assert.equal(await service.storeClip(recent.contentSha256, bytes), true);
  assert.equal(await service.storeClip(recent.contentSha256, Uint8Array.of(26, 69, 223, 163, 2, 2, 3, 4, 5, 6, 7, 8), true), false);
  const results = [];
  await service([recent], item => results.push(item));
  assert.equal(results[0].personal, true);
  assert.deepEqual(await service.readClip(recent.contentSha256), Buffer.from(bytes));
  assert.equal(await service.readClip("../clip"), undefined);
  const updated = new Uint8Array(1024 * 1024 + 1);
  updated.set(bytes);
  updated[4] = 9;
  assert.equal(await service.storeClip(recent.contentSha256, updated), true);
  const next = [];
  await service([recent], item => next.push(item));
  assert.equal(next[0].personal, true);
  assert.deepEqual(await service.readClip(recent.contentSha256), Buffer.from(updated));
  await service.pruneClips([]);
  const cleared = [];
  await service([recent], item => cleared.push(item));
  assert.equal(cleared.some(item => item.personal), false);
});

test("an ES-DE video and personal clip remain independently available", async t => {
  const directory = await cache(t);
  const folder = join(directory, "nes", "videos");
  await mkdir(folder, { recursive: true });
  const video = Buffer.from("0000ftypisom");
  await writeFile(join(folder, "Example (USA).mp4"), video);
  const service = createMetadata({ directory, mediaDirectory: directory, fetcher: async () => { throw new Error("offline"); } });
  await service.storeClip(recent.contentSha256, Uint8Array.of(26, 69, 223, 163, 1, 2, 3, 4, 5, 6, 7, 8));
  const clips = [];
  await service([recent], item => { if (item.video || item.personal) clips.push(item); });
  assert.ok(clips.some(item => item.personal));
  assert.deepEqual(clips.find(item => item.video).video, video);
});

test("ScreenScraper uses the matched catalog hash and caches the returned MP4", async t => {
  const directory = await cache(t);
  const hash = "b".repeat(40);
  await writeFile(join(directory, "nes.dat"), catalog.replace("\n)\n", "\n sha1 " + hash + "\n)\n"));
  const video = Buffer.from("0000ftypisom");
  let lookups = 0;
  const options = {
    directory, language: "fr", screenScraper: { developerId: "fixture", developerPassword: "fixture" },
    fetcher: async url => {
      const request = new URL(url);
      if (request.pathname.endsWith("jeuInfos.php")) {
        assert.equal(request.searchParams.get("sha1"), hash);
        lookups++;
        return Response.json({ response: { jeu: { id: 123, synopsis: [
          { langue: "en", text: "Jump over the pit." },
          { langue: "fr", text: "Sautez par-dessus le gouffre." },
        ] } } });
      }
      if (request.pathname.endsWith("mediaVideoJeu.php")) {
        assert.equal(request.searchParams.get("jeuid"), "123");
        return new Response(video);
      }
      throw new Error("offline");
    },
  };
  const clips = [];
  const descriptions = [];
  const receive = item => {
    if (item.video) clips.push(item.video);
    if (item.description) descriptions.push(item.description);
  };
  await createMetadata(options)([recent], receive);
  await createMetadata({ directory, language: "fr", fetcher: async () => { throw new Error("offline"); } })([recent], receive);
  assert.equal(lookups, 1);
  assert.deepEqual(descriptions, ["Sautez par-dessus le gouffre.", "Sautez par-dessus le gouffre."]);
  assert.deepEqual(clips, [video, video]);
});
