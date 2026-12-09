# Phase 12 — UI Review

**Audited** · 2026-12-07, macOS arm64, Nesturbator v0.1.20.  
**Baseline** · [Approved AppKit design contract](12-UI-SPEC.md).  
**Screenshots** · No new captures. This phase delivers a native window. The final suite captured generated content from its backing layer and compared it with expected pixels.  
**Interaction captures** · Browser capture off. This audit used the recorded native picker, playback, full-screen and recovery journeys, plus the exact installed app’s startup accessibility readback. No app was relaunched for the audit.

## Pillar scores

| Pillar | Score | Finding |
| --- | --- | --- |
| Copywriting | 3/4 | The NES legend names every key. The idle window advertises Atari controls before a system has been chosen. |
| Visuals | 4/4 | The centered 256×240 raster remains the focal point. Native rendering checks compare the actual layer output with the public API frame. |
| Color | 4/4 | The interface keeps the system control colors, the letterbox is black, and verified RGB24 game pixels retain their original colors. |
| Typography | 3/4 | Native text roles match the contract. The footer gives the long package identifier and the gameplay instructions equal emphasis in one line. |
| Spacing | 3/4 | The measured minimum keeps controls visible at the tested size. To accommodate a longer legend the app widens the window rather than reflowing its footer. |
| Experience design | 3/4 | Cancel preserves play and the recovery sheet allows retry. The save limitation is hard to discover during ordinary play. |

**Overall 20/24. No blocker for local experimental playback.** The three recommendations below concern presentation and discoverability. The reviewed generated cartridge ran with controls, audio and video.

## Top three improvements

1. **Make the save limitation easy to find before investing time in a game.** The current visible footer gives profile, keys and audio. The message about losing progress is in assistive help and the guide. Provide a keyboard-accessible profile information action with a plain statement such as “NES progress is lost when you close the game.” Expose the same statement in the accessibility tree. [NES footer and help](../../../../../src/macos-host/LFHostApplication.m#L1749)
2. **Use neutral controls while no game is open.** Canceling the startup picker leaves the window titled “No content” above a two-player Atari control legend. Keep Open and Mute available, and show the system-specific key map once a session selects the system. [Initial window setup](../../../../../src/macos-host/LFHostApplication.m#L2073)
3. **Let the NES legend reflow on narrower windows.** The single fixed-height label measures one wide line and can enlarge the window when a game opens. Give controls and profile identity separate lines when space is tight, preserving both buttons and the full mapping. Verify the result at the chosen minimum window size. [Window sizing](../../../../../src/macos-host/LFHostApplication.m#L1823)

## Evidence by pillar

- **Copywriting — WARNING.** The supported, malformed, oversized, unreadable and internal-failure cases have distinct instructions. The idle footer falls back to the Atari map, as seen in the installed app after dismissing its initial picker. [Footer](../../../../../src/macos-host/LFHostApplication.m#L1740) · [Error sheet](../../../../../src/macos-host/LFHostApplication.m#L5654)
- **Visuals — pass.** The game layer uses nearest-neighbor filtering and aspect-preserving geometry. The `native_nes_playback` case verified the on-screen view against a reference frame. Native full-screen entry and exit preserved the running session. [Game layer](../../../../../src/macos-host/LFHostApplication.m#L158) · [Native results](evidence/experimental-nes-v0120-native.json)
- **Color — pass.** The custom black background is confined to the game viewport. The display adapter copies checked RGB24 rows into an opaque display surface. The approved contract delegates the surrounding accent, buttons and window colors to AppKit. [RGB conversion](../../../../../src/macos-host/LFDisplayAdapter.m#L85) · [Viewport](../../../../../src/macos-host/LFHostApplication.m#L158)
- **Typography — WARNING.** The footer uses one system label. The five key mappings are legible at the measured width, but the exact route and package occupy the first portion of the same line and have the same visual weight as the keys. Grouping the two would help players scan for Start and Select. [Footer text](../../../../../src/macos-host/LFHostApplication.m#L1749)
- **Spacing — WARNING.** The native buttons retain their 28-point height and 8-point gap. The label occupies a 20-point-high frame. The code raises the minimum width to fit the longest muted/unmuted legend, which explains why tests pass at the minimum while compact wrapping remains unavailable. [Footer frames](../../../../../src/macos-host/LFHostApplication.m#L2119)
- **Experience design — WARNING.** The native suite exercised cancellation, failed-open recovery, key release and full-screen transitions. A terminal halt has a separate “Playback stopped” state with Open available. Save-loss information is available in accessibility help, while the visible ready state gives no direct route to that information. [Stopped state](../../../../../src/macos-host/LFHostApplication.m#L2762) · [Profile help](../../../../../src/macos-host/LFHostApplication.m#L1792)

**Accessibility cross-check.** Native title and accessibility title update together; the app announces opening, ready and stopped. Open has the accessible name “Open content.” The NES display and footer expose complete keyboard help. The installed readback confirms the idle window and controls. The evidence does not establish a subjective VoiceOver walkthrough. [State announcements](../../../../../src/macos-host/LFHostApplication.m#L2712) · [Installed readback](evidence/experimental-nes-v0120-native.json)

## Files audited

`src/macos-host/LFHostApplication.m`, `src/macos-host/LFDisplayAdapter.m`, `docs/native-macos-host.md`, the Phase 12 UI specification and final plan summary, `evidence/experimental-nes-v0120-native.json`, and the final `build/macos-player-nes/Testing/Temporary/LastTest.log`.
