# Browser and native latency comparison

`scripts/measure-latency.sh` compares the browser player with the native macOS
app on one Mac, for one NTSC Atari 7800 cartridge you own (written for
Asteroids). It measures two things separately:

- **Input to first visible response.** The probe posts an arrow key to the
  app's process with `CGEvent`, then watches the app's window with
  ScreenCaptureKit and records the first captured frame in which the game's
  option text has changed. The scene is the game's option screen, reached from
  power-on by one key press; each timed press alternates Left and Right, so the
  text changes every time.
- **Frame spacing.** After the timed presses the probe holds the console Reset
  key to start a game, then records every captured frame of the window for 35
  seconds and reports the spacing of distinct pictures.

All times use the Mac's monotonic clock (`mach_absolute_time`). A capture time
is when the window server composited the window, not when the panel lit up; the
method cannot see keyboard hardware, panel scanout or the display's own delay.

Other parts of the run:

- **Core frames.** Headless. Two copies of the core replay the same input from
  power-on and one presses a direction; the first advance whose picture differs
  gives the core's own frames of latency. It runs on the browser's wasm build
  in Node and on the native library build. Both hosts share this number.
- **Method floor.** The probe opens a small window of its own that changes on
  the key and repaints a bar at 60 Hz. Its numbers are the floor of the method.
- **Browser page.** Inside the page, the run records key dispatch, each
  animation frame, each emulated frame and the first painted change after each
  press. It also reads the player's audio-ring counters (underruns, drops and
  fill).

## Running it

```sh
scripts/play-web.sh --build-only           # once, for the browser build
scripts/measure-latency.sh                 # about four minutes, three windows
scripts/measure-latency.sh --reuse latest  # finish or re-summarise the last run
scripts/measure-latency.sh --only core     # headless core frames only
scripts/measure-latency.sh --rom FILE      # use a different file for one run
```

Without `--rom`, the runner reads the cartridge path from
`LIBFUTURO_ASTEROIDS_ROM` in the environment. If that is not set, it reads the
same key from `.local/playtest.env`, which Git ignores. It then checks that the
file is an NTSC `.a78` of the expected size and stops with a plain message if
it is not. It never prints the path.

The run opens a Chrome window and the installed `~/Applications/LibFuturo.app`.
Each needs to stay in front, with nobody typing into it, for about 90 seconds.
Run the script once rather than in a loop.

The terminal needs the Screen Recording and Accessibility permissions. The
LibFuturo app needs permission to read the folder that holds the cartridge.

Evidence goes to `.local/playtest/latency/<timestamp>/`. That folder holds the
raw captures, grey snapshots of the scenes and `summary.json`. The summary
contains numbers only, with no paths and no cartridge bytes.
