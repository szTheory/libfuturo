# Architecture: A78 Console Select Support

**Workstream:** `macos-player` v1.1 — A78 Console Select Support  
**Researched:** 2026-11-19  
**Confidence:** MEDIUM for the pinned upstream behavior (verified primary source, cross-checked against the local pin); HIGH for the local call paths inspected in this checkout.

## Scope and Source Identity

This recommendation adds one input capability to the existing API 7 `muhtari-ntsc-v1` profile and native macOS host. It does not change public structure layout, add a core, broaden the profile set, or alter API 8.

`cmake/MuhtariProbe.cmake:3-6` pins `https://github.com/szTheory/muhtari.git` to API 7, version `0.10.0`, commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`. The source statements below were inspected at that exact commit, not inferred from the ignored player build output mentioned in the milestone context.

## Verified Input Path

### Current LibFuturo route

1. `include/libfuturo/libfuturo.h:78-92` publishes a `uint32_t buttons` input field and currently defines only the API 7 console Reset bit (`0x00010000`). The documented port input occupies bits 0-15. Adding a new bit constant within `buttons` does not alter `lf_input` layout or ABI.
2. `src/muhtari_adapter.c:33-38` defines the API 7 mask as `0x0001F3F3`, while API 8 has a separate `0x0000F1F1` mask. `fill_profile` at `src/muhtari_adapter.c:343-380` currently chooses the mask by configuration alone. Thus the API 7 mask is shared by NTSC and PAL today; expanding that macro alone would accidentally advertise Select on `muhtari-pal-v1` too.
3. `lf_muhtari_set_input` validates against the selected mask and stores the integer in the adapter's pending input state (`src/muhtari_adapter.c:648-661`). The advance path builds a stack `muhtari_input_ex` with the selected port devices and button levels (`src/muhtari_adapter.c:677-720`). Today it translates bit 16 to `MUHTARI_SWITCH_RESET` at lines 715-719; there is no Select mapping.
4. For each positive advance, the adapter calls `muhtari_set_input_ex` and then `muhtari_run_frame` (`src/muhtari_adapter.c:778-795`). This is already the correct boundary: the adapter translates LibFuturo's profile bit into Muhtari's input type, and the core handles hardware semantics.

### Pinned Muhtari behavior

At the pinned API 7 source, `include/muhtari.h:243-249` defines `MUHTARI_SWITCH_SELECT = 2u`; `muhtari_input_ex.switches` is part of the extended input structure at lines 284-290. `src/ports.c:603-683` validates and copies a submitted extended input into pending core-owned state. The core latches the latest pending input at VBLANK/frame start (`src/ports.c:726-813`, called by `src/frame.c:61-70`). The switch level persists until the next input submission, as documented in `docs/embedding.md:442-462`.

The guest-visible path is verified: `src/ports.c:931-944` maps held Select to SWCHB D1 low; `docs/hardware/controllers.md:259-269` documents the same active-low pin. This establishes that the pinned core can expose Select to a guest program. It does not establish that arbitrary games poll or act on Select.

## Recommended Boundary

Add a new public bit for API 7 NTSC Select (the next unused switch bit is `0x00020000`) and map only that bit to `MUHTARI_SWITCH_SELECT` in the API 7 adapter. Keep port bits, Reset, the diagnostic configuration, all unrelated profiles, and API 8 behavior as they are.

Make the public profile mask conditional on both the API/profile and configuration. Advertise the new bit only for the normal `muhtari-ntsc-v1` configuration. Do not add it to the shared API 7 mask before distinguishing NTSC from PAL. Keep `muhtari-pal-v1`'s current mask and the API 8 `0x0000F1F1` mask unchanged. Muhtari itself remains optional (`LIBFUTURO_ENABLE_MUHTARI` defaults OFF in `CMakeLists.txt:12-13`); a disabled core package must continue to expose no usable Muhtari route.

At the macOS layer, add a discoverable `Game > Select` menu item with no keyboard equivalent, as required by the milestone context. The existing `Game > Reset` action is created and validated in `src/macos-host/LFHostApplication.m:1431-1450` and `1713-1741`, then calls `queueConsoleResetPulse` at lines 1977-1983. Follow that established UI boundary, but gate Select on the active profile advertising the new bit. Keep the keyboard map unchanged: `LFInputState` filters physical keys through a supported mask (`src/macos-host/LFInputState.m:94-127`), and there is no accepted Select shortcut.

Give `LFHostSession` a Select pulse alongside its Reset pulse. The existing pattern is thread-safe and serial-owner based: menu commands enqueue a generation (`src/macos-host/LFHostSession.m:356-370`); before a guest step, `advanceOne` samples held input through `_profile.input_mask`, adds any pending Reset pulse, calls `lf_set_input`, then `lf_advance` (`src/macos-host/LFHostSession.m:383-429`). It consumes the pulse generation only after the advance succeeds. Mirror that behavior for Select so the menu command is combined with held buttons for one guest advance and is not written into the persistent keyboard-held mask. On the following advance the adapter submits Select released, allowing the core's next VBLANK latch to release SWCHB D1.

The input bit is copied as a value at each boundary: the host samples its state under synchronization; the public API receives a value struct; the adapter stores button bits; `make_core_input` builds a temporary value struct; Muhtari copies the normalized input into its pending state. No pointer or new lifetime crosses the host/core boundary. Keep that ownership model and do not retain the adapter's temporary input packet.

## Data Flow

```text
Game > Select
    |
    v
LFHostApplication -- enqueue Select pulse (no shortcut)
    |
    v
LFHostSession serial owner -- combine held buttons + profile-gated Select
    |                         next advance only
    +--> lf_set_input --> adapter pending uint32_t
    |                         |
    |                         v
    |                   make_core_input
    |                   MUHTARI_SWITCH_SELECT
    |                         |
    +--> lf_advance --> muhtari_set_input_ex --> muhtari_run_frame
                                                  |
                                                  v
                                      VBLANK latch; SWCHB D1 low
                                      guest diagnostic observes Select
                                                  |
                         next advance sends Select released; D1 high
```

## Consumer Proof Boundary

Use two complementary seams; neither alone proves the whole user-visible flow.

| Seam | Existing evidence | Recommended extension |
|---|---|---|
| Public source consumer | `tests/installed-consumer/muhtari_session.c:365-442` builds an owned generated A78 ProLine diagnostic and checks guest-visible pixels with an independent oracle; it calls the public `lf_set_input` / `lf_advance` APIs. API 7 target registration is in `CMakeLists.txt:1558-1595`. | Add a small generated A78 switch diagnostic that reads SWCHB Select and presents an oracle-checkable pixel marker. Check released/high, Select pressed/low on the intended advance, and released/high on the next advance. Assert the public sampled input bit too, but treat the guest-visible oracle as the proof that the adapter reached the core pin. Keep Reset and existing port-control cases intact. Prefer a separate fixture over changing the two-button pin fixture's established oracle.
| Relocated installed consumer | `tests/installed-consumer/CMakeLists.txt:823-872` builds the API 7 consumer against installed `libfuturo::libfuturo`; `tests/installed-consumer/relocate-consumer.sh:1088-1105` rebuilds/runs it against the moved prefix, and lines 2015-2016 select/report the `--muhtari-session` mode. | Carry the new fixture and oracle through this existing consumer target so the same Select proof runs through the moved installed package. Preserve the exact API 7 source identity and negative-oracle controls.
| Native host input/menu | `tests/installed-macos-host/LFHostInputTests.m:657-682,828-850` currently checks keyboard Reset and one-frame menu Reset/release at the session boundary. `LFHostApplication.m:2111-2150` checks the Game > Reset menu structure. | Extend session assertions for Select sample and release, and verify the actual Game > Select action queues the pulse. The current host input test directly calls the session Reset method, so it does not by itself prove that a menu action reaches that method. Keep menu enabled state profile-gated, with no shortcut.
| API 8 and default-off controls | `src/muhtari_adapter.c:33-38` separates the API 8 mask; `CMakeLists.txt:12-13` makes Muhtari optional. API 8 consumers are registered in `CMakeLists.txt:1322-1355`. | Assert API 8's advertised mask and accepted input remain unchanged, and that Select is unavailable for PAL, diagnostic configuration and a build with Muhtari disabled. These are regression controls, not new profiles.

The fixture should report only the generated diagnostic's observed pin behavior. It must not be used to claim that retail titles use Select consistently or that physical hardware was tested.

## Build Order

1. Add the public Select bit without changing structure layout; make the API 7 profile mask conditional on exact profile and configuration so PAL does not inherit the capability. Preserve API 8 and Muhtari-disabled behavior.
2. Add the API 7 adapter mapping from the public bit to `MUHTARI_SWITCH_SELECT`; keep the current `set_input_ex` then `run_frame` sequence.
3. Add the session pulse and Game menu action, gated by the profile mask. Update accessible help text to explain the action without adding an unresearched shortcut.
4. Add the generated guest fixture and independent SWCHB D1 oracle to the API 7 public consumer. Cover press on one intended advance, release on the next, and Reset/port-control negative cases.
5. Extend the native menu/session test, then run the source consumer and the relocated installed consumer. Check API 8, PAL and disabled-profile controls before relying on the broader canonical route.

## Facts, Recommendation, and Remaining Check

**Facts:** the exact API 7 pin declares Select, stores it in `muhtari_input_ex.switches`, latches inputs at VBLANK/frame boundaries, and drives guest-visible SWCHB D1 active-low. LibFuturo's adapter already submits input immediately before `muhtari_run_frame`; the host already has a serialized one-advance Reset pulse. The API 7 mask is currently shared across NTSC and PAL, making profile-specific mask selection a necessary containment point for this feature.

**Recommendation:** reuse the API 7 NTSC adapter/profile boundary and existing session pulse pattern. Prove the signal in a generated guest fixture through both source and relocated installed consumers, and separately prove the menu-to-session path.

**Remaining implementation-time check:** the source establishes a guest-readable Select pin, but no Select-specific fixture exists yet. The generated diagnostic must be verified to sample SWCHB D1 on the intended steady-state advance; Muhtari documents a special first partial frame after fast boot, so fixture timing should avoid treating that startup frame as a normal full-frame sample. This research performed no builds or tests.

## Sources

### Local source evidence

- `cmake/MuhtariProbe.cmake:3-6` — API 7 repository, commit and expected version.
- `include/libfuturo/libfuturo.h:78-92` — current input bit and stable public structure.
- `src/muhtari_adapter.c:33-38,343-380,648-720,778-795` — masks, profile metadata, validation, core translation and advance ordering.
- `src/macos-host/LFHostApplication.m:1314-1321,1431-1450,1713-1741,1977-1983,2111-2150` — native input publication, Game menu and Reset action.
- `src/macos-host/LFHostSession.m:356-429` — input ownership, pulse queue and serialized guest advance.
- `tests/installed-consumer/muhtari_session.c:365-442,1474-1500` and `tests/installed-consumer/muhtari_two_button_fixture.h:21-113` — public API consumer and independent generated fixture/oracle pattern.
- `tests/installed-consumer/CMakeLists.txt:823-872` and `tests/installed-consumer/relocate-consumer.sh:1088-1105,2015-2016` — API 7 installed consumer and relocation selector.
- `tests/installed-macos-host/LFHostInputTests.m:657-682,828-850` — existing one-advance menu Reset and release checks.

### Primary upstream source at the pinned commit

- [Muhtari API 7 public input types and switch enum](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h#L235-L290)
- [Muhtari API 7 input copy and pending-state latch](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L603-L683), [VBLANK latch and applied switch level](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L726-L813)
- [Muhtari frame start applies pending input](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c#L61-L70)
- [Muhtari SWCHB active-low Reset, Select and Pause](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c#L931-L944)
- [Muhtari embedding guide: held input, switches and frame timing](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md#L442-L462)
- [Muhtari controller guide: SWCHB switch pins](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/hardware/controllers.md#L259-L269)
