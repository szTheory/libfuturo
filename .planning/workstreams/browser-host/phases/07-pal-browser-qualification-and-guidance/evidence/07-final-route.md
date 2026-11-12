# Phase 7 final browser route evidence

## Result

The unchanged no-argument `./scripts/check-browser-package.sh` route passed on the exact committed source below. The route exercised the relocated public consumer and pinned Chrome for Testing headless browser. This is local evidence only.

- **Source commit:** `66e849cc4421a3a085e802501e1879d82aa8e8b5`
- **Source tree:** `f246a0f696de500a2244163b39975293c7237650`
- **Source snapshot:** `archived-head`
- **Pre-run clone check:** commit and tree matched the source repository; `git status --porcelain --untracked-files=all` was empty.
- **Final route run directory:** `20261112T080000Z-40947`
- **Aggregate run ID:** `1794470480097-1899-4ca44e1f17`
- **Aggregate:** `build/browser-package/phase07-03-final/20261112T080000Z-40947/evidence/browser-qualification.json`
- **Full local artifacts:** `build/browser-package/phase07-03-final/20261112T080000Z-40947/` (ignored build output)
- **Command:** `LIBFUTURO_BROWSER_CACHE_DIR=$HOME/projects/libfuturo/build/browser-host-cache ./scripts/check-browser-package.sh`

The aggregate reports `qualification-pass`. All eight required scenarios passed on attempt one with no retries: `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, `host-saves`, and `host-ui`. Every scenario report carries the same ordered NTSC/PAL package profile set, and its selected profile evidence matches the exercised route. `host-tracer` records NTSC → PAL → NTSC; the other seven scenarios record NTSC.

The PAL tracer checked the complete 320×292 INDEX8 raster, the 3,546,894/71,051 cadence, bounded 48 kHz mono S16 PCM up to 962 samples, and the independent PCM oracle. It recorded no media-copy, media-identity, or IndexedDB operations, with save controls disabled. The `host-saves` route passed the historical-build refusal and preservation checks, non-persistent start choice, explicit selected-row deletion, current-build save/restore, and its privacy scan (`privacy_scan_complete` and `privacy_clean`).

The strict aggregate and raw child reports bind the same source commit/tree, package build and ordered profile set, fixture, pinned browser and served consumer artifacts. For all eight runs, the served JavaScript, host-controller JavaScript, and Wasm digests match the relocated consumer build. No content bytes, content digests, save payloads, or session-private identifiers are included in this tracked evidence note.

## Execution scope and timing

The outer runner was macOS arm64. Docker reported Linux aarch64; the pinned Emscripten and Chrome images ran as Linux amd64/x86_64. The Emscripten 7.0.0 image and Chrome for Testing 157.0.8103.50 archive were verified cache hits. Apt package cache status remains unverified.

| Stage | Seconds |
|---|---:|
| Outer image acquisition/setup | 0.78 |
| Package configure | 8.60 |
| Package build | 20.01 |
| Package install and relocation | 7.91 |
| Consumer configure | 1.57 |
| Consumer build | 5.64 |
| Browser setup | 16.23 |
| Eight serial browser scenarios | 76.30 |
| Docker run | 155.02 |
| Total | 155.79 |

Container stages and scenario time are nested within the Docker run and must not be added to it. Hosted queue time is unavailable locally. This one local run does not establish a recurring CI bottleneck, so the existing single Linux job, pins and dependencies remain unchanged.

## Diagnosis retained

The earlier run on source `0cc0755837ebc75adb99bfb7ba3091438384c5e4` had all eight browser scenarios pass on attempt one, but strict aggregate validation rejected each report because the browser report builder omitted `input.profile_configurations`. The focused aggregate tests used fixtures that already carried that field, so they had not caught the production report-wiring gap. The harness now copies the ordered set from the installed consumer report and has a source contract for the copy. A focused tracer diagnostic passed on the changed source before the final route. The earlier run's full diagnostic artifacts are preserved under `build/browser-package/phase07-03-diagnostics/attempt-1-profile-identity-missing/evidence/`.

## Remaining evidence boundary

Hosted execution is pending until an authorized remote ref contains this exact tested source and selected workflow. Branch-protection enforcement remains unverified. This local route does not qualify another browser, operating system, hardware output, broad gameplay, portability, or crash/power-loss behavior; it does not authorize a release or tag.
