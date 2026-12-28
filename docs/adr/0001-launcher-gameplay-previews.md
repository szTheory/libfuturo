# Prefer the player's latest gameplay on highlighted cards

FuturoPlayer shows the last four seconds before pause or return to the launcher, with a startup clip as a fallback. Personal clips take priority over downloaded videos because they show where the player left off, and both remain available in the gallery. Capture is silent, local and enabled by default, with controls to disable it and clear personal clips independently of downloaded media.

Record the game canvas at up to 30 fps and load the personal WebM on demand. Keep the smaller software preview as a fallback. Manual clips use up to 60 fps and separate gallery thumbnails.

Gameplay takes priority over capture. The player can drop preview frames or skip a capture and keep the previous usable clip when recording would affect input latency or frame pacing.

Replace a personal clip only after four uninterrupted seconds of play. Opening the pause menu and then returning to the launcher preserves one clip for that moment. Keep one personal clip of up to 24 MiB per game for the 50 most recent games. Disabling capture stops recording immediately and preserves existing clips. A separate confirmed action clears personal clips.

The gallery opens on the selected media. Left and Right cycle through the personal clip, downloaded video, title screen, screenshots and box art. Label the two video sources and use B to return to game options.

Capture belongs to FuturoPlayer’s Electron app. Playstead manages its own media. A deliberate pause, menu open, return to the launcher or quit can save a clip. Losing focus or minimizing discards the unfinished recording. Resume starts a fresh four-second window.

Clearing personal clips discards saved clips and the recording in memory, including any pending writes. If capture is enabled, start a fresh recording when play resumes. Preserve screenshots, downloaded media and saves.

Show the title screen immediately. Start muted playback after 300 milliseconds of steady hover or controller focus and stop when the highlight moves away. With reduced motion enabled, require explicit selection to play a video.
