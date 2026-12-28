// SPDX-License-Identifier: Apache-2.0
// `fp run`: drives any built LibFuturo web module headlessly through the
// shipped in-process host and prints one JSON report. Node built-ins only.
// Usage and report format: docs/fp-run.md.
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { parseArgs } from "node:util";
import { deflateSync } from "node:zlib";

import * as protocol from "../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../examples/browser-player/in-process-host.mjs";

export const EXIT = Object.freeze({ pass: 0, mismatch: 1, usage: 2, refused: 3, failed: 4 });

const USAGE = `Usage: fp run --module PATH.mjs --content PATH [options]

  --frames N             frames to run (default 60)
  --input FILE           input script, text or JSON (docs/fp-run.md)
  --system NAME          borrow a registered system's limits, profile and button names
  --region ntsc|pal      which profile to use (default ntsc)
  --buttons LIST         button names, for example a=1,b=2,start=8
  --profile ID --config ID   runtime profile and configuration (give both)
  --audio-rate HZ        require this audio rate (default: accept the module's)
  --max-content BYTES    content size cap (default 67108864)
  --max-media BYTES      battery save size cap (default 8388608)
  --reset-bits MASK      bits that the "reset" button name holds
  --frame-hashes         include per-frame video hashes in the report
  --screenshot LIST      frame numbers to save as PNG, for example 0,59
  --out DIR              directory for screenshots (default .)
  --wav FILE             write the run's audio as a WAV file
  --save-in FILE         import a battery save before the first frame
  --save-out FILE        write the battery save after the last frame
  --state-at N           frame for the save state round trip (default frames/2)
  --no-state             skip the save state round trip
  --repeat N             run N times and require identical results (default 1)
  --expect FILE          compare with a saved report

Exit codes: 0 pass, 1 mismatch, 2 usage, 3 load refused, 4 runtime failure.`;

const STATUS_NAMES = [
  "LF_OK", "LF_INVALID_ARGUMENT", "LF_UNSUPPORTED", "LF_LIMIT_EXCEEDED",
  "LF_BUFFER_TOO_SMALL", "LF_RESOURCE_EXHAUSTED",
];
const REQUIRED_EXPORTS = [
  "_malloc", "_free", "HEAPU8", "HEAP16", "UTF8ToString", "stringToUTF8",
  "lengthBytesUTF8", "_lfweb_create", "_lfweb_load", "_lfweb_advance",
  "_lfweb_destroy", "_lfweb_video", "_lfweb_audio", "_lfweb_width",
  "_lfweb_height", "_lfweb_fps_num", "_lfweb_fps_den", "_lfweb_par_num",
  "_lfweb_par_den", "_lfweb_audio_rate",
];

class Stop extends Error {
  constructor(result, message) {
    super(message);
    this.result = result;
  }
}
const usage = message => new Stop("usage", message);
const refused = message => new Stop("refused", message);
const failed = message => new Stop("failed", message);

const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

function integer(text, name, min, max = Number.MAX_SAFE_INTEGER) {
  const value = Number(text);
  if (String(text).trim() === "" || !Number.isInteger(value) || value < min || value > max) {
    throw usage(`${name} needs a whole number from ${min} to ${max}, got "${text}"`);
  }
  return value;
}

function readInput(path, name) {
  try {
    return readFileSync(path);
  } catch (error) {
    throw usage(`cannot read ${name}: ${error.code ?? error.message}`);
  }
}

function writeOutput(path, bytes) {
  try {
    mkdirSync(dirname(resolve(path)), { recursive: true });
    writeFileSync(path, bytes);
  } catch (error) {
    throw usage(`cannot write ${path}: ${error.code ?? error.message}`);
  }
}

// Text: one "FRAME buttons" or "FIRST-LAST buttons" per line, buttons joined by
// "+". JSON: [{"from":0,"to":9,"buttons":["a"]}]. Overlaps are OR-ed.
export function parseScript(text, names, frames) {
  const held = new Uint32Array(frames);
  const bitsOf = (token, where) => {
    if (typeof token === "number" || /^(0x[0-9a-f]+|\d+)$/i.test(token)) {
      const value = Number(token);
      if (Number.isInteger(value) && value >= 0 && value <= 0xffffffff) return value;
    } else if (token === "none" || token === "-") {
      return 0;
    } else if (Object.hasOwn(names, token)) {
      return names[token];
    }
    throw usage(`${where}: unknown button "${token}" (use a number, --system or --buttons)`);
  };
  const hold = (from, to, tokens, where) => {
    if (!Number.isInteger(from) || !Number.isInteger(to) || from < 0 || to < from) {
      throw usage(`${where}: bad frame range`);
    }
    if (to >= frames) throw usage(`${where}: frame ${to} is beyond --frames ${frames}`);
    const bits = tokens.reduce((all, token) => (all | bitsOf(token, where)) >>> 0, 0);
    for (let frame = from; frame <= to; frame += 1) held[frame] = (held[frame] | bits) >>> 0;
  };
  if (/^\s*[[{]/.test(text)) {
    let entries;
    try {
      entries = JSON.parse(text);
    } catch (error) {
      throw usage(`input script: ${error.message}`);
    }
    if (!Array.isArray(entries)) throw usage("input script: JSON must be an array");
    entries.forEach((entry, index) => {
      const where = `input entry ${index}`;
      if (!entry || !("buttons" in entry)) throw usage(`${where}: needs from and buttons`);
      hold(entry.from, entry.to ?? entry.from, [entry.buttons].flat(), where);
    });
    return held;
  }
  text.split("\n").forEach((line, index) => {
    const body = line.replace(/#.*/, "").trim();
    if (!body) return;
    const where = `input line ${index + 1}`;
    const match = /^(\d+)(?:-(\d+))?\s+(\S+)$/.exec(body);
    if (!match) throw usage(`${where}: expected "FRAME[-FRAME] button+button"`);
    hold(Number(match[1]), Number(match[2] ?? match[1]), match[3].split("+"), where);
  });
  return held;
}

const CRC_TABLE = Array.from({ length: 256 }, (_unused, index) => {
  let value = index;
  for (let bit = 0; bit < 8; bit += 1) value = value & 1 ? 0xedb88320 ^ (value >>> 1) : value >>> 1;
  return value >>> 0;
});

function pngChunk(type, data) {
  const body = Buffer.concat([Buffer.from(type, "latin1"), data]);
  let crc = 0xffffffff;
  for (const byte of body) crc = CRC_TABLE[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  const out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length, 0);
  body.copy(out, 4);
  out.writeUInt32BE((crc ^ 0xffffffff) >>> 0, out.length - 4);
  return out;
}

export function encodePng(width, height, rgba) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header.set([8, 6, 0, 0, 0], 8); // 8-bit RGBA
  const rows = Buffer.alloc((width * 4 + 1) * height); // filter byte 0 per row
  for (let y = 0; y < height; y += 1) {
    rows.set(rgba.subarray(y * width * 4, (y + 1) * width * 4), y * (width * 4 + 1) + 1);
  }
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    pngChunk("IHDR", header),
    pngChunk("IDAT", deflateSync(rows)),
    pngChunk("IEND", Buffer.alloc(0)),
  ]);
}

export function encodeWav(rate, chunks) {
  const bytes = chunks.reduce((sum, chunk) => sum + chunk.byteLength, 0);
  const header = Buffer.alloc(44);
  header.write("RIFF", 0);
  header.writeUInt32LE(36 + bytes, 4);
  header.write("WAVEfmt ", 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(rate, 24);
  header.writeUInt32LE(rate * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write("data", 36);
  header.writeUInt32LE(bytes, 40);
  return Buffer.concat([header, ...chunks]);
}

// S16 little-endian whatever the machine running the harness is.
function sampleBytes(samples) {
  const out = Buffer.alloc(samples.length * 2);
  samples.forEach((sample, index) => out.writeInt16LE(sample, index * 2));
  return out;
}

// One fresh host and one fresh module instance, loaded and ready for frame 0.
async function openMachine(setup) {
  const probe = {};
  const events = [];
  const host = createInProcessHost({
    // Exactly one advance per tick, so results never depend on the wall clock.
    createPacer: () => ({ framesDue: () => 1, nextDeadline: () => 0, reset() {} }),
    protocol,
    loadGlue: async () => {
      try {
        const { default: create } = await import(pathToFileURL(setup.modulePath).href);
        if (typeof create !== "function") throw new Error("no default factory export");
        const toStderr = line => process.stderr.write(`${line}\n`);
        const module = await create({ print: toStderr, printErr: toStderr });
        const missing = REQUIRED_EXPORTS.filter(name => module[name] === undefined);
        if (missing.length) throw new Error(`missing exports: ${missing.join(", ")}`);
        for (const [name, key] of [["_lfweb_create", "createStatus"], ["_lfweb_load", "loadStatus"]]) {
          const call = module[name];
          module[name] = (...args) => (probe[key] = call(...args));
        }
        probe.module = module;
        return module;
      } catch (error) {
        probe.error = error.message;
        throw error;
      }
    },
    onEvent: event => events.push(event),
  });
  const system = {
    ...setup.descriptor,
    // The host checks this after create; without --audio-rate, accept the module's.
    get audioRate() {
      return setup.audioRate ?? probe.module._lfweb_audio_rate();
    },
  };
  const reply = await host.load(setup.content, {
    system, region: setup.region, attached: false, ready: Promise.resolve(),
  });
  if (!reply.ok) {
    host.close();
    const status = value => `${STATUS_NAMES[value] ?? "status"} (${value})`;
    if (probe.error) throw refused(`not a loadable libfuturo web module: ${probe.error}`);
    if (probe.createStatus) {
      throw refused(`the module refused its profile and configuration: ${status(probe.createStatus)}; `
        + "check --profile and --config");
    }
    if (probe.loadStatus) throw refused(`the module refused the content: ${status(probe.loadStatus)}`);
    const actual = probe.module?._lfweb_audio_rate();
    if (probe.createStatus === 0 && setup.audioRate !== null && actual !== setup.audioRate) {
      throw refused(`audio rate mismatch: the module runs at ${actual} Hz, expected ${setup.audioRate} Hz`);
    }
    throw refused(`load failed: ${reply.code} (${reply.detail})`);
  }
  if (setup.saveIn) {
    const imported = host.importMedia(setup.saveIn);
    if (!imported.ok) {
      host.close();
      throw refused(`the battery save was refused: ${imported.detail ?? imported.code}`);
    }
  }
  return { host, events, reply, audioRate: probe.module._lfweb_audio_rate() };
}

// Runs frames [from, to) and returns one video and one audio digest per frame.
function runFrames(machine, setup, from, to, onFrame) {
  const video = [];
  const audio = [];
  for (let frame = from; frame < to; frame += 1) {
    machine.events.length = 0;
    machine.host.tick({ nowMs: frame, buttons: setup.held[frame], audio: true });
    if (machine.events.some(event => event.type === "stopped")) {
      throw failed(`the core halted or trapped at frame ${frame}`);
    }
    const picture = machine.events.find(event => event.type === "frame");
    if (!picture) throw failed(`no picture at frame ${frame}`);
    const samples = machine.events.filter(event => event.type === "audio").map(event => event.samples);
    const sound = Buffer.concat(samples.map(sampleBytes));
    video.push(sha256(picture.pixels));
    audio.push(sha256(sound));
    onFrame?.(frame, picture, sound);
  }
  return { video, audio };
}

function copyBattery(machine) {
  const copied = machine.host.copyMedia();
  if (copied.ok) return copied;
  if (copied.code === "unsupported") return null;
  throw failed(`battery copy failed: ${copied.code} (status ${copied.status})`);
}

async function fullRun(setup, collect) {
  const machine = await openMachine(setup);
  try {
    const audioHash = createHash("sha256");
    const stats = { samples: 0, nonZeroSamples: 0, peak: 0 };
    let squares = 0;
    const chunks = [];
    const shots = new Map();
    const digests = runFrames(machine, setup, 0, setup.frames, (frame, picture, sound) => {
      audioHash.update(sound);
      for (let at = 0; at < sound.length; at += 2) {
        const sample = sound.readInt16LE(at);
        stats.samples += 1;
        if (sample !== 0) stats.nonZeroSamples += 1;
        stats.peak = Math.max(stats.peak, Math.abs(sample));
        squares += sample * sample;
      }
      if (collect && setup.wav) chunks.push(sound);
      if (collect && setup.screenshots.includes(frame)) {
        shots.set(frame, encodePng(picture.width, picture.height, picture.pixels));
      }
    });
    stats.rms = stats.samples ? Number(Math.sqrt(squares / stats.samples).toFixed(3)) : 0;
    stats.silent = stats.nonZeroSamples === 0;
    return {
      ...digests,
      reply: machine.reply,
      audioRate: machine.audioRate,
      videoHash: sha256(digests.video.join("\n")),
      audioHash: audioHash.digest("hex"),
      stats, chunks, shots,
      battery: copyBattery(machine),
    };
  } finally {
    machine.host.close();
  }
}

// Exports are only useful if a fresh instance accepts them and returns the same bytes.
async function batteryReport(setup, battery) {
  if (!battery) return { status: "unsupported" };
  const report = {
    status: "pass", bytes: battery.extent, identity: battery.identity, hash: sha256(battery.bytes),
  };
  if (battery.extent > setup.maxMedia) {
    return { ...report, status: "fail", detail: "larger than --max-media" };
  }
  const machine = await openMachine({ ...setup, saveIn: null });
  try {
    const imported = machine.host.importMedia(battery.bytes);
    if (!imported.ok) return { ...report, status: "fail", detail: "a fresh instance refused the export" };
    const again = copyBattery(machine);
    if (!again || !Buffer.from(again.bytes).equals(Buffer.from(battery.bytes))) {
      return { ...report, status: "fail", detail: "the bytes changed after import and export" };
    }
    return report;
  } finally {
    machine.host.close();
  }
}

const firstDifference = (left, right) => {
  for (let index = 0; index < Math.max(left.length, right.length); index += 1) {
    if (left[index] !== right[index]) return index;
  }
  return -1;
};

// Capture on one instance, restore on a fresh one and replay the rest of the run.
async function stateReport(setup, baseline) {
  if (setup.stateAt === null) return { status: "skipped" };
  const at = setup.stateAt;
  const source = await openMachine(setup);
  let snapshot;
  try {
    runFrames(source, setup, 0, at);
    snapshot = source.host.captureSnapshot();
    if (!snapshot.ok) {
      if (snapshot.code === "unsupported") return { status: "unsupported" };
      return { status: "fail", frame: at, detail: `capture: ${snapshot.code} (status ${snapshot.status})` };
    }
    const after = runFrames(source, setup, at, setup.frames);
    const moved = firstDifference(after.video, baseline.video.slice(at));
    if (moved >= 0) return { status: "fail", frame: at + moved, detail: "capturing changed the picture" };
  } finally {
    source.host.close();
  }
  const report = { status: "pass", frame: at, bytes: snapshot.extent };
  const target = await openMachine(setup);
  try {
    const restored = target.host.restoreSnapshot(snapshot.bytes);
    if (restored.code === "unsupported") return { status: "unsupported" };
    if (!restored.ok) return { ...report, status: "fail", detail: "restore refused" };
    const replay = runFrames(target, setup, at, setup.frames);
    for (const kind of ["video", "audio"]) {
      const moved = firstDifference(replay[kind], baseline[kind].slice(at));
      if (moved >= 0) {
        return { ...report, status: "fail", detail: `${kind} differs after restore at frame ${at + moved}` };
      }
    }
    return report;
  } finally {
    target.host.close();
  }
}

function compareExpected(expected, report, videoFrames) {
  const checks = [
    ["content.sha256", expected.content?.sha256, report.content.sha256],
    ["video.hash", expected.video?.hash, report.video.hash],
    ["audio.hash", expected.audio?.hash, report.audio.hash],
    ["battery.hash", expected.battery?.hash, report.battery.hash ?? null],
  ].filter(([, want]) => want !== undefined);
  const mismatches = checks.filter(([, want, got]) => want !== got)
    .map(([field, want, got]) => ({ field, expected: want, actual: got }));
  let compared = checks.filter(([field]) => field !== "content.sha256").length;
  const frames = expected.video?.frames;
  if (frames !== undefined) {
    compared += 1;
    if (!Array.isArray(frames)) throw usage("--expect: video.frames must be an array");
    const at = firstDifference(videoFrames, frames);
    if (at >= 0) {
      mismatches.push({
        field: "video.frames", frame: at,
        expected: frames[at] ?? null, actual: videoFrames[at] ?? null,
      });
    }
  }
  // A file with nothing to compare must not pass.
  if (!compared) throw usage("--expect has no video, audio or battery hash");
  return { compared, mismatches };
}

async function buildSetup(values) {
  if (!values.module || !values.content) throw usage("--module and --content are required");
  let registered = null;
  if (values.system) {
    const { SYSTEMS } = await import("../examples/browser-player/libfuturo-player.mjs");
    if (!Object.hasOwn(SYSTEMS, values.system)) {
      throw usage(`unknown --system; registered: ${Object.keys(SYSTEMS).join(", ")}`);
    }
    registered = SYSTEMS[values.system];
  }
  const frames = integer(values.frames ?? "60", "--frames", 1, 1_000_000);
  const region = values.region ?? "ntsc";
  if (!!values.profile !== !!values.config) throw usage("give --profile and --config together");
  const profiles = values.profile
    ? { [region]: { profile: values.profile, play: values.config } }
    : registered?.profiles;
  if (profiles && !profiles[region]) throw usage(`no profile for --region ${region}`);
  const audioRate = values["audio-rate"] !== undefined
    ? integer(values["audio-rate"], "--audio-rate", 1) : registered?.audioRate ?? null;
  const maxContent = values["max-content"] !== undefined
    ? integer(values["max-content"], "--max-content", 1) : registered?.maxBytes ?? 64 * 1024 * 1024;
  const maxMedia = values["max-media"] !== undefined
    ? integer(values["max-media"], "--max-media", 0) : registered?.mediaMaxBytes ?? 8 * 1024 * 1024;

  const names = { ...registered?.bits };
  for (const pair of values.buttons?.split(",") ?? []) {
    const [name, mask, extra] = pair.split("=");
    if (!name || mask === undefined || extra !== undefined) throw usage("--buttons needs name=mask,...");
    names[name] = integer(mask, `--buttons ${name}`, 0, 0xffffffff);
  }
  const resetBits = values["reset-bits"] !== undefined
    ? integer(values["reset-bits"], "--reset-bits", 1, 0xffffffff) : registered?.resetBits;
  if (resetBits) names.reset = resetBits >>> 0;

  const modulePath = resolve(values.module);
  let moduleBytes;
  try {
    moduleBytes = readFileSync(modulePath);
  } catch (error) {
    throw usage(`cannot read --module: ${error.code ?? error.message}`);
  }
  let size;
  try {
    size = statSync(values.content).size;
  } catch (error) {
    throw usage(`cannot read --content: ${error.code ?? error.message}`);
  }
  if (size > maxContent) throw refused(`content is ${size} bytes, over the ${maxContent} byte limit`);
  const content = new Uint8Array(readInput(values.content, "--content"));
  if (!content.length) throw refused("the content file is empty");

  const held = values.input
    ? parseScript(readInput(values.input, "--input").toString("utf8"), names, frames)
    : new Uint32Array(frames);
  const screenshots = values.screenshot
    ? values.screenshot.split(",").map(text => integer(text, "--screenshot", 0, frames - 1)) : [];
  let stateAt = null;
  if (!values["no-state"]) {
    stateAt = values["state-at"] !== undefined
      ? integer(values["state-at"], "--state-at", 0, frames - 1) : Math.floor(frames / 2);
  }
  let expected = null;
  if (values.expect) {
    try {
      expected = JSON.parse(readInput(values.expect, "--expect").toString("utf8"));
    } catch (error) {
      if (error instanceof Stop) throw error;
      throw usage(`--expect is not JSON: ${error.message}`);
    }
    if (!expected || typeof expected !== "object") throw usage("--expect must be a JSON object");
  }
  return {
    modulePath,
    moduleSha256: sha256(moduleBytes),
    content, frames, region, held, screenshots, stateAt, expected, audioRate, maxMedia,
    repeat: integer(values.repeat ?? "1", "--repeat", 1, 1000),
    saveIn: values["save-in"] ? new Uint8Array(readInput(values["save-in"], "--save-in")) : null,
    saveOut: values["save-out"],
    wav: values.wav,
    out: values.out ?? ".",
    frameHashes: values["frame-hashes"],
    descriptor: {
      // Never "nes": the host treats that name specially.
      name: "candidate", profiles, maxBytes: maxContent, mediaMaxBytes: maxMedia,
    },
  };
}

async function execute(setup) {
  const first = await fullRun(setup, true);
  let difference = null;
  for (let run = 2; run <= setup.repeat && !difference; run += 1) {
    const next = await fullRun(setup, false);
    for (const kind of ["video", "audio"]) {
      const frame = firstDifference(next[kind], first[kind]);
      if (frame >= 0) {
        difference = { run, kind, frame };
        break;
      }
    }
    const battery = value => (value ? sha256(value.bytes) : null);
    if (!difference && battery(next.battery) !== battery(first.battery)) {
      difference = { run, kind: "battery" };
    }
  }
  const { geometry, fps, provenance } = first.reply;
  const report = {
    tool: "fp run",
    reportVersion: 1,
    ok: true,
    result: "pass",
    module: { sha256: setup.moduleSha256 },
    content: { bytes: setup.content.length, sha256: sha256(setup.content) },
    core: provenance,
    geometry, fps,
    audioRate: first.audioRate,
    frames: setup.frames,
    video: { hash: first.videoHash, ...(setup.frameHashes && { frames: first.video }) },
    audio: { hash: first.audioHash, ...first.stats },
    battery: await batteryReport(setup, first.battery),
    state: await stateReport(setup, first),
    determinism: setup.repeat === 1
      ? { runs: 1, status: "not checked" }
      : { runs: setup.repeat, status: difference ? "fail" : "pass", ...(difference && { difference }) },
    files: {},
  };
  if (setup.expected) report.expect = compareExpected(setup.expected, report, first.video);

  if (first.shots.size) {
    report.files.screenshots = [...first.shots].map(([frame, png]) => {
      const path = join(setup.out, `frame-${frame}.png`);
      writeOutput(path, png);
      return path;
    });
  }
  if (setup.wav) {
    writeOutput(setup.wav, encodeWav(first.audioRate, first.chunks));
    report.files.wav = setup.wav;
  }
  if (setup.saveOut && first.battery) {
    writeOutput(setup.saveOut, first.battery.bytes);
    report.files.save = setup.saveOut;
  }

  if (report.battery.status === "fail" || report.state.status === "fail"
      || report.determinism.status === "fail" || report.expect?.mismatches.length) {
    report.ok = false;
    report.result = "mismatch";
  }
  return report;
}

// Prints exactly one JSON object on stdout and returns the exit code.
export async function main(args) {
  if (args.includes("--help") || args.includes("-h")) {
    console.log(USAGE);
    return EXIT.pass;
  }
  let report;
  try {
    const text = { type: "string" };
    const flag = { type: "boolean" };
    let values;
    try {
      ({ values } = parseArgs({
        args,
        strict: true,
        allowPositionals: false,
        options: {
          module: text, content: text, frames: text, input: text, system: text, region: text,
          buttons: text, profile: text, config: text, "audio-rate": text, "max-content": text,
          "max-media": text, "reset-bits": text, "frame-hashes": flag, screenshot: text,
          out: text, wav: text, "save-in": text, "save-out": text, "state-at": text,
          "no-state": flag, repeat: text, expect: text,
        },
      }));
    } catch (error) {
      throw usage(error.message);
    }
    report = await execute(await buildSetup(values));
  } catch (error) {
    const result = error instanceof Stop ? error.result : "failed";
    report = { tool: "fp run", reportVersion: 1, ok: false, result, error: error.message };
    console.error(error.message);
    if (result === "usage") console.error(USAGE);
  }
  console.log(JSON.stringify(report, null, 2));
  return EXIT[report.result];
}
