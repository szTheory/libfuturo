# Phase 9 implementation research

The macOS player and relocated Phase 7 consumers establish exact profile metadata, dimensions, frame cadence, fixed keyboard maps, and generated fixture oracles. Use the existing palette provenance. The Linux executable consumes the installed dual-profile package as an external target. Keep profile selection and every public core call on one serialized owner.

SDL's native picker is asynchronous and may call back on another thread. Copy the selected path before the callback returns and hand it back to the event loop under a mutex. The window and core session remain owned by the main thread. A callback must be safe even if quit is pending. [SDL file dialog](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog)

SDL's default playback stream starts paused and supports queued PCM without a host callback. Use the SDK's validated source format, bound queued bytes, and close the stream before destroying the core session. Device removal is a user-visible degraded state. [SDL playback stream](https://wiki.libsdl.org/SDL3/SDL_OpenAudioDeviceStream) · [Phase 8 native decision](../08-ubuntu-window-picker-audio-feasibility/08-MANAGED-DESKTOP-DECISION.md)

Run the installed player against the existing generated diagnostics with SDL dummy drivers. This checks the integrated session and graphics paths without changing a visible desktop. Keep actual picker and window-manager behavior in the installed desktop acceptance route.
