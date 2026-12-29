// SPDX-License-Identifier: Apache-2.0
"use strict";

const fs = require("node:fs/promises");
const path = require("node:path");
const { createHash } = require("node:crypto");
const { gameCopy } = require("./game-copy.cjs");

const SYSTEMS = { nes: "Nintendo - Nintendo Entertainment System", a78: "Atari - 7800", gb: "Nintendo - Game Boy", gbc: "Nintendo - Game Boy Color", sms: "Sega - Master System - Mark III", gg: "Sega - Game Gear", pce: "NEC - PC Engine - TurboGrafx 16", ws: "Bandai - WonderSwan", wsc: "Bandai - WonderSwan Color", md: "Sega - Mega Drive - Genesis" };
const VIDEO_LIMIT = 24 * 1024 * 1024;
const SCREEN_SCRAPER_IDS = { nes: 3, a78: 41, gb: 9, gbc: 10, sms: 2, gg: 21, md: 1, pce: 31, ws: 45, wsc: 46 };
const WEEK = 7 * 86400000;
const LIMIT = 5;
const AGENT = "FuturoPlayer/0.5.0 (https://github.com/szTheory/libfuturo)";

async function download(url, limit, fetcher) {
  const response = await fetcher(url, {
    headers: { "User-Agent": AGENT }, redirect: "error", signal: AbortSignal.timeout(8000),
  });
  if (!response.ok || !response.body) throw new Error("unavailable");
  const chunks = [];
  let size = 0;
  for await (const chunk of response.body) {
    size += chunk.length;
    if (size > limit) throw new Error("too large");
    chunks.push(chunk);
  }
  return Buffer.concat(chunks);
}

// Catalog names are the only titles sent to external services. Original
// filenames, local paths, cartridge bytes and fingerprints stay on disk.
function parseCatalog(text) {
  const games = [];
  for (const block of text.split(/^game \(/m).slice(1)) {
    const name = block.match(/^\s*name "([^"\r\n]+)"/m)?.[1];
    if (!name || name.length > 160 || /[/\\]/.test(name)) continue;
    const hash = block.match(/\bsha1 ([a-f0-9]{40})\b/i)?.[1]?.toLowerCase();
    const title = name.replace(/(?:\s*\([^()]*\))+$/, "");
    games.push({ name, title, hash });
  }
  return games;
}

function matchGame(games, recent) {
  const exact = recent.catalogHash && games.find(game => game.hash === recent.catalogHash);
  if (exact) return exact;
  const normalize = name => name.trim().toLowerCase().replace(/!$/, "").replace(/\s+-\s+/g, " ");
  const name = recent.system === "md"
    ? recent.name.replace(/-(europe|usa|japan)$/i, (_, region) =>
      " (" + ({ europe: "Europe", usa: "USA", japan: "Japan" })[region.toLowerCase()] + ")").replaceAll("-", " ")
    : recent.name;
  const base = name.replace(/(?:\s*\([^()]*\))+$/, "");
  if (/[\[\]]|\((?:Demo|Proto|Beta|Hack|Unl|Aftermarket|Sample)/i.test(recent.name)) return null;
  const matches = games.filter(game => normalize(game.title) === normalize(base)
    && !/\((?:Proto|Beta|Virtual Console|Aftermarket|Unl|Demo|Sample)/i.test(game.name));
  const region = /\((?:Europe|PAL)\)/i.test(name) ? "Europe"
    : /\(Japan\)/i.test(name) ? "Japan" : "USA";
  const preferred = matches.find(game => game.name === recent.name)
    ?? matches.find(game => game.name === game.title + " (" + region + ")")
    ?? matches.find(game => game.name === game.title + " (World)")
    ?? matches.find(game => game.name === game.title);
  if (preferred || !matches.length || matches.some(game => game.name !== matches[0].name)) return preferred;
  // Some catalog entries include a revision, publisher or language list.
  // Only use a sole match when its region agrees with the filename.
  const [only] = matches;
  const declared = name.match(/\((USA|Europe|Japan|PAL|NTSC)\)/i)?.[1]?.toLowerCase();
  if (!declared || declared === "ntsc") return only;
  const expected = declared === "pal" ? "europe" : declared;
  if (only.name.toLowerCase().includes(expected)) return only;
}

function synopsis(info, locale) {
  const entries = info?.synopsis;
  if (!Array.isArray(entries)) return;
  const text = entries.find(entry => entry?.langue === locale)?.text;
  if (typeof text !== "string") return;
  const clean = text.trim().replace(/\s+/g, " ");
  if (clean.length <= 500) return clean;
  const first = clean.slice(0, 499);
  const end = Math.max(first.lastIndexOf(". "), first.lastIndexOf("! "), first.lastIndexOf("? "));
  return end > 0 ? first.slice(0, end + 1) : first.replace(/\s+\S*$/, "") + "…";
}

const ART = { artwork: "Named_Boxarts", titleArt: "Named_Titles", screenshot: "Named_Snaps" };
const MAX_IMAGE = 512 * 1024;

async function artwork(system, name, folder, fetcher, resize) {
  const repo = SYSTEMS[system].replaceAll(" ", "_");
  const key = encodeURIComponent(name.replace(/[&*/:`<>?\\|]/g, "_"));
  const url = "https://raw.githubusercontent.com/libretro-thumbnails/" + repo + "/master/" + folder + "/" + key + ".png";
  const png = await download(url, 2 * 1024 * 1024, fetcher);
  if (png.length < 24 || png.subarray(0, 8).toString("hex") !== "89504e470d0a1a0a") return;
  const width = png.readUInt32BE(16);
  const height = png.readUInt32BE(20);
  if (!width || !height || width > 2048 || height > 2048) return;
  const image = png.length > 380 * 1024
    ? resize?.(png)
    : "data:image/png;base64," + png.toString("base64");
  if (image?.length <= MAX_IMAGE) return image;
}

async function readVideo(file, availabilityOnly = false) {
  let handle;
  try {
    handle = await fs.open(file, "r");
    const info = await handle.stat();
    if (!info.isFile() || info.size < 12 || info.size > VIDEO_LIMIT) return;
    const bytes = Buffer.alloc(availabilityOnly ? 12 : info.size);
    const { bytesRead } = await handle.read(bytes, 0, bytes.length, 0);
    if (bytesRead !== bytes.length) return;
    if (bytes.toString("ascii", 4, 8) === "ftyp" || bytes.readUInt32BE(0) === 0x1a45dfa3) return availabilityOnly ? true : bytes;
  } catch { /* Optional media. */ }
  finally { await handle?.close(); }
}

async function screenInfo(system, game, credentials, fetcher) {
  if (!credentials?.developerId || !credentials.developerPassword || !game.hash) return;
  const params = new URLSearchParams({
    devid: credentials.developerId, devpassword: credentials.developerPassword,
    softname: "FuturoPlayer", systemeid: String(SCREEN_SCRAPER_IDS[system]),
  });
  const endpoint = "https://api.screenscraper.fr/api2/";
  const lookup = new URLSearchParams(params);
  lookup.set("sha1", game.hash);
  lookup.set("output", "json");
  lookup.set("romtype", "rom");
  const data = JSON.parse(await download(endpoint + "jeuInfos.php?" + lookup, 512 * 1024, fetcher));
  const info = data.response?.jeu;
  const gameId = String(info?.id ?? "");
  if (!/^\d{1,12}$/.test(gameId)) return;
  params.set("jeuid", gameId);
  return { info, params };
}

async function fetchVideo(info, fetcher) {
  const { params } = info;
  params.set("media", "video");
  const bytes = await download("https://api.screenscraper.fr/api2/mediaVideoJeu.php?" + params, VIDEO_LIMIT, fetcher);
  if (bytes.toString("ascii", 4, 8) === "ftyp") return bytes;
}

function createMetadata({ directory, language, fetcher = fetch, now = Date.now, resize, mediaDirectory, screenScraper }) {
  const catalogs = new Map();
  const jobs = new Map();
  const results = new Map();
  const screenJobs = new Map();
  const locale = /^[a-z]{2,3}$/.test(language) ? language : "en";

  // Descriptions and video share the same catalog-hash query.
  function getScreenInfo(system, game) {
    const key = system + ":" + game.hash;
    if (!screenJobs.has(key)) {
      const task = screenInfo(system, game, screenScraper, fetcher);
      screenJobs.set(key, task);
      if (screenJobs.size > LIMIT) screenJobs.delete(screenJobs.keys().next().value);
      task.catch(() => screenJobs.delete(key));
    }
    return screenJobs.get(key);
  }

  async function readCache(key) {
    try {
      const file = path.join(directory, key);
      const info = await fs.stat(file);
      if (!info.isFile() || info.size > 6 * 1024 * 1024) return;
      return { bytes: await fs.readFile(file), fresh: now() - info.mtimeMs < WEEK };
    } catch { return undefined; }
  }

  async function writeCache(key, bytes) {
    const file = path.join(directory, key);
    const temporary = file + "." + process.pid + ".tmp";
    try {
      await fs.mkdir(directory, { recursive: true });
      await fs.writeFile(temporary, bytes);
      await fs.rename(temporary, file);
      return true;
    } catch {
      await fs.unlink(temporary).catch(() => {});
      return false;
    }
  }

  async function catalog(system) {
    if (!catalogs.has(system)) {
      const url = "https://raw.githubusercontent.com/libretro/libretro-database/master/metadat/no-intro/"
        + encodeURIComponent(SYSTEMS[system]) + ".dat";
      const task = (async () => {
        const key = system + ".dat";
        const cached = await readCache(key);
        const previous = cached ? parseCatalog(cached.bytes.toString()) : [];
        if (previous.length && cached.fresh) return previous;
        try {
          const bytes = await download(url, 6 * 1024 * 1024, fetcher);
          const games = parseCatalog(bytes.toString());
          if (!games.length) throw new Error("empty catalog");
          await writeCache(key, bytes);
          return games;
        } catch (error) {
          if (!previous.length) throw error;
          return previous;
        }
      })();
      catalogs.set(system, task);
      task.catch(() => catalogs.delete(system));
    }
    return catalogs.get(system);
  }

  async function lookup(recent, publish, mode = "details", matched = null) {
    if (!Object.hasOwn(SYSTEMS, recent.system)) return;
    const editorial = gameCopy(recent, locale);
    if (editorial && (mode === "details" || mode === "cache")) publish({ description: editorial });
    const game = matched ?? matchGame(await catalog(recent.system), recent);
    if (!game) return;
    const key = createHash("sha256").update([recent.system, locale, game.name].join("\0")).digest("hex");
    const filename = key + "-art3.json";
    let cached = await readCache(filename);
    const legacy = !cached;
    if (!cached) cached = await readCache(key + "-art2.json");
    if (!cached) cached = await readCache(key + ".json");
    let result = {};
    try { result = JSON.parse(cached?.bytes ?? "{}"); } catch { /* Repair malformed entries below. */ }
    if (!result || typeof result !== "object" || Array.isArray(result)) result = {};
    // The old cache mixed encyclopedia extracts and artwork. Reuse the images
    // but only surface descriptions from the current provider.
    if (result.source !== "screenscraper" || editorial) {
      delete result.description;
      delete result.source;
    }
    // Earlier caches used the screenshot as the cover when a PNG exceeded
    // the size limit. Keep it for offline use but retry the real cover.
    if (legacy && result.artwork) {
      result.screenshot ??= result.artwork;
      delete result.artwork;
    }
    if (Object.keys(result).length) publish(result);
    if (mode === "cache") return;
    const fresh = cached?.fresh;
    if (mode === "cover" && result.artwork) return "cached";
    if (mode === "preview" && Object.keys(ART).some(field => result[field])) return "cached";
    const updates = [];
    const deliver = fields => {
      Object.assign(result, fields);
      publish(fields);
    };
    const alternate = recent.system === "sms" && recent.catalogHash && game.hash === recent.catalogHash &&
      recent.name === game.name + " (Unl)" ? game.name + " (Unl)" : null;
    const fetchImage = async field => {
      const get = name => artwork(recent.system, name, ART[field], fetcher, resize).catch(() => null);
      return await get(game.name) || (alternate && await get(alternate));
    };
    if (mode !== "details") {
      const fields = mode === "cover" ? ["artwork"] : mode === "recent"
        ? ["artwork", "titleArt", "screenshot"] : ["titleArt", "screenshot", "artwork"];
      for (const field of fields) {
        if (result[field]) return "cached";
        const image = await fetchImage(field);
        if (!image) continue;
        deliver({ [field]: image });
        return await writeCache(filename, JSON.stringify(result)) ? "added" : "missing";
      }
      return "missing";
    }
    for (const field of Object.keys(ART)) {
      if (fresh && result[field]) continue;
      updates.push(fetchImage(field)
        .then(image => { if (image) deliver({ [field]: image }); }));
    }
    if (!editorial && game.hash && screenScraper?.developerId && screenScraper.developerPassword &&
        (!fresh || !result.description)) {
      updates.push(getScreenInfo(recent.system, game).then(data => {
        const description = synopsis(data?.info, locale);
        if (description) deliver({ description, source: "screenscraper" });
      }));
    }
    await Promise.allSettled(updates);
    if (updates.length && Object.keys(result).length) await writeCache(filename, JSON.stringify(result));
  }

  async function previewVideo(recent, publish) {
    const key = recent.contentSha256;
    const cached = await readVideo(path.join(directory, key + ".mp4"));
    if (cached) return publish({ video: cached });
    if (!mediaDirectory && !screenScraper?.developerId) return;
    if (!Object.hasOwn(SYSTEMS, recent.system)) return;
    const games = await catalog(recent.system).catch(() => []);
    const game = matchGame(games, recent);
    if (mediaDirectory) {
      const system = recent.system === "a78" ? "atari7800" : recent.system;
      const folder = path.join(mediaDirectory, system, "videos");
      for (const name of new Set([recent.name, game?.name, game?.title])) {
        if (!name || /[/\\]/.test(name) || name === "." || name === "..") continue;
        for (const extension of [".mp4", ".webm"]) {
          const clip = await readVideo(path.join(folder, name + extension));
          if (clip) return publish({ video: clip });
        }
      }
    }
    if (!game?.hash || !screenScraper?.developerId || !screenScraper.developerPassword) return;
    const marker = key + "-video.json";
    const previous = await readCache(marker);
    if (previous?.fresh) return;
    const info = await getScreenInfo(recent.system, game);
    const video = info && await fetchVideo(info, fetcher);
    if (video) {
      await writeCache(key + ".mp4", video);
      publish({ video });
    } else {
      await writeCache(marker, "{}");
    }
  }

  async function enrichOne(recent, send) {
    const key = recent.contentSha256;
    if (!/^[a-f0-9]{64}$/.test(key)) return;
    const sendFields = fields => send({ id: recent.id, contentSha256: key, ...fields });
    const clip = previewVideo(recent, sendFields);
    const cached = results.get(key);
    if (cached) {
      sendFields(cached);
      if (cached.titleArt && cached.screenshot && cached.artwork && cached.description) {
        await Promise.allSettled([clip]);
        return;
      }
    }
    if (!jobs.has(key)) {
      // The first listener must be present for synchronous editorial copy.
      const listeners = new Set([sendFields]);
      const publish = fields => {
        results.set(key, { ...results.get(key), ...fields });
        if (results.size > 12) results.delete(results.keys().next().value);
        for (const listener of listeners) listener(fields);
      };
      const task = lookup(recent, publish).finally(() => jobs.delete(key));
      jobs.set(key, { task, listeners });
    }
    const job = jobs.get(key);
    job.listeners.add(sendFields);
    await Promise.allSettled([clip, job.task]);
    job.listeners.delete(sendFields);
  }

  async function enrich(entries, send) {
    await Promise.allSettled(entries.map(async (recent, index) => {
      const key = recent.contentSha256;
      if (!/^[a-f0-9]{64}$/.test(key)) return;
      await serial(async () => {
        const personal = await readVideo(path.join(directory, key + ".webm"), true);
        if (personal) send({ id: recent.id, contentSha256: key, personal });
      });
      if (index < LIMIT) await enrichOne(recent, send);
      else await lookup(recent, fields => send({ id: recent.id, contentSha256: key, ...fields }), "cache");
    }));
  }

  // Publish reads in order with writes and deletions so clearing stays final.
  let pending = Promise.resolve();
  function serial(work) {
    const task = pending.then(work);
    pending = task.catch(() => {});
    return task;
  }

  enrich.readClip = key => serial(async () => {
    if (!/^[a-f0-9]{64}$/.test(key)) return;
    return readVideo(path.join(directory, key + ".webm"));
  });

  enrich.storeClip = (key, bytes, startup = false) => serial(async () => {
    if (!/^[a-f0-9]{64}$/.test(key) || !(bytes instanceof Uint8Array) ||
        bytes.byteLength < 12 || bytes.byteLength > VIDEO_LIMIT ||
        Buffer.from(bytes.subarray(0, 4)).readUInt32BE() !== 0x1a45dfa3) return false;
    const file = path.join(directory, key + ".webm");
    const temporary = file + ".tmp";
    try {
      await fs.mkdir(directory, { recursive: true });
      if (startup && await readVideo(file, true)) return false;
      await fs.writeFile(temporary, bytes);
      await fs.rename(temporary, file);
      return true;
    } catch {
      await fs.unlink(temporary).catch(() => {});
      return false;
    }
  });

  enrich.pruneClips = keys => serial(async () => {
    const keep = new Set(keys);
    const files = await fs.readdir(directory).catch(error => {
      if (error.code === "ENOENT") return [];
      throw error;
    });
    for (const file of files) {
      if (/^[a-f0-9]{64}\.webm$/.test(file) && !keep.has(file.slice(0, 64))) {
        await fs.unlink(path.join(directory, file));
      }
    }
  });
  enrich.artwork = async (entry, details = false) => {
    const images = {};
    await lookup(entry, fields => {
      for (const key of Object.keys(ART)) if (fields[key]) images[key] = fields[key];
      if (details && fields.description) {
        images.description = fields.description;
        images.source = fields.source;
      }
    }, details ? "details" : "preview").catch(() => {});
    return images;
  };
  enrich.backfill = async (entries, { covers = false, recents = false } = {}) => {
    const seen = new Set();
    const summary = { scanned: 0, matched: 0, cached: 0, added: 0, missing: 0 };
    for (const entry of entries) {
      summary.scanned++;
      if (!Object.hasOwn(SYSTEMS, entry.system)) continue;
      const game = matchGame(await catalog(entry.system), entry);
      if (!game) continue;
      const key = entry.system + "\0" + game.name;
      if (seen.has(key)) continue;
      seen.add(key);
      summary.matched++;
      const outcome = await lookup(entry, () => {}, recents ? "recent" : covers ? "cover" : "preview", game);
      summary[outcome]++;
    }
    return summary;
  };
  return enrich;
}

module.exports = { createMetadata, parseCatalog, matchGame };
