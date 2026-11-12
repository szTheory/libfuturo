# Domain Pitfalls

**Domain:** Adding explicit PAL playback to LibFuturo's existing NTSC browser consumer  
**Researched:** 2026-11-12  
**Confidence:** HIGH for code-backed ownership and save identity behavior; MEDIUM for unmeasured runtime cost until the pinned browser route is run.

## Critical Pitfalls

### 1. Letting NTSC constants leak into the PAL path

**What goes wrong:** A PAL profile query can succeed while the host still allocates 320x242 pixels, 801 audio samples, or schedules at the NTSC frame rate. This can truncate video/audio, drift over time, or let the core advance under incorrect host deadlines.

**Why it happens:** The current browser consumer stores width/height, maximum samples, frame rational, sample-count oracle, and buffer sizes as independent constants in `consumer-host.js` and `consumer.c`.

**Prevention:** Resolve one explicit profile/configuration before content reads. Validate the returned profile facts, then derive the canvas, pixel buffer, frame schedule, audio allocation, queue bounds and oracle from that selected profile. Use `muhtari-pal-v1` with `muhtari-pal-joystick-default`; do not infer region from a filename or ROM bytes. For PAL the measured contract is 320x292 INDEX8, 3,546,894/71,051 frames/s, 48 kHz mono S16, and capacity 962 samples; use the exact fixture oracle for first/steady output rather than extrapolating the NTSC pattern.

**Detection:** The pinned Chrome scenario must assert all rows and literal output, each selected profile's identity/configuration, rational deadline behavior without cumulative drift, and exact bounded audio samples. Deliberately mismatch the selected profile or its reported extents and require refusal before content access or guest progress.

### 2. Resizing the canvas without rebuilding its backing objects

**What goes wrong:** Changing the canvas element's width/height clears its bitmap and resets its 2D rendering context. A stale `ImageData`, pixel view, transform or smoothing state can then render blank output or use the wrong extent.

**Prevention:** Perform a profile transition only while no content is loaded or frame is pending. Set the canvas's intrinsic dimensions and CSS aspect ratio, recreate `ImageData` and its pixel view, then redraw/clear using the current dimensions. The HTML Standard specifies that setting canvas bitmap dimensions resets the rendering context and resizes the bitmap: [WHATWG HTML Canvas](https://html.spec.whatwg.org/multipage/canvas.html).

**Detection:** Exercise both NTSC→PAL and PAL→NTSC before content selection, inspect the actual Canvas bitmap/geometry in pinned Chrome, and assert the old profile's pixels are not retained. Keep the current pixel-art rendering behavior.

### 3. Reusing the NTSC cadence or audio queue limits

**What goes wrong:** A floating-point or fixed NTSC scheduler can accumulate phase error on PAL; old audio buffers or a four-frame queue sized as `4 * 801` can reject valid PAL output or create an unbounded queue if the cap is merely raised.

**Prevention:** Preserve the existing integer/BigInt rational scheduler and feed it the selected profile's numerator/denominator. Keep the drop-overdue-frame policy. Size the public C buffer and audio queue for the actual selected profile, retain the fixed frame-count queue bound, and validate PAL PCM/sample counts against a separately frozen oracle. The PAL profile's 962-sample capacity is a hard bound, not its expected count on every call.

**Detection:** Use deterministic deadlines that would expose cumulative drift, verify first partial output and steady PAL sample carry, and inject an over-capacity result to confirm fail-closed handling before playback. Retain all existing NTSC 800/801-sample controls.

### 4. Calling the battery path before deciding whether the selected profile supports it

**What goes wrong:** The current host calls `_lfweb_copy_media()` while preparing restore and after advances. Reaching that path for PAL, which has no supported battery media, can turn valid playback into an initialization/advance error or accidentally activate IndexedDB behavior.

**Prevention:** Make save capability an explicit property of the selected profile. For PAL, show a concise unavailable message, disable save/delete actions, and bypass media-copy, import/export, restore lookup, IndexedDB open, and snapshot calls entirely. Do not treat `LF_UNSUPPORTED` as a transient storage failure and then offer a “start without saving” route; PAL never entered the save workflow. Keep the v2.0 NTSC persistence lifecycle unchanged.

**Detection:** In the PAL browser scenario instrument every `_lfweb_copy_media`, import, snapshot and IndexedDB entry point and require zero calls across load, start, several advances, pause, stop and profile change. Seed an NTSC row for the same content digest and verify a PAL session neither reads, writes, deletes nor changes it; return to NTSC and verify the in-scope row behavior.

### 5. Treating a Muhtari upgrade as save-compatible

**What goes wrong:** Browser-host v2.0 saves are bound to exact `coreBuildId` and `libfuturoBuildId`. `src/muhtari_adapter.c` defines the core build ID as `muhtari-` plus the pinned Muhtari source revision; changing the web pin from v0.11.1 to v0.12.0 changes that identity. Changing the package's profile/configuration identity also changes its web build fingerprint. Existing rows for the same content digest will therefore be found but fail exact-identity validation.

**Why it happens:** IndexedDB uses `contentDigest` as the row key, while `battery-saves.js` validates every identity field after lookup, including core build, LibFuturo build, profile and configuration. Its refused-row path preserves the raw row/revision until a user explicitly deletes it.

**Prevention:** Treat old v0.11.1 rows as incompatible; never silently import, migrate, overwrite or delete them under v0.12.0. Keep the existing refusal/start-without-saving/explicit-delete semantics and explain that an upgrade can leave older saves unavailable until deliberately deleted. Do not add an automatic migration: it would weaken exact-build identity and needs a separately specified migration oracle.

**Detection:** Seed a valid v0.11.1-era row, start the same content on v0.12.0, and assert refusal before media import, unchanged row bytes/revision, and no replacement. Separately prove an explicit delete removes only the selected row, then prove a new v0.12.0 NTSC save can be committed and restored. Existing incompatible-core-build controls are a useful analogue but do not by themselves prove the exact upgrade route.

### 6. Letting a profile change race loaded content or asynchronous save work

**What goes wrong:** The file may be validated under one profile but loaded under another, a frame callback can use an old geometry/audio bound, or a pending NTSC persistence transaction can complete after the user switches to PAL.

**Prevention:** Use an explicitly associated native `<label>` and `<select>` (W3C WAI [form-label guidance](https://www.w3.org/WAI/tutorials/forms/labels/)). Default to the current NTSC mode. Disable selection while content is loaded, a session is active, or save work is settling; alternatively require an explicit stop/unload and full reset before changing. On permitted transition, cancel stale animation callbacks, release keys, drain/stop audio sources, reset save/profile metrics, recreate render buffers, and query the new profile before accepting content.

**Detection:** Assert keyboard/focus operation, initial NTSC default, selector state across file-read/load/pause/stop, and refusal of a held stale frame callback after a completed transition. Test that pending save writes cannot be associated with a different selected profile.

## Moderate Pitfalls

- **Palette scope:** Canvas output is `INDEX8`; the host owns conversion to RGBA. Recheck the exact v0.12.0 palette and PAL fixture against the approved palette source. Preserve existing attribution/license notices if copying a palette. Do not claim hardware color calibration or universal PAL color accuracy.
- **One row per content digest:** The existing IndexedDB schema permits one row per content digest, not one row per profile. Do not imply that NTSC and PAL have independent saves. PAL must not touch the NTSC row; NTSC save behavior remains bound to its exact profile/build identity.
- **Package claims:** Replace singular profile/configuration metadata with an exact, ordered profile/configuration set in the package identity and fingerprint. A profile that is present in core source is not automatically a browser-qualified feature; the installed public consumer and actual pinned browser scenario must both pass.
- **Stale evidence:** `scripts/check-browser-package.sh` requires a clean checkout and archives committed `HEAD` into Docker. Running it against a dirty worktree either fails or tests a different source than intended. Commit the exact source before the canonical run (or use only a separately documented current-worktree route whose snapshot identity is verified); never attach old v2.0 evidence to the new profile set.
- **CI expansion:** The current route already has a single pinned Linux browser job. Add a distinct PAL scenario to the existing strict aggregation, not a duplicate job or retry loop. Keep timing measurements separated into setup, Docker, package and scenario intervals; no CI speed optimization is justified without a measured critical-path regression.

## Phase-Specific Warnings

| Phase topic | Likely pitfall | Mitigation |
|---|---|---|
| Multi-profile package and UI | Metadata says both profiles are supported, but C/JS host still uses NTSC constants or accepts a profile change with stale state. | Make profile facts the source of derived host bounds; test both directions and negative mismatches. |
| PAL save behavior | An unconditional media copy or same-content IndexedDB lookup affects an NTSC row during PAL playback. | Branch capability before any media/storage call and assert zero PAL calls with instrumented APIs. |
| Muhtari v0.12.0 upgrade | Existing v0.11.1 save row is silently restored, overwritten, or discarded. | Exercise the exact old-row refusal; preserve it unchanged until explicit deletion; document exact-build compatibility. |
| Final browser qualification | Clean-checkout route executes archived `HEAD`, while local evidence is described as testing uncommitted changes. | Commit the precise source first; bind package, browser, fixture, report and run to the same revision and the existing pinned Chrome row. |

## Sources

- LibFuturo browser host constants and state transitions: `tests/web-consumer/consumer-host.js`.
- Public C browser consumer capacities/profile checks: `tests/web-consumer/consumer.c`.
- IndexedDB identity fields, content-digest key, read/replace/delete semantics: `tests/web-consumer/battery-saves.js`.
- Existing storage refusal, incompatible identity and delete controls: `tests/browser/battery-save-contract.test.mjs`.
- Pinned Chrome browser aggregation and profile assertions: `tests/browser/cdp.mjs`, `tests/browser/qualification-fixtures.mjs`, `scripts/check-browser-package.sh`.
- Core build ID includes exact source pin: `src/muhtari_adapter.c` (`k_build_id`) and `cmake/MuhtariProbe.cmake`.
- Canvas resize semantics: [WHATWG HTML Standard, Canvas](https://html.spec.whatwg.org/multipage/canvas.html).
- Explicit form-control labeling: [W3C WAI, Labeling Controls](https://www.w3.org/WAI/tutorials/forms/labels/).
