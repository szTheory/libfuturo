---
phase: 09-profile-aware-linux-reference-player
verified: 2026-12-06
status: passed
score: Local integrated player checks passed
---
# Phase 9 verification

| Behavior | Executed evidence |
| --- | --- |
| Profile routing and recovery | Ubuntu x86_64 container opened independently generated A78 and DMG content with the exact relocated installed SDK and SDL 3.4.20. Simulated picker cancellation preserved the active game. A bad replacement was refused. An owned copy survived callback-buffer mutation and completed DMG replacement. |
| Presentation, audio, and keys | The integrated check verified A78 320 × 242 mono and DMG 160 × 144 stereo outputs and uploaded the profile palette results to the software texture. It checked sampled keys, focus-loss clearing, and two keys held for the same logical button. |
| Lifecycle | Pause blocked guest advancement. Mute, one-frame A78 reset, replacement, and close passed with SDL dummy streams. The normal Release package built with strict warnings and installed; relocation preserved the package-local SDL resolution and executable help entry point. |
| Native backend boundary | Phase 8 verified real Ubuntu window, fullscreen, and picker behavior. The installed player's real picker/window journey remains Phase 10 work. |

[Installed-player check receipt](../10-dmg-saves-and-ubuntu-acceptance/evidence/linux-player-headless.json) · [Phase 8 native evidence](../08-ubuntu-window-picker-audio-feasibility/08-VERIFICATION.md) · [Phase 10 validation](../10-dmg-saves-and-ubuntu-acceptance/10-VALIDATION.md)
