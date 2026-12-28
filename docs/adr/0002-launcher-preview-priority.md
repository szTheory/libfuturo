# Start launcher previews from the cover

This supersedes the highlighted-card presentation in [ADR 0001](0001-launcher-gameplay-previews.md). A steady hover or controller focus for 450 ms reveals the description and starts the downloaded gameplay video, falling back to a personal clip. Keep the cover visible until a frame is ready, then crossfade so quick browsing stays quiet and slow media never leaves a blank card.

Respect the preview sound preference and stop playback when the highlight moves. Keep explicit playback for reduced motion.

Keep the current selection's media steady when a better video arrives late. Use the download on the next highlight. If playback fails, try the personal clip and then leave the artwork visible.

When the browser blocks sound, retry silently for that playback only. Keep the saved preference and the existing capture duration and storage limits.
