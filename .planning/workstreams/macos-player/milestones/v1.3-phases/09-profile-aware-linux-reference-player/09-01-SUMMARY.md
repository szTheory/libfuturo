---
phase: 09-profile-aware-linux-reference-player
plan: "09-01"
status: complete
completed: 2026-12-06
requirements-completed: [HOST-11, HOST-12, HOST-14]
---
# Phase 9 plan 09-01

Implemented a Linux SDL player as an external consumer of the relocated dual-profile LibFuturo SDK. It classifies bounded local files by content, validates the installed profile, and preserves the active game until its replacement loads and starts. The SDL main loop owns software presentation, fixed input, frame pacing, and bounded audio streams. The asynchronous picker transfers an owned result and can complete safely during quit.

Both generated profiles passed the linked Ubuntu x86_64 container check. Tested paths included picker callback cancellation and ownership, invalid replacement, focus loss, overlapping key aliases, pause, mute, A78 reset pulse, DMG replacement, and orderly close. The normal standalone CMake build installed the player, shared SDL and license notices. The relocated executable resolved SDL inside the moved install and ran its help entry point. [Verification](09-VERIFICATION.md)
