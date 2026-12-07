# Maintainer-owned core candidate screen

**Reviewed:** 2026-12-06  
**Route:** Read-only scan of `$HOME/projects`, requested by the maintainer. No sibling repository was modified; no build, test, emulator, ROM, or BIOS was opened or run.

This screen informs a successor proposal after the already-selected v1.4 Nesturbator experiment. Its evidence comes from local project documentation and repository metadata, so candidates need a fresh source/release check before milestone selection. A sibling project's gameplay record does not qualify a LibFuturo profile.

## Candidate ranking for a later LibFuturo milestone

1. **Genewhip — Genesis.** The local README claims a v0.2.0 prerelease with SDK and desktop archives, a native macOS arm64 host, and six bounded objective-game routes including Tank Battle, RECURSION94, and independent game-v2. This is the strongest next package-readiness investigation. Recheck the immutable archive/source identity, rights/notices, and exact playable route before selecting it.
2. **Cogmaster — Master System/Game Gear.** The local README reports cartridge playback with sound in RetroArch and a per-game result ledger. The local checkout's recorded state was last updated 2026-11-15; the documented tests mostly establish boot/frame/value checks rather than full playable or completable games. Refresh current upstream and package evidence before selection.
3. **Twentysixhundo — Atari 2600.** The local README describes an SDL host playing a rights-reviewed 2048 derivative and an authored F8 game. Its active F6/F4 work is blocked on a frozen-raster mismatch, and its LibFuturo fit note is stale. Reconsider after that active core issue is resolved and current package/profile fit is checked.

## Not ready for near-term promotion

- **VirtuaSaturn:** local original input-driven game and AppKit host exist, but the current work remains CPU qualification; no retail/CD/firmware game evidence or current LibFuturo fit is recorded.
- **Jaggywar:** local authored game and SDL host exist, but the owner's license/publication decision is unresolved.
- **Gamebloke (GBA):** latest local record lacks a playable-game/audio claim and stops before Golden Sun gameplay.
- **Superfriendo (SNES):** the local v1.1 RetroArch record reports a live guest failure; the maintainer separately warned that it does not yet play games reliably.
- **Schwaystation (PS1):** current work is still trying to move past a logo/no-gameplay observation.
- **Tendies64 (N64):** the planned game run has not passed the host-load gate.
- **GameCubicle:** software-guest evidence only; no retail-game playback record.
- **Dreamblast:** local notes explicitly say no games yet.
- **Lynxplosion, Intellivision, and Odyssey2:** diagnostic or model-level records only.

**Recommended next portfolio review:** Recheck Genewhip first and Cogmaster second for current immutable package bytes, rights/notices, exported profile contract, and a bounded real-game playback route. Keep v1.4 focused on Nesturbator; do not promote any candidate from local README claims alone.
