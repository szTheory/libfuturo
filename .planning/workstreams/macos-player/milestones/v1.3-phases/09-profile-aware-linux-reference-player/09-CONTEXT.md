# Phase 9 context

<domain>
One Linux C reference player for the selected A78 and DMG profiles, from the relocated installed public SDK, using the qualified SDL 3.4.20 backend. Phase 10 adds save persistence and installed desktop acceptance.
</domain>

<decisions>
- Preserve the spartan player, fixed profile controls and standard fullscreen. Keep the game raster dominant, with status in the title and shortcuts discoverable in the idle window.
- Use a serialized owner for all public core calls and a separate picker callback mailbox. Leave the current game intact until the replacement is validated.
- Use owned buffers, exact profile cadence and bounded PCM queues. Confine SDL to the player target. Display audio degradation and release held keys on focus loss and close.
</decisions>

<code_context>
Use the Phase 7 exact install gate, macOS session and palette behavior, and Phase 8 native picker and device results.
</code_context>

<deferred>
Phase 10 identity-bound battery saves and installed desktop evidence. Capture, key remapping, network services and snapshots remain deferred.
</deferred>
