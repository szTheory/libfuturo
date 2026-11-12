# Phase 7 final browser route evidence

## Latest result

After independent code and security reviews, the review findings about served-asset identity, runtime profile-transition capture, and malformed report projection were fixed in commit `d181005c536f2b466fed19e896f815be236242dc`. The host-content waiter also requires file-read settlement before the harness checks and clicks Start. The focused content route and the full clean-source route both pass with these changes.

- **Source commit:** `d181005c536f2b466fed19e896f815be236242dc`
- **Source tree:** `15a76a34fb0413c0bfadad308c3f28de610fd885`
- **Source snapshot:** `archived-head`
- **Pre-run checkout:** detached clean clone; commit and tree matched the source repository, and `git status --porcelain --untracked-files=all` was empty.
- **Run directory:** `20261112T091433Z-36958`
- **Aggregate run ID:** `1794474950023-1909-ad03c99949`
- **Aggregate:** [ignored local aggregate](../../../../../../build/browser-package/phase07-d181005/final-evidence/browser-qualification.json)
- **Full local artifacts:** `build/browser-package/phase07-d181005/final-evidence/` (ignored build output)
- **Command:** `scripts/check-browser-package.sh` with no arguments
- **Aggregate validator:** `node tests/browser/qualification.mjs --validate build/browser-package/phase07-d181005/final-evidence/browser-qualification.json`

The validator reports `qualification-pass`. All eight required scenarios passed on attempt one with no retries: `identity`, `host-tracer`, `host-content`, `host-input`, `host-input-audio`, `host-lifecycle`, `host-saves`, and `host-ui`. Each child report binds the same exact source, installed package profile set, build, fixture identity, browser, and served JavaScript/Wasm artifacts. `host-tracer` records NTSC → PAL → NTSC; the other seven scenarios record NTSC.

The PAL tracer checked the complete 320×292 INDEX8 raster, 3,546,894/71,051 cadence, bounded 48 kHz mono S16 PCM up to 962 samples, and the independent PCM oracle. It recorded no media-copy, media-identity, or IndexedDB operations, with save controls disabled. `host-saves` passed historical-build refusal and preservation, the explicit no-save choice, selected-row deletion, current-build save/reload, restore-before-advance, and privacy checks.

The five-file Node contract group passed **361/361** in **13.85 seconds**. The focused relocated-consumer `host-content` route passed in 3.4 seconds; it exercised the same source tree and confirms the valid-load waiter waits for `file_read_pending` to clear before Start. Its synthetic snapshot commit is `d33e3a00555cd08acafb6465f725449b3a2e7789` and its tree matches the exact source tree above.

No content bytes, content digests, save payloads, or session-private identifiers are included in this tracked evidence note.

## Execution scope and timing

The outer runner was macOS arm64. Docker reported Linux aarch64; the pinned Emscripten and Chrome images ran as Linux amd64/x86_64. The Emscripten 7.0.0 image and Chrome for Testing 157.0.8103.50 archive were verified cache hits. Apt archive reuse is not claimed by the aggregate, although the run observed zero package bytes to download after the focused route had populated its cache.

| Stage | Seconds |
|---|---:|
| Outer image acquisition/setup | 0.88 |
| Package configure | 7.87 |
| Package build | 18.95 |
| Package install and relocation | 7.38 |
| Consumer configure | 1.47 |
| Consumer build | 5.28 |
| Browser setup | 16.89 |
| Eight serial browser scenarios | 75.60 |
| Docker run | 151.54 |
| Total | 152.42 |

Container stages and scenario time are nested inside Docker run and must not be added to it. Hosted queue time is unavailable locally. This single local run does not establish a recurring CI bottleneck; the existing single Linux job, pins, and dependency set remain unchanged.

## Earlier route and diagnosis

The initial Phase 7 route on `66e849cc4421a3a085e802501e1879d82aa8e8b5` passed all eight scenarios before the independent reviews. Those reviews found three evidence-integrity gaps; `d181005` closes them and requalifies the exact updated source. The original `66e849c` timing and aggregate remain historical evidence, not the latest qualification.

An earlier route on `0cc0755837ebc75adb99bfb7ba3091438384c5e4` had all eight scenarios pass on attempt one, but aggregate validation rejected the reports because the browser report builder omitted the ordered profile set. That production wiring gap was fixed and qualified at `66e849c`; its diagnostics remain under ignored `build/browser-package/phase07-03-diagnostics/attempt-1-profile-identity-missing/evidence/`.

## Remaining evidence boundary

Hosted execution is pending until an authorized remote ref contains this exact tested source and selected workflow. Branch-protection enforcement remains unverified. This local route does not qualify other browsers, operating systems, hardware output, broad gameplay, portability, or crash/power-loss behavior; it does not authorize a release or tag.
