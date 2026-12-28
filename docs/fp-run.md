# `fp run`: test a web module headlessly

`fp run` loads a built LibFuturo web module in Node, feeds it content and scripted input for a fixed number of frames, and prints one JSON report. It uses the same in-process host as the player (`examples/browser-player/in-process-host.mjs`). The system does not need to be registered with the player.

```sh
node /path/to/libfuturo/scripts/fp run --module ./out/libfuturo-mycore.mjs --content ./test-content.bin
```

It needs a current Node release and no installed packages. Run it from any directory: paths are relative to the current one. `scripts/fp run --help` lists every option.

## What you need first

A web module is an Emscripten ES module (`.mjs` with its `.wasm` beside it) that exports the `lfweb_*` functions of [`bridge.c`](../examples/browser-player/bridge.c). **A libretro core is not one.** Your core needs a LibFuturo adapter (the `lf_*` interface in `include/libfuturo/`), compiled together with the bridge:

```
your core + your lf_* adapter + bridge.c  --emcc-->  libfuturo-mycore.mjs/.wasm  -->  fp run
```

`scripts/build-web-*.sh` show working `emcc` command lines. Keep these flags: `-sENVIRONMENT=web,node -sMODULARIZE=1 -sEXPORT_ES6=1`, plus the same exported runtime methods. Those scripts build pinned core revisions, so copy the command for your candidate rather than running them. Define `LFWEB_PROFILE_ID`, `LFWEB_CONFIGURATION_ID` and `LFWEB_CORE_VERSION`.

The shipped bridge accepts indexed 8-bit or RGB24 video, S16 mono or stereo audio (stereo is averaged to mono), battery saves up to 48 KiB and snapshots up to 8 MiB. Indexed video is coloured with the bridge's own palettes, so a new core that emits indices will show wrong colours; emit RGB24.

## Options the player would otherwise supply

| Option | Default | Notes |
| --- | --- | --- |
| `--audio-rate HZ` | whatever the module reports | Set it to make another rate a refusal. The player registers 48000. |
| `--max-content BYTES` | 67108864 | Larger content is refused before loading. |
| `--max-media BYTES` | 8388608 | A larger battery save fails the battery check. |
| `--profile ID --config ID` | the module's compiled defaults | Give both. |
| `--reset-bits MASK` | none | Adds a `reset` button name for input scripts. |
| `--buttons a=1,b=2` | none | Names your input bits. |
| `--system NAME` | none | Borrows a registered system's limits, profile, rate and button names. Explicit options win. `--region pal` picks its PAL profile. |

## Input scripts (`--input FILE`)

Frames count from 0 up to `--frames` minus 1. Frames you do not list hold nothing. Overlapping lines combine. A frame at or past `--frames` is an error.

```
# FRAME or FIRST-LAST, then buttons joined by +
10       start
30-59    right+a
60-64    0x90
```

A button is a number (decimal or `0x` hex bit mask), `none`, or a name from `--buttons`, `--system` or `--reset-bits`. There are no default names, because bit layouts differ between cores. The JSON form is `[{"from": 30, "to": 59, "buttons": ["right", "a"]}]`.

## Outputs and checks

| Option | Effect |
| --- | --- |
| `--frames N` | Frames to run, default 60. |
| `--frame-hashes` | Adds `video.frames`, one SHA-256 per frame. |
| `--screenshot 0,59 --out DIR` | Writes `DIR/frame-N.png`, the picture after frame N, without pixel aspect correction. |
| `--wav FILE` | Writes the run's mono S16 audio. |
| `--save-out FILE` | Writes the battery save after the last frame. Nothing is written when the core has no battery (`files.save` is absent). |
| `--save-in FILE` | Imports a battery save before the first frame. |
| `--repeat N` | Runs N fresh instances and requires identical per-frame video, audio and final battery. |
| `--state-at N` | Frame for the save state check, default half of `--frames`. `--no-state` skips it. |
| `--expect FILE` | Compares with a saved report. |

Two checks always run when the core supports them, and report `"unsupported"` (not a failure) when it does not:

- `battery`: a fresh instance imports the exported save and must export the same bytes.
- `state`: one instance captures at the chosen frame; a fresh instance restores it and must reproduce every later frame's video and audio.

`audio.silent` is true when every sample is zero. It is reported, not judged: assert on it yourself if your content should make sound.

### Baselines

```sh
fp run --module M.mjs --content C --input I --frame-hashes > baseline.json
fp run --module M.mjs --content C --input I --expect baseline.json
```

`--expect` compares `video.hash`, `video.frames`, `audio.hash` and `battery.hash` (those present in the file), plus `content.sha256`. It does not compare the module's hash, so a rebuilt core can be checked against an old baseline. `expect.mismatches` names each difference; `video.frames` gives the first differing frame. A file with no video, audio or battery hash is a usage error. Use the same `--frames` and `--input` as the baseline.

## Report and exit codes

stdout is exactly one JSON object; module output and error text go to stderr. (`--help` prints plain text.)

| Exit | `result` | Meaning |
| --- | --- | --- |
| 0 | `pass` | Ran, and every check that applies passed. |
| 1 | `mismatch` | `expect`, `determinism`, `battery` or `state` differs. The full report says which. |
| 2 | `usage` | Bad option, unreadable file, bad input script or baseline. |
| 3 | `refused` | Not a web module, or the content, profile, audio rate or imported save was refused. |
| 4 | `failed` | The core halted or trapped during the run, or another runtime failure. |

Reports for codes 2 to 4 carry `error` and no run data. A core that loops forever is not interrupted, so run it under your own timeout.

## Not covered

A pass says nothing about:

- the Web Worker host, its message protocol or frame pacing (frames run one by one, as fast as possible);
- canvas rendering, scaling or pixel aspect;
- the audio worklet, audio device, latency or drift;
- real keyboard or gamepad input;
- Electron, browsers, save storage or player registration;
- speed, or determinism across machines, Node versions or native builds;
- accuracy. Matching hashes mean "unchanged", not "correct". Look at the screenshots and listen to the WAV.

Content and saves stay on your machine. Do not commit commercial game or BIOS files, or saves made from them.
